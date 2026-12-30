# Index

Map of every file in this repository. Active stacks and archived legacy stacks are grouped by folder.

---

## Top level

| File | Description |
|---|---|
| [.gitignore](.gitignore) | Ignores rendered `.env` files, keys, and local state |
| [.gitleaks.toml](.gitleaks.toml) | Secret-scan configuration |
| [.github/workflows/pages.yml](.github/workflows/pages.yml) | Deploys interactive & editorial diagrams to GitHub Pages |
| [.github/workflows/secret-scan.yml](.github/workflows/secret-scan.yml) | Automated `gitleaks` scan on push and PR |
| [.github/workflows/validate.yml](.github/workflows/validate.yml) | Automated YAML, shell syntax, and Markdown link validation |
| [CHANGELOG.md](CHANGELOG.md) | Release and change history (Keep a Changelog 1.1.0) |
| [INDEX.md](INDEX.md) | This file |
| [LICENSE](LICENSE) | MIT License |
| [README.md](README.md) | Overview: architecture, networking tiers, security, service matrix, storage |

---

## Documentation — `docs/`

| File | Description |
|---|---|
| [docs/INDEX.md](docs/INDEX.md) | Overview of all documentation guides |
| [docs/architecture.md](docs/architecture.md) | Nodes, hardware, storage mounts, and topology |
| [docs/bootstrap-guide.md](docs/bootstrap-guide.md) | Zero-to-production cold-start rebuild guide for Home Server and VPS |
| [docs/capacity-and-resources.md](docs/capacity-and-resources.md) | RAM, CPU, PID, and storage resource budgeting across 11 GiB and 2 GiB hosts |
| [docs/data-protection.md](docs/data-protection.md) | Home Server R2 backups, VPS mail backups, restore workflows, known gaps |
| [docs/decisions.md](docs/decisions.md) | Architecture Decision Records (ADRs) and deliberate trade-offs |
| [docs/failure-modes.md](docs/failure-modes.md) | Blast-radius matrix, surviving out-of-band paths, and target RTO/RPO |
| [docs/lessons-learned.md](docs/lessons-learned.md) | Real-world production gotchas and verified fixes |
| [docs/media-stack.md](docs/media-stack.md) | Jellyfin QuickSync, Navidrome, Seerr, Wizarr, Arr + P2P pipeline |
| [docs/networking.md](docs/networking.md) | 4-tier routing model, WireGuard, Cloudflare Tunnels, Tailscale, DoH DNS |
| [docs/observability-and-alerting.md](docs/observability-and-alerting.md) | Unified Beszel, Ntfy, Telegram, Frigate Notify, and watchdog alert topology |
| [docs/ports-and-routes.md](docs/ports-and-routes.md) | Master table of internal ports, exposure tiers, sanitized routes, and CF Access |
| [docs/productivity-services.md](docs/productivity-services.md) | Gitea, Vaultwarden, Documenso, OpenProject, Memos, BentoPDF, Syncthing |
| [docs/roadmap.md](docs/roadmap.md) | Near-term and long-term infrastructure upgrade backlog |
| [docs/runbooks.md](docs/runbooks.md) | Day-2 operational runbooks: adding services, secret rotation, DR drills, repo sync |
| [docs/security.md](docs/security.md) | Defense-in-depth controls and deliberate trade-offs |
| [docs/smart-home.md](docs/smart-home.md) | Home Assistant, Frigate NVR, Frigate Notify, MQTT, CCTV isolation |
| [docs/system-inventory.md](docs/system-inventory.md) |  |
| [docs/traffic-flows.md](docs/traffic-flows.md) | End-to-end Mermaid sequence diagrams for Tier 1, Tier 2, Mail, and LAN DNS |

### Diagrams — `docs/diagrams/`

