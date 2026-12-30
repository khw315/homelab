# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.11.0] - 2026-12-30

### Added
- **Frigate Indoor Camera (`living_room` — Tenda CP3)**:
  - Added `living_room` camera (`192.168.x.x`, main `h264 1920×1080 @ 15 fps`, sub `hevc 640×368 @ 15 fps` using `preset-intel-qsv-h265`).
  - Enabled RTSP and ONVIF authentication (port `80`, PTZ + presets `1–3`), indoor motion masks (`timestamp`, `guestroom`, `bedroom_1`, `bedroom_2`), and floor zones (`bedroom1`, `bedroom2`) wired into `review.alerts.required_zones` and `frigate-notify`.
- **Self-Hosted Edge CDN (`proxy_cache`) on `vps-edge` & `vps-secondary`**:
  - Added `edge_cdn` cache zone (`keys_zone=edge_cdn:100m`, `max_size=1g`, `inactive=7d`, `/var/cache/nginx/edge_cdn` excluded from rsync) in NPM `http_top.conf` and enabled static-asset caching (`X-Cache-Status`) on `14` proxy hosts via the NPM REST API (`timesheet`, `jellyfin`/`jf`, `r18`, `music`, `git`) while preserving `r18` `300m` upload limit on `/`.
- **Syncthing Private Relays**:
  - Deployed `syncthing/relaysrv` (`-pools=""`, token auth, `22067/tcp`) on `vps-edge` and `vps-secondary`.
- **ClamAV Migration (`vps-secondary` → `home-server`)**:
  - Deployed `stacks/clamav` on `home-server` (`172.22.10.20`, WireGuard-only `:3310`), switched Rspamd `antivirus.conf` on `vps-edge` to scan over WireGuard, and removed `clamav` from `vps-secondary` to prepare for a lighter instance footprint.
- **Timesheet Portal Production Stack**:
  - Activated `timesheet-prod` on `home-server` (`:3009`), exposed via NPM REST API on `vps-edge` and `vps-secondary`, switched SMTP to internal `mailer-relay` (`172.22.10.7:25`), and fixed `timesheet_frontend` IPv4 healthcheck (`127.0.0.1:80/healthz`).

### Changed
- **Frigate 30-Day Tuning & Stack Dependencies (`server-stack`)**:
  - Kept `ssdlite_mobilenet_v2.xml` (`~9.5–10 ms` on OpenVINO `AUTO`) after benchmarking `yolov9-s-320.onnx` on Intel HD 630 (`24.9–51.8 ms`).
  - Tuned per-camera `person` filters (`outdoor_1`, `outdoor_2`, `living_room`) from 30 days of historical events (`8,450` events), plus `motion` and `detect.stationary` settings.
  - Added Docker Compose `healthcheck` to `mqtt` and `ntfy`, and required `depends_on` (`condition: service_healthy`, `required: true`) across `mqtt` → `frigate` → `frigate-notify` (+ `ntfy`).
  - Optimized `frigate-notify` (`notify_detections: false`, `startup_check: 10×10s`, fixed `gerbang` priority escalation across all `.Zones` entries).
- **CrowdSec Graduated Ban Escalation & Blocklists**:
  - Updated `default_ip_remediation` and `default_range_remediation` in `home-server` LAPI `profiles.yaml` to escalate `1m → 5m → 15m → 30m → 1h → 2h → 4h → 8h → ... → 168h` (7d cap).
  - Expanded custom blocklist sync script with additional feeds and local blocklist file support.
- **Moved `r18` from Cloudflare Tunnel to NPM** (`vps-edge` & `vps-secondary`) with `client_max_body_size 300m;` inside `location / {}`.

## [1.10.1] - 2026-12-29

### Added
- **JDownloader 2 Public Tunnel (`Home-1`) + Access**:
  - Exposed `jdownloader2` (`:5800` noVNC over HTTP) as `jd.<domain>` behind Cloudflare Access (`Allow Owner Email`).
- **SSH Login GeoIP Notifications** across all 3 Linux nodes (`home-server`, `vps-edge`, `vps-secondary`):
  - Unified `/usr/local/sbin/ssh-telegram-notify.sh` with `WHITELIST_IPS`, `WHITELIST_CIDRS`, and asynchronous background GeoIP lookup (`ip-api.com` + `ipinfo.io` fallback) showing city, region, country, ISP, and ASN.
