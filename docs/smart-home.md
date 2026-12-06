# Smart Home & Local NVR

Smart home automation and CCTV recording run strictly inside the home network (Tier 3 / LAN & Tailscale) with zero public port exposure.

## Components

| Service | Stack | Network Mode | Role |
|---|---|---|---|
| **Home Assistant** | [stacks/home-assistant/](../stacks/home-assistant/) | `host` | Local smart home hub, automations, and device discovery (mDNS/UPnP) |
| **Frigate NVR** | [stacks/frigate/](../stacks/frigate/) | `homelab` bridge | Local AI object-detection NVR with Intel QuickSync hardware decoding |
| **Frigate Notify** | [stacks/frigate-notify/](../stacks/frigate-notify/) | `homelab` bridge | Dispatches real-time camera detection alerts to Ntfy |
| **Mosquitto MQTT** | [stacks/mqtt/](../stacks/mqtt/) | `homelab` bridge (`1883`/`9001`) | Local telemetry broker linking Frigate, IoT sensors, and Home Assistant |
| **Ntfy** | [stacks/ntfy/](../stacks/ntfy/) | Tier 2 (CF Tunnel) | Self-hosted push notification server for mobile alerts |

## Router-Level CCTV Isolation

On the MikroTik gateway ([infrastructure/mikrotik/router-config.rsc](../infrastructure/mikrotik/router-config.rsc)), cameras in the `CCTV-Devices` address list have their DNS queries (`TCP/UDP 53`) redirected via `dst-nat` to ISP DNS rather than the homelab DoH resolver, keeping noisy IoT/camera queries out of AdGuard Home analytics while preventing inbound WAN access.