| File | Category |
|---|---|
| [docs/diagrams/README.md](docs/diagrams/README.md) | gallery |
| [docs/diagrams/editorial/backup-dr-flow.html](docs/diagrams/editorial/backup-dr-flow.html) | editorial |
| [docs/diagrams/editorial/dns-split-flow.html](docs/diagrams/editorial/dns-split-flow.html) | editorial |
| [docs/diagrams/editorial/homelab-topology.html](docs/diagrams/editorial/homelab-topology.html) | editorial |
| [docs/diagrams/editorial/mail-architecture.html](docs/diagrams/editorial/mail-architecture.html) | editorial |
| [docs/diagrams/editorial/media-pipeline.html](docs/diagrams/editorial/media-pipeline.html) | editorial |
| [docs/diagrams/editorial/security-layers.html](docs/diagrams/editorial/security-layers.html) | editorial |
| [docs/diagrams/index.html](docs/diagrams/index.html) | gallery |
| [docs/diagrams/interactive/bootstrap-workflow.html](docs/diagrams/interactive/bootstrap-workflow.html) | interactive |
| [docs/diagrams/interactive/homelab-architecture.html](docs/diagrams/interactive/homelab-architecture.html) | interactive |
| [docs/diagrams/interactive/observability-dataflow.html](docs/diagrams/interactive/observability-dataflow.html) | interactive |
| [docs/diagrams/interactive/traffic-sequences.html](docs/diagrams/interactive/traffic-sequences.html) | interactive |
| [docs/diagrams/specs/bootstrap-workflow.json](docs/diagrams/specs/bootstrap-workflow.json) | specs |
| [docs/diagrams/specs/homelab-architecture.json](docs/diagrams/specs/homelab-architecture.json) | specs |
| [docs/diagrams/specs/observability-dataflow.json](docs/diagrams/specs/observability-dataflow.json) | specs |
| [docs/diagrams/specs/traffic-sequences.json](docs/diagrams/specs/traffic-sequences.json) | specs |
| [docs/diagrams/svg/backup-dr-flow.svg](docs/diagrams/svg/backup-dr-flow.svg) | svg |
| [docs/diagrams/svg/dns-split-flow.svg](docs/diagrams/svg/dns-split-flow.svg) | svg |
| [docs/diagrams/svg/homelab-topology.svg](docs/diagrams/svg/homelab-topology.svg) | svg |
| [docs/diagrams/svg/mail-architecture.svg](docs/diagrams/svg/mail-architecture.svg) | svg |
| [docs/diagrams/svg/media-pipeline.svg](docs/diagrams/svg/media-pipeline.svg) | svg |
| [docs/diagrams/svg/security-layers.svg](docs/diagrams/svg/security-layers.svg) | svg |

---

## Active Stacks — `stacks/`

Each folder contains a sanitized `compose.yaml`, optional `.env.example` (keys only), and sanitized config templates.

