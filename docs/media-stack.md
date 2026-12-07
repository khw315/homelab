# Media & Acquisition Stack

Media streaming and automated acquisition run on the Home Server (`ubuntu-server`) with Intel QuickSync hardware transcoding and VPN-isolated downloads.

## Streaming & Discovery

![Media Request and VPN Acquisition Pipeline](diagrams/svg/media-pipeline.svg)

> Editorial HTML version: [diagrams/editorial/media-pipeline.html](diagrams/editorial/media-pipeline.html)

| Service | Stack | Exposure | Notes |
|---|---|---|---|
| **Jellyfin** | [stacks/jellyfin/](../stacks/jellyfin/) | Tier 1 (VPS + WG) | Hardware-accelerated transcoding via `/dev/dri` (Intel HD Graphics 630) |
| **Navidrome** | [stacks/navidrome/](../stacks/navidrome/) | Tier 1 (VPS + WG) | Subsonic-compatible music streaming backed by Lidarr/slskd library |
| **Seerr** | [stacks/seerr/](../stacks/seerr/) | Tier 2 (CF Tunnel) | Family/friend media request portal integrated with Jellyfin & Arr |
| **Wizarr** | [stacks/wizarr/](../stacks/wizarr/) | Tier 2 (CF Tunnel) | Automated Jellyfin invite and onboarding management |
| **Tracearr** | [stacks/tracearr/](../stacks/tracearr/) | Tier 2 (CF Access) | Playback/history tracking and Arr metrics |

## Automation & P2P Pipeline

- **Library & Quality Management**: [bazarr](../stacks/bazarr/) (subtitles), [lidarr](../stacks/lidarr/) (`pr-plugins` with native Tubifarry slskd integration), [profilarr](../stacks/profilarr/) (quality profiles & custom formats), [maintainerr](../stacks/maintainerr/) (automated library lifecycle), [cleanuparr](../stacks/cleanuparr/) (stalled/malware queue hygiene).
- **Music P2P**: [slskd](../stacks/slskd/) (Soulseek client routed through `gluetun` VPN) integrated directly with Lidarr (`pr-plugins`), replacing the legacy standalone [soularr](../legacy/stacks/soularr/) bridge. Navidrome scans every 15 minutes with `ND_SCANNER_PURGEMISSING=full`.
- **Torrent & Direct Download**: [gluetun](../stacks/gluetun/) (VPN kill-switch), [cross-seed](../stacks/cross-seed/), [qbt-api](../stacks/qbt-api/), [vuetorrent-backend](../stacks/vuetorrent-backend/), [jdownloader](../stacks/jdownloader/), and [utils](../stacks/utils/) (`flaresolverr` + `speedrr` dynamic stream-aware bandwidth throttling).
- **Cataloging**: [javinizer](../stacks/javinizer/) and [r18](../stacks/r18/) (dedicated Postgres + Redis + API).
