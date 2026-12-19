#!/usr/bin/env python3
"""Sync and sanitize modular compose.*.yml stacks from a private docker repository.

Usage:
    cp tools/sync-rules.example.json .sync-rules.local.json
    # Edit .sync-rules.local.json with your private replacement pairs (gitignored)
    python tools/sync-from-docker.py --source /path/to/private/docker-repo
"""

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_RULES = ROOT / ".sync-rules.local.json"

SECRET_KEY_RE = re.compile(
    r"(?i)^(\s*-?\s*)([A-Z0-9_]*(?:PASS|PASSWORD|SECRET|TOKEN|API_KEY|APIKEY|PRIVATE_KEY|MASTER_KEY|LICENSE_KEY|WEBHOOK|AUTH|CRED|SALT|JWT|CLIENT_SECRET|ACCESS_KEY|BOT_TOKEN|CHAT_ID)[A-Z0-9_]*)(\s*[:=]\s*)(.+)$"
)


def sanitize_text(text: str, replacements: list[list[str]], is_compose: bool = True) -> str:
    for old, new in replacements:
        if old:
            text = text.replace(old, new)

    text = re.sub(r"rtsp://[^:@/\s]+:[^@/\s]+@", "rtsp://${CAMERA_USER}:${CAMERA_PASS}@", text)
    text = re.sub(r"(https?://)[^:@/\s]+:[^@/\s]+@", r"\1${AUTH_USER}:${AUTH_PASS}@", text)
    text = re.sub(r"(postgres(?:ql)?|redis|mysql)://[^:@/\s]+:[^@/\s]+@", r"\1://${DB_USER}:${DB_PASS}@", text)
    text = re.sub(r"\b\d{8,11}:[A-Za-z0-9_-]{30,}\b", "${TELEGRAM_BOT_TOKEN}", text)
    text = re.sub(r"eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}", "<REDACTED_JWT>", text)

    lines = []
    for line in text.splitlines():
        m = SECRET_KEY_RE.match(line)
        if m:
            prefix, key, sep, val = m.groups()
            val_clean = val.strip().strip("'\"")
            if (
                val_clean.startswith("${")
                or val_clean.lower() in ("true", "false", "", "none", "null", "changeme")
                or val_clean.startswith(("/", "./"))
            ):
                lines.append(line)
            else:
                lines.append(f"{prefix}{key}{sep}${{{key}}}" if is_compose else f"{prefix}{key}{sep}changeme")
        else:
            lines.append(line)

    result = "\n".join(lines) + "\n"
    if is_compose:
        result = re.sub(r"\./configs/[a-zA-Z0-9_-]+/", "./config/", result)
        result = re.sub(r"\./configs/[a-zA-Z0-9_-]+:", "./config:", result)
        result = result.replace("/home/homelab/", "/srv/homelab/")
    return result


def extract_env_vars(text: str) -> list[str]:
    return sorted(set(re.findall(r"\$\{([A-Z][A-Z0-9_]*)(?::-[^}]*)?\}", text)))


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync sanitized compose stacks from a private docker repo.")
    parser.add_argument("--source", required=True, type=Path, help="Path to private docker repository")
    parser.add_argument("--rules", default=DEFAULT_RULES, type=Path, help="Path to local JSON sanitization rules")
    args = parser.parse_args()

    if not args.source.exists():
        print(f"ERROR: Source directory not found: {args.source}", file=sys.stderr)
        return 1
    if not args.rules.exists():
        print(
            f"ERROR: Sanitization rules file not found: {args.rules}\n"
            "Copy tools/sync-rules.example.json to .sync-rules.local.json and populate your private values.",
            file=sys.stderr,
        )
        return 1

    rules = json.loads(args.rules.read_text(encoding="utf-8"))
    replacements = rules.get("replacements", [])
    name_map = rules.get("name_map", {})

    root_compose = (args.source / "docker-compose.yml").read_text(encoding="utf-8")
    groups = [("active", ROOT / "stacks", []), ("legacy", ROOT / "legacy" / "stacks", [])]

    for line in root_compose.splitlines():
        s = line.strip()
        m_act = re.match(r"^-\s+(compose\.([a-zA-Z0-9_-]+)\.yml)$", s)
        m_leg = re.match(r"^#\s*-\s+(compose\.([a-zA-Z0-9_-]+)\.yml)$", s)
        if m_act:
            groups[0][2].append((m_act.group(1), m_act.group(2)))
        elif m_leg:
            groups[1][2].append((m_leg.group(1), m_leg.group(2)))

    synced = 0
    for _, base_dir, items in groups:
        for filename, raw_name in items:
            src_file = args.source / filename
            if not src_file.exists():
                continue
            stack_name = name_map.get(raw_name, raw_name)
            dst_dir = base_dir / stack_name
            dst_dir.mkdir(parents=True, exist_ok=True)

            sanitized = sanitize_text(src_file.read_text(encoding="utf-8"), replacements, is_compose=True)
            if not re.search(r"^networks:", sanitized, re.MULTILINE):
                sanitized += "\nnetworks:\n  default:\n    name: homelab\n    external: true\n"
            (dst_dir / "compose.yaml").write_text(sanitized, encoding="utf-8")

            env_vars = extract_env_vars(sanitized)
            if env_vars:
                env_lines = ["# Required environment variables (populate locally, never commit .env)\n"]
                for var in env_vars:
                    if var == "TZ":
                        env_lines.append("TZ=Asia/Jakarta\n")
                    elif var in ("PUID", "PGID"):
                        env_lines.append(f"{var}=1000\n")
                    else:
                        env_lines.append(f"{var}=\n")
                (dst_dir / ".env.example").write_text("".join(env_lines), encoding="utf-8")
            synced += 1

    print(f"Synced {synced} compose stacks.")
    subprocess.run([sys.executable, str(ROOT / "tools" / "build-index.py")], check=True)
    return subprocess.run([sys.executable, str(ROOT / "tools" / "verify-repo.py")]).returncode


if __name__ == "__main__":
    raise SystemExit(main())
