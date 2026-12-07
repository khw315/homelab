# Master Ports & Routes Reference

Single-table operational reference mapping every active service across the **Cloud Edge VPS** and **Home Server** to its internal port, exposure tier, sanitized route, and Cloudflare Zero Trust Access policy.

---

## Cloud Edge VPS (`vps-edge` — `198.51.100.10`)

| Service | Stack | Internal / Host Port(s) | Exposure Tier | Sanitized Route | CF Access |
|---|---|---|---|---|---|
| **Nginx Proxy Manager** | [infrastructure/vps/npm/](../infrastructure/vps/npm/) | `80`, `443`, `127.0.0.1:81` | Tier 1 (Public) / Tier 2 (Admin) | `https://npm.example.com` (Admin) | **Yes** |
| **AdGuard Home** | [infrastructure/vps/adguardhome/](../infrastructure/vps/adguardhome/) | `853/tcp+udp`, `10.60.0.1:53`, `127.0.0.1:3000` | Tier 1 (DoT/DoH) / Tier 2 (Admin) | `dns.example.com` / `https://agh-admin.example.com` | **Yes** (Admin) |
| **Docker Mailserver** | [infrastructure/mail/](../infrastructure/mail/) | `25`, `465`, `587`, `993`, `127.0.0.1:11334` | Tier 1 (Mail) / Tier 2 (Rspamd) | `mail.example.org` / `https://rspamd.example.org` | **Yes** (Rspamd) |
| **Roundcube Webmail** | [infrastructure/mail/](../infrastructure/mail/) | `127.0.0.1:8080` | Tier 1 (VPS NPM) | `https://webmail.example.org` | No (App + 2FA) |
| **MTA-STS / Autoconfig** | [infrastructure/mail/](../infrastructure/mail/) | Internal `80` | Tier 1 (VPS NPM) | `https://mta-sts.example.org` | No |
| **Portainer Edge Agent** | [infrastructure/vps/portainer-edge/](../infrastructure/vps/portainer-edge/) | Outbound poll | Tier 0 / Outbound | — | — |

---

## Home Server (`ubuntu-server` — `192.168.10.2`)

### Tier 1 — High-Bandwidth Public (VPS NPM over WireGuard `10.60.0.2`)

| Service | Stack | Port(s) | Sanitized Route | Backing / Notes |
|---|---|---|---|---|
| **Jellyfin** | [stacks/jellyfin/](../stacks/jellyfin/) | `8096` | `https://jellyfin.example.com` | Intel QuickSync (`/dev/dri`) |
| **Navidrome** | [stacks/navidrome/](../stacks/navidrome/) | `4533` | `https://music.example.com` | 15m scanner + `PURGEMISSING=full` |
| **Gitea** | [stacks/gitea/](../stacks/gitea/) | `85`, `22` | `https://git.example.com` | PostgreSQL 16, rootless |

### Tier 2 — Cloudflare Tunnel (`Home-1`)