| Stack | Files |
|---|---|
| [bazarr](stacks/bazarr/) | [.env.example](stacks/bazarr/.env.example), [compose.yaml](stacks/bazarr/compose.yaml) |
| [bentopdf](stacks/bentopdf/) | [compose.yaml](stacks/bentopdf/compose.yaml) |
| [beszel](stacks/beszel/) | [compose.yaml](stacks/beszel/compose.yaml) |
| [biznet-suite](stacks/biznet-suite/) | [.env.example](stacks/biznet-suite/.env.example), [compose.yaml](stacks/biznet-suite/compose.yaml) |
| [calendarr](stacks/calendarr/) | [.env.example](stacks/calendarr/.env.example), [compose.yaml](stacks/calendarr/compose.yaml) |
| [clamav](stacks/clamav/) | [compose.yaml](stacks/clamav/compose.yaml) |
| [cleanuparr](stacks/cleanuparr/) | [.env.example](stacks/cleanuparr/.env.example), [compose.yaml](stacks/cleanuparr/compose.yaml) |
| [coredns](stacks/coredns/) | [compose.yaml](stacks/coredns/compose.yaml), [config/Corefile](stacks/coredns/config/Corefile) |
| [cross-seed](stacks/cross-seed/) | [.env.example](stacks/cross-seed/.env.example), [compose.yaml](stacks/cross-seed/compose.yaml) |
| [dockhand](stacks/dockhand/) | [compose.yaml](stacks/dockhand/compose.yaml) |
| [documenso](stacks/documenso/) | [.env.example](stacks/documenso/.env.example), [compose.yaml](stacks/documenso/compose.yaml) |
| [flaresolverr](stacks/flaresolverr/) | [.env.example](stacks/flaresolverr/.env.example), [compose.yaml](stacks/flaresolverr/compose.yaml) |
| [frigate](stacks/frigate/) | [.env.example](stacks/frigate/.env.example), [compose.yaml](stacks/frigate/compose.yaml), [config/config.yml](stacks/frigate/config/config.yml) |
| [frigate-notify](stacks/frigate-notify/) | [compose.yaml](stacks/frigate-notify/compose.yaml), [config/config.yml](stacks/frigate-notify/config/config.yml) |
| [gitea](stacks/gitea/) | [.env.example](stacks/gitea/.env.example), [compose.yaml](stacks/gitea/compose.yaml) |
| [gluetun](stacks/gluetun/) | [.env.example](stacks/gluetun/.env.example), [compose.yaml](stacks/gluetun/compose.yaml) |
| [homarr](stacks/homarr/) | [.env.example](stacks/homarr/.env.example), [compose.yaml](stacks/homarr/compose.yaml) |
| [home-assistant](stacks/home-assistant/) | [compose.yaml](stacks/home-assistant/compose.yaml), [config/automations.yaml](stacks/home-assistant/config/automations.yaml), [config/configuration.yaml](stacks/home-assistant/config/configuration.yaml), [config/scenes.yaml](stacks/home-assistant/config/scenes.yaml), [config/scripts.yaml](stacks/home-assistant/config/scripts.yaml) |
| [javinizer](stacks/javinizer/) | [.env.example](stacks/javinizer/.env.example), [compose.yaml](stacks/javinizer/compose.yaml), [config/config.yaml](stacks/javinizer/config/config.yaml) |
| [jdownloader](stacks/jdownloader/) | [.env.example](stacks/jdownloader/.env.example), [compose.yaml](stacks/jdownloader/compose.yaml) |
| [jellyfin](stacks/jellyfin/) | [.env.example](stacks/jellyfin/.env.example), [compose.yaml](stacks/jellyfin/compose.yaml) |
| [lidarr](stacks/lidarr/) | [.env.example](stacks/lidarr/.env.example), [compose.yaml](stacks/lidarr/compose.yaml) |
| [mailer-relay](stacks/mailer-relay/) | [.env.example](stacks/mailer-relay/.env.example), [compose.yaml](stacks/mailer-relay/compose.yaml) |
| [maintainerr](stacks/maintainerr/) | [.env.example](stacks/maintainerr/.env.example), [compose.yaml](stacks/maintainerr/compose.yaml) |
| [meilisearch](stacks/meilisearch/) | [.env.example](stacks/meilisearch/.env.example), [compose.yaml](stacks/meilisearch/compose.yaml) |
| [memos](stacks/memos/) | [.env.example](stacks/memos/.env.example), [compose.yaml](stacks/memos/compose.yaml) |
| [mikrotik-telegram-bot](stacks/mikrotik-telegram-bot/) | [.env.example](stacks/mikrotik-telegram-bot/.env.example), [compose.yaml](stacks/mikrotik-telegram-bot/compose.yaml) |
| [mqtt](stacks/mqtt/) | [compose.yaml](stacks/mqtt/compose.yaml), [config/config/mosquitto.conf](stacks/mqtt/config/config/mosquitto.conf) |
| [navidrome](stacks/navidrome/) | [.env.example](stacks/navidrome/.env.example), [compose.yaml](stacks/navidrome/compose.yaml) |
| [nginx](stacks/nginx/) | [.env.example](stacks/nginx/.env.example), [compose.yaml](stacks/nginx/compose.yaml), [config/nginx.conf](stacks/nginx/config/nginx.conf) |
| [ntfy](stacks/ntfy/) | [.env.example](stacks/ntfy/.env.example), [compose.yaml](stacks/ntfy/compose.yaml), [config/server.yml](stacks/ntfy/config/server.yml) |
| [nyaa-api](stacks/nyaa-api/) | [.env.example](stacks/nyaa-api/.env.example), [compose.yaml](stacks/nyaa-api/compose.yaml) |
| [openproject](stacks/openproject/) | [.env.example](stacks/openproject/.env.example), [compose.yaml](stacks/openproject/compose.yaml) |
| [portainer](stacks/portainer/) | [compose.yaml](stacks/portainer/compose.yaml) |
| [postgresql](stacks/postgresql/) | [.env.example](stacks/postgresql/.env.example), [compose.yaml](stacks/postgresql/compose.yaml) |
| [profilarr](stacks/profilarr/) | [.env.example](stacks/profilarr/.env.example), [compose.yaml](stacks/profilarr/compose.yaml) |
| [qbt-api](stacks/qbt-api/) | [.env.example](stacks/qbt-api/.env.example), [compose.yaml](stacks/qbt-api/compose.yaml) |
| [r18](stacks/r18/) | [.env.example](stacks/r18/.env.example), [compose.yaml](stacks/r18/compose.yaml) |
| [redis](stacks/redis/) | [.env.example](stacks/redis/.env.example), [compose.yaml](stacks/redis/compose.yaml) |
| [seerr](stacks/seerr/) | [.env.example](stacks/seerr/.env.example), [compose.yaml](stacks/seerr/compose.yaml) |
| [shoutrrr](stacks/shoutrrr/) | [compose.yaml](stacks/shoutrrr/compose.yaml) |
| [slskd](stacks/slskd/) | [.env.example](stacks/slskd/.env.example), [compose.yaml](stacks/slskd/compose.yaml) |
| [speedrr](stacks/speedrr/) | [.env.example](stacks/speedrr/.env.example), [compose.yaml](stacks/speedrr/compose.yaml) |
| [syncthing](stacks/syncthing/) | [compose.yaml](stacks/syncthing/compose.yaml) |
| [timescale](stacks/timescale/) | [.env.example](stacks/timescale/.env.example), [compose.yaml](stacks/timescale/compose.yaml) |
| [tracearr](stacks/tracearr/) | [.env.example](stacks/tracearr/.env.example), [compose.yaml](stacks/tracearr/compose.yaml) |
| [trailarr](stacks/trailarr/) | [.env.example](stacks/trailarr/.env.example), [compose.yaml](stacks/trailarr/compose.yaml) |
| [utils](stacks/utils/) | [.env.example](stacks/utils/.env.example), [compose.yaml](stacks/utils/compose.yaml), [config/config.yml](stacks/utils/config/config.yml) |
| [vaultwarden](stacks/vaultwarden/) | [compose.yaml](stacks/vaultwarden/compose.yaml) |
| [vuetorrent-backend](stacks/vuetorrent-backend/) | [compose.yaml](stacks/vuetorrent-backend/compose.yaml) |
| [watchtower](stacks/watchtower/) | [.env.example](stacks/watchtower/.env.example), [compose.yaml](stacks/watchtower/compose.yaml) |
| [wizarr](stacks/wizarr/) | [compose.yaml](stacks/wizarr/compose.yaml) |

