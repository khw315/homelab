# Cloudflare DNS Records (Sanitized)

All DNS records below reflect the production architecture with domains replaced by `example.com` (homelab) and `example.org` (mail), public IP replaced by `198.51.100.10`, and tunnel IDs replaced by placeholders.

## Homelab Zone (`example.com`)

| Type | Name | Target / Value | Proxied | Purpose |
|---|---|---|---|---|
| `A` | `*.example.com` | `198.51.100.10` | No | Wildcard fallback to Cloud Edge VPS (NPM) |
| `A` | `dns.example.com` | `198.51.100.10` | No | AdGuard Home DoT / DoH endpoint |
| `A` | `*.dns.example.com` | `198.51.100.10` | No | Client-identified DoT / DoH subdomains |
| `A` | `wg.example.com` | `198.51.100.10` | No | WireGuard hub endpoint (UDP 51820) |
| `CNAME` | `example.com` | `<TUNNEL_HOME_ID>.cfargotunnel.com` | Yes | Homarr main dashboard |
| `CNAME` | `<service>.example.com` (22 records) | `<TUNNEL_HOME_ID>.cfargotunnel.com` | Yes | Home Server services routed via Tunnel `Home-1` |
| `CNAME` | `npm.example.com`, `agh-admin.example.com` | `<TUNNEL_VPS_ID>.cfargotunnel.com` | Yes | VPS admin UIs routed via Tunnel `Home-2` |
| `CAA` | `example.com` | `0 issue "letsencrypt.org"` | No | Restrict cert issuance to Let's Encrypt |
| `CAA` | `example.com` | `0 iodef "mailto:admin@example.org"` | No | CAA violation reporting |
| `TXT` | `example.com` | `v=spf1 -all` | No | Explicitly forbid email sending from homelab domain |
| `TXT` | `_dmarc.example.com` | `v=DMARC1; p=reject; sp=reject; ...` | No | Reject spoofed email |

## Mail Zone (`example.org`)

| Type | Name | Target / Value | Proxied | Purpose |
|---|---|---|---|---|
| `A` | `example.org`, `*.example.org`, `mail.example.org`, `mta-sts.example.org` | `198.51.100.10` | No | Mail server, MTA-STS, and webmail edge |
| `MX` | `example.org` | `mail.example.org` | No | Primary mail exchanger |
| `CNAME` | `rspamd.example.org` | `<TUNNEL_VPS_ID>.cfargotunnel.com` | Yes | Rspamd Web UI behind Tunnel `Home-2` + Access |
| `TLSA` | `_25._tcp.mail.example.org` | `2 1 1 <CA_HASH>` & `3 1 1 <CERT_HASH>` | No | DANE SMTP TLS pinning |
| `TXT` | `example.org` | `v=spf1 mx -all` | No | SPF policy for apex |
| `TXT` | `mail.example.org` | `v=spf1 ip4:198.51.100.10 -all` | No | SPF policy for HELO/mail host |
| `TXT` | `mail._domainkey.example.org` | `v=DKIM1; h=sha256; k=rsa; p=<RSA_PUBKEY>` | No | RSA DKIM selector |
| `TXT` | `ed25519._domainkey.example.org` | `v=DKIM1; k=ed25519; p=<ED25519_PUBKEY>` | No | Ed25519 DKIM selector |
| `TXT` | `*._domainkey.example.org` | `v=DKIM1; p=` | No | Revoke unknown DKIM selectors |
| `TXT` | `_dmarc.example.org` | `v=DMARC1; p=reject; sp=reject; ...` | No | Strict DMARC enforcement |
| `TXT` | `_mta-sts.example.org` | `v=STSv1; id=<POLICY_ID>` | No | MTA-STS policy version |
| `TXT` | `_smtp._tls.example.org` | `v=TLSRPTv1; rua=mailto:admin@example.org` | No | SMTP TLS reporting |
| `SRV` | `_imaps._tcp`, `_submissions._tcp`, `_submission._tcp`, `_autodiscover._tcp` | `mail.example.org` (`993`/`465`/`587`/`443`) | No | Mail client autodiscovery |
| `SRV` | `_imap._tcp`, `_pop3._tcp`, `_pop3s._tcp` | `0 0 .` | No | Explicitly advertise disabled legacy protocols |
| `CAA` | `example.org`, `mail.example.org` | `0 issue "letsencrypt.org"` / `0 issuewild ";"` | No | Strict Let's Encrypt issuance |
