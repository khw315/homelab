# Cloudflare Edge Infrastructure

Cloudflare provides authoritative DNS, outbound-only Zero Trust Tunnels (`cloudflared`), identity-aware access control (Cloudflare Access) in front of every administrative UI, and S3-compatible off-site object storage (R2) for automated disaster recovery.

## Services Used

| Service | Purpose | Reference |
|---|---|---|
| **DNS** | Authoritative DNS for homelab (`example.com`) and mail (`example.org`) zones, including DNSSEC, CAA, DANE TLSA, SPF/DKIM/DMARC, MTA-STS | [dns-records.md](dns-records.md) |
| **Cloudflare Tunnels** | Two outbound tunnels: `Home-1` (Home Server, 23 routes) and `Home-2` (Cloud Edge VPS, 3 admin routes) — zero inbound home router ports | [tunnels.md](tunnels.md) |
| **Zero Trust Access** | Identity-gated SSO policies protecting 19 self-hosted administrative web applications, plus App Launcher & WARP | [zero-trust-access.md](zero-trust-access.md) |
| **R2 Object Storage** | Off-site disaster-recovery backup buckets with 3-generation retention | [r2-storage.md](r2-storage.md) |

## Traffic Split Policy

To comply with Cloudflare's Terms of Service and maximize throughput:

- **High-bandwidth media & Git** (`jellyfin`, `navidrome`, `gitea`, `mail`, `dns` DoT/DoH) use **unproxied (DNS-only)** `A` records pointing to the Cloud Edge VPS (`198.51.100.10`), which proxies traffic over WireGuard to the home server.
- **Low-bandwidth web apps & admin UIs** use **proxied** `CNAME` records routed through Cloudflare Tunnels (`Home-1` / `Home-2`), with Cloudflare Access enforcing authentication at the edge for all administrative endpoints.