- **Fleet Container Optimization & VPS Migration Backup**:
  - Added `mem_limit` / `mem_reservation` across all remaining unlimited containers on `home-server` (`19` containers) and `vps-edge` (`3` containers) plus `local` log rotation (`10m × 3`) on `docker-proxy` and `pakde` stacks.
  - Pruned `~6.66 GB` of unused images/build cache and `23` unused Docker networks across all 3 nodes.

### Changed
- Set `ORIGIN` on `stacks/dockhand` for WebAuthn/passkey support and switched `stacks/watchtower` `ntfy` flag to `firebase=Yes` for upstream FCM/APNs wake-up.
- Removed decommissioned `portainer` and `komodo` entries from Cloudflare Tunnel, DNS, and Access.
- Refreshed 5-system sanitized mirror (`docs/system-inventory.md` now shows `hawser` running on `vps-secondary` — `3` active containers, Cloudflare snapshots, MikroTik snapshot, and `INDEX.md`).

## [1.10.0] - 2026-12-27

### Added
- **Dockhand container management (`stacks/dockhand`)**:
  - Deployed `fnsys/dockhand:latest` on `home-server` (`172.22.10.19`, port `3000`, SQLite backend, `~65 MiB` RAM vs `~141 MiB` for Komodo with MongoDB).
  - Exposed via Cloudflare Tunnel (`Home-1`) + Cloudflare Access (`Allow Owner Email` policy) as `dockhand.<domain>`.
  - Deployed **Hawser** Standard Mode agents on `vps-edge` (`10.60.0.1:2376`) and `vps-secondary` (`10.61.0.1:2376`) strictly over WireGuard with token auth and UFW rules.
- **Bazarr & Trailarr Multi-Disk Mounts**:
  - Expanded `stacks/bazarr` and `stacks/trailarr` bind mounts to cover `/mnt/data-{1..4}/{CN,KR,Movies,Western}` following media rebalancing.

### Changed
- **Decommissioned Portainer & Komodo** across all 3 Linux nodes (`home-server`, `vps-edge`, `vps-secondary`); archived their Compose manifests under `legacy/stacks/portainer` and `legacy/stacks/komodo` (source compose files kept on host, commented out).
- Updated shared Docker network naming and static IPv4 addressing across `home-server` stacks, plus legacy `arr`/`qbittorrent` `/mnt/data` → `/mnt/data-1` paths and mail/linkwarden default relay hostnames.
- Refreshed 5-system sanitized mirror (`docs/system-inventory.md`, Cloudflare DNS/Tunnels/Access snapshots, MikroTik snapshot, UFW status, and `INDEX.md`).

## [1.9.0] - 2026-12-26

### Added
- **Multi-domain Load Balancing & SSL (`example-namu.com`, `example-lab.id`)**:
  - Added dual-`A` Cloudflare DNS records (`TTL=60`, DNS-only) and auto-failover zone management for `example-namu.com` (`*.example-namu.com` + apex) and `example-lab.id` (`*.example-lab.id` + apex).
  - Issued Let's Encrypt wildcard certificates via Cloudflare DNS-01 and mirrored homelab proxy hosts (`cctv`, `git`, `ha`/`home-assistant`, `jellyfin`, `jf`, `music`, `password`/`vault`) via NPM REST API, synced to `vps-secondary`.
  - Pinned mail webmail (`webmail.example-lab.id`), `mta-sts`, and `autoconfig`/`autodiscover` exclusively to `vps-edge`.
- **Fleet Network, Kernel & Journald Optimizations** across `home-server`, `vps-edge`, and `vps-secondary`:
  - Mirrored `/etc/modules-load.d/bbr.conf` (`tcp_bbr`), `/etc/sysctl.d/99-network-performance.conf` (`fq`, `bbr`, 16 MB max socket buffers, `262144` default, `netdev_max_backlog=4096`, `somaxconn=4096`, `tcp_mtu_probing=1`, `tcp_fastopen=3`, `vm.swappiness=10`), and `/etc/systemd/journald.conf.d/99-size-limit.conf` (`500M` / `300M` / `200M`).

