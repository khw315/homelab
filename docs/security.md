# Security Model

Security is enforced in layers across Cloudflare Edge, the Cloud Edge VPS, the MikroTik gateway, and the Home Server.

## Defense-in-Depth Layers

![Defense-in-Depth Security Layers](diagrams/svg/security-layers.svg)

> Editorial HTML version: [diagrams/editorial/security-layers.html](diagrams/editorial/security-layers.html)

| Layer | Controls |
|---|---|
| **Edge Identity (Cloudflare Access)** | 19 administrative and media-automation web UIs require Cloudflare Zero Trust Access authentication (`24h` session) before traffic ever enters `cloudflared`. |
| **VPS Edge Hardening** | Fail2Ban monitors NPM proxy/default-host logs (`npm-abuse`, `npm-default-scan`) and bans scanners directly in the `DOCKER-USER` iptables chain with escalating ban durations (1h → 24h), alongside SSH brute-force protection. |
| **VPS Admin Isolation** | NPM (`127.0.0.1:81`), AdGuard Home (`127.0.0.1:3000`), and Rspamd (`127.0.0.1:11334`) are never exposed on `0.0.0.0`. |
| **Email Authentication** | Full modern stack: SPF (`-all`), dual DKIM (RSA + Ed25519 + wildcard null selector), DMARC (`p=reject; sp=reject`), DANE TLSA (`2 1 1` + `3 1 1`), MTA-STS, TLS-RPT, CAA restrictions, and local DNSSEC-validating Unbound. |
| **Home Router Firewall** | MikroTik RouterOS 7 enforces default-drop on `input` and `forward`, logs dropped WAN packets (`[FW-DROP-IN]`), has zero inbound port forwards, disables `telnet`/`ftp`/`www-ssl`, and restricts RouterOS `api`/`api-ssl`/`www` strictly to the Home Server (`192.168.10.2/32`). |
| **SSH Hardening** | Key-only authentication on both servers; Home Server SSH moved to non-standard port `222` and unreachable from the public internet. |
| **VPN Isolation** | Downloaders route outbound traffic through `gluetun` with a kill-switch. |
| **Secret Hygiene** | No `.env`, private keys, or credentials are committed to git; `.gitleaks.toml` and GitHub Actions `secret-scan.yml` enforce leak prevention on every push and PR. |

## Deliberate Trade-Offs

- **Trusted Home LAN**: Services on `192.168.10.0/24` are reachable directly on LAN without an extra SSO proxy in front of them; Zero Trust Access gates the internet path.
- **No Public Inbound Home Ports**: Trading direct home-IP ingress for WireGuard + Cloudflare Tunnels adds a small latency hop (~5–15 ms to the regional VPS) in exchange for complete home IP privacy and CGNAT/PPPoE resilience.
- **CCTV Network Hygiene**: Rather than a full VLAN hardware switch rebuild, CCTV devices are grouped via RouterOS `CCTV-Devices` address lists with dedicated DNS steering and zero WAN exposure; live viewing happens privately via Frigate over Tailscale/LAN.
