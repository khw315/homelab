#!/usr/bin/env python3
"""Watchdog to detect CrowdSec bouncer nftables stream desync and auto-heal."""

import argparse
import collections
import datetime
import ipaddress
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request
from pathlib import Path

STATE_DIR = Path("/var/lib/crowdsec-watchdog")
HTTP_NOTIFY_YAML = Path("/etc/crowdsec/notifications/http.yaml")
SSH_KEY = "/home/homelab/.ssh/id_ed25519_homelab_mirror"
SSH_KNOWN_HOSTS = "/home/homelab/.ssh/known_hosts"
ALERT_WINDOW_MINUTES = 60
ALERT_THRESHOLD = 3
COOLDOWN_SECONDS = 1800  # 30 minutes

NODES = {
    "homelab": {"local": True},
    "vps1": {"local": False, "host": "10.60.0.1", "port": "<SSH_PORT>", "user": "homelab"},
    "vps2": {"local": False, "host": "10.60.126.1", "port": "<SSH_PORT>", "user": "homelab"},
}


def log(msg: str) -> None:
    print(msg, flush=True)
    subprocess.run(["logger", "-t", "crowdsec-bouncer-watchdog", msg], check=False)


def run_cmd(cmd: list[str], timeout: int = 30) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def node_ssh(node: dict, remote_cmd: str, timeout: int = 25) -> subprocess.CompletedProcess:
    cmd = [
        "ssh",
        "-o", "BatchMode=yes",
        "-o", "ConnectTimeout=8",
        "-o", "StrictHostKeyChecking=yes",
        "-o", f"UserKnownHostsFile={SSH_KNOWN_HOSTS}",
        "-p", node["port"],
        "-i", SSH_KEY,
        f"{node['user']}@{node['host']}",
        remote_cmd,
    ]
    return run_cmd(cmd, timeout=timeout)


def get_self_infra_ips() -> set[str]:
    ips: set[str] = set()
    res = run_cmd(["cscli", "allowlists", "inspect", "self-infra", "-o", "json"])
    if res.returncode != 0 or not res.stdout.strip():
        return ips
    try:
        data = json.loads(res.stdout)
        for item in (data.get("items") or []):
            val = (item.get("value") or "").strip()
            if val:
                ips.add(val)
    except Exception as exc:
        log(f"WARN: failed to parse self-infra allowlist: {exc}")
    return ips


def get_repeated_alert_ips() -> dict[str, int]:
    res = run_cmd(["cscli", "alerts", "list", "--limit", "200", "--no-simu", "-o", "json"])
    if res.returncode != 0 or not res.stdout.strip():
        return {}
    cutoff = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(minutes=ALERT_WINDOW_MINUTES)
    counts: collections.Counter[str] = collections.Counter()
    try:
        alerts = json.loads(res.stdout) or []
    except Exception as exc:
        log(f"WARN: failed to parse alerts JSON: {exc}")
        return {}

    for alert in alerts:
        if alert.get("kind") != "crowdsec":
            continue
        source = alert.get("source") or {}
        if source.get("scope") != "Ip":
            continue
        ip = (source.get("value") or source.get("ip") or "").strip()
        if not ip:
            continue
        created_raw = alert.get("created_at") or ""
        try:
            dt = datetime.datetime.fromisoformat(created_raw.replace("Z", "+00:00"))
        except Exception:
            continue
        if dt >= cutoff:
            counts[ip] += 1

    return {ip: cnt for ip, cnt in counts.items() if cnt >= ALERT_THRESHOLD}


def has_active_decision(ip: str) -> bool:
    res = run_cmd(["cscli", "decisions", "list", "--ip", ip, "--no-simu", "-o", "json"])
    if res.returncode != 0 or not res.stdout.strip():
        return False
    try:
        alerts = json.loads(res.stdout) or []
        return any(bool(a.get("decisions")) for a in alerts)
    except Exception:
        return False


def get_node_nft_table(name: str, node: dict) -> str | None:
    if node["local"]:
        res = run_cmd(["nft", "list", "table", "ip", "crowdsec"], timeout=25)
    else:
        res = node_ssh(node, "sudo nft list table ip crowdsec", timeout=30)
    if res.returncode != 0:
        log(f"WARN: failed to read nftables on {name}: {(res.stderr or res.stdout).strip()[:200]}")
        return None
    return res.stdout


def get_node_nft6_table(name: str, node: dict) -> str | None:
    if node["local"]:
        res = run_cmd(["nft", "list", "table", "ip6", "crowdsec6"], timeout=25)
    else:
        res = node_ssh(node, "sudo nft list table ip6 crowdsec6", timeout=30)
    if res.returncode != 0:
        return None
    return res.stdout


