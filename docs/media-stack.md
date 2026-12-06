# Media & Acquisition Stack

Media streaming and automated acquisition run on the Home Server (`ubuntu-server`) with Intel QuickSync hardware transcoding and VPN-isolated downloads.

## Streaming & Discovery

| Service | Stack | Exposure | Notes |
|---|---|---|---|
| **Jellyfin** | [stacks/jellyfin/](../stacks/jellyfin/) | Tier 1 (VPS + WG) | Hardware-accelerated transcoding via `/dev/dri` (Intel HD Graphics 630) |
| **Navidrome** | [stacks/navidrome/](../stacks/navidrome/) | Tier 1 (VPS + WG) | Subsonic-compatible music streaming backed by Lidarr/slskd library |
| **Seerr** | [stacks/seerr/](../stacks/seerr/) | Tier 2 (CF Tunnel) | Family/friend media request portal integrated with Jellyfin & Arr |
| **Wizarr** | [stacks/wizarr/](../stacks/wizarr/) | Tier 2 (CF Tunnel) | Automated Jellyfin invite and onboarding management |
| **Tracearr** | [stacks/tracearr/](../stacks/tracearr/) | Tier 2 (CF Access) | Playback/history tracking and Arr metrics |

## Automation & P2P Pipeline

- **Library & Quality Management**: [bazarr](../stacks/bazarr/) (subtitles), [lidarr](../stacks/lidarr/) (music), [profilarr](../stacks/profilarr/) (quality profiles & custom formats), [maintainerr](../stacks/maintainerr/) (automated library lifecycle), [cleanuparr](../stacks/cleanuparr/) (stalled/malware queue hygiene).
- **Music P2P Bridge**: [slskd](../stacks/slskd/) (Soulseek client) + [soularr](../stacks/soularr/) (bridges Lidarr wanted albums to slskd).
- **Torrent & Direct Download**: [gluetun](../stacks/gluetun/) (VPN kill-switch), [cross-seed](../stacks/cross-seed/), [qbt-api](../stacks/qbt-api/), [vuetorrent-backend](../stacks/vuetorrent-backend/), [jdownloader](../stacks/jdownloader/), and [utils](../stacks/utils/) (`flaresolverr` + `speedrr` dynamic stream-aware bandwidth throttling).
- **Cataloging**: [javinizer](../stacks/javinizer/) and [r18](../stacks/r18/) (dedicated Postgres + Redis + API).
