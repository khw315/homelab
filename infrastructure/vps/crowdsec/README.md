# CrowdSec Multi-Server Fleet (`vps-edge` Central LAPI)

CrowdSec replaces the legacy Fail2Ban setup with a collaborative, multi-server Intrusion Prevention System (IPS) spanning three Ubuntu 26.04.1 LTS nodes:

| Node | Role | LAPI Transport | Bouncer (`nftables`) | Monitored Logs |
|---|---|---|---|---|
| **`vps-edge`** (`10.60.0.1`) | Central LAPI (`:8085`) + Console (`SECOPS` / PAPI) + Telegram Alerts | Localhost (`127.0.0.1:8085`) | `vps-bouncer` (`input` + `forward`) | SSH (`auth.log`), Nginx Proxy Manager, Mailserver (`postfix`/`dovecot`) |
| **`home-server`** (`10.60.0.2`) | Agent-only (`api.server.enable: false`) | WireGuard `wg0` (`10.60.0.1:8085`) | `homelab-bouncer` (`input` + `forward`) | SSH, Docker (`vaultwarden`, `nginx`), Samba |
| **`vps-secondary`** (`10.60.0.7`) | Agent-only (`api.server.enable: false`) | Split-tunnel WireGuard `wg-lapi` (`10.60.0.1:8085`) | `vps2-bouncer` (`input` + `forward`) | SSH (`auth.log`), Linux syslog |

## Key Design Decisions

- **Port `8085` for Central LAPI**: Avoids conflict with Roundcube bound to `127.0.0.1:8080` on `vps-edge`. UFW permits `8085/tcp` strictly on `lo` and `wg0` — never exposed on the public interface (`eth0`).
- **Dual-hook `nftables` Bouncers (`input` + `forward`)**: Ensures banned IPs are dropped both for host services (SSH, WireGuard) and for Docker-published containers (NPM, Mailserver, PgBouncer, Vaultwarden).
- **APT Pinning on Ubuntu 26.04**: `/etc/apt/preferences.d/crowdsec` pins `origin packagecloud.io` at priority `600` so CrowdSec `v1.8.3` and `crowdsec-firewall-bouncer-nftables` `v0.0.38` are installed instead of the older Ubuntu ESM `1.4.6` package.
- **Unified Alerting**: The `http_default` notification plugin on Central LAPI forwards bans from all three nodes to Telegram with IP, scenario, source machine, duration, and CrowdSec CTI link.
