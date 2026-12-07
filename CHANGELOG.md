# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial public sanitized mirror of the homelab infrastructure across Home Server, Cloud Edge VPS, Cloudflare, and MikroTik router.
- Per-folder sanitized Docker Compose stacks (`stacks/`) and archived inactive stacks (`legacy/stacks/`).
- Cloud Edge VPS manifests (`infrastructure/vps/`) covering Nginx Proxy Manager, AdGuard Home, Fail2Ban, and WireGuard hub.
- Self-hosted Mail Stack (`infrastructure/mail/`) covering Docker Mailserver, Roundcube, Unbound, MTA-STS, and operational scripts.
- Cloudflare DNS, Tunnels, Zero Trust Access, and R2 storage documentation (`infrastructure/cloudflare/`).
- Sanitized MikroTik RouterOS 7 reference configuration (`infrastructure/mikrotik/`).
- Home Server platform documentation, Samba template, systemd unit templates, and R2 disaster-recovery scripts (`platform/home-server/`).
- Architecture, networking, security, data protection, media, productivity, and smart-home guides (`docs/`).
- Automated secret scanning workflow (`.github/workflows/secret-scan.yml` + `.gitleaks.toml`).
- Repository validation workflow (`.github/workflows/validate.yml`) checking YAML syntax and Markdown link integrity.
- VPS Fail2Ban custom filters (`infrastructure/vps/fail2ban/filter.d/`), Mail Unbound & MTA-STS configs (`infrastructure/mail/unbound/`, `infrastructure/mail/mta-sts/`), and Beszel Agent systemd templates.
- Home Server Docker `daemon.json`, operational helper scripts (`platform/home-server/scripts/`), and `stacks/biznet-suite/`.
- Native Mermaid diagrams in `docs/architecture.md` and `docs/networking.md`, plus day-2 operational runbooks (`docs/runbooks.md`) and Architecture Decision Records (`docs/decisions.md`).
- Sanitized English mailserver security policy (`infrastructure/mail/SECURITY-POLICY.md`) and hardened rootless `uptime-kuma` reference (`legacy/vps/uptime-kuma/`).
- Repo-native maintenance scripts (`tools/build-index.py`, `tools/verify-repo.py`), `bash -n` shell syntax validation in CI, reference `platform/github/renovate.json`, and MIT `LICENSE`.

### Changed
- Synced `stacks/lidarr/` (`pr-plugins` with native Tubifarry slskd integration), `stacks/slskd/` (routed via `gluetun`), and `stacks/navidrome/` (`ND_SCANNER_PURGEMISSING=full` + 15m schedule); retired `soularr` to `legacy/stacks/soularr/`.
