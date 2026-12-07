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

- **Decision**: Run Docker Engine directly on bare-metal Ubuntu 26.04 LTS with `ext4` mounts (`/`, `/mnt/data` through `/mnt/data-4`).
- **Rationale**:
  - Maximizes usable RAM on an 11 GiB host (ZFS ARC + hypervisor overhead would significantly squeeze 49 active containers).
  - Simplifies Intel HD Graphics 630 QuickSync (`/dev/dri`) passthrough for both Jellyfin and Frigate without GPU virtualization/SR-IOV complexity.
- **Trade-Off**: No copy-on-write filesystem snapshots yet; critical databases and configs are protected via automated off-site Cloudflare R2 backups (`backup.sh`), while reproducible media libraries remain local.

---

## ADR-004: MikroTik DoH → VPS AdGuard Home + CCTV DNS Steering

- **Decision**: Forward router DNS over verified HTTPS (DoH) to self-hosted AdGuard Home on the VPS, while redirecting `CCTV-Devices` port `53` traffic via `dst-nat` to ISP DNS.
- **Rationale**:
  - Encrypts all home LAN DNS queries against ISP interception and provides centralized ad/tracker blocking across both LAN and WireGuard roaming clients.
  - Keeps noisy camera telemetry/connectivity probes isolated from AdGuard Home query logs and blocklists so cameras never lose cloud/NTP sync unexpectedly.
- **Trade-Off**: If the VPS is unreachable, MikroTik falls back to `1.1.1.1`/`1.0.0.1` bootstrap resolvers.
