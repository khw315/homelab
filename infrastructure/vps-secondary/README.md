# Secondary VPS (`vps-secondary`)

Ubuntu 26.04.1 LTS (4 GiB RAM, 19 GB disk) node acting as the **Active-Active Load Balancing partner** to `vps-edge` and a **CrowdSec Agent + `nftables` Bouncer** member.

## Mirrored Components

- **Nginx Proxy Manager**: [npm/compose.yaml](npm/compose.yaml) (auto-synced every 6h from `vps-edge` over `wg-lapi`, admin UI exposed via Cloudflare Tunnel `Home-3` behind Access)
- **CrowdSec Agent + Bouncer**: [crowdsec/](crowdsec/) (connected to Central LAPI `10.60.0.1:8085` over `wg-lapi`)
- **WireGuard**: [wireguard/wg0.conf.example](wireguard/wg0.conf.example) (port forwarding `52311`/`50300`), [wireguard/wg-lapi.conf.example](wireguard/wg-lapi.conf.example), [wireguard/homelab.conf.example](wireguard/homelab.conf.example) (`Table = off`, `table 201`)
- **Host Hardening**: [hardening/](hardening/) (SSH `<SSH_PORT>`, bilingual EN/KR banner, PAM Telegram login notify, UFW, `sysctl`, `auditd`, `lynis` `70/100`, `unattended-upgrades`)
- **Telemetry**: [systemd/beszel-agent.service.example](systemd/beszel-agent.service.example) (outbound WebSocket directly to `http://10.60.0.2:8090/` over `wg-lapi`)
