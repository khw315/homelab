# Cloud Edge VPS (`vps-edge`) & Secondary VPS (`vps-secondary`)

The **Cloud Edge VPS (`vps-edge`)** is a lightweight Ubuntu 26.04.1 LTS virtual machine (1 vCPU, 2 GiB RAM, 58 GB disk) that serves as the public ingress point, WireGuard hub, self-hosted email server, and **CrowdSec Central LAPI** for the three-node fleet (`vps-edge`, `home-server`, and `vps-secondary`).

Because the home network sits behind dynamic PPPoE and high-bandwidth media streaming violates Cloudflare's Terms of Service for non-video CDN plans, `vps-edge` terminates public HTTPS traffic and forwards high-bandwidth streams over an encrypted WireGuard tunnel directly to the home server.

## Components (`vps-edge`)

| Component | Path | Ports | Role |
|---|---|---|---|
| **Nginx Proxy Manager** | [npm/compose.yaml](npm/compose.yaml) | `80/tcp`, `443/tcp`, `127.0.0.1:81` | Public HTTPS reverse proxy; admin UI bound to localhost and exposed exclusively through Cloudflare Tunnel (`Home-2`) + Cloudflare Access |
| **Mail Stack** | [../mail/](../mail/) | `25`, `465`, `587`, `993`, `127.0.0.1:8080`, `127.0.0.1:11334` | `docker-mailserver` + `unbound` + `mta-sts` + Roundcube webmail |
| **WireGuard Hub** | [wireguard/wg0.conf.example](wireguard/wg0.conf.example) | `51820/udp` | Encrypted hub (`10.60.0.0/24`) connecting `home-server` (`10.60.0.2`), `vps-secondary` (`10.60.0.7`), and roaming peers |
| **CrowdSec Central LAPI + Bouncer** | [crowdsec/README.md](crowdsec/README.md) | `10.60.0.1:8085` (WG/lo only) | Collaborative IPS (`v1.8.3`), SecOps Console (`PAPI`), ~15k Community Blocklist IPs, `nftables` bouncer (`input` + `forward`), and Telegram ban alerts |
| **Host Hardening** | [hardening/](hardening/) | `<SSH_PORT>/tcp` | Hardened key-only SSH on randomized port with bilingual EN/KR pre-auth banner, PAM Telegram login notifications, UFW + persisted WG NAT, `sysctl`, `auditd`, `lynis` (`71/100`), `unattended-upgrades` |
| **Docker Engine** | [docker/daemon.json](docker/daemon.json) | Local daemon | Configured with `json-file` log rotation (`10m` × `3`) |
| **Cloudflare Tunnel (`Home-2`)** | [systemd/cloudflared.service.example](systemd/cloudflared.service.example) | Outbound only | Exposes localhost-only admin UIs (`npm`, `rspamd`) behind Cloudflare Zero Trust Access |
| **Beszel Agent & Portainer Edge** | [systemd/beszel-agent.service.example](systemd/beszel-agent.service.example) / [portainer-edge/](portainer-edge/) | Outbound only | System telemetry (port `45876` blocked publicly by UFW) and remote container management |

## Secondary VPS (`vps-secondary`) & Active-Active Load Balancing

See [lb/README.md](lb/README.md) for the full Active-Active Load Balancing architecture (`*.example.org` & `*.example.com` wildcard dual-`A` DNS, 6-hour NPM + wildcard SSL sync over `wg-lapi`, direct `wg-vps2` tunnel to `home-server`, `Home-3` Cloudflare Tunnel exposing `npm2.example.com` behind Zero Trust Access, 60-second auto-failover healthcheck, and 1-command rollback).


`vps-secondary` (`198.51.100.20`, Ubuntu 26.04.1 LTS, 4 GiB RAM) runs its own local WireGuard server (`wg0`) and joins the `vps-edge` WireGuard hub via a dedicated split-tunnel interface ([wireguard/wg-lapi.conf.example](wireguard/wg-lapi.conf.example), `10.60.0.7/24`, `AllowedIPs = 10.60.0.0/24`) so its **CrowdSec Agent** and **`nftables` Bouncer** communicate exclusively over encrypted WireGuard without altering its default route or public SSH (`<SSH_PORT>/tcp`). It shares the same host hardening baseline (`ufw`, `sysctl`, `auditd`, bilingual EN/KR SSH banner, Telegram login alerts, `unattended-upgrades`, Lynis score `70/100`).

## Security Posture

- **Zero public admin or LAPI ports**: NPM (`:81`), Roundcube (`:8080`), Rspamd (`:11334`), and CrowdSec Central LAPI (`:8085`) are never reachable from the public internet; Beszel Agent (`45876/tcp`) is dropped at UFW while operating outbound via WebSocket.
- **Unified 3-Node CrowdSec Remediation**: Alerts from `vps-edge` (SSH, NPM, Postfix/Dovecot), `home-server` (SSH, Vaultwarden, Nginx), and `vps-secondary` (SSH) converge on Central LAPI and propagate bans to all three `nftables` bouncers (`input` + `forward`) within 10 seconds.
- **Decommissioned Services**: AdGuard Home and Fail2Ban have been archived under [../../legacy/vps/](../../legacy/vps/).
