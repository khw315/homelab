# MikroTik RouterOS 7 Live Reference Snapshot (Sanitized)

> Auto-generated read-only via RouterOS 7 REST API by `tools/sync-all-systems.py`.

## System Resource

- **Identity**: `MikroTik-Gateway`
- **Board**: `hEX` (`arm`)
- **RouterOS**: `7.25.3`
- **CPU / Memory**: `2` cores, `512 MiB` RAM

## IP Services

| Service | Port | Disabled | Address Restriction |
|---|---|---|---|
| `ftp` | `21` | `true` | `any` |
| `ssh` | `22` | `false` | `any` |
| `telnet` | `23` | `true` | `any` |
| `resolver` | `53` | `false` | `any` |
| `resolver` | `53` | `false` | `any` |
| `www` | `80` | `false` | `any` |
| `www` | `80` | `false` | `any` |
| `ntp` | `123` | `false` | `any` |
| `www-ssl` | `443` | `true` | `any` |
| `reverse-proxy` | `443` | `true` | `any` |
| `upnp` | `1900` | `false` | `any` |
| `upnp` | `2828` | `false` | `any` |
| `winbox` | `8291` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api` | `8728` | `false` | `any` |
| `api-ssl` | `8729` | `false` | `any` |
| `wireguard-back-to-home-vpn` | `13107` | `false` | `any` |
| `resolver` | `32994` | `false` | `any` |
| `resolver` | `33178` | `false` | `any` |
| `resolver` | `33194` | `false` | `any` |
| `resolver` | `33198` | `false` | `any` |
| `resolver` | `33202` | `false` | `any` |
| `detnet` | `34834` | `false` | `any` |
| `detnet` | `36947` | `false` | `any` |
| `detnet` | `57476` | `false` | `any` |
| `detnet` | `58798` | `false` | `any` |
| `resolver` | `59250` | `false` | `any` |
| `resolver` | `59594` | `false` | `any` |
| `resolver` | `59598` | `false` | `any` |
| `resolver` | `59602` | `false` | `any` |
| `resolver` | `59606` | `false` | `any` |

## DNS Configuration

- **Servers**: `94.140.14.14,94.140.15.15`
- **DoH Server**: `https://dns.adguard-dns.com/dns-query`
- **Allow Remote Requests**: `true`

## Firewall Filter Rules

| Chain | Action | Protocol | Dst Port | In Interface | Comment |
|---|---|---|---|---|---|
| `forward` | `drop` | `any` | `` | `` | back-to-home-vpn |
| `input` | `accept` | `udp` | `13107` | `` | back-to-home-vpn |
| `forward` | `passthrough` | `any` | `` | `` | special dummy rule to show fasttrack counters |
| `forward` | `drop` | `any` | `` | `LAN` | Block Internet Access |
| `forward` | `fasttrack-connection` | `any` | `` | `` | FastTrack |
| `forward` | `accept` | `any` | `` | `` | Accept established,related,untracked |
| `forward` | `drop` | `any` | `` | `` | Drop invalid connections |
| `forward` | `drop` | `any` | `` | `WAN` | Drop all from WAN not DSTNATed |
| `input` | `accept` | `any` | `` | `` | Accept established,related,untracked |
| `input` | `drop` | `any` | `` | `` | Drop invalid |
| `input` | `accept` | `icmp` | `` | `` | Accept ICMP (Ping) |
| `input` | `accept` | `any` | `` | `LAN` | Allow LAN to Router |
| `input` | `accept` | `udp` | `13107` | `WAN` | Allow WireGuard Back-to-Home |
| `input` | `drop` | `udp` | `53` | `WAN` | Block WAN DNS requests |
| `input` | `drop` | `tcp` | `53` | `WAN` | Block WAN DNS requests (TCP) |
| `input` | `drop` | `any` | `` | `WAN` | Drop all other WAN input |
| `input` | `drop` | `any` | `` | `` | DEFAULT DROP INPUT |
| `forward` | `accept` | `any` | `` | `LAN` | LAN to WAN |
| `forward` | `accept` | `any` | `` | `LAN` | LAN & BTH VPN internal |
| `forward` | `drop` | `any` | `` | `` | DEFAULT DROP FORWARD |

## Firewall NAT Rules

| Chain | Action | Src Address / List | Dst Port | To Addresses | Comment |
|---|---|---|---|---|---|
| `srcnat` | `masquerade` | `` | `` | `` | back-to-home-vpn |
| `dstnat` | `dst-nat` | `CCTV-Devices` | `53` | `203.142.82.222` | Bypass DoH -> Direct Biznet DNS (UDP) |
| `dstnat` | `dst-nat` | `CCTV-Devices` | `53` | `203.142.82.222` | Bypass DoH -> Direct Biznet DNS (TCP) |
| `srcnat` | `masquerade` | `` | `` | `` | NAT Akses Modem Biznet |
| `srcnat` | `masquerade` | `` | `` | `` | NAT Internet |
| `dstnat` | `redirect` | `` | `123` | `` | Redirect all LAN NTP requests to local MikroTik NTP |
| `dstnat` | `redirect` | `` | `53` | `` | Force-LAN-DNS-DoH-UDP |
| `dstnat` | `redirect` | `` | `53` | `` | Force-LAN-DNS-DoH-TCP |
| `dstnat` | `dst-nat` | `` | `49484` | `192.168.10.2` | upnp 192.168.10.2: syncthing-49484 |
| `dstnat` | `dst-nat` | `` | `49484` | `192.168.10.2` | upnp 192.168.10.2: syncthing-49484 |
| `dstnat` | `dst-nat` | `` | `18692` | `192.168.10.104` | upnp 192.168.10.104: syncthing-18692 |
| `dstnat` | `dst-nat` | `` | `18692` | `192.168.10.104` | upnp 192.168.10.104: syncthing-18692 |
| `dstnat` | `dst-nat` | `` | `59447` | `192.168.10.105` | upnp 192.168.10.105: syncthing-59447 |
| `dstnat` | `dst-nat` | `` | `59447` | `192.168.10.105` | upnp 192.168.10.105: syncthing-59447 |
| `dstnat` | `dst-nat` | `` | `17059` | `192.168.10.2` | upnp 192.168.10.2: tailscale-portmap |