### Changed
- Updated `cf-lb-healthcheck.py` `PROBE_HOST` from `jellyfin.example.org` to `jellyfin.example.com` after per-domain NPM certificate reorganization and added `example-namu.com` and `example-lab.id` zones.
- Extended `tools/sync-all-systems.py` to mirror `bbr.conf`, `99-network-performance.conf`, and `99-size-limit.conf` across all 3 nodes, and fixed `infrastructure/vps-secondary/README.md` Central LAPI address (`10.61.0.2:8085` over `wg-vps2`).
- Refreshed 5-system sanitized mirror and `docs/system-inventory.md` (reflecting `homelab-core`/`vps-edge-01`/`vps-edge-02` hostnames, `10.61.0.0/24` subnet, Seerr/Bazarr fixes, and 4-zone Cloudflare DNS snapshot).

## [1.8.0] - 2026-12-22

### Added
- **Remote ClamAV offload (`vps-secondary` -> `vps-edge` Mailserver)**:
  - Deployed `clamav/clamav:1.4` on `vps-secondary` bound strictly to WireGuard (`10.60.0.7:3310`) with direct `/etc/clamav/clamd.conf` mount (`ConcurrentDatabaseReload no`, `MaxScanSize 60M`, `MaxFileSize 30M`, `StreamMaxLength 30M`, `mem_limit: 1900m`).
  - Enabled Rspamd `antivirus` module on `vps-edge` (`action = "reject"`, `max_size = 25MB`, `timeout = 10s`), verified end-to-end with EICAR attachment test (`CLAM_VIRUS [Eicar-Test-Signature]`, ~0.5s).
- **Expanded CrowdSec blocklist sync (`home-server`)**: expanded `crowdsec-blocklist-sync.py` to 10 curated IPv4/IPv6 feeds (`spamhaus-drop`, `spamhaus-dropv6`, `feodo-c2`, `et-compromised`, `cins-army`, `greensnow`, `ipsum-l3`, `blocklistde-ssh`, `blocklistde-bruteforce`, `blocklistde-mail`) with dynamic `self-infra` exclusion and cross-feed deduplication.

### Changed
- Extended `tools/sync-all-systems.py` to mirror `infrastructure/vps-secondary/clamav/compose.yaml`, `infrastructure/vps-secondary/clamav/clamd.conf.example`, and `infrastructure/vps/mailserver/rspamd/antivirus.conf`.

## [1.7.3] - 2026-12-22

### Added
- **Automated CrowdSec bouncer anti-desync (Hybrid)**:
  - `home-server`: `crowdsec-bouncer-watchdog.py` + `crowdsec-bouncer-watchdog.timer` (every 15 min, checks repeated `>=3x/60m` active alert IPs across all 3 nodes over WireGuard, restarts only desynced bouncer with 30-min cooldown + CrowdSec Telegram alert).
  - All 3 nodes: `crowdsec-bouncer-resync.timer` (daily `03:30 WIB` + `RandomizedDelaySec=10m` full resync).
- **Daily LAPI SQLite backup (`home-server`)**: `crowdsec-db-backup.sh` + `crowdsec-db-backup.timer` (daily `04:00 WIB`, online `sqlite3 .backup` + `gzip -9`, 7-day retention in `/var/backups/crowdsec/`).
- **LAPI `/health` monitor (`vps-edge`)**: `crowdsec-lapi-healthcheck.sh` + `crowdsec-lapi-healthcheck.timer` (every 5 min over WireGuard, alerts via CrowdSec Telegram bot after 2 consecutive failures and on recovery).

### Changed
- Extended `tools/sync-all-systems.py` to mirror the CrowdSec watchdog, backup, healthcheck, and resync units across all 3 nodes.

### Fixed
- Removed nonexistent RHEL log paths (`/var/log/messages`, `/var/log/secure`) from `vps-edge` CrowdSec `acquis.d/setup.linux.yaml` and `setup.sshd.yaml` to silence startup warnings.

## [1.7.2] - 2026-12-22

### Changed
- **SSH Telegram notification WireGuard whitelist (all 3 nodes)**: added `WHITELIST_IPS` exact-match suppression for node WireGuard IPs (`10.60.0.1`, `10.60.0.2`, `10.60.0.7`, `10.61.0.1`, `10.61.0.2`) in `/usr/local/sbin/ssh-telegram-notify.sh`, with suppressed events still logged to `syslog` via `logger -t ssh-telegram-notify`.
- Refreshed sanitized mirror (`INDEX.md`, `docs/system-inventory.md`, and `ssh-telegram-notify.sh` across `home-server`, `vps-edge`, and `vps-secondary`).

