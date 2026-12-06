# Cloudflare Zero Trust Access

Every administrative, monitoring, and media-automation web UI exposed over Cloudflare Tunnels is gated at the Cloudflare edge by **Cloudflare Zero Trust Access** (`24h` session duration). Requests without a valid signed Access JWT never reach `cloudflared` or the origin server.

## Protected Self-Hosted Applications (19)

| Category | Protected Applications |
|---|---|
| **VPS Edge Admin** | `npm.example.com` (Nginx Proxy Manager), `agh-admin.example.com` (AdGuard Home), `rspamd.example.org` (Rspamd) |
| **Home Server Operations** | `portainer.example.com` (Portainer), `monitoring.example.com` (Beszel), `timesheet-dev.example.com` |
| **Arr & Media Automation** | `sonarr.example.com`, `radarr.example.com`, `prowlarr.example.com`, `lidarr.example.com`, `bazarr.example.com`, `tracearr.example.com`, `maintainerr.example.com`, `cleanuparr.example.com`, `profilarr.example.com`, `slskd.example.com`, `soularr.example.com`, `torrent.example.com`, `sorter.example.com` |

## Zero Trust Portal & WARP

- **App Launcher**: `homelab.cloudflareaccess.com` (`app_launcher`, `24h` session) — centralized SSO bookmark portal for all protected apps.
- **WARP Login**: `homelab.cloudflareaccess.com/warp` (`warp`, `24h` session) — device enrollment for Zero Trust clients.