def ip_in_nft(ip: str, table_v4: str | None, table_v6: str | None) -> bool:
    try:
        addr = ipaddress.ip_address(ip)
    except ValueError:
        return True  # ignore malformed values
    haystack = table_v4 if addr.version == 4 else table_v6
    if haystack is None:
        return True  # cannot verify; skip restart
    pattern = re.compile(r"(?<![0-9a-fA-F:.])" + re.escape(ip) + r"(?![0-9a-fA-F:.])")
    return bool(pattern.search(haystack))


def cooldown_ok(node_name: str) -> bool:
    marker = STATE_DIR / f"last_restart_{node_name}"
    if not marker.exists():
        return True
    try:
        last_ts = float(marker.read_text().strip())
        return (datetime.datetime.now().timestamp() - last_ts) >= COOLDOWN_SECONDS
    except Exception:
        return True


def mark_restarted(node_name: str) -> None:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    marker = STATE_DIR / f"last_restart_{node_name}"
    marker.write_text(str(datetime.datetime.now().timestamp()))


def send_telegram(text: str) -> None:
    if not HTTP_NOTIFY_YAML.exists():
        return
    raw = HTTP_NOTIFY_YAML.read_text()
    url_m = re.search(r"^url:\s*(https://api\.telegram\.org/bot[^\s]+/sendMessage)\s*$", raw, re.MULTILINE)
    chat_m = re.search(r"\"chat_id\"\s*:\s*\"?([0-9-]+)\"?", raw)
    if not url_m or not chat_m:
        log("WARN: could not extract Telegram URL/chat_id from http.yaml")
        return
    payload = json.dumps({
        "chat_id": chat_m.group(1),
        "parse_mode": "HTML",
        "text": text,
    }).encode("utf-8")
    req = urllib.request.Request(
        url_m.group(1),
        data=payload,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=8) as resp:
            if resp.status >= 300:
                log(f"WARN: Telegram returned HTTP {resp.status}")
    except Exception as exc:
        log(f"WARN: Telegram send failed: {exc}")


def restart_bouncer(name: str, node: dict) -> bool:
    if node["local"]:
        res = run_cmd(["systemctl", "restart", "crowdsec-firewall-bouncer.service"], timeout=30)
    else:
        res = node_ssh(node, "sudo systemctl restart crowdsec-firewall-bouncer.service", timeout=35)
    if res.returncode != 0:
        log(f"ERROR: failed to restart bouncer on {name}: {(res.stderr or res.stdout).strip()[:200]}")
        return False
    mark_restarted(name)
    return True


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--dry-run", action="store_true", help="Check only; do not restart or notify")
    parser.add_argument("--probe-ip", action="append", default=[], help="Force checking specific IP(s)")
    args = parser.parse_args()

    self_infra = get_self_infra_ips()
    candidates = get_repeated_alert_ips()
    for p_ip in args.probe_ip:
        candidates.setdefault(p_ip, 0)

    active_candidates = {
        ip: cnt for ip, cnt in candidates.items()
        if ip not in self_infra and has_active_decision(ip)
    }

    if not active_candidates:
        if args.dry_run:
            log(f"DRY-RUN OK: no repeated (>= {ALERT_THRESHOLD}x/{ALERT_WINDOW_MINUTES}m) active alert IPs (self-infra={len(self_infra)})")
        return 0

    log(f"Checking {len(active_candidates)} candidate IP(s): {active_candidates}")

    for name, node in NODES.items():
        table_v4 = get_node_nft_table(name, node)
        need_v6 = any(":" in ip for ip in active_candidates)
        table_v6 = get_node_nft6_table(name, node) if need_v6 else None

        missing = [
            ip for ip in active_candidates
            if not ip_in_nft(ip, table_v4, table_v6)
        ]
        if not missing:
            if args.dry_run:
                log(f"DRY-RUN OK: {name} contains all candidate IP(s)")
            continue

        msg_ips = ", ".join(f"{ip} ({active_candidates[ip]}x)" for ip in missing)
        if args.dry_run:
            log(f"DRY-RUN DESYNC on {name}: missing {msg_ips}")
            continue

        if not cooldown_ok(name):
            log(f"SKIP restart on {name} (cooldown {COOLDOWN_SECONDS}s active); missing {msg_ips}")
            continue

        log(f"DESYNC detected on {name}: missing {msg_ips} -> restarting crowdsec-firewall-bouncer")
        if restart_bouncer(name, node):
            log(f"AUTO-HEALED bouncer on {name} for {msg_ips}")
            send_telegram(
                f"🛠️ <b>CrowdSec Bouncer Auto-Healed</b>\n"
                f"• <b>Node:</b> <code>{name}</code>\n"
                f"• <b>Missing IP(s):</b> <code>{msg_ips}</code>\n"
                f"• <b>Action:</b> Full resync (<code>restart crowdsec-firewall-bouncer</code>)"
            )
    return 0


if __name__ == "__main__":
    sys.exit(main())