| Service | Stack | Port(s) | Sanitized Route | CF Access |
|---|---|---|---|---|
| **Homarr** | [stacks/homarr/](../stacks/homarr/) | `8056` | `https://example.com` | No |
| **Ntfy** | [stacks/ntfy/](../stacks/ntfy/) | `8015` | `https://ntfy.example.com` | No (App Auth) |
| **Seerr** | [stacks/seerr/](../stacks/seerr/) | `5055` | `https://request.example.com` | No (App Auth) |
| **BentoPDF** | [stacks/bentopdf/](../stacks/bentopdf/) | `9090` | `https://pdf.example.com` | No |
| **Memos** | [stacks/memos/](../stacks/memos/) | `5230` | `https://memos.example.com` | No (App Auth) |
| **Vaultwarden** | [stacks/vaultwarden/](../stacks/vaultwarden/) | `11000` | `https://vault.example.com` | No (App + 2FA) |
| **Wizarr** | [stacks/wizarr/](../stacks/wizarr/) | `5690` | `https://invite.example.com` | No (App Auth) |
| **Documenso** | [stacks/documenso/](../stacks/documenso/) | `3000` | `https://sign.example.com` | No (App Auth) |
| **Calendarr** | [stacks/calendarr/](../stacks/calendarr/) | `5000` | `https://cal.example.com` | No |
| **R18 UI / API** | [stacks/r18/](../stacks/r18/) | `3005`, `8000` | `https://r18.example.com` | Optional |
| **Beszel Hub** | [stacks/beszel/](../stacks/beszel/) | `8090` | `https://monitoring.example.com` | **Yes** |
| **Portainer EE** | [stacks/portainer/](../stacks/portainer/) | `9000` | `https://portainer.example.com` | **Yes** |
| **Tracearr** | [stacks/tracearr/](../stacks/tracearr/) | `4000` | `https://tracearr.example.com` | **Yes** |
| **Lidarr (`pr-plugins`)** | [stacks/lidarr/](../stacks/lidarr/) | `8686` | `https://lidarr.example.com` | **Yes** |
| **Bazarr** | [stacks/bazarr/](../stacks/bazarr/) | `6767` | `https://bazarr.example.com` | **Yes** |
| **Maintainerr** | [stacks/maintainerr/](../stacks/maintainerr/) | `6246` | `https://maintainerr.example.com` | **Yes** |
| **Cleanuparr** | [stacks/cleanuparr/](../stacks/cleanuparr/) | `11011` | `https://cleanuparr.example.com` | **Yes** |
| **Profilarr** | [stacks/profilarr/](../stacks/profilarr/) | `6868` | `https://profilarr.example.com` | **Yes** |
| **slskd** | [stacks/slskd/](../stacks/slskd/) | `5030` (via `gluetun`) | `https://slskd.example.com` | **Yes** |
| **Javinizer** | [stacks/javinizer/](../stacks/javinizer/) | `8082` | `https://sorter.example.com` | **Yes** |

### Tier 3 — Private LAN / Tailscale / BTH VPN Only

| Service | Stack | Port(s) | Notes |
|---|---|---|---|
| **Home Assistant** | [stacks/home-assistant/](../stacks/home-assistant/) | `8123` (`host` net) | Smart home hub |
| **Frigate NVR** | [stacks/frigate/](../stacks/frigate/) | `5000`, `8554` | Local AI NVR + RTSP |
| **Syncthing** | [stacks/syncthing/](../stacks/syncthing/) | `8384` (`host` net) | P2P file sync |
| **JDownloader 2** | [stacks/jdownloader/](../stacks/jdownloader/) | `5800` | Direct download manager |
| **OpenProject** | [stacks/openproject/](../stacks/openproject/) | `8080` | Project management |
| **MikroTik Telegram Bot** | [stacks/mikrotik-telegram-bot/](../stacks/mikrotik-telegram-bot/) | `127.0.0.1:8080` | Talks to RouterOS API (`192.168.10.1:8728`) |
| **Biznet Suite** | [stacks/biznet-suite/](../stacks/biznet-suite/) | Internal | Custom utility service |

### Tier 0 — Internal Docker Bridge (`homelab`) Only

| Service | Stack | Port(s) | Role |
|---|---|---|---|
| **PostgreSQL 16** | [stacks/postgresql/](../stacks/postgresql/) | `5432` | Primary relational DB (backed up to R2) |
| **TimescaleDB** | [stacks/timescale/](../stacks/timescale/) | `5433` | Time-series analytics DB |
| **Redis** | [stacks/redis/](../stacks/redis/) | `6379` | Shared cache / queue |
| **Meilisearch** | [stacks/meilisearch/](../stacks/meilisearch/) | `7700` | Full-text search backend |
| **CoreDNS** | [stacks/coredns/](../stacks/coredns/) | `172.22.254.53:53` | Internal container DNS (`daemon.json`) |
| **Mosquitto MQTT** | [stacks/mqtt/](../stacks/mqtt/) | `1883`, `9001` | IoT / Frigate message broker |
| **Gluetun** | [stacks/gluetun/](../stacks/gluetun/) | VPN namespace | WireGuard/OpenVPN kill-switch for downloaders & `slskd` |
| **Nginx / Mailer-Relay / Shoutrrr / Frigate-Notify / Watchtower / Cross-Seed / qbt-api / VueTorrent / Utils** | Respective `stacks/` | Internal | Internal reverse proxies, relays, notifications, and automation daemons |