---

## Infrastructure — `infrastructure/`

| File | Area |
|---|---|
| [infrastructure/cloudflare/README.md](infrastructure/cloudflare/README.md) | CLOUDFLARE |
| [infrastructure/cloudflare/access-apps-snapshot.md](infrastructure/cloudflare/access-apps-snapshot.md) | CLOUDFLARE |
| [infrastructure/cloudflare/dns-records-snapshot.md](infrastructure/cloudflare/dns-records-snapshot.md) | CLOUDFLARE |
| [infrastructure/cloudflare/dns-records.md](infrastructure/cloudflare/dns-records.md) | CLOUDFLARE |
| [infrastructure/cloudflare/r2-storage.md](infrastructure/cloudflare/r2-storage.md) | CLOUDFLARE |
| [infrastructure/cloudflare/tunnels-snapshot.md](infrastructure/cloudflare/tunnels-snapshot.md) | CLOUDFLARE |
| [infrastructure/cloudflare/tunnels.md](infrastructure/cloudflare/tunnels.md) | CLOUDFLARE |
| [infrastructure/cloudflare/zero-trust-access.md](infrastructure/cloudflare/zero-trust-access.md) | CLOUDFLARE |
| [infrastructure/mail/.env.example](infrastructure/mail/.env.example) | MAIL |
| [infrastructure/mail/README.md](infrastructure/mail/README.md) | MAIL |
| [infrastructure/mail/SECURITY-POLICY.md](infrastructure/mail/SECURITY-POLICY.md) | MAIL |
| [infrastructure/mail/compose.yaml](infrastructure/mail/compose.yaml) | MAIL |
| [infrastructure/mail/mailserver.env.example](infrastructure/mail/mailserver.env.example) | MAIL |
| [infrastructure/mail/mta-sts/default.conf](infrastructure/mail/mta-sts/default.conf) | MAIL |
| [infrastructure/mail/scripts/backup-mailserver.sh](infrastructure/mail/scripts/backup-mailserver.sh) | MAIL |
| [infrastructure/mail/scripts/health-watchdog.sh](infrastructure/mail/scripts/health-watchdog.sh) | MAIL |
| [infrastructure/mail/scripts/renew-mail-certs.sh](infrastructure/mail/scripts/renew-mail-certs.sh) | MAIL |
| [infrastructure/mail/scripts/verify-mailserver-backup.sh](infrastructure/mail/scripts/verify-mailserver-backup.sh) | MAIL |
| [infrastructure/mail/unbound/unbound.conf](infrastructure/mail/unbound/unbound.conf) | MAIL |
| [infrastructure/mikrotik/README.md](infrastructure/mikrotik/README.md) | MIKROTIK |
| [infrastructure/mikrotik/router-config.rsc](infrastructure/mikrotik/router-config.rsc) | MIKROTIK |
| [infrastructure/mikrotik/router-snapshot.md](infrastructure/mikrotik/router-snapshot.md) | MIKROTIK |
| [infrastructure/vps/README.md](infrastructure/vps/README.md) | VPS |
| [infrastructure/vps/crowdsec/README.md](infrastructure/vps/crowdsec/README.md) | VPS |
| [infrastructure/vps/crowdsec/acquis.d/mailserver.yaml](infrastructure/vps/crowdsec/acquis.d/mailserver.yaml) | VPS |
| [infrastructure/vps/crowdsec/acquis.d/npm.yaml](infrastructure/vps/crowdsec/acquis.d/npm.yaml) | VPS |
| [infrastructure/vps/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml.example](infrastructure/vps/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml.example) | VPS |
| [infrastructure/vps/crowdsec/config.yaml.example](infrastructure/vps/crowdsec/config.yaml.example) | VPS |
| [infrastructure/vps/crowdsec/crowdsec-lapi-healthcheck.sh](infrastructure/vps/crowdsec/crowdsec-lapi-healthcheck.sh) | VPS |
| [infrastructure/vps/crowdsec/notifications/http.yaml.example](infrastructure/vps/crowdsec/notifications/http.yaml.example) | VPS |
| [infrastructure/vps/crowdsec/parsers/s01-parse/local-mail-scanners.yaml](infrastructure/vps/crowdsec/parsers/s01-parse/local-mail-scanners.yaml) | VPS |
| [infrastructure/vps/crowdsec/parsers/s02-enrich/mywhitelists.yaml](infrastructure/vps/crowdsec/parsers/s02-enrich/mywhitelists.yaml) | VPS |
| [infrastructure/vps/docker/daemon.json](infrastructure/vps/docker/daemon.json) | VPS |
| [infrastructure/vps/hardening/audit/99-hardening.rules](infrastructure/vps/hardening/audit/99-hardening.rules) | VPS |
| [infrastructure/vps/hardening/issue.net](infrastructure/vps/hardening/issue.net) | VPS |
| [infrastructure/vps/hardening/ssh-telegram-notify.sh](infrastructure/vps/hardening/ssh-telegram-notify.sh) | VPS |
| [infrastructure/vps/hardening/sshd_config.d/99-hardening.conf](infrastructure/vps/hardening/sshd_config.d/99-hardening.conf) | VPS |
| [infrastructure/vps/hardening/sysctl.d/99-hardening.conf](infrastructure/vps/hardening/sysctl.d/99-hardening.conf) | VPS |
| [infrastructure/vps/hardening/telegram-notify.env.example](infrastructure/vps/hardening/telegram-notify.env.example) | VPS |
| [infrastructure/vps/hardening/ufw-status.txt](infrastructure/vps/hardening/ufw-status.txt) | VPS |
| [infrastructure/vps/lb/README.md](infrastructure/vps/lb/README.md) | VPS |
| [infrastructure/vps/lb/cf-lb-healthcheck.py.example](infrastructure/vps/lb/cf-lb-healthcheck.py.example) | VPS |
| [infrastructure/vps/lb/rollback-high-bw-lb.sh.example](infrastructure/vps/lb/rollback-high-bw-lb.sh.example) | VPS |
| [infrastructure/vps/lb/sync-npm-to-vps2.sh](infrastructure/vps/lb/sync-npm-to-vps2.sh) | VPS |
| [infrastructure/vps/mailserver/rspamd/antivirus.conf](infrastructure/vps/mailserver/rspamd/antivirus.conf) | VPS |
| [infrastructure/vps/npm/compose.yaml](infrastructure/vps/npm/compose.yaml) | VPS |
| [infrastructure/vps/portainer-edge/.env.example](infrastructure/vps/portainer-edge/.env.example) | VPS |
| [infrastructure/vps/portainer-edge/compose.yaml](infrastructure/vps/portainer-edge/compose.yaml) | VPS |
| [infrastructure/vps/systemd/beszel-agent.service.example](infrastructure/vps/systemd/beszel-agent.service.example) | VPS |
| [infrastructure/vps/systemd/cloudflared.service.example](infrastructure/vps/systemd/cloudflared.service.example) | VPS |
| [infrastructure/vps/systemd/crowdsec-bouncer-resync.service.example](infrastructure/vps/systemd/crowdsec-bouncer-resync.service.example) | VPS |
| [infrastructure/vps/systemd/crowdsec-bouncer-resync.timer.example](infrastructure/vps/systemd/crowdsec-bouncer-resync.timer.example) | VPS |
| [infrastructure/vps/systemd/crowdsec-lapi-healthcheck.service.example](infrastructure/vps/systemd/crowdsec-lapi-healthcheck.service.example) | VPS |
| [infrastructure/vps/systemd/crowdsec-lapi-healthcheck.timer.example](infrastructure/vps/systemd/crowdsec-lapi-healthcheck.timer.example) | VPS |
| [infrastructure/vps/systemd/sync-npm-to-vps2.timer.example](infrastructure/vps/systemd/sync-npm-to-vps2.timer.example) | VPS |
| [infrastructure/vps/wireguard/wg-lapi.conf.example](infrastructure/vps/wireguard/wg-lapi.conf.example) | VPS |
| [infrastructure/vps/wireguard/wg-vps2.conf.example](infrastructure/vps/wireguard/wg-vps2.conf.example) | VPS |
| [infrastructure/vps/wireguard/wg0.conf.example](infrastructure/vps/wireguard/wg0.conf.example) | VPS |
| [infrastructure/vps-secondary/README.md](infrastructure/vps-secondary/README.md) | VPS-SECONDARY |
| [infrastructure/vps-secondary/clamav/clamd.conf.example](infrastructure/vps-secondary/clamav/clamd.conf.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/clamav/compose.yaml](infrastructure/vps-secondary/clamav/compose.yaml) | VPS-SECONDARY |
| [infrastructure/vps-secondary/crowdsec/acquis.d/npm.yaml](infrastructure/vps-secondary/crowdsec/acquis.d/npm.yaml) | VPS-SECONDARY |
| [infrastructure/vps-secondary/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml.example](infrastructure/vps-secondary/crowdsec/bouncers/crowdsec-firewall-bouncer.yaml.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/crowdsec/parsers/s02-enrich/mywhitelists.yaml](infrastructure/vps-secondary/crowdsec/parsers/s02-enrich/mywhitelists.yaml) | VPS-SECONDARY |
| [infrastructure/vps-secondary/docker/daemon.json](infrastructure/vps-secondary/docker/daemon.json) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/audit/99-hardening.rules](infrastructure/vps-secondary/hardening/audit/99-hardening.rules) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/issue.net](infrastructure/vps-secondary/hardening/issue.net) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/ssh-telegram-notify.sh](infrastructure/vps-secondary/hardening/ssh-telegram-notify.sh) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/sshd_config.d/99-hardening.conf](infrastructure/vps-secondary/hardening/sshd_config.d/99-hardening.conf) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/sysctl.d/99-hardening.conf](infrastructure/vps-secondary/hardening/sysctl.d/99-hardening.conf) | VPS-SECONDARY |
| [infrastructure/vps-secondary/hardening/ufw-status.txt](infrastructure/vps-secondary/hardening/ufw-status.txt) | VPS-SECONDARY |
| [infrastructure/vps-secondary/npm/compose.yaml](infrastructure/vps-secondary/npm/compose.yaml) | VPS-SECONDARY |
| [infrastructure/vps-secondary/systemd/beszel-agent.service.example](infrastructure/vps-secondary/systemd/beszel-agent.service.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/systemd/cloudflared.service.example](infrastructure/vps-secondary/systemd/cloudflared.service.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/systemd/crowdsec-bouncer-resync.service.example](infrastructure/vps-secondary/systemd/crowdsec-bouncer-resync.service.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/systemd/crowdsec-bouncer-resync.timer.example](infrastructure/vps-secondary/systemd/crowdsec-bouncer-resync.timer.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/wireguard/homelab.conf.example](infrastructure/vps-secondary/wireguard/homelab.conf.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/wireguard/wg-lapi.conf.example](infrastructure/vps-secondary/wireguard/wg-lapi.conf.example) | VPS-SECONDARY |
| [infrastructure/vps-secondary/wireguard/wg0.conf.example](infrastructure/vps-secondary/wireguard/wg0.conf.example) | VPS-SECONDARY |

