# Active-Active Load Balancing (`vps-edge` + `vps-secondary`)

Public HTTPS traffic for homelab services is load-balanced active-active across **Cloud Edge VPS (`vps-edge`, `198.51.100.10`)** and **Secondary VPS (`vps-secondary`, `198.51.100.20`)** using Cloudflare DNS dual-`A` records (`TTL=60`, DNS-only) across 4 zones (`*.example.org`, `*.example.com`, `example-namu.com` / `*.example-namu.com`, and `example-lab.id` / `*.example-lab.id`). Mail-specific hosts (`webmail.example-lab.id`, `mta-sts`, `autoconfig`, `autodiscover`) remain pinned exclusively to `vps-edge`.

## Components

| Component | Location | Role |
|---|---|---|
| **Direct WireGuard (`wg-vps2`)** | [../wireguard/wg-vps2.conf.example](../wireguard/wg-vps2.conf.example) | Policy-routed tunnel (`Table = off`, `table 201`, `priority 101`/`201`) connecting `home-server` (`10.61.0.2`) directly to `vps-secondary` (`10.61.0.1`) so default outbound traffic (e.g., Sonarr/Radarr/Jellyfin metadata APIs) stays on the home ISP while `vps-secondary` mirrors `vps-edge` port forwarding (`52311`/`50300`) |
| **NPM Clone & Auto-Sync** | [sync-npm-to-vps2.sh](sync-npm-to-vps2.sh) | Atomic SQLite backup + `rsync` of NPM config & Cloudflare DNS-01 wildcard certs over `wg-lapi` every 6 hours, rewriting upstream `10.60.0.2` → `10.61.0.2` and disabling `vps-edge`-only local upstreams (`roundcube`, `mailserver-mta-sts`) |
| **CF Tunnel (`Home-3`)** | `vps-secondary` (`cloudflared`) | Exposes `vps-secondary` NPM admin UI (`127.0.0.1:81`) at `npm2.example.com` behind Cloudflare Zero Trust Access |
| **Auto-Failover Healthcheck** | [cf-lb-healthcheck.py.example](cf-lb-healthcheck.py.example) | 60-second systemd timer on `home-server` probing HTTPS `:443` on both VPS nodes; removes/restores wildcard `A` records via Cloudflare API after 2 consecutive failures + Telegram alert (never removes the last active node) |
| **1-Command Rollback** | [rollback-high-bw-lb.sh.example](rollback-high-bw-lb.sh.example) | Restores single-VPS routing (`vps-edge`), disables sync/failover timers, stops `vps-secondary` NPM, and reverts `wg-vps2` |
