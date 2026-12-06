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
