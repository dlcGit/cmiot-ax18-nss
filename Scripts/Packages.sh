#!/bin/bash
set -euo pipefail

UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	local FOUND_DIRS
	FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$PKG_NAME*" 2>/dev/null || true)
	if [ -n "$FOUND_DIRS" ]; then
		while read -r DIR; do
			[ -n "$DIR" ] && rm -rf "$DIR"
			echo "Deleted feed directory: $DIR"
		done <<< "$FOUND_DIRS"
	fi

	rm -rf "$REPO_PATH"
	git clone --depth=1 --single-branch --branch "$PKG_BRANCH" "https://github.com/$PKG_REPO.git" "$REPO_PATH"
}

UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"
UPDATE_PACKAGE "openlist" "OpenListTeam/OpenList-OpenWRT" "main"

if [ "${WRT_PROXY:-momo}" = "nikki" ]; then
	UPDATE_PACKAGE "nikki" "nikkinikki-org/OpenWrt-nikki" "main"
	# Clear potential upstream mihomo feed conflicts if any
	find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*mihomo*" -exec rm -rf {} + 2>/dev/null || true
else
	UPDATE_PACKAGE "momo" "nikkinikki-org/OpenWrt-momo" "main"
fi
