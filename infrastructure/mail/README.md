# Self-Hosted Mail Infrastructure

Self-hosted email stack running on the Cloud Edge VPS (`vps-edge`) using [`docker-mailserver`](https://docker-mailserver.github.io/docker-mailserver/) paired with a dedicated recursive DNS resolver (`unbound`), an `mta-sts` policy endpoint, and Roundcube webmail backed by MariaDB and Valkey.

## Components

![Self-Hosted Mailserver Architecture](../../docs/diagrams/svg/mail-architecture.svg)

> Editorial HTML version: [docs/diagrams/editorial/mail-architecture.html](../../docs/diagrams/editorial/mail-architecture.html)

| Service | Image | Exposed Ports | Role |
|---|---|---|---|
| **mailserver** | `ghcr.io/docker-mailserver/docker-mailserver:17.0.0` | `25`, `465`, `587`, `993`, `127.0.0.1:11334` | SMTP, SMTPS, Submission, IMAPS, Rspamd |
| **mailserver-unbound** | `mvance/unbound:1.22.0` | Internal `53` | Local DNSSEC-validating recursive resolver for RBL/DANE checks |
| **mailserver-mta-sts** | `nginx:1.27-alpine` | Internal `80` (proxied via NPM) | Serves `/.well-known/mta-sts.txt` over HTTPS |
| **roundcube** | `roundcube/roundcubemail:1.7.7-apache` | `127.0.0.1:8080` (proxied via NPM) | Webmail client |
| **roundcube-db** | `mariadb:10.11` | Internal `3306` | Roundcube database |
| **roundcube-valkey** | `valkey/valkey:8-alpine` | Internal `6379` | Roundcube session/IMAP cache |

## Email Authentication & Transport Security

All mail DNS records are hosted on Cloudflare (unproxied / DNS-only) for `example.org`:

- **MX**: `example.org` → `mail.example.org`
- **SPF**: `v=spf1 mx -all` on apex; `v=spf1 ip4:198.51.100.10 -all` on `mail.example.org`
- **DKIM**: Dual-signed with both RSA (`mail._domainkey`) and Ed25519 (`ed25519._domainkey`), plus wildcard null key (`*._domainkey` → `v=DKIM1; p=`)
- **DMARC**: `v=DMARC1; p=reject; sp=reject` with aggregate reporting
- **DANE (TLSA)**: `_25._tcp.mail.example.org` with both `2 1 1` (CA pin) and `3 1 1` (leaf cert pin)
- **MTA-STS & TLS-RPT**: Enforced via `_mta-sts.example.org` and `_smtp._tls.example.org`
- **SRV Autodiscovery**: `_imaps`, `_submissions`, `_submission`, `_autodiscover`, and explicit denial (`0 0 .`) for plaintext `_imap`, `_pop3`, `_pop3s`
- **Rspamd Web UI**: Bound strictly to `127.0.0.1:11334` and exposed only through Cloudflare Tunnel (`Home-2`) + Cloudflare Zero Trust Access (`rspamd.example.org`).

## Operational Scripts

| Script | Purpose |
|---|---|
| [scripts/backup-mailserver.sh](scripts/backup-mailserver.sh) | Automated mail data, config, and Roundcube database backup |
| [scripts/verify-mailserver-backup.sh](scripts/verify-mailserver-backup.sh) | Integrity verification of generated mail backup archives |
| [scripts/health-watchdog.sh](scripts/health-watchdog.sh) | Monitors mail stack health and alerts on degraded containers |
| [scripts/renew-mail-certs.sh](scripts/renew-mail-certs.sh) | Renews TLS certificates and reloads `docker-mailserver` |

## Files

- [compose.yaml](compose.yaml) — Full sanitized Docker Compose definition
- [SECURITY-POLICY.md](SECURITY-POLICY.md) — Mailserver security standard (quotas, SHA512-CRYPT, 2FA, RFC 7505, DANE/MTA-STS)
- [mailserver.env.example](mailserver.env.example) — Sanitized `docker-mailserver` configuration template
- [.env.example](.env.example) — Required secret keys for Compose
- [unbound/unbound.conf](unbound/unbound.conf) — Local DNSSEC recursive resolver configuration
- [mta-sts/default.conf](mta-sts/default.conf) — Nginx config for MTA-STS, Thunderbird autoconfig, and Outlook autodiscover
