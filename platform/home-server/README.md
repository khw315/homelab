# Home Server Platform (`ubuntu-server`)

The primary compute and storage node runs **Ubuntu 26.04.1 LTS** bare-metal on an Intel desktop platform with hardware QuickSync transcoding and multi-disk SATA storage.

## Hardware & Storage

| Resource | Specification |
|---|---|
| **CPU** | Intel Core i5-7500 (4 cores @ 3.40 GHz, Intel HD Graphics 630 QuickSync) |
| **Memory** | 11 GiB RAM + 8 GiB Swap |
| **OS Disk** | 1 TB NVMe (`ext4` on `/`) |
| **Data Disks** | 5x SATA drives (`ext4`, `defaults,acl` — see [fstab.example](fstab.example)): `/mnt/data-1` (1.8 TB HDD), `/mnt/data-2` (466 GB HDD), `/mnt/data-3` (932 GB HDD), `/mnt/data-4` (932 GB HDD), `/mnt/cctv` (466 GB SSD) |
| **LAN** | Gigabit Ethernet (`192.168.10.2/24`, SSH hardened on port `222` with key-only auth) |

## Host Services (Outside Docker)

| Service | Unit / Config | Role |
|---|---|---|
| **Docker Engine** | `docker.service` + [docker/daemon.json](docker/daemon.json) | Runs active containers with CoreDNS (`172.22.254.53`) primary DNS, `1.1.1.1`/`1.0.0.1` fallback, and `json-file` log rotation (`10m` × `3`) |
| **Cloudflare Tunnel (`Home-1`)** | [systemd/cloudflared.service.example](systemd/cloudflared.service.example) | Outbound tunnel exposing 23 services (16 behind Cloudflare Access) |
| **WireGuard Client** | `wg0` (`10.60.0.2/32`) | Encrypted site-to-site link to Cloud Edge VPS for high-bandwidth NPM proxying |
| **Tailscale** | `tailscaled.service` (`100.64.0.2`) | Private admin mesh for direct SSH and internal management UIs |
| **Samba** | [samba/smb.conf.example](samba/smb.conf.example) | Local SMB file share (`[s3]`) |
| **Beszel Agent** | [systemd/beszel-agent.service.example](systemd/beszel-agent.service.example) | Host CPU, memory, disk, and read-only SMART telemetry (`CAP_SYS_RAWIO`) |
| **CrowdSec Agent + Bouncer** | [crowdsec/acquis.d/](crowdsec/acquis.d/) | Agent-only log processor (`ssh`, `vaultwarden`, `nginx`, `samba`) + `nftables` bouncer (`input` + `forward`) connected to `vps-edge` LAPI (`10.60.0.1:8085`) over `wg0` |
| **Host Hardening & Audit** | `ufw`, `auditd`, `lynis`, `unattended-upgrades` | UFW (`deny incoming`, allows LAN `192.168.10.0/24`, `wg0`, `tailscale0`), bilingual EN/KR SSH banner + PAM Telegram login alerts, `auditd` command/file auditing, automated security updates, Lynis score `65/100` |

## Operational Host Scripts (`scripts/`)

| Script(s) | Purpose |
|---|---|
| `vnstati-daily.sh`, `vnstati-weekly.sh`, `vnstati-monthly.sh` | Automated vnStat bandwidth graph generation and reporting |
| `check-updates.sh` | Host package update checker and alert dispatcher |
| `qbt-lib.sh`, `Check-HnR.sh`, `Complete-Torrent.sh`, `Toggle-Sequential.sh`, `torrent-added.sh`, `torrent-completed.sh`, `Webhook-Fallback.sh` | qBittorrent lifecycle hooks, hit-and-run checks, and Ntfy notifications |
| `backup-configs.sh` | Lightweight local configuration snapshot helper |
| `mkmediadir.sh` | Bootstraps media directories with SGID (`2775`) + default POSIX ACL inheritance (`mediashare`) |

## Disaster Recovery Scripts

- [backup/backup.sh](backup/backup.sh) — Automated modular backup (`configs`, `postgresql`, `openproject`, or `all`) with Cloudflare R2 upload, 3-generation retention pruning, and Telegram notifications.
- [backup/restore.sh](backup/restore.sh) — Component-aware restore script supporting local `.tar.gz` archives or direct `s3://` URIs from Cloudflare R2 (including single-database PostgreSQL restores).
- [backup/.env.example](backup/.env.example) — Required R2, PostgreSQL, and Telegram environment variables.
