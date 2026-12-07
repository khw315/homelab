# End-to-End Traffic Flows

Packet, TLS termination, and authentication walkthroughs for the four primary traffic classes in this homelab.

> Interactive sequence diagram viewer (Archify): [diagrams/interactive/traffic-sequences.html](diagrams/interactive/traffic-sequences.html)

---

## 1. Tier 1 — High-Bandwidth Media Streaming (Jellyfin)

Media traffic bypasses Cloudflare's HTTP proxy entirely (`A` record DNS-only → VPS) to respect Cloudflare's Terms of Service and preserve full throughput over WireGuard.

```mermaid
sequenceDiagram
    autonumber
    participant Client as External Client
    participant DNS as Cloudflare DNS (DNS-Only)
    participant NPM as VPS Nginx Proxy Manager (198.51.100.10:443)
    participant WG as WireGuard Tunnel (10.60.0.1 ↔ 10.60.0.2)
    participant JF as Home Server Jellyfin (:8096 + QuickSync)

    Client->>DNS: Resolve jellyfin.example.com
    DNS-->>Client: A 198.51.100.10 (unproxied)
    Client->>NPM: HTTPS GET /Items/.../stream (TLS 1.3)
    Note over NPM: Terminates Let's Encrypt TLS & Fail2Ban logs
    NPM->>WG: HTTP proxy_pass http://10.60.0.2:8096
    WG->>JF: Encrypted UDP 51820 tunnel delivery
    Note over JF: Hardware transcode via /dev/dri (i5-7500 QuickSync)
    JF-->>WG: HLS / Direct Play video segments
    WG-->>NPM: Stream chunks
    NPM-->>Client: Encrypted HTTPS video stream
```

---

## 2. Tier 2 — Zero Trust Admin Access (Portainer / Arr Suite / VPS Admin)

Every administrative UI is gated at the Cloudflare edge. Unauthenticated requests are rejected before ever entering `cloudflared`.

```mermaid
sequenceDiagram
    autonumber
    participant Admin as Admin Browser
    participant Edge as Cloudflare Edge + Access
    participant CFD as cloudflared (Home-1 or Home-2)
    participant App as Origin Admin UI (localhost:9000 / :81)

    Admin->>Edge: HTTPS GET https://portainer.example.com
    Edge-->>Admin: 302 Redirect to Access Login (if no valid 24h JWT)
    Admin->>Edge: Authenticate (OTP / IdP)
    Edge-->>Admin: Set CF_Authorization signed JWT cookie
    Admin->>Edge: HTTPS GET with valid CF_Authorization JWT
    Edge->>CFD: Forward over outbound QUIC/HTTP2 tunnel
    CFD->>App: Local HTTP request (http://localhost:9000)
    App-->>CFD: Admin UI response
    CFD-->>Edge: Encrypted tunnel response
    Edge-->>Admin: HTTPS response
```

---

## 3. Inbound Email Delivery (DANE + MTA-STS + Rspamd)

```mermaid
sequenceDiagram
    autonumber
    participant Sender as Remote Sending MTA
    participant DNS as Cloudflare DNS (DNSSEC)
    participant Postfix as VPS Postfix (:25)
    participant Unbound as Local Unbound (DNSSEC)
    participant Rspamd as Rspamd (Milter)
    participant Dovecot as Dovecot IMAP (:993)

    Sender->>DNS: Lookup MX, TLSA (_25._tcp), MTA-STS
    DNS-->>Sender: mail.example.org + DANE pins + STS policy
    Sender->>Postfix: SMTP + STARTTLS (DANE/MTA-STS verified)
    Postfix->>Rspamd: Inspect headers, SPF, DKIM, DMARC, RBL
    Rspamd->>Unbound: Local DNSSEC-validated DNS lookups
    Unbound-->>Rspamd: Verified SPF/DKIM/DMARC/RBL records
    Rspamd-->>Postfix: Verdict (accept / add headers / reject)
    Postfix->>Dovecot: LMTP delivery to user Maildir
```

---

## 4. Split Home LAN DNS (DoH vs. Isolated CCTV)

```mermaid
sequenceDiagram
    autonumber
    participant LAN as Normal LAN Device
    participant CCTV as IP Camera (CCTV-Devices)
    participant MT as MikroTik Router (192.168.10.1)
    participant AGH as VPS AdGuard Home (DoH)
    participant ISP as ISP DNS (203.0.113.53)

    LAN->>MT: DNS query (UDP/53)
    MT->>AGH: Verified HTTPS DoH (/dns-query/<CLIENT_ID>)
    AGH-->>MT: Filtered DNS answer
    MT-->>LAN: DNS response

    CCTV->>MT: DNS query (UDP/TCP 53)
    Note over MT: Matches dst-nat CCTV-Devices rule
    MT->>ISP: Redirected DNS query (UDP/TCP 53)
    ISP-->>MT: DNS answer
    MT-->>CCTV: DNS response (kept out of AdGuard logs)
```
