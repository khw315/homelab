# Failure Modes & Blast Radius

A candid map of what breaks, what keeps working, and which out-of-band path survives under six realistic failure scenarios.

---

## Failure Matrix

| Scenario | Broken Services | Unaffected Services | Surviving Admin Path | Target RTO / RPO |
|---|---|---|---|---|
| **1. Cloud Edge VPS Outage** | Self-hosted email (`example.org`), CrowdSec Central LAPI sync *(Tier 1 HTTPS routes auto-failover to `vps-secondary` within ~60–120s via `cf-lb-healthcheck.timer`)* | All Tier 2 Cloudflare Tunnel `Home-1` apps (`homarr`, `seerr`, `ntfy`, `portainer`, `beszel`, Arr suite), all LAN services, MikroTik fallback DNS (`1.1.1.1`) | Tailscale (`100.64.0.2`), Cloudflare Tunnel `Home-1`, MikroTik BTH VPN (`10.99.0.0/24`) | **RTO**: ~30–60 min (rebuild VPS + restore mail backup) · **RPO**: 24h (daily mail backup) |
| **2. Home ISP / PPPoE Outage** | All remote access to Home Server (Tier 1 backhaul, Tunnel `Home-1`, Tailscale, BTH VPN) | VPS Mailserver (inbound/outbound email & Roundcube), CrowdSec Central LAPI sync, VPS Tunnel `Home-2` (`npm`, `agh-admin`, `rspamd`), local LAN access at home | Direct LAN (`192.168.10.0/24`) at home; VPS SSH (`:22`) remotely | **RTO**: ISP dependent · **RPO**: 0 (no data loss) |
| **3. Cloudflare Tunnel `Home-1` Down** | Tier 2 Home Server web apps & Access-protected admin UIs | Tier 1 VPS NPM routes over WireGuard (`jellyfin`, `navidrome`, `gitea`), VPS Mail & DNS, local LAN | Tailscale (`100.64.0.2`), WireGuard (`10.60.0.2`), MikroTik BTH VPN | **RTO**: < 2 min (`systemctl restart cloudflared`) · **RPO**: 0 |
| **4. Home Server NVMe (`/`) Failure** | All 46 Home Server Docker stacks, PostgreSQL, Samba, Home Assistant, Frigate | VPS Mail, VPS AdGuard Home, MikroTik router & home internet | MikroTik BTH VPN & Winbox/SSH remain fully reachable | **RTO**: ~1–2 hours (OS reinstall + `./restore.sh` from Cloudflare R2) · **RPO**: 24h (configs, PostgreSQL, OpenProject) |
| **5. Home Server SATA Disk Failure (`/mnt/data-2..4`)** | Media files stored on the failed drive | OS, Docker engine, databases, configs, productivity apps, smart home, VPS | All remote & local admin paths intact | **RTO**: Drive replacement + `mkmediadir.sh` + Arr re-acquisition · **RPO**: Reproducible media |
| **6. MikroTik Router Reboot / Failure** | Home internet & LAN gateway until reboot completes (~45s) or spare router swapped | VPS Mail & DNS | Local physical console / Winbox MAC access on `ether2`–`ether5` | **RTO**: ~1 min (reboot) / ~15 min (import `router-config.rsc` to spare) |

---

## Out-of-Band Access Redundancy

Administrative recovery never depends on a single tunnel:

1. **Primary Remote Admin**: Cloudflare Tunnel (`Home-1` / `Home-2`) + Cloudflare Zero Trust Access.
2. **Secondary Mesh**: Tailscale (`100.64.0.2`) directly to the Home Server (survives Cloudflare Tunnel & VPS outages).
3. **Router-Level Fallback**: MikroTik Back-to-Home WireGuard VPN (`10.99.0.0/24`) directly into the home LAN (survives a completely dead Home Server).
4. **VPS Direct Fallback**: Key-only SSH to `198.51.100.10:22` (survives Cloudflare Tunnel `Home-2` outages).
