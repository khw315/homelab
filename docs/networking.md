# Networking Architecture

Services are distributed across four network tiers based on bandwidth profile, Cloudflare Terms of Service compliance, and security sensitivity.

## Tier 1: Cloud Edge VPS Reverse Proxy (WireGuard Backhaul)

**Purpose:** Public-facing, high-bandwidth services and protocols that require direct TCP/TLS termination without Cloudflare CDN proxying.

- **Transport**: Public DNS (`A` records, DNS-only) resolves to `198.51.100.10` (Cloud Edge VPS). Nginx Proxy Manager terminates TLS with Let's Encrypt certificates and proxies over the encrypted WireGuard tunnel (`10.60.0.1` ↔ `10.60.0.2`) to the Home Server.
- **Services**: Jellyfin, Navidrome, Gitea, Roundcube Webmail, and MTA-STS.
- **Direct VPS Protocols**: SMTP/SMTPS/Submission/IMAPS (`25/465/587/993`), WireGuard (`51820/udp`), and hardened randomized SSH.

## Tier 2: Cloudflare Tunnels + Zero Trust Access

**Purpose:** Public and admin-only low-bandwidth web applications without exposing the home IP or opening router ports.

- **Tunnel `Home-1`** (Home Server): Routes 23 hostnames (`example.com`, `ntfy`, `request`, `pdf`, `memos`, `r18`, plus 16 Zero Trust Access-protected admin/Arr UIs). See [infrastructure/cloudflare/tunnels.md](../infrastructure/cloudflare/tunnels.md).
- **Tunnel `Home-2`** (Cloud Edge VPS): Routes 3 localhost-bound admin UIs (`npm.example.com`, `agh-admin.example.com`, `rspamd.example.org`), all gated by Cloudflare Access.

## Tier 3: Private Mesh & Remote Access VPNs

**Purpose:** Direct, zero-public-exposure administrative and local-only access.

- **Tailscale (`100.64.0.2`)**: Private overlay mesh to the Home Server for SSH (port `222`), Frigate NVR, Home Assistant, Syncthing, and JDownloader 2.
- **MikroTik Back-to-Home (`10.99.0.0/24`)**: Native WireGuard VPN on the router providing direct LAN access (`192.168.10.0/24`), Winbox, and router SSH even if the Home Server is offline.
- **VPS WireGuard Hub (`10.60.0.0/24`)**: Connects the Home Server (`10.60.0.2`), Secondary VPS (`10.60.0.7` via `wg-lapi`), and roaming clients to internal services including CrowdSec Central LAPI (`10.60.0.1:8085`).

## Tier 0: Internal Docker Bridge (`homelab`)

**Purpose:** Databases, caches, message brokers, and VPN-isolated sidecars that never receive direct external routing.

- **Data Stores**: `postgresql`, `timescale`, `redis`, `meilisearch`, `r18_postgres`, `r18_redis`, `documenso-database`.
- **VPN Isolation**: `gluetun` wraps torrent/acquisition traffic behind an external WireGuard/OpenVPN provider.
- **Internal Helpers**: `coredns`, `mqtt`, `flaresolverr`, `speedrr`, `shoutrrr`, `frigate-notify`, `watchtower`.

## DNS Flow

![Split Home LAN and Container DNS Flow](diagrams/svg/dns-split-flow.svg)

> Editorial HTML version: [diagrams/editorial/dns-split-flow.html](diagrams/editorial/dns-split-flow.html)

```mermaid
flowchart LR
    LAN["LAN Clients (192.168.10.0/24)"] -->|"UDP/TCP 53"| MT["MikroTik Router (192.168.10.1)"]
    CCTV["CCTV-Devices List"] -->|"dst-nat 53"| ISP["ISP DNS (203.0.113.53)"]
    MT -->|"DoH (HTTPS)"| AGH["VPS AdGuard Home (dns.example.com)"]
    Containers["Docker Containers"] -->|"daemon.json DNS"| CoreDNS["CoreDNS (172.22.254.53)"]
    CoreDNS -->|"Fallback"| Upstream["1.1.1.1 / 1.0.0.1"]
```
