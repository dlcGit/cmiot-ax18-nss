#!/bin/bash
set -euo pipefail

GNUTLS_FILE="./feeds/packages/libs/gnutls/Makefile"
if [ -f "$GNUTLS_FILE" ] && ! grep -q -- "--without-tpm2" "$GNUTLS_FILE"; then
	sed -i '/package.mk/a CONFIGURE_ARGS += --without-tpm2' "$GNUTLS_FILE"
	echo "gnutls TPM2 auto-detect disabled."
fi

IMAGE_MK="./include/image.mk"
if [ "${WRT_UPX:-false}" = "true" ] && [ -f "$IMAGE_MK" ] && ! grep -q "PackRootfs.sh" "$IMAGE_MK"; then
	sed -i '/\$(STAGING_DIR_HOST)\/bin\/mksquashfs4/i \	$(if $(wildcard $(GITHUB_WORKSPACE)/Scripts/PackRootfs.sh),$(GITHUB_WORKSPACE)/Scripts/PackRootfs.sh $(call mkfs_target_dir,$(1)))' "$IMAGE_MK"
	echo "Hooked PackRootfs.sh into include/image.mk for UPX rootfs packing."
fi
