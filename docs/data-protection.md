# Data Protection & Disaster Recovery

Critical state is backed up across two independent automated pipelines: the **Home Server → Cloudflare R2** suite and the **Cloud Edge VPS Mailserver** backup & verification scripts.

## Home Server Backups (`platform/home-server/backup/`)

![Backup and Disaster Recovery Pipeline](diagrams/svg/backup-dr-flow.svg)

> Editorial HTML version: [diagrams/editorial/backup-dr-flow.html](diagrams/editorial/backup-dr-flow.html)

Managed by [`backup.sh`](../platform/home-server/backup/backup.sh) and [`restore.sh`](../platform/home-server/backup/restore.sh):

| Component | Scope | Destination | Retention |
|---|---|---|---|
| `configs` | Compose manifests, service configs, and `.env` | Local `backups/configs/` + `s3://<R2_BUCKET>/backups/configs/` | 3 latest generations |
| `postgresql` | Full PostgreSQL cluster dump (`pg_dumpall`) + individual DB dumps | Local `backups/postgresql/` + `s3://<R2_BUCKET>/backups/postgresql/` | 3 latest generations |
| `openproject` | OpenProject PostgreSQL DB, `opdata` assets, and configs | Local `backups/openproject/` + `s3://<R2_BUCKET>/backups/openproject/` | 3 latest generations |

- **Notifications**: Real-time start, completion, archive size, and error alerts are sent via Telegram Bot API.
- **Restore**: `./restore.sh` auto-detects component type from the archive and supports both local `.tar.gz` paths and direct `s3://` Cloudflare R2 URIs, including single-database PostgreSQL restores (`./restore.sh <archive> <db_name>`).

## VPS Mailserver Backups (`infrastructure/mail/scripts/`)

- [`backup-mailserver.sh`](../infrastructure/mail/scripts/backup-mailserver.sh) snapshots `docker-mailserver` maildirs, config, DKIM keys, and the Roundcube MariaDB database.
- [`verify-mailserver-backup.sh`](../infrastructure/mail/scripts/verify-mailserver-backup.sh) validates archive readability and integrity after backup creation.
- [`health-watchdog.sh`](../infrastructure/mail/scripts/health-watchdog.sh) continuously checks mail stack container health.

## What Is Not Covered Yet

- **Bulk Media Libraries** (`/mnt/data-2`, `/mnt/data-3`, `/mnt/data-4`): Intentionally excluded from off-site R2 backups due to multi-terabyte volume; media is reproducible via the Arr suite (`Sonarr`/`Radarr`/`Lidarr`).
- **Filesystem Snapshots**: The Home Server currently uses standard `ext4` mounts rather than ZFS/Btrfs copy-on-write snapshots; migrating data disks to a snapshot-capable filesystem or adding a dedicated local backup NAS is a future roadmap item.
