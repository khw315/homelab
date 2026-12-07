#!/usr/bin/env python3
"""Regenerate INDEX.md from the live repository tree."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

DOC_DESCRIPTIONS = {
    "INDEX.md": "Overview of all documentation guides",
    "architecture.md": "Nodes, hardware, storage mounts, and topology",
    "bootstrap-guide.md": "Zero-to-production cold-start rebuild guide for Home Server and VPS",
    "capacity-and-resources.md": "RAM, CPU, PID, and storage resource budgeting across 11 GiB and 2 GiB hosts",
    "decisions.md": "Architecture Decision Records (ADRs) and deliberate trade-offs",
    "failure-modes.md": "Blast-radius matrix, surviving out-of-band paths, and target RTO/RPO",
    "lessons-learned.md": "Real-world production gotchas and verified fixes",
    "networking.md": "4-tier routing model, WireGuard, Cloudflare Tunnels, Tailscale, DoH DNS",
    "observability-and-alerting.md": "Unified Beszel, Ntfy, Telegram, Frigate Notify, and watchdog alert topology",
    "ports-and-routes.md": "Master table of internal ports, exposure tiers, sanitized routes, and CF Access",
    "roadmap.md": "Near-term and long-term infrastructure upgrade backlog",
    "security.md": "Defense-in-depth controls and deliberate trade-offs",
    "data-protection.md": "Home Server R2 backups, VPS mail backups, restore workflows, known gaps",
    "runbooks.md": "Day-2 operational runbooks: adding services, secret rotation, DR drills, repo sync",
    "traffic-flows.md": "End-to-end Mermaid sequence diagrams for Tier 1, Tier 2, Mail, and LAN DNS",
    "media-stack.md": "Jellyfin QuickSync, Navidrome, Seerr, Wizarr, Arr + P2P pipeline",
    "productivity-services.md": "Gitea, Vaultwarden, Documenso, OpenProject, Memos, BentoPDF, Syncthing",
    "smart-home.md": "Home Assistant, Frigate NVR, Frigate Notify, MQTT, CCTV isolation",
}


def build_index() -> None:
    lines = [
        "# Index",
        "",
        "Map of every file in this repository. Active stacks and archived legacy stacks are grouped by folder.",
        "",
        "---",
        "",
        "## Top level",
        "",
        "| File | Description |",
        "|---|---|",
        "| [.gitignore](.gitignore) | Ignores rendered `.env` files, keys, and local state |",
        "| [.gitleaks.toml](.gitleaks.toml) | Secret-scan configuration |",
        "| [.github/workflows/pages.yml](.github/workflows/pages.yml) | Deploys interactive & editorial diagrams to GitHub Pages |",
        "| [.github/workflows/secret-scan.yml](.github/workflows/secret-scan.yml) | Automated `gitleaks` scan on push and PR |",
        "| [.github/workflows/validate.yml](.github/workflows/validate.yml) | Automated YAML, shell syntax, and Markdown link validation |",
        "| [CHANGELOG.md](CHANGELOG.md) | Release and change history (Keep a Changelog 1.1.0) |",
        "| [INDEX.md](INDEX.md) | This file |",
        "| [LICENSE](LICENSE) | MIT License |",
        "| [README.md](README.md) | Overview: architecture, networking tiers, security, service matrix, storage |",
        "",
        "---",
        "",
        "## Documentation — `docs/`",
        "",
        "| File | Description |",
        "|---|---|",
    ]

    for doc_file in sorted((ROOT / "docs").glob("*.md")):
        desc = DOC_DESCRIPTIONS.get(doc_file.name, "")
        lines.append(f"| [docs/{doc_file.name}](docs/{doc_file.name}) | {desc} |")

    diagrams_dir = ROOT / "docs" / "diagrams"
    if diagrams_dir.exists():
        lines += [
            "",
            "### Diagrams — `docs/diagrams/`",
            "",
            "| File | Category |",
            "|---|---|",
        ]
        for p in sorted(diagrams_dir.rglob("*")):
            if p.is_file():
                rel = p.relative_to(ROOT).as_posix()
                parts = p.relative_to(diagrams_dir).parts
                cat = parts[0] if len(parts) > 1 else "gallery"
                lines.append(f"| [{rel}]({rel}) | {cat} |")

    lines += [
        "",
        "---",
        "",
        "## Active Stacks — `stacks/`",
        "",
        "Each folder contains a sanitized `compose.yaml`, optional `.env.example` (keys only), and sanitized config templates.",
        "",
        "| Stack | Files |",
        "|---|---|",
    ]
    for stack_dir in sorted((ROOT / "stacks").iterdir()):
        if not stack_dir.is_dir():
            continue
        files = sorted(p for p in stack_dir.rglob("*") if p.is_file())
        links = ", ".join(
            f"[{p.relative_to(stack_dir).as_posix()}](stacks/{stack_dir.name}/{p.relative_to(stack_dir).as_posix()})"
            for p in files
        )
        lines.append(f"| [{stack_dir.name}](stacks/{stack_dir.name}/) | {links} |")

    lines += [
        "",
        "---",
        "",
        "## Infrastructure — `infrastructure/`",
        "",
        "| File | Area |",
        "|---|---|",
    ]
    for p in sorted((ROOT / "infrastructure").rglob("*")):
        if p.is_file():
            rel = p.relative_to(ROOT).as_posix()
            area = p.relative_to(ROOT / "infrastructure").parts[0].upper()
            lines.append(f"| [{rel}]({rel}) | {area} |")

    lines += [
        "",
        "---",
        "",
        "## Platform — `platform/`",
        "",
        "| File | Area |",
        "|---|---|",
    ]
    for p in sorted((ROOT / "platform").rglob("*")):
        if p.is_file():
            rel = p.relative_to(ROOT).as_posix()
            area = p.relative_to(ROOT / "platform").parts[0]
            lines.append(f"| [{rel}]({rel}) | {area} |")

    lines += [
        "",
        "---",
        "",
        "## Repository Tooling — `tools/`",
        "",
        "| File | Description |",
        "|---|---|",
        "| [tools/build-index.py](tools/build-index.py) | Regenerate `INDEX.md` from the live repository tree |",
        "| [tools/sync-from-docker.py](tools/sync-from-docker.py) | One-command zero-secret sync & sanitize CLI from private docker repo |",
        "| [tools/sync-rules.example.json](tools/sync-rules.example.json) | Template for local gitignored `.sync-rules.local.json` replacement rules |",
        "| [tools/verify-repo.py](tools/verify-repo.py) | Local validation of YAML syntax, shell scripts, and Markdown links |",
        "",
        "---",
        "",
        "## Legacy — `legacy/`",
        "",
        "Inactive or superseded stacks preserved for reference. See [legacy/README.md](legacy/README.md).",
        "",
        "| Stack | Files |",
        "|---|---|",
    ]
    for group in ("stacks", "vps"):
        group_dir = ROOT / "legacy" / group
        if not group_dir.exists():
            continue
        for stack_dir in sorted(group_dir.iterdir()):
            if not stack_dir.is_dir():
                continue
            files = sorted(p for p in stack_dir.rglob("*") if p.is_file())
            links = ", ".join(
                f"[{p.relative_to(stack_dir).as_posix()}](legacy/{group}/{stack_dir.name}/{p.relative_to(stack_dir).as_posix()})"
                for p in files
            )
            label = f"{stack_dir.name}" if group == "stacks" else f"vps/{stack_dir.name}"
            lines.append(f"| [{label}](legacy/{group}/{stack_dir.name}/) | {links} |")

    (ROOT / "INDEX.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("Regenerated INDEX.md.")


if __name__ == "__main__":
    build_index()