---

## Platform — `platform/`

| File | Area |
|---|---|
| [platform/github/renovate.json](platform/github/renovate.json) | github |
| [platform/home-server/README.md](platform/home-server/README.md) | home-server |
| [platform/home-server/backup/.env.example](platform/home-server/backup/.env.example) | home-server |
| [platform/home-server/backup/backup.sh](platform/home-server/backup/backup.sh) | home-server |
| [platform/home-server/backup/restore.sh](platform/home-server/backup/restore.sh) | home-server |
| [platform/home-server/crowdsec/acquis.d/nginx.yaml](platform/home-server/crowdsec/acquis.d/nginx.yaml) | home-server |
| [platform/home-server/crowdsec/acquis.d/vaultwarden.yaml](platform/home-server/crowdsec/acquis.d/vaultwarden.yaml) | home-server |
| [platform/home-server/crowdsec/crowdsec-blocklist-sync.py](platform/home-server/crowdsec/crowdsec-blocklist-sync.py) | home-server |
| [platform/home-server/crowdsec/crowdsec-bouncer-watchdog.py](platform/home-server/crowdsec/crowdsec-bouncer-watchdog.py) | home-server |
| [platform/home-server/crowdsec/crowdsec-db-backup.sh](platform/home-server/crowdsec/crowdsec-db-backup.sh) | home-server |
| [platform/home-server/crowdsec/parsers/s02-enrich/mywhitelists.yaml](platform/home-server/crowdsec/parsers/s02-enrich/mywhitelists.yaml) | home-server |
| [platform/home-server/crowdsec/profiles.yaml](platform/home-server/crowdsec/profiles.yaml) | home-server |
| [platform/home-server/docker/daemon.json](platform/home-server/docker/daemon.json) | home-server |
| [platform/home-server/fstab.example](platform/home-server/fstab.example) | home-server |
| [platform/home-server/hardening/issue.net](platform/home-server/hardening/issue.net) | home-server |
| [platform/home-server/hardening/ssh-telegram-notify.sh](platform/home-server/hardening/ssh-telegram-notify.sh) | home-server |
| [platform/home-server/hardening/sshd_config.d/99-banner.conf](platform/home-server/hardening/sshd_config.d/99-banner.conf) | home-server |
| [platform/home-server/samba/smb.conf.example](platform/home-server/samba/smb.conf.example) | home-server |
| [platform/home-server/scripts/Check-HnR.sh](platform/home-server/scripts/Check-HnR.sh) | home-server |
| [platform/home-server/scripts/Complete-Torrent.sh](platform/home-server/scripts/Complete-Torrent.sh) | home-server |
| [platform/home-server/scripts/Toggle-Sequential.sh](platform/home-server/scripts/Toggle-Sequential.sh) | home-server |
| [platform/home-server/scripts/Webhook-Fallback.sh](platform/home-server/scripts/Webhook-Fallback.sh) | home-server |
| [platform/home-server/scripts/backup-configs.sh](platform/home-server/scripts/backup-configs.sh) | home-server |
| [platform/home-server/scripts/check-updates.sh](platform/home-server/scripts/check-updates.sh) | home-server |
| [platform/home-server/scripts/mkmediadir.sh](platform/home-server/scripts/mkmediadir.sh) | home-server |
| [platform/home-server/scripts/qbt-lib.sh](platform/home-server/scripts/qbt-lib.sh) | home-server |
| [platform/home-server/scripts/torrent-added.sh](platform/home-server/scripts/torrent-added.sh) | home-server |
| [platform/home-server/scripts/torrent-completed.sh](platform/home-server/scripts/torrent-completed.sh) | home-server |
| [platform/home-server/scripts/vnstati-daily.sh](platform/home-server/scripts/vnstati-daily.sh) | home-server |
| [platform/home-server/scripts/vnstati-monthly.sh](platform/home-server/scripts/vnstati-monthly.sh) | home-server |
| [platform/home-server/scripts/vnstati-weekly.sh](platform/home-server/scripts/vnstati-weekly.sh) | home-server |
| [platform/home-server/sysctl/99-network-performance.conf](platform/home-server/sysctl/99-network-performance.conf) | home-server |
| [platform/home-server/sysctl/bbr.conf](platform/home-server/sysctl/bbr.conf) | home-server |
| [platform/home-server/systemd/beszel-agent.service.example](platform/home-server/systemd/beszel-agent.service.example) | home-server |
| [platform/home-server/systemd/cf-lb-healthcheck.service.example](platform/home-server/systemd/cf-lb-healthcheck.service.example) | home-server |
| [platform/home-server/systemd/cf-lb-healthcheck.timer.example](platform/home-server/systemd/cf-lb-healthcheck.timer.example) | home-server |
| [platform/home-server/systemd/cloudflared.service.example](platform/home-server/systemd/cloudflared.service.example) | home-server |
| [platform/home-server/systemd/crowdsec-bouncer-resync.service.example](platform/home-server/systemd/crowdsec-bouncer-resync.service.example) | home-server |
| [platform/home-server/systemd/crowdsec-bouncer-resync.timer.example](platform/home-server/systemd/crowdsec-bouncer-resync.timer.example) | home-server |
| [platform/home-server/systemd/crowdsec-bouncer-watchdog.service.example](platform/home-server/systemd/crowdsec-bouncer-watchdog.service.example) | home-server |
| [platform/home-server/systemd/crowdsec-bouncer-watchdog.timer.example](platform/home-server/systemd/crowdsec-bouncer-watchdog.timer.example) | home-server |
| [platform/home-server/systemd/crowdsec-db-backup.service.example](platform/home-server/systemd/crowdsec-db-backup.service.example) | home-server |
| [platform/home-server/systemd/crowdsec-db-backup.timer.example](platform/home-server/systemd/crowdsec-db-backup.timer.example) | home-server |

