# Home Router — MikroTik (RouterOS 7)

The home network gateway runs **MikroTik RouterOS 7.25.2** on a dual-core ARM router (`home-router`, 512 MB RAM). It handles PPPoE WAN termination, LAN switching/DHCP, encrypted DNS-over-HTTPS (DoH) forwarding to the self-hosted AdGuard Home instance on the VPS, Back-to-Home WireGuard VPN, and default-drop stateful firewalling.

## Architecture Summary

| Layer | Configuration |
|---|---|
| **WAN** | `pppoe-out1` over `ether1` (ISP PPPoE), plus `192.168.180.2/24` on `ether1` with src-nat masquerade to reach the ISP bridge modem web UI |
| **LAN** | `bridge-lan` (`ether2`–`ether5`) on `192.168.10.1/24`, DHCP server `dhcp-lan` (`12h` lease, `.lan` DNS suffix) |
| **Encrypted DNS (DoH)** | Router DNS forwards via verified HTTPS to `https://dns.example.com/dns-query/<CLIENT_ID>` (VPS AdGuard Home) with `1.1.1.1`/`1.0.0.1` bootstrap servers |
| **CCTV DNS Steering** | `dst-nat` rules redirect port `53` (TCP/UDP) for the `CCTV-Devices` address list to ISP DNS (`203.0.113.53`), isolating camera telemetry from homelab DNS |
| **NTP Enforcement** | Transparent `dst-nat` redirect forces LAN UDP/123 requests to the router's local NTP server |
| **Remote Access VPN** | MikroTik **Back-to-Home** WireGuard (`back-to-home-vpn`, `10.99.0.1/24`, UDP `13107`) |
| **Firewall** | Explicit default-drop on both `input` and `forward` chains; WAN input drops logged with `[FW-DROP-IN]`; zero inbound port forwards |
| **Management Hardening** | `ftp`, `telnet`, `www-ssl`, and `reverse-proxy` disabled; `ssh` and `winbox` restricted to LAN + BTH VPN; `api` (`8728`), `api-ssl` (`8729`), and `www` (`80`) restricted strictly to the Home Server (`192.168.10.2/32`) for `mikrotik-telegram-bot` |

## Files

- [router-config.rsc](router-config.rsc) — Sanitized RouterOS 7 configuration reference (no credentials, keys, MACs, or public IPs).
