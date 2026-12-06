# Operational Runbooks

Repeatable procedures for day-2 operations, secret rotation, disaster recovery drills, and keeping this public mirror synchronized with production.

---

## 1. Adding a New Service

1. **Create the stack folder**:
   - Add `stacks/<service>/compose.yaml` attaching to the external `homelab` Docker bridge network.
   - Add `stacks/<service>/.env.example` containing keys only (never commit real secrets).
2. **Choose the exposure tier**:
   - **High-bandwidth (Tier 1)**: Create an unproxied (DNS-only) `A` record pointing to `198.51.100.10`, then add a Proxy Host in Nginx Proxy Manager targeting `http://10.60.0.2:<port>` over WireGuard.
   - **Low-bandwidth / Admin UI (Tier 2)**: Add a public hostname route in Cloudflare Tunnel `Home-1` pointing to `http://localhost:<port>`. If it is an administrative or automation UI, create a Cloudflare Zero Trust Access self-hosted application (`24h` session) for that hostname.
   - **Private-only (Tier 3)**: Keep the port bound to LAN/Tailscale without creating any public DNS or tunnel route.
3. **Update documentation**:
   - Add the service to `README.md` (Service Matrix), `infrastructure/cloudflare/tunnels.md` (if tunneled), and regenerate `INDEX.md`.

---

## 2. Secret Rotation Checklist

| Secret | Location | Rotation Procedure |
|---|---|---|
| **ntfy VAPID Keys** | `stacks/ntfy/config/server.yml` | Run `docker exec ntfy ntfy webpush keys`, update `web-push-public-key` and `web-push-private-key`, restart `ntfy`, and re-subscribe browser push clients. |
| **WireGuard Keys** | VPS `/etc/wireguard/wg0.conf` & Home Server `wg0.conf` | Generate new keypair (`wg genkey \| tee priv \| wg pubkey > pub`), update peer public key on the opposite end, reload with `wg syncconf wg0 <(wg-quick strip wg0)`. |
| **Cloudflare R2 API Keys** | Home Server `.env` (`R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`) | Create a new scoped R2 API token in Cloudflare Dashboard, update `.env`, test with `./backup.sh configs`, then revoke the old token. |
| **Beszel Agent Token / Key** | `/etc/systemd/system/beszel-agent.service` | Regenerate token in Beszel Hub, update `Environment="TOKEN=..."`, run `systemctl daemon-reload && systemctl restart beszel-agent`. |
| **MikroTik RouterOS API User** | RouterOS `/user` & `stacks/mikrotik-telegram-bot/.env` | Update password for `router-bot` in RouterOS, update `.env`, and recreate `mikrotik-telegram-bot`. |

---

## 3. PostgreSQL Disaster Recovery Drill (from Cloudflare R2)

Periodically verify backups by restoring into a scratch database or staging container:

```bash
# 1. List available PostgreSQL backups in Cloudflare R2
aws s3 ls "s3://${R2_BUCKET}/backups/postgresql/" \
  --endpoint-url "${R2_ENDPOINT_URL}"

# 2. Restore a single database directly from R2
./platform/home-server/backup/restore.sh \
  "s3://${R2_BUCKET}/backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz" \
  gitea

# 3. Full cluster restore (all databases)
./platform/home-server/backup/restore.sh \
  "s3://${R2_BUCKET}/backups/postgresql/postgresql_backup_YYYYMMDD_HHMMSS.tar.gz"
```

For the VPS mailserver, verify archive integrity with:

```bash
./infrastructure/mail/scripts/verify-mailserver-backup.sh
```

---

## 4. Syncing Updates from the Private Docker Repository

1. Pull the latest changes in the private `docker` repo and copy updated compose/config files into the matching `stacks/<name>/` (or `legacy/stacks/<name>/`) folder.
2. Replace all real domains (`example.com` / `example.org`), public IPs (`198.51.100.10`), LAN/WireGuard/Tailscale IPs, usernames, and secrets with `${VAR}` or `<PLACEHOLDER>` values.
3. Update `.env.example` if new environment variables were introduced.
4. Commit as atomic conventional commits and push to `main`; confirm both GitHub Actions workflows (`Secret Scan` and `Validate Repository`) pass green.
