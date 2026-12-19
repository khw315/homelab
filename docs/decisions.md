# Architecture Decision Records (ADRs)

Key design decisions behind this homelab, why they were chosen, and the trade-offs accepted.

---

## ADR-001: Cloud Edge VPS + WireGuard for Media & Git vs. Cloudflare-Only

- **Decision**: Route high-bandwidth public services (`jellyfin`, `navidrome`, `gitea`) through a regional Cloud Edge VPS running Nginx Proxy Manager over an outbound WireGuard tunnel (`wg0`), while keeping low-bandwidth web apps on Cloudflare Tunnels.
- **Rationale**:
  - Avoids violating Cloudflare's Terms of Service for non-HTML video/audio streaming on free CDN plans.
  - Supports direct TCP protocols (Git SSH, SMTP/IMAPS, DNS-over-TLS) that Cloudflare's standard HTTP proxy does not carry.
  - Preserves zero inbound port forwarding on the home router.
- **Trade-Off**: Small monthly VPS cost and ~5–15 ms regional latency hop in exchange for full bandwidth freedom and home IP privacy.

---

## ADR-002: Cloudflare Zero Trust Access vs. Self-Hosted SSO (Authentik / Authelia)

- **Decision**: Protect all 19 administrative and media-automation web UIs at the Cloudflare edge using **Cloudflare Zero Trust Access** (`24h` session) rather than hosting an internal identity provider on the Home Server.
- **Rationale**:
  - Unauthenticated requests are dropped at Cloudflare's edge before reaching `cloudflared` or consuming home bandwidth/CPU.
  - Zero RAM overhead on the 11 GiB Home Server and 2 GiB VPS (Authentik alone consumes ~1–2 GiB RAM).
  - Works seamlessly for VPS localhost-bound admin UIs (`npm`, `agh-admin`, `rspamd`) even if the Home Server is offline.
- **Trade-Off**: Dependency on Cloudflare Zero Trust for remote admin access (mitigated by Tailscale and MikroTik Back-to-Home VPN as out-of-band fallbacks).

---

## ADR-003: Bare-Metal Ubuntu 26.04 LTS + `ext4` vs. Proxmox VE + ZFS

- **Decision**: Run Docker Engine directly on bare-metal Ubuntu 26.04 LTS with `ext4` mounts (`/`, `/mnt/data-1` through `/mnt/data-4`, and `/mnt/cctv`).
- **Rationale**:
  - Maximizes usable RAM on an 11 GiB host (ZFS ARC + hypervisor overhead would significantly squeeze 49 active containers).
  - Simplifies Intel HD Graphics 630 QuickSync (`/dev/dri`) passthrough for both Jellyfin and Frigate without GPU virtualization/SR-IOV complexity.
- **Trade-Off**: No copy-on-write filesystem snapshots yet; critical databases and configs are protected via automated off-site Cloudflare R2 backups (`backup.sh`), while reproducible media libraries remain local.

---

## ADR-004: MikroTik DoH → VPS AdGuard Home + CCTV DNS Steering *(Superseded — AdGuard Home Decommissioned)*

- **Decision**: Forward router DNS over verified HTTPS (DoH) to self-hosted AdGuard Home on the VPS, while redirecting `CCTV-Devices` port `53` traffic via `dst-nat` to ISP DNS.
- **Rationale**:
  - Encrypts all home LAN DNS queries against ISP interception and provides centralized ad/tracker blocking across both LAN and WireGuard roaming clients.
  - Keeps noisy camera telemetry/connectivity probes isolated from AdGuard Home query logs and blocklists so cameras never lose cloud/NTP sync unexpectedly.
- **Trade-Off**: If the VPS is unreachable, MikroTik falls back to `1.1.1.1`/`1.0.0.1` bootstrap resolvers.

---

## ADR-005: Multi-Server CrowdSec IPS over WireGuard vs. Standalone Fail2Ban

- **Decision**: Replace Fail2Ban on `vps-edge` with a three-node **CrowdSec `v1.8.3`** architecture (`vps-edge` Central LAPI on `:8085`, plus Agent-only + `nftables` Bouncer on `home-server` and `vps-secondary`) communicating exclusively over WireGuard (`wg0` / `wg-lapi`).
- **Rationale**:
  - Consolidates threat detection across VPS Edge (SSH, NPM, Postfix/Dovecot), Home Server (SSH, Vaultwarden, Nginx), and Secondary VPS (SSH) while subscribing to ~15,000 CrowdSec Community Blocklist IPs (`SECOPS` Console / `PAPI`).
  - Uses `nftables` with both `input` and `forward` hooks so bans apply uniformly to host daemons and Docker-published containers.
  - Disabling Fail2Ban and unused hardware daemons on the 2 GiB `vps-edge` keeps RAM utilization neutral (~970 MiB used).
  - Running `vps-secondary` over a split-tunnel WireGuard interface (`AllowedIPs = 10.60.0.0/24`) encrypts all LAPI traffic without exposing `:8085` to the public internet or disrupting `vps-secondary`'s default route.

---

## ADR-006: Active-Active Wildcard Dual-`A` Load Balancing (`vps-edge` + `vps-secondary`)

- **Decision**: Load-balance public homelab HTTPS traffic active-active across `vps-edge` (`198.51.100.10`) and `vps-secondary` (`198.51.100.20`) using Cloudflare wildcard dual-`A` records (`*.example.org` & `*.example.com`, `TTL=60`, DNS-only), backed by a direct WireGuard tunnel (`wg-vps2`, `10.61.0.0/24`) from `home-server` to `vps-secondary`, 6-hour automated NPM + wildcard SSL sync over `wg-lapi`, and a 60-second Cloudflare API auto-failover timer on `home-server`.
- **Rationale**:
  - Eliminates single-VPS bandwidth and availability bottlenecks at \$0/month on Cloudflare Free Plan without creating per-service DNS clutter.
  - Explicit `vps-edge`-only `A` records protect mail-specific hosts (`mail`, `webmail`, `mta-sts`, `autoconfig`, `autodiscover`).
  - `vps-secondary` NPM admin UI (`127.0.0.1:81`) is exposed exclusively via Cloudflare Tunnel `Home-3` (`npm2.example.com`) behind Cloudflare Zero Trust Access.
  - Direct `wg-vps2` ensures `vps-secondary` continues serving homelab traffic even during a complete `vps-edge` outage, while a 1-command rollback script can restore single-VPS operation at any time.
