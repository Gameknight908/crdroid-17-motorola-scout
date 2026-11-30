#!/usr/bin/env bash
# OPTIONAL: Packs MindTheGapps 17.0 ARM64 + optional Pixel AI sysconfig into
# flashable product_gapps.img and system_ext_gapps.img without modifying the
# base vanilla crDroid 17.0 device tree.
#
# Tested MindTheGapps 17.0 package (download separately; not included in repo):
#   Release URL: https://github.com/MindTheGapps/17.0.0-arm64/releases
#   Filename:    MindTheGapps-17.0.0-arm64-20261127_104311.zip
#   SHA256:      3e4cbb79d9b5caf74ebbbfaacf2097a59c48ad9432eaeff4c879842fda3bbd75
#
# Usage:
#   ./build_gapps_images.sh /path/to/MindTheGapps-17.0.0-arm64-*.zip
#   # or: GAPPS_ZIP=/path/to/MindTheGapps.zip ./build_gapps_images.sh
#
# Optional env vars:
#   CRDROID_ROOT=/root/crdroid
#   OUT_IMG_DIR=/path/to/output_dir     (defaults to $CRDROID_ROOT/out/target/product/scout)
#   PRODUCT_RESERVED_SIZE=268435456     (default 256 MiB headroom for product_gapps.img)
#   INCLUDE_PIXEL_AI=1                  (set to 0 to omit pixel_experience_scout.xml)
#   ADB_KEYS_FILE=/path/to/adbkey.pub   (optional: embed authorized ADB key in product/etc/security/adb_keys)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CRDROID_ROOT="${CRDROID_ROOT:-/root/crdroid}"
OUT_SCOUT="$CRDROID_ROOT/out/target/product/scout"
OUT_IMG_DIR="${OUT_IMG_DIR:-$OUT_SCOUT}"
GAPPS_ZIP="${GAPPS_ZIP:-${1:-}}"
PRODUCT_RESERVED_SIZE="${PRODUCT_RESERVED_SIZE:-268435456}"
INCLUDE_PIXEL_AI="${INCLUDE_PIXEL_AI:-1}"
ADB_KEYS_FILE="${ADB_KEYS_FILE:-}"

if [ -z "$GAPPS_ZIP" ] || [ ! -f "$GAPPS_ZIP" ]; then
    echo "Usage: $0 <path/to/MindTheGapps-17.0.0-arm64.zip>"
    echo "  or set GAPPS_ZIP=/path/to/MindTheGapps-17.0.0-arm64.zip"
    exit 1
fi

export PATH="$CRDROID_ROOT/out/host/linux-x86/bin:$PATH"
WORK="${WORK:-/tmp/scout_gapps_work}"
rm -rf "$WORK"
mkdir -p "$WORK/mtg_extract" "$OUT_IMG_DIR"

echo "=== 1. Extracting MindTheGapps 17.0 ==="
unzip -q "$GAPPS_ZIP" -d "$WORK/mtg_extract"

# Mirror MindTheGapps update-binary: remove tablet-only VelvetTitan on phones
rm -rf "$WORK/mtg_extract/system/product/priv-app/VelvetTitan"

echo "=== 2. Staging product + MindTheGapps ==="
cp -a "$OUT_SCOUT/product" "$WORK/stage_product"
cp -a "$WORK/mtg_extract/system/product/." "$WORK/stage_product/"

# Prevent stale .idsig from breaking PackageManager parsing on static RROs
rm -f "$WORK/stage_product/overlay/MotCameraIconOverlay.apk.idsig"

if [ -n "$ADB_KEYS_FILE" ]; then
    if [ ! -r "$ADB_KEYS_FILE" ]; then
        echo "ERROR: ADB_KEYS_FILE is set but unreadable: $ADB_KEYS_FILE"
        exit 1
    fi
    mkdir -p "$WORK/stage_product/etc/security"
    cp "$ADB_KEYS_FILE" "$WORK/stage_product/etc/security/adb_keys"
    chmod 0644 "$WORK/stage_product/etc/security/adb_keys"
fi

if [ "$INCLUDE_PIXEL_AI" = "1" ]; then
    echo "=== 2b. Adding optional Pixel AI sysconfig (pixel_experience_scout.xml) ==="
    mkdir -p "$WORK/stage_product/etc/sysconfig"
    cp "$SCRIPT_DIR/pixel_experience_scout.xml" "$WORK/stage_product/etc/sysconfig/pixel_experience_scout.xml"
    chmod 0644 "$WORK/stage_product/etc/sysconfig/pixel_experience_scout.xml"
fi

echo "=== 3. Staging system_ext + MindTheGapps ==="
cp -a "$OUT_SCOUT/system_ext" "$WORK/stage_system_ext"
cp -a "$WORK/mtg_extract/system/system_ext/." "$WORK/stage_system_ext/"
rm -rf "$WORK/stage_system_ext/priv-app/Provision"

echo "=== 4. Building product_gapps.img ==="
cd "$CRDROID_ROOT"
cp "$OUT_SCOUT/obj/PACKAGING/product_intermediates/product_image_info.txt" "$WORK/product_gapps_info.txt"
sed -i "s/^product_reserved_size=.*/product_reserved_size=$PRODUCT_RESERVED_SIZE/" "$WORK/product_gapps_info.txt"
build_image "$WORK/stage_product" "$WORK/product_gapps_info.txt" "$WORK/product_gapps.img" "$OUT_SCOUT/system"

echo "=== 5. Building system_ext_gapps.img ==="
cp "$OUT_SCOUT/obj/PACKAGING/system_ext_intermediates/system_ext_image_info.txt" "$WORK/system_ext_gapps_info.txt"
build_image "$WORK/stage_system_ext" "$WORK/system_ext_gapps_info.txt" "$WORK/system_ext_gapps.img" "$OUT_SCOUT/system"

echo "=== 6. Writing output images ==="
cp "$WORK/product_gapps.img" "$OUT_IMG_DIR/product_gapps.img"
cp "$WORK/system_ext_gapps.img" "$OUT_IMG_DIR/system_ext_gapps.img"
ls -lh "$OUT_IMG_DIR/product_gapps.img" "$OUT_IMG_DIR/system_ext_gapps.img"

rm -rf "$WORK"
echo "DONE: GApps images written to $OUT_IMG_DIR"
