# Documentation

## Core Architecture

| Document | Description |
|---|---|
| [architecture.md](architecture.md) | Nodes, hardware, storage mounts, Docker stacks, and end-to-end topology |
| [diagrams/README.md](diagrams/README.md) | Visual diagram gallery: interactive Archify HTML viewers & editorial `diagram-design` SVGs |
| [decisions.md](decisions.md) | Architecture Decision Records (ADRs) explaining key design trade-offs |
| [traffic-flows.md](traffic-flows.md) | End-to-end Mermaid sequence diagrams for Tier 1, Tier 2, Mail, and split LAN DNS |
| [failure-modes.md](failure-modes.md) | Blast-radius matrix, out-of-band fallback paths, and target RTO/RPO |
| [networking.md](networking.md) | 4-tier ingress/egress routing, WireGuard, Cloudflare Tunnels, Tailscale, and DoH DNS |
| [ports-and-routes.md](ports-and-routes.md) | Master table of every service's port, exposure tier, sanitized route, and Access policy |
| [security.md](security.md) | Defense-in-depth layers, Zero Trust Access, Fail2Ban, MikroTik firewall, and deliberate trade-offs |
| [observability-and-alerting.md](observability-and-alerting.md) | Unified Beszel, Ntfy, Telegram, Frigate Notify, and watchdog alert architecture |
| [capacity-and-resources.md](capacity-and-resources.md) | Memory, CPU, PID, and swap budgeting across the 11 GiB Home Server and 2 GiB VPS |
| [data-protection.md](data-protection.md) | Home Server R2 backups, VPS mailserver backups, restore workflows, and known gaps |
| [bootstrap-guide.md](bootstrap-guide.md) | Ordered zero-to-production cold-start rebuild guide for Home Server and VPS |
| [runbooks.md](runbooks.md) | Day-2 operational runbooks: adding services, secret rotation, DR drills, repo sync |
| [lessons-learned.md](lessons-learned.md) | Real-world production gotchas and verified fixes |
| [roadmap.md](roadmap.md) | Near-term and long-term infrastructure upgrade backlog |

## Edge & Network Infrastructure

| Document | Description |
|---|---|
| [Cloud Edge VPS](../infrastructure/vps/README.md) | Nginx Proxy Manager, AdGuard Home DoT/DoH, Fail2Ban `DOCKER-USER`, WireGuard hub |
| [Mail Infrastructure](../infrastructure/mail/README.md) | Docker Mailserver, Roundcube, Unbound, MTA-STS, DANE/DKIM/DMARC, operational scripts |
| [Cloudflare Edge](../infrastructure/cloudflare/README.md) | DNS zones, `Home-1`/`Home-2` Tunnels, 19 Zero Trust Access apps, R2 buckets |
| [MikroTik Router](../infrastructure/mikrotik/README.md) | RouterOS 7 PPPoE, DoH, CCTV DNS steering, Back-to-Home VPN, default-drop firewall |
| [Home Server Platform](../platform/home-server/README.md) | Bare-metal Ubuntu 26.04 host, disks, Samba, Tailscale, `cloudflared`, DR scripts |

## Service Guides

| Document | Description |
|---|---|
| [media-stack.md](media-stack.md) | Jellyfin QuickSync, Navidrome, Seerr, Wizarr, and the Arr + P2P automation pipeline |
| [productivity-services.md](productivity-services.md) | Gitea, Vaultwarden, Documenso, Memos, BentoPDF, Syncthing, OpenProject |
| [smart-home.md](smart-home.md) | Home Assistant, Frigate NVR, Frigate Notify, Mosquitto MQTT, CCTV isolation |

Archived and inactive stacks are documented in [legacy/README.md](../legacy/README.md).
