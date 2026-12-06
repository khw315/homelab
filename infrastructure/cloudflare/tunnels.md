# Cloudflare Tunnels (`cloudflared`)

Two remotely managed Cloudflare Tunnels establish outbound-only encrypted connections from the Home Server and the Cloud Edge VPS, eliminating any need for inbound port forwarding on the home router or exposing administrative web UIs on public VPS ports.

## Tunnel 1: `Home-1` (Home Server)

Runs as a systemd service (`cloudflared.service`) on `ubuntu-server`.

| Hostname | Origin Service | Cloudflare Access |
|---|---|---|
| `example.com` | `http://localhost:8056` (Homarr) | Public |
| `ntfy.example.com` | `http://localhost:8015` (Ntfy) | Public (App Auth) |
| `request.example.com` | `http://localhost:5055` (Seerr) | Public (App Auth) |
| `pdf.example.com` | `http://localhost:9090` (BentoPDF) | Public |
| `memos.example.com` | `http://localhost:5230` (Memos) | Public (App Auth) |
| `linkwarden.example.com` | `http://localhost:3006` (Linkwarden) | Public (App Auth) |
| `r18.example.com` | `http://localhost:3005` (R18 UI) | Public / Private |
| `monitoring.example.com` | `http://localhost:8090` (Beszel) | **Protected** |
| `portainer.example.com` | `http://localhost:9000` (Portainer EE) | **Protected** |
| `sonarr.example.com` | `http://localhost:8989` (Sonarr) | **Protected** |
| `radarr.example.com` | `http://localhost:7878` (Radarr) | **Protected** |
| `prowlarr.example.com` | `http://localhost:9696` (Prowlarr) | **Protected** |
| `lidarr.example.com` | `http://localhost:8686` (Lidarr) | **Protected** |
| `bazarr.example.com` | `http://localhost:6767` (Bazarr) | **Protected** |
| `tracearr.example.com` | `http://localhost:4000` (Tracearr) | **Protected** |
| `maintainerr.example.com` | `http://localhost:6246` (Maintainerr) | **Protected** |
| `cleanuparr.example.com` | `http://localhost:11011` (Cleanuparr) | **Protected** |
| `profilarr.example.com` | `http://localhost:6868` (Profilarr) | **Protected** |
| `slskd.example.com` | `http://localhost:5030` (slskd) | **Protected** |
| `soularr.example.com` | `http://localhost:8265` (Soularr) | **Protected** |
| `torrent.example.com` | `http://localhost:8083` (qBittorrent) | **Protected** |
| `sorter.example.com` | `http://localhost:8082` (Javinizer) | **Protected** |
| `timesheet-dev.example.com` | `http://localhost:3010` (Dev App) | **Protected** |
| *(Fallback)* | `http_status:404` | — |

## Tunnel 2: `Home-2` (Cloud Edge VPS)

Runs as a systemd service (`cloudflared.service`) on `vps-edge` to expose localhost-bound administrative interfaces without opening any firewall ports.

| Hostname | Origin Service | Cloudflare Access |
|---|---|---|
| `npm.example.com` | `http://localhost:81` (Nginx Proxy Manager Admin) | **Protected** |
| `agh-admin.example.com` | `http://localhost:3000` (AdGuard Home Admin) | **Protected** |
| `rspamd.example.org` | `http://localhost:11334` (Rspamd Web UI) | **Protected** |
| *(Fallback)* | `http_status:404` | — |
