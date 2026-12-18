# Zero-to-Production Bootstrap Guide

Ordered *cold-start* rebuild procedures for recovering either the **Home Server** or **Cloud Edge VPS** from scratch.

> Interactive workflow viewer (Archify): [diagrams/interactive/bootstrap-workflow.html](diagrams/interactive/bootstrap-workflow.html)

---

## Part A: Home Server (`ubuntu-server`) Rebuild

### 1. Base OS & SSH Hardening
1. Install **Ubuntu 26.04 LTS** on the NVMe root disk.
2. Create the `homelab` user with sudo privileges, deploy SSH public keys, disable password authentication, and move `sshd` to port `222`.

### 2. Storage Mounts & POSIX ACLs
1. Identify the 4 SATA data disk UUIDs with `blkid`.
2. Configure `/etc/fstab` using [`platform/home-server/fstab.example`](../platform/home-server/fstab.example) with `defaults,acl` on `/mnt/data` through `/mnt/data-4`, then run `sudo mount -a`.
3. Create the shared `mediashare` group and bootstrap media/download directories using [`platform/home-server/scripts/mkmediadir.sh`](../platform/home-server/scripts/mkmediadir.sh) (`2775` SGID + default ACL inheritance).

### 3. Docker Engine & Internal DNS
1. Install Docker Engine + Compose V2 plugin.
2. Copy [`platform/home-server/docker/daemon.json`](../platform/home-server/docker/daemon.json) to `/etc/docker/daemon.json` and restart Docker.
3. Create the shared external bridge network:
   ```bash
   docker network create --driver bridge homelab
   ```

### 4. Tunnels & Out-of-Band Access
1. Configure WireGuard client (`wg0` → `10.60.0.2/32`) pointing to `wg.example.com:51820`.
2. Join **Tailscale** (`tailscale up`) for private admin access.
3. Install `cloudflared` using [`platform/home-server/systemd/cloudflared.service.example`](../platform/home-server/systemd/cloudflared.service.example) with the `Home-1` tunnel token.
4. Install `beszel-agent` using [`platform/home-server/systemd/beszel-agent.service.example`](../platform/home-server/systemd/beszel-agent.service.example).

### 5. Restore Data & Bring Up Stacks in Dependency Order
1. Populate `.env` with R2 credentials and restore configs + PostgreSQL from Cloudflare R2:
   ```bash
   ./platform/home-server/backup/restore.sh s3://backup/backups/configs/<latest>.tar.gz
   ```
2. **Start Tier 0 Data Stores first**: `postgresql`, `timescale`, `redis`, `meilisearch`, `coredns`, `mqtt`, `gluetun`.
3. Restore the PostgreSQL cluster dump once `postgresql` is healthy:
   ```bash
   ./platform/home-server/backup/restore.sh s3://backup/backups/postgresql/<latest>.tar.gz
   ```
4. **Start Tier 1 / Tier 2 / Tier 3 Application Stacks**: media (`jellyfin`, `navidrome`), Arr suite, smart home (`home-assistant`, `frigate`), productivity (`gitea`, `vaultwarden`, `documenso`, `openproject`), and ops (`homarr`, `portainer`, `beszel`, `ntfy`).

---

## Part B: Cloud Edge VPS (`vps-edge`) Rebuild

1. Provision an **Ubuntu 26.04 LTS** VPS (1 vCPU, 2 GiB RAM, 58 GB disk) and verify DNS `A` records point to its public IP.
2. Enable 2 GiB swap, harden SSH (key-only), and configure the WireGuard hub (`wg0` `10.60.0.1/24`, UDP `51820`) from [`infrastructure/vps/wireguard/wg0.conf.example`](../infrastructure/vps/wireguard/wg0.conf.example).
3. Apply host hardening ([`infrastructure/vps/hardening/`](../infrastructure/vps/hardening/)): SSH randomized port + bilingual EN/KR banner + PAM Telegram alerts, UFW + persisted WG NAT, `sysctl`, `auditd`, `lynis`, and `unattended-upgrades`, then install CrowdSec Central LAPI + `nftables` Bouncer ([`infrastructure/vps/crowdsec/`](../infrastructure/vps/crowdsec/)).
4. Install `cloudflared` (`Home-2`) from [`infrastructure/vps/systemd/cloudflared.service.example`](../infrastructure/vps/systemd/cloudflared.service.example) and `beszel-agent`.
5. Bring up the VPS Docker stacks:
   - `infrastructure/vps/npm/` (ports `80`/`443`, admin `127.0.0.1:81`)
   - `infrastructure/mail/` (restore maildirs/DKIM/Roundcube DB backup, run `verify-mailserver-backup.sh` and `health-watchdog.sh`)
   - `infrastructure/vps/portainer-edge/`
