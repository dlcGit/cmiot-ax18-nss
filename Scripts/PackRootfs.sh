#!/bin/bash
set -euo pipefail

ROOTFS="${1:-}"
[ -n "$ROOTFS" ] && [ -d "$ROOTFS" ] || { echo "PackRootfs: invalid rootfs '$ROOTFS'"; exit 1; }

if [ "${WRT_UPX:-false}" != "true" ] || ! command -v upx >/dev/null 2>&1; then
	exit 0
fi

REPORT_DIR="${GITHUB_WORKSPACE:-$PWD}/build-reports"
mkdir -p "$REPORT_DIR"
REPORT_FILE="$REPORT_DIR/upx-pack.txt"

echo "=== UPX Packing Report ($(upx --version | head -n1)) ===" >> "$REPORT_FILE"

QEMU_BIN=""
if command -v qemu-aarch64-static >/dev/null 2>&1; then
	QEMU_BIN="qemu-aarch64-static"
elif command -v qemu-aarch64 >/dev/null 2>&1; then
	QEMU_BIN="qemu-aarch64"
fi

find_working_arg() {
	local bin="$1"
	shift
	local arg
	for arg in "$@"; do
		if timeout 15 "$QEMU_BIN" -L "$ROOTFS" "$bin" "$arg" >/dev/null 2>&1; then
			echo "$arg"
			return 0
		fi
	done
	return 1
}

pack_and_verify() {
	local rel_path="$1"
	shift
	local bin="$ROOTFS/$rel_path"

	[ -f "$bin" ] && [ ! -L "$bin" ] || return 0

	if upx -t "$bin" >/dev/null 2>&1; then
		echo "[SKIP] $rel_path already packed" | tee -a "$REPORT_FILE"
		return 0
	fi

	local working_arg=""
	if [ -n "$QEMU_BIN" ]; then
		working_arg=$(find_working_arg "$bin" "$@" || true)
	fi

	local orig_size
	orig_size=$(stat -c%s "$bin")
	cp -p "$bin" "${bin}.orig"

	local packed=0
	if upx --best --lzma "$bin" >/dev/null 2>&1; then
		packed=1
	else
		cp -p "${bin}.orig" "$bin"
		if upx --best "$bin" >/dev/null 2>&1; then
			packed=1
		fi
	fi

	if [ "$packed" -ne 1 ] || ! upx -t "$bin" >/dev/null 2>&1; then
		cp -p "${bin}.orig" "$bin"
		rm -f "${bin}.orig"
		echo "[FALLBACK] $rel_path upx pack/verify failed, kept original ($orig_size bytes)" | tee -a "$REPORT_FILE"
		return 0
	fi

	if [ -n "$working_arg" ]; then
		if ! timeout 15 "$QEMU_BIN" -L "$ROOTFS" "$bin" "$working_arg" >/dev/null 2>&1; then
			cp -p "${bin}.orig" "$bin"
			rm -f "${bin}.orig"
			echo "[FALLBACK] $rel_path failed $QEMU_BIN smoke test ('$working_arg'), kept original ($orig_size bytes)" | tee -a "$REPORT_FILE"
			return 0
		fi
	fi

	local new_size
	new_size=$(stat -c%s "$bin")
	if [ "$new_size" -ge "$orig_size" ]; then
		cp -p "${bin}.orig" "$bin"
		rm -f "${bin}.orig"
		echo "[SKIP] $rel_path did not shrink ($orig_size -> $new_size bytes), kept original" | tee -a "$REPORT_FILE"
		return 0
	fi

	rm -f "${bin}.orig"
	echo "[OK] $rel_path: $orig_size -> $new_size bytes (qemu '${working_arg:-none}' verified)" | tee -a "$REPORT_FILE"
}

pack_and_verify "usr/bin/openlist" "version" "--version" "--help" "-h"
pack_and_verify "usr/bin/sing-box" "version" "--help"
pack_and_verify "usr/libexec/mihomo" "-v" "-h"
pack_and_verify "usr/bin/yq" "--version" "--help"
