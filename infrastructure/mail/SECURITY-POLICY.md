# Mailserver Security Policy (`example.org`)

This document summarizes the production security policy governing the self-hosted mail stack (`mail.example.org`) running on the Cloud Edge VPS.

---

## 1. Scope & Architecture

- **Mail Core**: `mailserver` (`docker-mailserver` 17.0.0: Postfix, Dovecot 2.4, Rspamd 4.1, `mta-sts-daemon`).
- **Webmail & Data**: `roundcube` (`1.7.7-apache`), `roundcube-db` (`mariadb:10.11`), `roundcube-valkey` (`valkey:8-alpine`).
- **DNS & Policy Endpoints**: `mailserver-unbound` (`unbound:1.22.0` DNSSEC recursive resolver) and `mailserver-mta-sts` (`nginx:1.27-alpine` serving `/.well-known/mta-sts.txt`, Thunderbird `autoconfig`, and Outlook `autodiscover`).
- **Edge & Admin Access**: Nginx Proxy Manager (`npm`) and Cloudflare Tunnel `Home-2` + Cloudflare Zero Trust Access (`rspamd.example.org`).
- **Retired Domains (RFC 7505)**: Non-mail domains (`example.com`, `example.net`) publish no `MX` record, `SPF = "v=spf1 -all"`, and `DMARC = "v=DMARC1; p=reject; sp=reject"`.

---

## 2. Identity, Accounts & Authentication

### Account Classification & Quotas

| Category | Example Accounts | Default Quota | Policy |
|---|---|---|---|
| **Human / Admin** | `admin@example.org`, personal mailboxes | `1 GiB` | Interactive webmail / MUA use. 2FA TOTP and PGP Enigma strongly recommended. |
| **Service / Application** | `noreply@example.org`, `openproject@example.org`, app relays | `500 MiB` | Automated app notifications only. Dedicated unique random password per application. |

### Password & Brute-Force Controls

- All mailbox passwords are stored using **`{SHA512-CRYPT}`** hashes in `postfix-accounts.cf`.
- Minimum **16-character** random password/passphrase; password reuse across accounts or external services is prohibited.
- **Roundcube anti-brute-force**: `login_rate_limit = 3` failed attempts/minute per client IP; optional TOTP 2FA (`twofactor_gauthenticator`) with encrypted preferences (`twofactor_pref_encrypt = true`) and progressive lockouts (`1, 2, 5, 20, 60, 300, 600` s + `900` s).

---

## 3. Transport Security & Email Authentication

- **TLS**: Modern TLS profile (`TLS_LEVEL=modern`), automated Let's Encrypt renewals via [`scripts/renew-mail-certs.sh`](scripts/renew-mail-certs.sh).
- **DANE (TLSA)**: Published on `_25._tcp.mail.example.org` with both CA (`2 1 1`) and leaf certificate (`3 1 1`) pins.
- **MTA-STS & TLS-RPT**: Enforced HTTPS policy at `https://mta-sts.example.org/.well-known/mta-sts.txt` with daily TLS failure reporting to `admin@example.org`.
- **SPF, DKIM, DMARC**: Strict SPF (`-all`), dual RSA + Ed25519 DKIM signing, wildcard null DKIM selector (`*._domainkey` → `v=DKIM1; p=`), and DMARC `p=reject; sp=reject`.
- **Disabled Legacy Protocols**: Plaintext IMAP (`143`) and POP3/POP3S (`110`/`995`) are disabled and explicitly advertised as unavailable via RFC 6186 SRV records (`0 0 .`).

---

## 4. Monitoring & Backup Verification

- **Health Watchdog**: [`scripts/health-watchdog.sh`](scripts/health-watchdog.sh) checks container health and alerts on degraded states.
- **Automated Backups**: [`scripts/backup-mailserver.sh`](scripts/backup-mailserver.sh) backs up maildirs, configuration, DKIM keys, and the Roundcube MariaDB database.
- **Integrity Verification**: [`scripts/verify-mailserver-backup.sh`](scripts/verify-mailserver-backup.sh) validates backup archive readability after creation.
