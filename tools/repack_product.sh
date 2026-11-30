#!/usr/bin/env bash
# Fast product.img repack for scout without triggering Soong/Ninja.
# Optional: set ADB_KEYS_FILE=/path/to/adbkey.pub to embed an authorized ADB key.
set -euo pipefail

CRDROID_ROOT="${CRDROID_ROOT:-/root/crdroid}"
OUT_SCOUT="$CRDROID_ROOT/out/target/product/scout"
PRODUCT_STAGE_DIR="${PRODUCT_STAGE_DIR:-$OUT_SCOUT/product}"
SYSTEM_DIR="${SYSTEM_DIR:-$OUT_SCOUT/system}"
IMAGE_INFO="${IMAGE_INFO:-$OUT_SCOUT/obj/PACKAGING/product_intermediates/product_image_info.txt}"
OUTPUT_IMG="${OUTPUT_IMG:-$OUT_SCOUT/product_repacked.img}"
ADB_KEYS_FILE="${ADB_KEYS_FILE:-}"

export PATH="$CRDROID_ROOT/out/host/linux-x86/bin:$PATH"

if [ -n "$ADB_KEYS_FILE" ]; then
    if [ ! -r "$ADB_KEYS_FILE" ]; then
        echo "ERROR: ADB_KEYS_FILE is set but unreadable: $ADB_KEYS_FILE"
        exit 1
    fi
    mkdir -p "$PRODUCT_STAGE_DIR/etc/security"
    cp "$ADB_KEYS_FILE" "$PRODUCT_STAGE_DIR/etc/security/adb_keys"
    chmod 0644 "$PRODUCT_STAGE_DIR/etc/security/adb_keys"
    echo "[+] Embedded adb_keys from $ADB_KEYS_FILE"
fi

# Prevent stale .idsig from breaking PackageManager parsing on static RROs
rm -f "$PRODUCT_STAGE_DIR/overlay/MotCameraIconOverlay.apk.idsig"

cd "$CRDROID_ROOT"
build_image "$PRODUCT_STAGE_DIR" "$IMAGE_INFO" "$OUTPUT_IMG" "$SYSTEM_DIR"
ls -lh "$OUTPUT_IMG"
echo "DONE: $OUTPUT_IMG"