---

## Repository Tooling — `tools/`

| File | Description |
|---|---|
| [tools/build-index.py](tools/build-index.py) | Regenerate `INDEX.md` from the live repository tree |
| [tools/sync-from-docker.py](tools/sync-from-docker.py) | One-command zero-secret sync & sanitize CLI from private docker repo |
| [tools/sync-rules.example.json](tools/sync-rules.example.json) | Template for local gitignored `.sync-rules.local.json` replacement rules |
| [tools/verify-repo.py](tools/verify-repo.py) | Local validation of YAML syntax, shell scripts, and Markdown links |

---

## Legacy — `legacy/`

Inactive or superseded stacks preserved for reference. See [legacy/README.md](legacy/README.md).

| Stack | Files |
|---|---|
| [ariang](legacy/stacks/ariang/) | [.env.example](legacy/stacks/ariang/.env.example), [compose.yaml](legacy/stacks/ariang/compose.yaml) |
| [arr](legacy/stacks/arr/) | [compose.yaml](legacy/stacks/arr/compose.yaml) |
| [audiomuse](legacy/stacks/audiomuse/) | [.env.example](legacy/stacks/audiomuse/.env.example), [compose.yaml](legacy/stacks/audiomuse/compose.yaml) |
| [dockhand](legacy/stacks/dockhand/) | [.env.example](legacy/stacks/dockhand/.env.example), [compose.yaml](legacy/stacks/dockhand/compose.yaml) |
| [documenso](legacy/stacks/documenso/) | [.env.example](legacy/stacks/documenso/.env.example), [compose.yaml](legacy/stacks/documenso/compose.yaml) |
| [docuseal](legacy/stacks/docuseal/) | [.env.example](legacy/stacks/docuseal/.env.example), [compose.yaml](legacy/stacks/docuseal/compose.yaml) |
| [elegantfin-updater](legacy/stacks/elegantfin-updater/) | [.env.example](legacy/stacks/elegantfin-updater/.env.example), [compose.yaml](legacy/stacks/elegantfin-updater/compose.yaml) |
| [fladder](legacy/stacks/fladder/) | [compose.yaml](legacy/stacks/fladder/compose.yaml) |
| [immich](legacy/stacks/immich/) | [.env.example](legacy/stacks/immich/.env.example), [compose.yaml](legacy/stacks/immich/compose.yaml) |
| [jellystat](legacy/stacks/jellystat/) | [.env.example](legacy/stacks/jellystat/.env.example), [compose.yaml](legacy/stacks/jellystat/compose.yaml) |
| [komodo](legacy/stacks/komodo/) | [.env.example](legacy/stacks/komodo/.env.example), [compose.yaml](legacy/stacks/komodo/compose.yaml) |
| [lingarr](legacy/stacks/lingarr/) | [.env.example](legacy/stacks/lingarr/.env.example), [compose.yaml](legacy/stacks/lingarr/compose.yaml) |
| [linkwarden](legacy/stacks/linkwarden/) | [.env.example](legacy/stacks/linkwarden/.env.example), [compose.yaml](legacy/stacks/linkwarden/compose.yaml) |
| [monitoring](legacy/stacks/monitoring/) | [.env.example](legacy/stacks/monitoring/.env.example), [compose.yaml](legacy/stacks/monitoring/compose.yaml), [config/prometheus.yml](legacy/stacks/monitoring/config/prometheus.yml) |
| [nextcloud](legacy/stacks/nextcloud/) | [compose.yaml](legacy/stacks/nextcloud/compose.yaml) |
| [portainer](legacy/stacks/portainer/) | [compose.yaml](legacy/stacks/portainer/compose.yaml) |
| [qbittorrent](legacy/stacks/qbittorrent/) | [compose.yaml](legacy/stacks/qbittorrent/compose.yaml) |
| [recyclarr](legacy/stacks/recyclarr/) | [compose.yaml](legacy/stacks/recyclarr/compose.yaml) |
| [shoutrrr](legacy/stacks/shoutrrr/) | [compose.yaml](legacy/stacks/shoutrrr/compose.yaml) |
| [soularr](legacy/stacks/soularr/) | [.env.example](legacy/stacks/soularr/.env.example), [compose.yaml](legacy/stacks/soularr/compose.yaml), [config/config.ini](legacy/stacks/soularr/config/config.ini) |
| [speedtest](legacy/stacks/speedtest/) | [.env.example](legacy/stacks/speedtest/.env.example), [compose.yaml](legacy/stacks/speedtest/compose.yaml) |
| [wud](legacy/stacks/wud/) | [.env.example](legacy/stacks/wud/.env.example), [compose.yaml](legacy/stacks/wud/compose.yaml) |
| [vps/adguardhome](legacy/vps/adguardhome/) | [compose.yaml](legacy/vps/adguardhome/compose.yaml), [renew-agh-certs.sh](legacy/vps/adguardhome/renew-agh-certs.sh) |
| [vps/fail2ban](legacy/vps/fail2ban/) | [filter.d/npm-abuse.conf](legacy/vps/fail2ban/filter.d/npm-abuse.conf), [filter.d/npm-abuse.local](legacy/vps/fail2ban/filter.d/npm-abuse.local), [filter.d/npm-default-scan.conf](legacy/vps/fail2ban/filter.d/npm-default-scan.conf), [npm.local](legacy/vps/fail2ban/npm.local) |
| [vps/uptime-kuma](legacy/vps/uptime-kuma/) | [compose.yaml](legacy/vps/uptime-kuma/compose.yaml) |
