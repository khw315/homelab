# Production Lessons Learned

Real-world operational gotchas encountered while running this homelab—and the concrete fixes kept in production.

---

## 1. Fail2Ban on Docker Hosts Must Target `DOCKER-USER`, Not `INPUT`

Docker inserts its own `DOCKER` iptables rules before the host `INPUT` chain for published ports (`80`, `443`). Standard Fail2Ban jails using `chain = INPUT` silently fail to block attackers hitting Nginx Proxy Manager.

- **Fix**: Explicitly set `chain = DOCKER-USER` in [`infrastructure/vps/fail2ban/npm.local`](../infrastructure/vps/fail2ban/npm.local) for both `npm-abuse` and `npm-default-scan`.

---

## 2. Shared Media Across Multiple `ext4` Disks Requires `defaults,acl` + SGID `2775`

With 4 separate SATA `ext4` disks (`/mnt/data` through `/mnt/data-4`) shared across Jellyfin, Navidrome, Lidarr, Bazarr, `slskd`, and downloaders, standard Unix permissions (`chmod 775`) break whenever a container writes a new subdirectory with a restrictive `umask`.

- **Fix**: Mount all data drives with `defaults,acl` ([`platform/home-server/fstab.example`](../platform/home-server/fstab.example)) and bootstrap every media root with [`platform/home-server/scripts/mkmediadir.sh`](../platform/home-server/scripts/mkmediadir.sh) (`chmod 2775` SGID + `setfacl -d -m g:mediashare:rwx`).

---

## 3. Mount Directories, Not Single Files, for Editable Configs & Scripts

Bind-mounting a single file (e.g., `./configs/soularr/config.ini:/data/config.ini` or a single `on-complete.sh` script) causes **stale inodes** inside the container whenever an editor or `git pull` atomically replaces the file on the host.

- **Fix**: Mount the parent directory (`./config:/data`) instead of individual files so container processes always see updated files without recreating the container.

---

## 4. Native Lidarr `pr-plugins` (Tubifarry) Beats Sidecar Bridges

Running `soularr` as a separate Python polling bridge between Lidarr and `slskd` added extra configuration drift, logging mounts, and another container to monitor.

- **Fix**: Switched Lidarr to `ghcr.io/hotio/lidarr:pr-plugins` with native Tubifarry `slskd` integration, routed `slskd` directly through `gluetun` (`network_mode: "service:gluetun"`), enabled `ND_SCANNER_PURGEMISSING=full` on Navidrome, and retired `soularr` to `legacy/stacks/soularr/`.

---

## 5. Sizing a Self-Hosted Mail Stack on a 2 GiB VPS

Enabling ClamAV inside `docker-mailserver` immediately consumes 1.2–1.5 GiB RAM—pushing a 2 GiB VPS that also runs Nginx Proxy Manager, AdGuard Home, MariaDB, Valkey, and Roundcube into OOM thrashing. Meanwhile, using public DNS resolvers (`1.1.1.1`/`8.8.8.8`) triggers DNSBL/RBL rate limits in Rspamd.

- **Fix**: Set `ENABLE_CLAMAV=0` (relying on Rspamd + strict SPF/DKIM/DMARC/DANE), deploy a tiny local DNSSEC-validating `unbound` container (`mailserver-unbound`) dedicated to Rspamd/Postfix lookups, and keep 2 GiB swap as a safety net.

---

## 6. Isolate CCTV DNS Queries from Homelab AdGuard Home

IP cameras generate constant noisy connectivity probes and sometimes break cloud/NTP sync when ad-blocking filter lists block vendor telemetry domains.

- **Fix**: Keep cameras in MikroTik's `CCTV-Devices` address list with `dst-nat` rules steering TCP/UDP port `53` directly to ISP DNS ([`infrastructure/mikrotik/router-config.rsc`](../infrastructure/mikrotik/router-config.rsc)), keeping AdGuard Home logs clean while preventing WAN exposure.
