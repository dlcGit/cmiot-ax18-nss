#!/bin/bash
set -euo pipefail

# Remove attendedsysupgrade and switch default theme to argon
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +

# Update default IP in LuCI flash.js and config_generate
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +

CFG_FILE="./package/base-files/files/bin/config_generate"
sed -i "s/192\.168\.1\.1/$WRT_IP/g" "$CFG_FILE"
sed -i "s/hostname='[^']*'/hostname='$WRT_NAME'/g" "$CFG_FILE"

# Add build date tag in LuCI status page
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DATE')/g" {} +

# Configure default Wi-Fi SSID (1900), open encryption (no password), CN country, enabled
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
if [ -f "$WIFI_UC" ]; then
	sed -i "s|set \${s}\.country=.*|set \${s}.country='CN'|g" "$WIFI_UC"
	sed -i "s|set \${si}\.ssid=.*|set \${si}.ssid='$WRT_SSID'|g" "$WIFI_UC"
	sed -i "s|set \${si}\.encryption=.*|set \${si}.encryption='none'|g" "$WIFI_UC"
	sed -i "s|set \${si}\.key=.*|set \${si}.key=''|g" "$WIFI_UC"
	sed -i "s|set \${si}\.disabled=.*|set \${si}.disabled='0'|g" "$WIFI_UC"
fi

# Enable TCP BBR by default via sysctl
mkdir -p ./package/base-files/files/etc/sysctl.d
cat <<'EOF' > ./package/base-files/files/etc/sysctl.d/99-bbr.conf
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
EOF
