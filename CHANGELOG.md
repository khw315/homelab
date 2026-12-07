# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] - 2026-12-07

### Added
- GitHub Pages live interactive diagram portal (`docs/diagrams/index.html` + `.github/workflows/pages.yml`) publishing all 4 interactive Archify viewers and 6 editorial SVG/HTML figures at `https://khw315.github.io/homelab/`.
- Three additional `diagram-design` editorial HTML + embeddable SVG figures (`mail-architecture`, `media-pipeline`, `backup-dr-flow`) embedded in `infrastructure/mail/README.md`, `docs/media-stack.md`, and `docs/data-protection.md`.
- Showcase-validated Archify `workflow` v2 interactive diagram for zero-to-production Home Server rebuild (`docs/diagrams/interactive/bootstrap-workflow.html`).
- Production gotchas and verified fixes guide (`docs/lessons-learned.md`) and engineering upgrade backlog (`docs/roadmap.md`).
- Strict XML parsing validation for all `*.svg` files in `tools/verify-repo.py` and CI.

### Fixed
- Escaped XML ampersands (`&amp;`) in standalone `.svg` exports and fixed top-right fixed toolbar overlap over guided views in interactive Archify HTML viewers.

## [1.2.0] - 2026-12-07

### Added
- Three showcase-validated interactive HTML diagrams built with Archify (`docs/diagrams/interactive/` + JSON specs in `docs/diagrams/specs/`): `homelab-architecture.html`, `traffic-sequences.html`, and `observability-dataflow.html`.
- Three editorial HTML figures and embeddable standalone SVGs built with `diagram-design` (`docs/diagrams/editorial/`, `docs/diagrams/svg/`): `homelab-topology`, `dns-split-flow`, and `security-layers`.
- Diagrams gallery (`docs/diagrams/README.md`) and embedded SVG figures across `README.md`, `docs/architecture.md`, `docs/networking.md`, and `docs/security.md`.

## [1.1.0] - 2026-12-07

### Added
- End-to-end Mermaid sequence diagrams for Tier 1 media streaming, Tier 2 Zero Trust Access, inbound DANE/MTA-STS email, and split LAN DNS (`docs/traffic-flows.md`).
- Blast-radius and graceful-degradation matrix with out-of-band admin fallback paths and RTO/RPO targets (`docs/failure-modes.md`).
- Unified observability and alerting architecture diagram and signal inventory (`docs/observability-and-alerting.md`).
- Zero-to-production bare-metal Home Server and Cloud Edge VPS cold-start rebuild guide (`docs/bootstrap-guide.md`).
- Host capacity and container resource budget analysis (`docs/capacity-and-resources.md`).
- Docker Compose structural validation in `tools/verify-repo.py` and `shellcheck --severity=error` linting in `.github/workflows/validate.yml`.

## [1.0.0] - 2026-12-07

### Added
- Public, fully sanitized mirror of the production homelab infrastructure spanning Home Server (Ubuntu 26.04 LTS), Cloud Edge VPS, Cloudflare Edge, and MikroTik RouterOS 7.
- 46 active per-folder Docker Compose stacks (`stacks/`) and 18 archived/standby stacks (`legacy/stacks/`, `legacy/vps/`), each with `.env.example` and sanitized config templates.
- Cloud Edge VPS manifests (`infrastructure/vps/`) covering Nginx Proxy Manager, AdGuard Home DoT/DoH, Fail2Ban (`DOCKER-USER` jails + custom filters), WireGuard hub, Portainer Edge Agent, and systemd unit templates.
- Self-hosted Mail Stack (`infrastructure/mail/`) covering `docker-mailserver`, Roundcube, Unbound DNSSEC, MTA-STS/autoconfig/autodiscover, operational scripts, and sanitized `SECURITY-POLICY.md`.
- Cloudflare Edge documentation (`infrastructure/cloudflare/`) covering DNS records, `Home-1`/`Home-2` Tunnels, 19 Zero Trust Access policies, and R2 off-site storage.
- Sanitized MikroTik RouterOS 7 reference configuration (`infrastructure/mikrotik/router-config.rsc`) covering PPPoE WAN, DoH, CCTV DNS steering, Back-to-Home VPN, default-drop firewall, and IP-restricted API/SSH/Winbox hardening.
- Home Server platform documentation (`platform/home-server/`), `fstab.example` (`defaults,acl`), `docker/daemon.json`, `scripts/mkmediadir.sh`, R2 backup/restore scripts, host automation scripts, Samba & systemd templates, and reference `platform/github/renovate.json`.
- Architecture guides with native Mermaid diagrams (`docs/architecture.md`, `docs/networking.md`), master port/route map (`docs/ports-and-routes.md`), ADRs (`docs/decisions.md`), day-2 operational runbooks (`docs/runbooks.md`), and service guides.
- Repo-native maintenance tooling (`tools/build-index.py`, `tools/verify-repo.py`, `tools/sync-from-docker.py`) and MIT `LICENSE`.
- Automated CI workflows for `gitleaks` secret scanning (`.github/workflows/secret-scan.yml`) and YAML/shell/Markdown validation (`.github/workflows/validate.yml`).

[Unreleased]: https://github.com/khw315/homelab/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/khw315/homelab/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/khw315/homelab/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/khw315/homelab/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/khw315/homelab/releases/tag/v1.0.0
