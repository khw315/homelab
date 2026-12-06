# ==============================================================================
# MikroTik RouterOS 7 — Sanitized Homelab Router Configuration Reference
# Hardware: Dual-core ARM, 512 MB RAM | RouterOS 7.25.x
# All credentials, keys, MACs, and public IPs are replaced with placeholders.
# ==============================================================================

/system identity
set name=home-router

# --- Interfaces & Bridge ---
/interface bridge
add name=bridge-lan

/interface bridge port
add bridge=bridge-lan interface=ether2
add bridge=bridge-lan interface=ether3
add bridge=bridge-lan interface=ether4
add bridge=bridge-lan interface=ether5

/interface list
add name=WAN
add name=LAN

/interface list member
add interface=pppoe-out1 list=WAN
add interface=ether1 list=WAN
add interface=bridge-lan list=LAN
add interface=back-to-home-vpn list=LAN

# --- WAN PPPoE ---
/interface pppoe-client
add add-default-route=yes disabled=no interface=ether1 name=pppoe-out1 \
    user=<ISP_PPPOE_USER> password=<ISP_PPPOE_PASSWORD> use-peer-dns=no

# --- IP Addressing ---
/ip address
add address=192.168.10.1/24 interface=bridge-lan network=192.168.10.0
add address=192.168.180.2/24 interface=ether1 network=192.168.180.0 comment="ISP bridge modem management access"

# --- DHCP Server ---
/ip pool
add name=pool-lan ranges=192.168.10.100-192.168.10.240

/ip dhcp-server
add address-pool=pool-lan add-dns-entries-suffix=lan interface=bridge-lan \
    lease-time=12h name=dhcp-lan

/ip dhcp-server network
add address=192.168.10.0/24 dns-server=192.168.10.1 gateway=192.168.10.1

# --- Encrypted DNS (DoH to VPS AdGuard Home) ---
/ip dns
set allow-remote-requests=yes \
    servers=1.1.1.1,1.0.0.1 \
    use-doh-server=https://dns.example.com/dns-query/<CLIENT_ID> \
    verify-doh-cert=yes \
    doh-max-server-connections=10 \
    doh-max-concurrent-queries=100 \
    doh-timeout=5s

# --- NAT Rules ---
/ip firewall nat
add action=masquerade chain=srcnat out-interface=pppoe-out1 comment="NAT Internet"
add action=masquerade chain=srcnat dst-address=192.168.180.0/24 out-interface=ether1 comment="NAT ISP Modem Access"
add action=dst-nat chain=dstnat dst-port=53 protocol=udp src-address-list=CCTV-Devices to-addresses=203.0.113.53 to-ports=53 comment="CCTV DNS Steering (UDP)"
add action=dst-nat chain=dstnat dst-port=53 protocol=tcp src-address-list=CCTV-Devices to-addresses=203.0.113.53 to-ports=53 comment="CCTV DNS Steering (TCP)"
add action=redirect chain=dstnat dst-port=123 in-interface-list=LAN protocol=udp to-ports=123 comment="Force LAN NTP to Router"

# --- Stateful Firewall (Default-Drop) ---
/ip firewall filter
add action=accept chain=input connection-state=established,related,untracked comment="Accept established/related"
add action=drop chain=input connection-state=invalid comment="Drop invalid"
add action=accept chain=input in-interface-list=LAN comment="Accept trusted LAN & BTH VPN"
add action=drop chain=input in-interface-list=WAN log=yes log-prefix="[FW-DROP-IN] " comment="Drop all other WAN input"
add action=drop chain=input comment="DEFAULT DROP INPUT"

add action=fasttrack-connection chain=forward connection-state=established,related hw-offload=yes comment="FastTrack"
add action=accept chain=forward connection-state=established,related,untracked comment="Accept established/related"
add action=drop chain=forward connection-state=invalid comment="Drop invalid"
add action=accept chain=forward in-interface-list=LAN out-interface-list=WAN comment="LAN to WAN"
add action=accept chain=forward in-interface-list=LAN out-interface-list=LAN comment="LAN & BTH VPN internal"
add action=drop chain=forward comment="DEFAULT DROP FORWARD"

# --- Management Service Hardening ---
/ip service
set telnet disabled=yes
set ftp disabled=yes
set www-ssl disabled=yes
set ssh address=192.168.10.0/24,10.99.0.0/24 port=22
set winbox address=192.168.10.0/24,10.99.0.0/24 port=8291
set www address=192.168.10.2/32 port=80
set api address=192.168.10.2/32 port=8728
set api-ssl address=192.168.10.2/32 port=8729
