# Architecture

The homelab spans three physical/virtual nodes coordinated through Cloudflare Edge: a **MikroTik RouterOS 7** gateway at home, a **bare-metal Ubuntu 26.04 LTS Home Server** running 49 active Docker containers, and a **Cloud Edge VPS** terminating public high-bandwidth HTTPS, DNS-over-TLS/HTTPS, and self-hosted email.

## Nodes

| Node | Role | OS / Firmware | Hardware | Network Addresses |
|---|---|---|---|---|
| **Home Router** (`home-router`) | PPPoE WAN, NAT, DHCP, DoH, BTH VPN, Firewall | MikroTik RouterOS 7.25.2 | Dual-core ARM, 512 MB RAM | LAN `192.168.10.1/24`, BTH `10.99.0.1/24`, Modem `192.168.180.2/24` |
| **Home Server** (`ubuntu-server`) | Primary compute, media, Arr suite, smart home, dev/productivity | Ubuntu 26.04.1 LTS | Intel Core i5-7500 (4C + QuickSync), 11 GiB RAM, 1 TB NVMe + 5x SATA (~4.6 TB) | LAN `192.168.10.2/24`, WG `10.60.0.2/32`, Tailscale `100.64.0.2` |
| **Cloud Edge VPS** (`vps-edge`) | Public HTTPS reverse proxy, WireGuard hub, CrowdSec Central LAPI, Mail stack | Ubuntu 26.04.1 LTS | 1 vCPU, 2 GiB RAM, 58 GB disk | Public `198.51.100.10`, WG `10.60.0.1/24` |
| **Secondary VPS** (`vps-secondary`) | Independent WireGuard node + CrowdSec Agent/Bouncer via `wg-lapi` | Ubuntu 26.04.1 LTS | 4 GiB RAM, 19 GB disk | Public `198.51.100.20`, `wg-lapi` `10.60.0.7/24` |

## Topology

![Homelab Multi-Tier Topology](diagrams/svg/homelab-topology.svg)

> Open the interactive pan/zoom Archify viewer locally: [diagrams/interactive/homelab-architecture.html](diagrams/interactive/homelab-architecture.html) · Editorial HTML: [diagrams/editorial/homelab-topology.html](diagrams/editorial/homelab-topology.html)

```mermaid
flowchart TD
    Internet["Internet / Clients"]

    subgraph CF["Cloudflare Edge"]
        CFDNS["DNS + DNSSEC"]
        CFZT["Zero Trust Access (19 Admin Apps)"]
        T1["Tunnel: Home-1"]
        T2["Tunnel: Home-2"]
        R2["R2 Object Storage"]
    end

    subgraph VPS["Cloud Edge VPS (198.51.100.10)"]
        NPM["Nginx Proxy Manager (80/443)"]
        Mail["Docker Mailserver + Unbound + MTA-STS + Roundcube"]
        CS["CrowdSec Central LAPI (:8085 via WG) + nftables Bouncer"]
        WG1["WireGuard Hub (10.60.0.1/24)"]
    end

    subgraph Home["Home Network (192.168.10.0/24)"]
        Router["MikroTik RouterOS 7 (192.168.10.1)\nPPPoE + Default-Drop FW + DoH + BTH VPN"]
        subgraph Server["Home Server (192.168.10.2)"]
            WG2["WireGuard Client (10.60.0.2)"]
            TS["Tailscale (100.64.0.2)"]
            Docker["Docker Engine (47 Active Stacks)"]
            Backup["R2 Backup & Restore Pipeline"]
        end
    end

    Internet -->|"HTTPS (High-BW) & SMTP/IMAPS & DoT"| VPS
    Internet -->|"HTTPS (Low-BW & Admin)"| CFDNS
    CFDNS --> CFZT
    CFZT --> T1
    CFZT --> T2
    T2 -->|"Admin UIs (NPM, AGH, Rspamd)"| VPS
    T1 -->|"23 Services"| Server
    NPM -->|"WireGuard Backhaul"| WG1
    WG1 <-->|"UDP 51820"| WG2
    Router -->|"DoH"| AGH
    Router --- Server
    Backup -->|"3-Gen Archives"| R2
```

## Storage Layout (Home Server)

| Mount | Device | Capacity | Filesystem | Purpose |
|---|---|---|---|---|
| `/` | NVMe SSD | 953 GB | `ext4` | OS, Docker engine, container volumes, databases, configs |
| `/mnt/data-1` | SATA HDD | 1.8 TB | `ext4` | Primary media library storage |
| `/mnt/data-2` | SATA HDD | 466 GB | `ext4` | Media library / working storage |
| `/mnt/data-3` | SATA HDD | 932 GB | `ext4` | Media library storage |
| `/mnt/data-4` | SATA HDD | 932 GB | `ext4` | Secondary media / archive storage |
| `/mnt/cctv` | SATA SSD | 466 GB | `ext4` | Dedicated Frigate CCTV recordings (WD Blue SA510) |

## Design Principles

1. **Zero inbound ports on the home router.** All public ingress reaches the home server either through outbound Cloudflare Tunnels (`Home-1`) or an outbound WireGuard tunnel (`wg0`) initiated to the Cloud Edge VPS.
2. **Traffic-class separation.** High-bandwidth media and Git traffic bypasses Cloudflare proxy via the VPS reverse proxy; low-bandwidth web apps and admin UIs sit behind Cloudflare Tunnel + Zero Trust Access.
3. **Localhost-only admin interfaces on the VPS.** NPM (`:81`), Roundcube (`:8080`), and Rspamd (`:11334`) are never bound to the public interface; NPM and Rspamd are reachable exclusively via Cloudflare Tunnel `Home-2` with Access authentication, while CrowdSec LAPI (`:8085`) is restricted to `lo` and WireGuard `wg0`.
