#!/usr/bin/env python3
"""Fetch curated, low-FP IPv4/IPv6 blocklists and import into CrowdSec Central LAPI."""
import ipaddress
import json
import subprocess
import sys
import tempfile
import urllib.request

FEEDS = [
    ("spamhaus-drop", "https://www.spamhaus.org/drop/drop.txt", "range"),
    ("spamhaus-dropv6", "https://www.spamhaus.org/drop/dropv6.txt", "range"),
    ("feodo-c2", "https://feodotracker.abuse.ch/downloads/ipblocklist_recommended.txt", "ip"),
    ("et-compromised", "https://rules.emergingthreats.net/blockrules/compromised-ips.txt", "ip"),
    ("cins-army", "https://cinsscore.com/list/ci-badguys.txt", "ip"),
    ("greensnow", "https://blocklist.greensnow.co/greensnow.txt", "ip"),
    ("ipsum-l3", "https://raw.githubusercontent.com/stamparm/ipsum/master/levels/3.txt", "ip"),
    ("blocklistde-ssh", "https://lists.blocklist.de/lists/ssh.txt", "ip"),
    ("blocklistde-bruteforce", "https://lists.blocklist.de/lists/bruteforcelogin.txt", "ip"),
    ("blocklistde-mail", "https://lists.blocklist.de/lists/mail.txt", "ip"),
]

BASE_EXCLUDED_V4 = [
    ipaddress.ip_network("10.0.0.0/8"),
    ipaddress.ip_network("127.0.0.0/8"),
    ipaddress.ip_network("172.16.0.0/12"),
    ipaddress.ip_network("192.168.10.0/16"),
    ipaddress.ip_network("100.64.0.0/10"),
    ipaddress.ip_network("198.51.100.10/32"),
    ipaddress.ip_network("198.51.100.20/32"),
]

BASE_EXCLUDED_V6 = [
    ipaddress.ip_network("::1/128"),
    ipaddress.ip_network("fc00::/7"),
    ipaddress.ip_network("fe80::/10"),
]

DURATION = "25h"


def load_excluded_nets() -> tuple[list, list]:
    ex_v4 = list(BASE_EXCLUDED_V4)
    ex_v6 = list(BASE_EXCLUDED_V6)
    res = subprocess.run(
        ["cscli", "allowlists", "inspect", "self-infra", "-o", "json"],
        capture_output=True, text=True,
    )
    if res.returncode == 0 and res.stdout.strip():
        try:
            data = json.loads(res.stdout)
            for item in (data.get("items") or []):
                val = (item.get("value") or "").strip()
                if not val:
                    continue
                net = ipaddress.ip_network(val, strict=False)
                if net.version == 4:
                    ex_v4.append(net)
                else:
                    ex_v6.append(net)
        except Exception as e:
            print(f"[WARN] Could not parse self-infra allowlist: {e}", file=sys.stderr)
    return ex_v4, ex_v6


def is_safe(net, ex_v4: list, ex_v6: list) -> bool:
    if net.is_private or net.is_loopback or net.is_reserved or net.is_multicast or net.is_link_local or net.is_unspecified:
        return False
    excluded = ex_v4 if net.version == 4 else ex_v6
    return not any(net.overlaps(ex) for ex in excluded)


def fetch_feed(name: str, url: str, kind: str, ex_v4: list, ex_v6: list) -> list[dict]:
    req = urllib.request.Request(url, headers={"User-Agent": "crowdsec-blocklist-sync/1.1"})
    with urllib.request.urlopen(req, timeout=25) as resp:
        text = resp.read().decode("utf-8", errors="ignore")

    decisions = []
    seen = set()
    for raw in text.splitlines():
        line = raw.split("#", 1)[0].split(";", 1)[0].strip()
        if not line:
            continue
        token = line.split()[0]
        try:
            net = ipaddress.ip_network(token, strict=False)
        except ValueError:
            continue
        if not is_safe(net, ex_v4, ex_v6):
            continue
        max_prefix = 32 if net.version == 4 else 128
        if kind == "ip" or net.prefixlen == max_prefix:
            scope, val = "Ip", str(net.network_address)
        else:
            scope, val = "Range", str(net)
        if val in seen:
            continue
        seen.add(val)
        decisions.append({
            "duration": DURATION,
            "origin": "lists",
            "reason": f"blocklist:{name}",
            "scope": scope,
            "type": "ban",
            "value": val,
        })
    return decisions


def main() -> int:
    ex_v4, ex_v6 = load_excluded_nets()
    print(f"[INFO] Loaded exclusions: {len(ex_v4)} IPv4, {len(ex_v6)} IPv6 (including self-infra)")

    all_decisions = []
    global_seen = set()
    for name, url, kind in FEEDS:
        try:
            decs = fetch_feed(name, url, kind, ex_v4, ex_v6)
            unique = []
            for d in decs:
                if d["value"] not in global_seen:
                    global_seen.add(d["value"])
                    unique.append(d)
            print(f"[OK] {name}: {len(decs)} fetched, {len(unique)} new unique")
            all_decisions.extend(unique)
        except Exception as e:
            print(f"[WARN] {name} failed: {e}", file=sys.stderr)

    if not all_decisions:
        print("[ERROR] No entries fetched from any feed", file=sys.stderr)
        return 1

    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=True) as tmp:
        json.dump(all_decisions, tmp)
        tmp.flush()
        res = subprocess.run(
            ["cscli", "decisions", "import", "-i", tmp.name, "--format", "json"],
            capture_output=True, text=True,
        )
        if res.returncode != 0:
            print(f"[ERROR] cscli import failed: {res.stderr or res.stdout}", file=sys.stderr)
            return 1
        print(f"[IMPORTED] Total unique entries submitted: {len(all_decisions)}")
        if res.stdout.strip():
            print(res.stdout.strip())
    return 0


if __name__ == "__main__":
    sys.exit(main())