## [1.7.1] - 2026-12-22

### Changed
- Enabled escalating ban duration (`duration_expr`) in `home-server` CrowdSec Central LAPI `/etc/crowdsec/profiles.yaml` (`4h -> 8h -> 12h -> ... -> 168h` max) for repeat offenders across both `Ip` and `Range` scopes.
- Extended `tools/sync-all-systems.py` to mirror `platform/home-server/crowdsec/profiles.yaml` and `infrastructure/vps/crowdsec/parsers/s01-parse/local-mail-scanners.yaml`.
- Refreshed 5-system sanitized mirror and `docs/system-inventory.md` via `tools/sync-all-systems.py` (includes updated `vps-edge` `mywhitelists.yaml`, `home-server` `docker/daemon.json`, and `javinizer`/`jellyfin` compose stacks).

### Fixed
- **CrowdSec `local/mail-scanners` parser (`vps-edge`)**: split `SSL_accept error from` and `warning: non-SMTP command from` into separate grok nodes without `(?:...)` non-capturing groups so `%{IP:source_ip}` extracts the clean IP address and eliminates `crowdsecurity/geoip-enrich` parse errors.
- **CrowdSec bouncer stream desync (all 3 nodes)**: restarted `crowdsec-firewall-bouncer` across `home-server`, `vps-edge`, and `vps-secondary` to force a clean `startup=true` resync after overlapping `threat_forecast`/`crowdsec` decisions caused `103.75.76.189` to be evicted from `nftables` sets.

## [1.7.0] - 2026-12-20

### Changed
- **CrowdSec Central LAPI Migrated to `home-server`**:
  - Promoted `home-server` (`homelab-central`, 11 GiB RAM + NVMe) to **CrowdSec Central LAPI** (`:8085`), enrolled in CrowdSec Console (`SECOPS` plan, `PAPI` active, ~15k Community Blocklist IPs) with Telegram `http_default` ban alerts.
  - Converted `vps-edge` (`vps1-khw155`) to **Agent-only** (`log_processor`) connecting via `wg0` (`http://10.60.0.2:8085`), closing port `8085` on `vps-edge`.
  - Repointed `vps-secondary` (`vps2-khw15-21451`) directly to `home-server` via `wg-vps2` (`http://10.61.0.2:8085`), removing dependency on `vps-edge`.
  - Re-validated all 3 machines and 3 `nftables` firewall bouncers (`homelab-bouncer`, `vps1-bouncer`, `vps2-bouncer`).
- Refreshed 5-system sanitized mirror and `docs/system-inventory.md` via `tools/sync-all-systems.py`.

### Fixed
- Added UFW rules on `home-server` allowing Docker bridge subnets (`172.16.0.0/12`, `192.168.0.0/16`) to reach host-networked services (Jellyfin `:8096`, Radarr `:7878`, Sonarr `:8989`), resolving **Tracearr** and **Seerr** connection timeouts.

## [1.6.0] - 2026-12-19

### Added
- **Multi-System Sanitized Config Mirror (`tools/sync-all-systems.py`)**: On-demand orchestrator mirroring live configurations and operational references from all 5 systems (`home-server`, `vps-edge`, `vps-secondary`, Cloudflare API, and MikroTik RouterOS 7 REST API) with 3-layer secret sanitization and a Hard Leak-Blocker Gate.
- **Dedicated `infrastructure/vps-secondary/`** mirror containing sanitized NPM, CrowdSec Agent/Bouncer, WireGuard (`wg0`, `wg-lapi`, `homelab.conf`), host hardening, UFW, Docker daemon, and systemd units.
- **Live Reference Snapshots**: Auto-generated `docs/system-inventory.md` (fleet OS/kernel, RAM/disk, live Home Server storage table, active containers across all 3 nodes, CrowdSec fleet status, Lynis scores), `infrastructure/cloudflare/*-snapshot.md`, and `infrastructure/mikrotik/router-snapshot.md`.

