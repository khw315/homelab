# Cloud Edge VPS (`vps-edge`)

The Cloud Edge VPS is a lightweight Ubuntu 26.04.1 LTS virtual machine (1 vCPU, 2 GiB RAM, 58 GB disk) that serves as the public ingress point, WireGuard hub, private DNS resolver, and self-hosted email server.

Because the home network sits behind dynamic PPPoE and high-bandwidth media streaming violates Cloudflare's Terms of Service for non-video CDN plans, the VPS terminates public HTTPS traffic and forwards high-bandwidth streams over an encrypted WireGuard tunnel directly to the home server.

## Components

| Component | Path | Ports | Role |
|---|---|---|---|
| **Nginx Proxy Manager** | [npm/compose.yaml](npm/compose.yaml) | `80/tcp`, `443/tcp`, `127.0.0.1:81` | Public HTTPS reverse proxy; admin UI bound to localhost and exposed exclusively through Cloudflare Tunnel (`Home-2`) + Cloudflare Access |
| **AdGuard Home** | [adguardhome/compose.yaml](adguardhome/compose.yaml) | `853/tcp+udp`, `10.60.0.1:53`, `127.0.0.1:3000` | Public DNS-over-TLS (DoT), DoH (via NPM), and internal WireGuard DNS resolver; admin UI bound to loopback/WireGuard and gated by Cloudflare Access |
| **Mail Stack** | [../mail/](../mail/) | `25`, `465`, `587`, `993`, `127.0.0.1:8080`, `127.0.0.1:11334` | `docker-mailserver` + `unbound` + `mta-sts` + Roundcube webmail |
| **WireGuard Hub** | [wireguard/wg0.conf.example](wireguard/wg0.conf.example) | `51820/udp` | Site-to-site tunnel (`10.60.0.0/24`) connecting the home server (`10.60.0.2`) and roaming peers |
| **Fail2Ban** | [fail2ban/npm.local](fail2ban/npm.local) + [fail2ban/filter.d/](fail2ban/filter.d/) | Host daemon | Bans HTTP abuse and scanner traffic directly in the `DOCKER-USER` iptables chain, plus SSH brute-force protection |
| **Cloudflare Tunnel (`Home-2`)** | [systemd/cloudflared.service.example](systemd/cloudflared.service.example) | Outbound only | Exposes localhost-only admin UIs (`npm`, `agh-admin`, `rspamd`) behind Cloudflare Zero Trust Access |
| **Beszel Agent & Portainer Edge** | [systemd/beszel-agent.service.example](systemd/beszel-agent.service.example) / [portainer-edge/](portainer-edge/) | Outbound only | System telemetry and remote container management |

## Security Posture

- **Zero public admin ports**: NPM (`:81`), AdGuard Home UI (`:3000`), Roundcube (`:8080` proxied via HTTPS), and Rspamd (`:11334`) bind exclusively to `127.0.0.1` or `10.60.0.1`.
- **Automated ACME renewals**: AdGuard Home DoT certificates are renewed via `lego` ([renew-agh-certs.sh](adguardhome/renew-agh-certs.sh)).
- **Escalating Fail2Ban jails**: Scanner hits on NPM's default/fallback host and abuse patterns on proxy hosts trigger escalating bans (1h → 24h max) at the `DOCKER-USER` chain while exempting RFC 1918 and loopback ranges.
