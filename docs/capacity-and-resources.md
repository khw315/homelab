# Capacity & Resource Budgeting

Running **46 active stacks on an 11 GiB bare-metal Home Server** and **a full reverse proxy + DNS + mail stack on a 2 GiB Cloud Edge VPS** requires deliberate memory capping, swap backing, and feature pruning.

---

## Host Resource Envelopes

| Host | CPU | Physical RAM | Swap | Steady-State RAM Used | Disk Layout |
|---|---|---|---|---|---|
| **Home Server** (`ubuntu-server`) | Intel Core i5-7500 (4C @ 3.40 GHz + QuickSync) | 11 GiB | 8 GiB | ~4.6 GiB (42%) + ~6.2 GiB page cache | 1 TB NVMe + 4x SATA (~2.8 TB) |
| **Cloud Edge VPS** (`vps-edge`) | 1 vCPU | 1.9 GiB | 2 GiB | ~971 MiB (50%) | 58 GB `ext4` (29% used) |
| **Home Router** (`home-router`) | Dual-core ARM | 512 MiB | — | ~74 MiB (14%) | 128 MiB flash |

---

## Home Server Container Caps (`stacks/`)

Across the 46 active compose stacks, **22 stacks** declare explicit `mem_limit`, `mem_reservation`, `cpus`, and `pids_limit` guardrails to prevent runaway JavaScript/Python/.NET services from starving databases or media transcoding:

- **Sum of explicit hard caps (`mem_limit`)**: `11.27 GiB` (controlled mild oversubscription)
- **Sum of baseline reservations (`mem_reservation`)**: `3.54 GiB`
- **Log rotation**: Every container uses `max-size: 10m`, `max-file: 3` to cap disk growth on the NVMe root volume.

### Representative Resource Tiers

| Tier | Example Services | `mem_limit` | `mem_reservation` | `cpus` | `pids_limit` |
|---|---|---|---|---|---|
| **Heavy Web / Apps** | `documenso` (`2g`), `gitea` (`1g`), `bazarr` (`1g`) | `1g` – `2g` | `256m` – `512m` | `1.0` | `256` |
| **Arr & Core Backends** | `postgresql`, `meilisearch`, `vaultwarden`, `lidarr`, `maintainerr`, `cleanuparr`, `profilarr`, `cross-seed`, `slskd` | `512m` | `128m` – `256m` | `0.5` | `256` |
| **Medium Utilities** | `seerr` (`400m`), `wizarr` (`250m`), `calendarr` (`150m`), `flaresolverr` (`756m`) | `150m` – `756m` | `64m` – `250m` | `0.5` – `0.8` | `256` – `512` |
| **Ultra-Light Infra** | `ntfy` (`80m`), `coredns` (`64m`), `mailer-relay` (`64m`), `nginx` (`60m`), `vuetorrent-backend` (`50m`) | `50m` – `80m` | `32m` – `50m` | `0.1` – `0.25` | `128` – `256` |
| **Hardware-Accelerated** | `jellyfin`, `frigate` | Uncapped burst | — | QuickSync `/dev/dri` | Host-managed |

---

## Cloud Edge VPS Tuning (2 GiB RAM)

To keep Nginx Proxy Manager, AdGuard Home, Docker Mailserver, Roundcube, MariaDB, Valkey, and Unbound comfortably under 2 GiB RAM:

- **ClamAV disabled** (`ENABLE_CLAMAV=0` in `mailserver.env.example`) — saves ~1.2–1.5 GiB RAM on a 2 GiB VPS while Rspamd handles spam/phishing filtering.
- **Explicit edge caps**: `npm` capped at `768m` / `0.9` CPU / `256` PIDs; `adguardhome` capped at `512m` / `0.75` CPU / `256` PIDs.
- **Swap safety net**: `2 GiB` swap absorbs brief spikes during `docker-mailserver` reloads or Roundcube backup dumps.
