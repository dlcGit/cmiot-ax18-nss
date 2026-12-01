# CMIOT-AX18 NSS OpenWrt Cloud Build

Custom ImmortalWrt (`LiBwrt/openwrt-6.x`, branch `25.12-nss`, Linux `6.12`) automated cloud build for **CMIOT-AX18** (`qualcommax/ipq60xx`).

## Key Features
- **SoC & Acceleration**: Qualcomm IPQ6018 (`cmiot_ax18`) with NSS hardware offloading (`qca-nss-drv`, `qca-nss-ecm`) + `kmod-tcp-bbr`
- **Wi-Fi 6**: Full `ath11k` + `ath11k-firmware-ipq6018` + `ipq-wifi-cmiot_ax18` + `wpad-openssl`
- **Defaults**:
  - LAN IP: `192.168.10.1`
  - Wi-Fi SSID: `1900` (Open / no password, enabled by default)
  - Theme: `luci-theme-argon`
  - Firewall: `firewall4` (`nftables`) + IPv6 enabled
- **Packages**:
  - Proxy: `luci-app-momo` (`sing-box`)
  - DDNS: `luci-app-ddns` + Cloudflare / Aliyun / DNSPod scripts
  - Networking & Tools: WireGuard, Wake-on-LAN, KMS (`vlmcsd`), ARP/MAC Binding, CPU Freq, `ttyd`, `iputils-ping`, `tcping`, `curl`, `iperf3`, `bind-dig`, `mtr-nojson`, `ethtool`, `ip-full`, `tcpdump-mini`
