#!/usr/bin/env bash
# Direct (no-Soong) build of MotCameraIconOverlay.apk using aapt2 + signapk.jar.
# Targets com.motorola.camera5 with Aperture's adaptive + Material You monochrome icon.
# Optionally repacks product.img (set REPACK_PRODUCT=0 to only install the APK into out/).
set -euo pipefail

CRDROID_ROOT="${CRDROID_ROOT:-/root/crdroid}"
OUT_SCOUT="$CRDROID_ROOT/out/target/product/scout"
POUT="$OUT_SCOUT/product"
SOUT="$OUT_SCOUT/system"
TOOLS="$CRDROID_ROOT/out/host/linux-x86/bin"
export PATH="$TOOLS:$PATH"

JAVA_BIN="${JAVA_BIN:-$CRDROID_ROOT/prebuilts/jdk/jdk21/linux-x86/bin/java}"
[ ! -x "$JAVA_BIN" ] && JAVA_BIN="$(command -v java)"

SIGNING_CERT="${SIGNING_CERT:-$CRDROID_ROOT/build/make/target/product/security/testkey.x509.pem}"
SIGNING_KEY="${SIGNING_KEY:-$CRDROID_ROOT/build/make/target/product/security/testkey.pk8}"
REPACK_PRODUCT="${REPACK_PRODUCT:-1}"
OUTPUT_IMG="${OUTPUT_IMG:-$OUT_SCOUT/product_fixed.img}"
WORK="${WORK:-/tmp/scout_cam_overlay}"

cd "$CRDROID_ROOT"
rm -rf "$WORK"
mkdir -p "$WORK" "$POUT/overlay"

"$TOOLS/aapt2" compile \
  --dir device/motorola/scout/rro_overlays/MotCameraIconOverlay/res \
  -o "$WORK/res.zip"

"$TOOLS/aapt2" link \
  -o "$WORK/MotCameraIconOverlay-unsigned.apk" \
  -I "$SOUT/framework/framework-res.apk" \
  --manifest device/motorola/scout/rro_overlays/MotCameraIconOverlay/AndroidManifest.xml \
  --min-sdk-version 37 --target-sdk-version 37 \
  --version-code 1 --version-name 1.0 \
  "$WORK/res.zip"

"$JAVA_BIN" -Djava.library.path="$CRDROID_ROOT/out/host/linux-x86/lib64" \
  -jar "$CRDROID_ROOT/out/host/linux-x86/framework/signapk.jar" \
  -a 4096 --min-sdk-version 37 \
  "$SIGNING_CERT" \
  "$SIGNING_KEY" \
  "$WORK/MotCameraIconOverlay-unsigned.apk" \
  "$POUT/overlay/MotCameraIconOverlay.apk"

rm -f "$POUT/overlay/MotCameraIconOverlay.apk.idsig"
chmod 0644 "$POUT/overlay/MotCameraIconOverlay.apk"

echo "=== Verified APK ==="
"$TOOLS/apksigner" verify -v "$POUT/overlay/MotCameraIconOverlay.apk"

if [ "$REPACK_PRODUCT" = "1" ]; then
    echo "=== Repacking product.img -> $OUTPUT_IMG ==="
    "$TOOLS/build_image" \
      "$POUT" \
      "$OUT_SCOUT/obj/PACKAGING/product_intermediates/product_image_info.txt" \
      "$OUTPUT_IMG" \
      "$SOUT"
    ls -lh "$OUTPUT_IMG"
fi

rm -rf "$WORK"
echo "DONE: MotCameraIconOverlay.apk installed."
