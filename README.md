# Homelab Infrastructure

[![Secret Scan](https://github.com/khw315/homelab/actions/workflows/secret-scan.yml/badge.svg)](https://github.com/khw315/homelab/actions/workflows/secret-scan.yml)
[![Validate Repository](https://github.com/khw315/homelab/actions/workflows/validate.yml/badge.svg)](https://github.com/khw315/homelab/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)
[![Stacks](https://img.shields.io/badge/active_stacks-46-blue?style=flat-square)](stacks/)
[![OS](https://img.shields.io/badge/Ubuntu-26.04_LTS-E95420?style=flat-square&logo=ubuntu)](platform/home-server/)
[![Edge](https://img.shields.io/badge/edge-Cloudflare_%2B_VPS_WireGuard-F38020?style=flat-square&logo=cloudflare)](infrastructure/cloudflare/)
[![Router](https://img.shields.io/badge/router-MikroTik_RouterOS_7-293239?style=flat-square)](infrastructure/mikrotik/)

A self-hosted home and edge infrastructure spanning a bare-metal **Ubuntu 26.04 LTS Home Server** (46 active Docker Compose stacks / 49 containers), a **Cloud Edge VPS** (Nginx Proxy Manager, self-hosted Mail Stack, WireGuard hub, CrowdSec Central LAPI — 8 containers), a **Secondary VPS** (`vps-secondary`, active-active NPM mirror + CrowdSec Agent + Tunnel `Home-3`), **Cloudflare** (DNS wildcard dual-`A` LB, 3 Tunnels, 19 Zero Trust Access apps, R2 backups), and a **MikroTik RouterOS 7** gateway with zero inbound port forwarding.

This repository is the public, fully sanitized mirror of the live setup. Every compose file, config template, RouterOS reference, and operational script is derived from production with real domains, public IPs, tunnel IDs, credentials, and personal identifiers replaced by placeholders (`example.com`, `example.org`, `198.51.100.10`, `${VAR}`). Secrets are never stored in git and are guarded by [`.gitleaks.toml`](.gitleaks.toml) and CI.

> **[INDEX.md](INDEX.md)** — map of every file. **[legacy/](legacy/README.md)** — inactive and superseded stacks kept for reference.

## Contents

- [Architecture](#architecture)
- [Networking tiers](#networking-tiers)
- [Security model](#security-model)
- [Service matrix](#service-matrix)
- [Storage and data protection](#storage-and-data-protection)
- [Repository structure](#repository-structure)
- [Documentation](#documentation)

---

## Architecture

![Homelab Multi-Tier Topology](docs/diagrams/svg/homelab-topology.svg)

> **Live Interactive Diagrams Portal**: [khw315.github.io/homelab](https://khw315.github.io/homelab/) · Local gallery: [docs/diagrams/README.md](docs/diagrams/README.md)

```text
Internet
  ├──► Cloudflare Edge (DNS, DNSSEC, Zero Trust Access, R2)
  │      ├── Tunnel Home-1 (outbound) ──► Home Server (23 routes; 16 behind Access)
  │      └── Tunnel Home-2 (outbound) ──► Cloud Edge VPS (NPM, Rspamd UIs)
  │
  └──► Cloud Edge VPS (Ubuntu 26.04 LTS, 198.51.100.10)
         ├─ WireGuard Hub (10.60.0.1/24)     encrypted backhaul to Home Server
         ├─ Nginx Proxy Manager (80/443)     high-bandwidth HTTPS reverse proxy
         ├─ Mail Stack                       docker-mailserver + Unbound + MTA-STS + Roundcube
         └─ CrowdSec Central LAPI (:8085)    3-node IPS (VPS 1 + Home Server + VPS 2) via WG

Home Network (192.168.10.0/24)
  ├─ MikroTik RouterOS 7 (192.168.10.1)      PPPoE WAN, default-drop firewall, DoH, BTH VPN, zero open ports
  └─ Home Server (Ubuntu 26.04 LTS, i5-7500, 11 GiB RAM, 1 TB NVMe + 5x SATA)
       ├─ Docker Engine (46 active stacks)   media, Arr suite, smart home, dev, productivity, ops
       ├─ WireGuard Client (10.60.0.2)       high-bandwidth backhaul from VPS
       ├─ Tailscale (100.64.0.2)             private admin mesh
       ├─ cloudflared (Home-1)               outbound Cloudflare Tunnel
       └─ R2 Backup Pipeline                 automated configs/PostgreSQL/OpenProject backups + Telegram alerts
```

- **Zero inbound ports at home.** Public traffic reaches the home server exclusively through outbound Cloudflare Tunnels or the outbound WireGuard tunnel to the Cloud Edge VPS.
- **Bandwidth-aware routing.** High-bandwidth video/audio streaming and Git clones route over the VPS + WireGuard (bypassing Cloudflare proxy); low-bandwidth web apps and admin UIs route through Cloudflare Tunnels + Zero Trust Access.
- **Localhost-only VPS admin UIs.** NPM (`:81`), Roundcube (`:8080`), and Rspamd (`:11334`) bind strictly to `127.0.0.1` (NPM & Rspamd exposed only via Tunnel `Home-2` behind Cloudflare Access); CrowdSec LAPI (`:8085`) is restricted to `lo` and WireGuard `wg0`.

Details: [docs/architecture.md](docs/architecture.md).

---

## Networking tiers

| Tier | Path | Purpose |
|---|---|---|
| **Tier 1** | Cloud Edge VPS (NPM + WireGuard) | High-bandwidth public HTTPS (`jellyfin`, `navidrome`, `gitea`, `roundcube`), SMTP/IMAPS, DoT/DoH |
| **Tier 2** | Cloudflare Tunnels + Zero Trust Access | Low-bandwidth public apps (`homarr`, `seerr`, `ntfy`, `vaultwarden`) and 19 Access-gated admin UIs |
| **Tier 3** | Tailscale Mesh & MikroTik Back-to-Home VPN | Private admin access, SSH (`:222`), Home Assistant, Frigate NVR, Syncthing, Winbox |
| **Tier 0** | Internal Docker Bridge (`homelab`) | Databases (`postgresql`, `timescale`, `redis`, `meilisearch`), `gluetun` VPN, `mqtt`, internal relays |

Details: [docs/networking.md](docs/networking.md).

---

## Security model

```text
Edge          Cloudflare Zero Trust Access (24h sessions) in front of 19 admin & Arr UIs;
              3-node CrowdSec IPS (nftables input+forward), UFW, auditd, Lynis, SSH PAM Telegram alerts
Gateway       MikroTik RouterOS 7 default-drop input/forward firewall, zero inbound port forwards,
              RouterOS API/WWW restricted strictly to 192.168.10.2/32, SSH/Winbox LAN+VPN only
Mail & Auth   Self-hosted docker-mailserver + Roundcube; SPF (-all), RSA+Ed25519 DKIM, DMARC reject,
              DANE TLSA (2 1 1 + 3 1 1), MTA-STS, TLS-RPT, local DNSSEC Unbound, Rspamd
Containers    Downloaders isolated behind Gluetun VPN; rootless Gitea; key-only SSH (port 222)
Repository    Full public sanitization, .env.example templates, .gitleaks.toml + GitHub Actions secret scan
```

Details: [docs/security.md](docs/security.md).

---

## Service matrix

| Area | Stacks / Infrastructure |
|---|---|
| Edge, IPS & Mail (VPS) | [npm](infrastructure/vps/npm/), [crowdsec](infrastructure/vps/crowdsec/) (3-node LAPI + nftables bouncers), [hardening](infrastructure/vps/hardening/) (SSH, UFW, sysctl, auditd, Telegram), [mail](infrastructure/mail/) (docker-mailserver, Roundcube, Unbound, MTA-STS), [wireguard](infrastructure/vps/wireguard/) |
| Cloud & Gateway | [cloudflare](infrastructure/cloudflare/) (DNS, Tunnels, Access, R2), [mikrotik](infrastructure/mikrotik/) (RouterOS 7), [mikrotik-telegram-bot](stacks/mikrotik-telegram-bot/) |
| Media & Streaming | [jellyfin](stacks/jellyfin/), [navidrome](stacks/navidrome/), [seerr](stacks/seerr/), [wizarr](stacks/wizarr/), [tracearr](stacks/tracearr/) |
| Arr & Acquisition | [bazarr](stacks/bazarr/), [lidarr](stacks/lidarr/), [maintainerr](stacks/maintainerr/), [cleanuparr](stacks/cleanuparr/), [profilarr](stacks/profilarr/), [cross-seed](stacks/cross-seed/), [slskd](stacks/slskd/), [gluetun](stacks/gluetun/), [qbt-api](stacks/qbt-api/), [vuetorrent-backend](stacks/vuetorrent-backend/), [jdownloader](stacks/jdownloader/), [javinizer](stacks/javinizer/), [r18](stacks/r18/), [utils](stacks/utils/) (FlareSolverr + Speedrr) |
| Smart Home & NVR | [home-assistant](stacks/home-assistant/), [frigate](stacks/frigate/), [frigate-notify](stacks/frigate-notify/), [mqtt](stacks/mqtt/) |
| Productivity & Dev | [gitea](stacks/gitea/), [vaultwarden](stacks/vaultwarden/), [documenso](stacks/documenso/), [openproject](stacks/openproject/), [memos](stacks/memos/), [bentopdf](stacks/bentopdf/), [calendarr](stacks/calendarr/), [syncthing](stacks/syncthing/), [mailer-relay](stacks/mailer-relay/) |
| Data & Operations | [postgresql](stacks/postgresql/), [timescale](stacks/timescale/), [redis](stacks/redis/), [meilisearch](stacks/meilisearch/), [nginx](stacks/nginx/), [coredns](stacks/coredns/), [homarr](stacks/homarr/), [portainer](stacks/portainer/), [beszel](stacks/beszel/), [ntfy](stacks/ntfy/), [shoutrrr](stacks/shoutrrr/), [watchtower](stacks/watchtower/), [biznet-suite](stacks/biznet-suite/) |

---

## Storage and data protection

The Home Server runs on a 1 TB NVMe OS/container volume plus five `ext4` SATA data drives (~4.6 TB total: `/mnt/data-1` through `/mnt/data-4` plus `/mnt/cctv` SSD) and exports a local Samba share. Automated backup scripts ([`platform/home-server/backup/`](platform/home-server/backup/)) archive service configurations, PostgreSQL dumps, and OpenProject data locally and upload them to **Cloudflare R2** with **3-generation retention** and Telegram alerts. On the VPS, dedicated scripts back up and verify the mailserver and Roundcube database ([`infrastructure/mail/scripts/`](infrastructure/mail/scripts/)).

Details: [docs/data-protection.md](docs/data-protection.md).

---

## Repository structure

```text
stacks/<name>/            Sanitized compose.yaml + .env.example (+ config templates) for 46 active stacks
infrastructure/
  vps/                    Cloud Edge VPS: NPM, CrowdSec 3-node LAPI, Hardening, WireGuard hub
  mail/                   Self-hosted mail stack: docker-mailserver, Roundcube, Unbound, MTA-STS, scripts
  cloudflare/             DNS records matrix, Home-1 & Home-2 Tunnel ingress, Zero Trust Access, R2
  mikrotik/               RouterOS 7 architecture docs and sanitized router-config.rsc
platform/
  home-server/            Host hardware/storage docs, daemon.json, R2 backup/restore & host scripts, Samba & systemd templates
  github/                 Reference Renovate configuration (renovate.json)
tools/                    Repo-native INDEX.md generator and YAML/shell/link validator
docs/                     Architecture, ADRs, networking, security, data protection, runbooks, and service guides
legacy/                   17 inactive / superseded home stacks + standby VPS stacks preserved for reference
.github/workflows/        Automated gitleaks secret scanning and YAML/shell/link validation on push and PR
```

---

## Documentation

| Document | Description |
|---|---|
| [Architecture](docs/architecture.md) | Nodes, hardware, storage mounts, and overall topology |
| [Diagrams Gallery](docs/diagrams/README.md) | Interactive Archify HTML viewers and editorial SVG figures |
| [Architecture Decisions](docs/decisions.md) | ADRs explaining key design choices and trade-offs |
| [Traffic Flows](docs/traffic-flows.md) | End-to-end sequence diagrams for Tier 1, Tier 2, Mail, and split LAN DNS |
| [Failure Modes](docs/failure-modes.md) | Blast-radius matrix, surviving admin paths, and RTO/RPO targets |
| [Networking](docs/networking.md) | 4-tier routing model, WireGuard, Cloudflare Tunnels, Tailscale, and DoH DNS |
| [Ports & Routes](docs/ports-and-routes.md) | Master table of every service's port, tier, sanitized route, and Access status |
| [Security](docs/security.md) | Defense-in-depth controls and deliberate trade-offs |
| [Observability & Alerting](docs/observability-and-alerting.md) | Beszel, Ntfy, Telegram, Frigate Notify, and watchdog alert routing |
| [Capacity & Resources](docs/capacity-and-resources.md) | Memory, CPU, PID, and swap budgets across 11 GiB and 2 GiB hosts |
| [Data Protection](docs/data-protection.md) | Home Server R2 backups, VPS mail backups, restore workflows, and known gaps |
| [Bootstrap Guide](docs/bootstrap-guide.md) | Zero-to-production cold-start rebuild guide for Home Server and VPS |
| [Operational Runbooks](docs/runbooks.md) | Adding services, secret rotation, PostgreSQL R2 DR drills, and repo sync |
| [Lessons Learned](docs/lessons-learned.md) | Real-world production gotchas (`DOCKER-USER` Fail2Ban, POSIX ACLs, ClamAV on 2G VPS) |
| [Roadmap](docs/roadmap.md) | Planned near-term and long-term infrastructure upgrades |
| [Cloud Edge VPS](infrastructure/vps/README.md) | NPM, CrowdSec 3-node LAPI, Hardening, WireGuard hub |
| [Mail Infrastructure](infrastructure/mail/README.md) | Docker Mailserver, Roundcube, DANE/DKIM/DMARC/MTA-STS, operational scripts |
| [Cloudflare Edge](infrastructure/cloudflare/README.md) | DNS, Tunnels, Zero Trust Access, R2 |
| [MikroTik Router](infrastructure/mikrotik/README.md) | RouterOS 7 PPPoE, DoH, firewall, and service hardening |
| [Home Server Platform](platform/home-server/README.md) | Ubuntu 26.04 host, disks, Samba, systemd, DR scripts |
| [Media Stack](docs/media-stack.md), [Productivity](docs/productivity-services.md), [Smart Home](docs/smart-home.md) | Service configuration notes |