### Changed
- Updated Home Server storage documentation (`README.md`, `platform/home-server/README.md`, `docs/architecture.md`, `docs/capacity-and-resources.md`, `docs/decisions.md`, `platform/home-server/fstab.example`) to accurately reflect **1 TB NVMe + 5x SATA (~4.6 TB)**: `/mnt/data-1` (1.8 TB), `/mnt/data-2` (466 GB), `/mnt/data-3` (932 GB), `/mnt/data-4` (932 GB), and `/mnt/cctv` (466 GB SSD).
- Hardened secret redaction regexes in `tools/sync-from-docker.py` (`MASTER_KEY`) and `tools/sync-all-systems.py` (commented `#[disabled]` WireGuard keys).

## [1.5.0] - 2026-12-19

### Added
- **Active-Active Load Balancing (`vps-edge` + `vps-secondary`)** ([`infrastructure/vps/lb/`](infrastructure/vps/lb/)):
  - Direct policy-routed WireGuard (`wg-vps2`, `Table = off`, `table 201`, `priority 101`/`201`) between `home-server` and `vps-secondary` (keeping Sonarr/Radarr/Jellyfin metadata APIs on home ISP) plus mirrored `52311`/`50300` port forwarding on `vps-secondary`.
  - Docker Engine + automated 6-hour NPM clone & wildcard SSL (`dns-cloudflare`) sync (`sync-npm-to-vps2.sh`) over `wg-lapi` with automatic upstream rewrite (`10.60.0.2` → `10.61.0.2`) and CrowdSec NPM log monitoring on `vps-secondary`.
  - Cloudflare wildcard dual-`A` DNS (`*.example.org` & `*.example.com`, `TTL=60`) with explicit `vps-edge`-only records for mail hosts (`webmail`, `autoconfig`, `autodiscover`).
  - 60-second **Auto-Failover Healthcheck** (`cf-lb-healthcheck.timer`) on `home-server` with Telegram alerts and 1-command rollback script.
  - **Cloudflare Tunnel `Home-3`** on `vps-secondary` exposing `npm2.example.com` (`127.0.0.1:81`) behind Cloudflare Zero Trust Access.
- `ADR-006` documenting Active-Active Wildcard Dual-`A` Load Balancing.

### Changed
- Bound Vaultwarden on `home-server` to both WireGuard interfaces (`10.60.0.2:11000` and `10.61.0.2:11000`).
- Pointed `vps-secondary` Beszel Agent `HUB_URL` directly to internal Beszel Hub (`http://10.60.0.2:8090/`) over encrypted WireGuard `wg-lapi` (eliminating Cloudflare Access `302` while keeping port `45876/tcp` blocked publicly).

## [1.4.0] - 2026-12-18

### Added
- **Multi-Server CrowdSec IPS (`v1.8.3`)** spanning three Ubuntu 26.04.1 LTS nodes: `vps-edge` Central LAPI (`:8085` on `lo`/`wg0`, CrowdSec SecOps Console, Telegram `http_default` ban alerts), `home-server` Agent + `nftables` Bouncer (`ssh`, `vaultwarden`, `nginx`), and `vps-secondary` Agent + `nftables` Bouncer over split-tunnel WireGuard (`wg-lapi`, `10.60.0.7/24`).
- **Unified Host Hardening Baseline** across all three nodes (`infrastructure/vps/hardening/`): randomized SSH ports (`<SSH_PORT>`), bilingual **English + Korean** pre-auth banner (`/etc/issue.net`), real-time PAM Telegram SSH login alerts, `ufw` host firewalls with persisted WireGuard NAT, `sysctl` hardening, `auditd` command/file auditing, `unattended-upgrades`, and `lynis` (`71` / `70` / `65` Hardening Index).
- Docker Engine `json-file` log rotation (`10m` × `3`) in `infrastructure/vps/docker/daemon.json` and `platform/home-server/docker/daemon.json`.
- `ADR-005` documenting the three-node CrowdSec-over-WireGuard architecture.

### Changed
- Blocked public access to Beszel Agent (`45876/tcp`) via UFW on VPS nodes (operating outbound via WebSocket) and restricted CrowdSec Central LAPI (`8085/tcp`) strictly to `lo` and WireGuard `wg0`.
- Updated architecture, security, networking, ports/routes, bootstrap, observability, and SVG/HTML diagrams to reflect the 3-node CrowdSec fleet.

### Removed / Archived
- Decommissioned **AdGuard Home** (`infrastructure/vps/adguardhome/` → `legacy/vps/adguardhome/`) and replaced **Fail2Ban** (`infrastructure/vps/fail2ban/` → `legacy/vps/fail2ban/`) with CrowdSec.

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
