# Legacy & Inactive Stacks

This directory preserves Docker Compose stacks that were previously deployed or evaluated on the home server and are currently commented out / inactive in production. They are kept here for reference and rapid re-enablement.

## Archived Stacks

| Stack | Original Role | Status |
|---|---|---|
| [ariang](stacks/ariang/) | Web frontend for aria2 multi-protocol downloader | Inactive |
| [arr](stacks/arr/) | Combined Sonarr, Radarr, and Prowlarr stack | Inactive / migrated |
| [dockhand](stacks/dockhand/) | Docker fleet management helper | Replaced by Portainer |
| [docuseal](stacks/docuseal/) | Self-hosted document signing | Replaced by Documenso |
| [elegantfin-updater](stacks/elegantfin-updater/) | Jellyfin theme updater | Inactive |
| [fladder](stacks/fladder/) | Alternative Flutter web frontend for Jellyfin | Inactive |
| [immich](stacks/immich/) | Self-hosted photo and video backup | Inactive |
| [jellystat](stacks/jellystat/) | Jellyfin playback analytics | Inactive |
| [lingarr](stacks/lingarr/) | Automated subtitle translation | Inactive |
| [linkwarden](stacks/linkwarden/) | Bookmark manager and web archiver | Inactive |
| [monitoring](stacks/monitoring/) | Prometheus metrics stack | Replaced by Beszel |
| [nextcloud](stacks/nextcloud/) | Self-hosted cloud storage and collaboration | Inactive |
| [qbittorrent](stacks/qbittorrent/) | Standalone qBittorrent service definition | Inactive |
| [recyclarr](stacks/recyclarr/) | TRaSH Guides sync CLI | Replaced by Profilarr |
| [soularr](stacks/soularr/) | Automated bridge connecting Lidarr wanted albums with slskd | Replaced by Lidarr `pr-plugins` (Tubifarry native slskd integration) |
| [speedtest](stacks/speedtest/) | Scheduled internet bandwidth benchmarks | Inactive |
| [wud](stacks/wud/) | What's Up Docker update notifier | Replaced by Watchtower |

## Archived VPS Stacks

| Stack | Original Role | Status |
|---|---|---|
| [uptime-kuma](vps/uptime-kuma/) | Hardened rootless uptime monitor (`cap_drop: ALL`, loopback-only `:3001`) | Inactive / standby on VPS |
| [adguardhome](vps/adguardhome/) | Self-hosted DoT (`:853`) / DoH & WireGuard DNS resolver (`127.0.0.1:3000`) | Decommissioned (taken down Dec 2026) |
| [fail2ban](vps/fail2ban/) | Host daemon banning NPM & SSH scanners in `DOCKER-USER` | Replaced by CrowdSec Multi-Server (`v1.8.3`) |
