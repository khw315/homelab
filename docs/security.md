# Security Model

Security is enforced in layers across Cloudflare Edge, the three-node CrowdSec fleet (`vps-edge`, `home-server`, `vps-secondary`), the MikroTik gateway, and host-level OS hardening.

## Defense-in-Depth Layers

![Defense-in-Depth Security Layers](diagrams/svg/security-layers.svg)

> Editorial HTML version: [diagrams/editorial/security-layers.html](diagrams/editorial/security-layers.html)

| Layer | Controls |
|---|---|
| **Edge Identity (Cloudflare Access)** | Administrative and media-automation web UIs require Cloudflare Zero Trust Access authentication (`24h` session) before traffic ever enters `cloudflared`. |
| **Multi-Server IPS (CrowdSec `v1.8.3`)** | Central LAPI on `vps-edge` (`10.60.0.1:8085`, restricted to `lo` & WireGuard `wg0`) connected to CrowdSec SecOps Console (`PAPI`, ~15k Community Blocklist IPs) and Telegram alerts. Agents on `vps-edge`, `home-server` (`10.60.0.2`), and `vps-secondary` (`10.60.0.7` via `wg-lapi`) monitor SSH, NPM, Postfix/Dovecot, Vaultwarden, and Nginx, syncing bans to all three `nftables` bouncers (`input` + `forward` hooks) within 10 seconds. |
| **Host Firewalls (`ufw`)** | Enforced on all three Linux nodes (`deny incoming`, `allow outgoing`, `allow routed`) with persisted WireGuard NAT in `/etc/ufw/before.rules`. Public Beszel Agent (`45876/tcp`) and CrowdSec LAPI (`8085/tcp`) are blocked on public interfaces. |
| **SSH Hardening & Login Alerting** | Key-only authentication (`PermitRootLogin no`, `PasswordAuthentication no`, `MaxAuthTries 3`, `LogLevel VERBOSE`), randomized SSH ports on both VPS nodes, port `222` on Home Server, bilingual **English + Korean** pre-auth warning banner (`/etc/issue.net`), and real-time **Telegram login notifications** via PAM (`pam_exec`). |
| **Kernel, Audit & Compliance** | Hardened `sysctl` (`tcp_syncookies=1`, `kptr_restrict=2`, `dmesg_restrict=1`, `suid_dumpable=0`, `unprivileged_bpf_disabled=1`), **`auditd`** logging interactive/root `execve` commands and sensitive config writes, **`unattended-upgrades`**, and scheduled **`lynis`** audits (Hardening Index: `vps-edge` **71**, `vps-secondary` **70**, `home-server` **65**). |
| **VPS Admin Isolation** | NPM (`127.0.0.1:81`), Roundcube (`127.0.0.1:8080`), and Rspamd (`127.0.0.1:11334`) are never exposed on `0.0.0.0`. |
| **Email Authentication** | Full modern stack: SPF (`-all`), dual DKIM (RSA + Ed25519 + wildcard null selector), DMARC (`p=reject; sp=reject`), DANE TLSA (`2 1 1` + `3 1 1`), MTA-STS, TLS-RPT, CAA restrictions, and local DNSSEC-validating Unbound. |
| **Home Router Firewall** | MikroTik RouterOS 7 enforces default-drop on `input` and `forward`, logs dropped WAN packets (`[FW-DROP-IN]`), has zero inbound port forwards, disables `telnet`/`ftp`/`www-ssl`, and restricts RouterOS `api`/`api-ssl`/`www` strictly to the Home Server (`192.168.10.2/32`). |
| **VPN Isolation** | Downloaders route outbound traffic through `gluetun` with a kill-switch. |
| **Secret Hygiene** | No `.env`, private keys, or credentials are committed to git; `.gitleaks.toml` and GitHub Actions `secret-scan.yml` enforce leak prevention on every push and PR. |

## Deliberate Trade-Offs

- **Trusted Home LAN**: Services on `192.168.10.0/24` are reachable directly on LAN (permitted by Home Server UFW) without an extra SSO proxy in front of them; Zero Trust Access gates the internet path.
- **No Public Inbound Home Ports**: Trading direct home-IP ingress for WireGuard + Cloudflare Tunnels adds a small latency hop (~5–15 ms to the regional VPS) in exchange for complete home IP privacy and CGNAT/PPPoE resilience.
- **Encrypted Split-Tunnel for `vps-secondary` LAPI**: Rather than exposing CrowdSec LAPI `:8085` on the public internet, `vps-secondary` joins `vps-edge` via a split-tunnel WireGuard interface (`wg-lapi`, `AllowedIPs = 10.60.0.0/24`), keeping its own public SSH and local `wg0` routing untouched.
- **CCTV Network Hygiene**: Rather than a full VLAN hardware switch rebuild, CCTV devices are grouped via RouterOS `CCTV-Devices` address lists with dedicated DNS steering and zero WAN exposure; live viewing happens privately via Frigate over Tailscale/LAN.
