# Cloudflare R2 Object Storage

Cloudflare R2 serves as the S3-compatible off-site backup target (zero egress fees) for the Home Server's automated disaster-recovery pipeline.

## Bucket Layout

- **`backup` bucket** (primary off-site DR storage):
  - `s3://backup/backups/configs/configs_backup_YYYYMMDD_HHMMSS.tar.gz`
  - `s3://backup/backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz`
  - `s3://backup/backups/openproject/openproject_backup_YYYYMMDD_HHMMSS.tar.gz`
- **`homelab` bucket**: Secondary object storage bucket for general artifacts and assets.

## Retention & Automation

- Managed by [`platform/home-server/backup/backup.sh`](../../platform/home-server/backup/backup.sh) using AWS CLI (`--endpoint-url https://<CF_ACCOUNT_ID>.r2.cloudflarestorage.com`).
- Each backup component independently retains the **3 latest archives** both locally and in R2, automatically pruning older generations after successful upload.
- Real-time success/failure notifications are dispatched via Telegram Bot API.
