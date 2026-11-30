#!/usr/bin/env bash
# Direct (no-Soong) vendor hotfix compiler & vendor.img repacker for Motorola Edge 60 Fusion (scout).
# Rebuilds vendor.lineage.health-service.default, updates SELinux CIL/file_contexts.bin,
# applies VNDK34/Jiiov/Wi-Fi/Camera/GNSS/Zygote hotfixes in out/, and repacks vendor.img.
set -euo pipefail

CRDROID_ROOT="${CRDROID_ROOT:-/root/crdroid}"
OUT_SCOUT="$CRDROID_ROOT/out/target/product/scout"
VOUT="$OUT_SCOUT/vendor"
POUT="$OUT_SCOUT/product"
SOUT="$OUT_SCOUT/system"
SEOUT="$OUT_SCOUT/system_ext"
TOOLS="$CRDROID_ROOT/out/host/linux-x86/bin"
export PATH="$TOOLS:$PATH"

CLANG="${CLANG:-$(find "$CRDROID_ROOT/prebuilts/clang/host/linux-x86" -maxdepth 3 -name clang++ -type f | sort | tail -n 1)}"
WORK="${WORK:-/tmp/scout_vendor_fixes}"
ORIG_BACKUP="${ORIG_BACKUP:-/tmp/scout_vendor_selinux_orig}"
OUTPUT_IMG="${OUTPUT_IMG:-$OUT_SCOUT/vendor_fixed.img}"

if [ ! -d "$VOUT" ] || [ ! -x "$TOOLS/build_image" ]; then
    echo "ERROR: Expected built output tree and host tools in $CRDROID_ROOT/out/"
    exit 1
fi
if [ ! -x "$CLANG" ]; then
    echo "ERROR: clang++ not found (set CLANG=/path/to/clang++)."
    exit 1
fi

cd "$CRDROID_ROOT"
rm -rf "$WORK"
mkdir -p "$WORK/aidl_src" "$WORK/aidl_inc"

echo "=== 1. Wi-Fi PMF/SAE Overlay ==="
cp device/motorola/scout/configs/wifi/wpa_supplicant.conf "$VOUT/etc/wifi/wpa_supplicant.conf"
cp device/motorola/scout/configs/wifi/wpa_supplicant_overlay.conf "$VOUT/etc/wifi/wpa_supplicant_overlay.conf"
chmod 0644 "$VOUT/etc/wifi/wpa_supplicant.conf" "$VOUT/etc/wifi/wpa_supplicant_overlay.conf"

echo "=== 2. Jiiov Fingerprint (jv_hal) + Module Path Fix ==="
cp vendor/motorola/scout/proprietary/vendor/bin/hw/android.hardware.biometrics.fingerprint-service-jv \
   "$VOUT/bin/hw/android.hardware.biometrics.fingerprint-service-jv"
chmod 0755 "$VOUT/bin/hw/android.hardware.biometrics.fingerprint-service-jv"
cp vendor/motorola/scout/proprietary/vendor/etc/init/android.hardware.biometrics.fingerprint-service-jv2.rc \
   "$VOUT/etc/init/android.hardware.biometrics.fingerprint-service-jv2.rc"
chmod 0644 "$VOUT/etc/init/android.hardware.biometrics.fingerprint-service-jv2.rc"
mkdir -p "$VOUT/lib64/hw"
cp vendor/motorola/scout/proprietary/vendor/lib64/hw/anc.hal.so "$VOUT/lib64/hw/anc.hal.so"
chmod 0644 "$VOUT/lib64/hw/anc.hal.so"
sed -i 's|/vendor/lib/modules/\$GKI_PATH/|/vendor_dlkm/lib/modules/|g' "$VOUT/bin/init.oem.fingerprint2.sh"

echo "=== 3. Direct Compile: vendor.lineage.health-service.default ==="
"$TOOLS/aidl" --lang=ndk --structured --stability=vintf \
  -I hardware/lineage/interfaces/health/aidl \
  -h "$WORK/aidl_inc" -o "$WORK/aidl_src" \
  hardware/lineage/interfaces/health/aidl/vendor/lineage/health/ChargingControlSupportedMode.aidl \
  hardware/lineage/interfaces/health/aidl/vendor/lineage/health/ChargingLimitInfo.aidl \
  hardware/lineage/interfaces/health/aidl/vendor/lineage/health/FastChargeMode.aidl \
  hardware/lineage/interfaces/health/aidl/vendor/lineage/health/IChargingControl.aidl \
  hardware/lineage/interfaces/health/aidl/vendor/lineage/health/IFastCharge.aidl

BIONIC_INC="-isystem bionic/libc/include -isystem bionic/libc/kernel/uapi -isystem bionic/libc/kernel/uapi/asm-arm64 -isystem bionic/libc/kernel/android/scsi -isystem bionic/libc/kernel/android/uapi"
CXX_INC="-isystem external/libcxx/include -isystem external/libcxxabi/include"
ANDROID_INC="-I $WORK/aidl_inc -I hardware/lineage/interfaces/health/aidl/default -I frameworks/native/libs/binder/ndk/include_cpp -I frameworks/native/libs/binder/ndk/include_ndk -I frameworks/native/libs/binder/ndk/include_platform -I system/libbase/include -I system/logging/liblog/include -I system/core/libcutils/include"

CRT_BEGIN=$(find out/soong/.intermediates/bionic/libc/crtbegin_dynamic -name "crtbegin_dynamic.o" -path "*arm64*" | head -n 1)
CRT_END=$(find out/soong/.intermediates/bionic/libc/crtend_android -name "crtend_android.o" -path "*arm64*" | head -n 1)
LIBC_SO=$(find out/soong/.intermediates/bionic/libc/libc -name "libc.so" -path "*arm64*" | head -n 1)
LIBM_SO=$(find out/soong/.intermediates/bionic/libm/libm -name "libm.so" -path "*arm64*" | head -n 1)
LIBDL_SO=$(find out/soong/.intermediates/bionic/libdl/libdl -name "libdl.so" -path "*arm64*" | head -n 1)
LIBCXX_SO="$VOUT/lib64/libc++.so"; [ ! -f "$LIBCXX_SO" ] && LIBCXX_SO="$SOUT/lib64/libc++.so"
LIBBASE_SO="$VOUT/lib64/libbase.so"; [ ! -f "$LIBBASE_SO" ] && LIBBASE_SO="$SOUT/lib64/libbase.so"
LIBLOG_SO="$SOUT/lib64/liblog.so"
LIBBINDER_NDK_SO=$(find out/soong/.intermediates/frameworks/native/libs/binder/ndk/libbinder_ndk -name "libbinder_ndk.so" -path "*arm64*" -path "*vendor*" | head -n 1)
[ -z "$LIBBINDER_NDK_SO" ] && LIBBINDER_NDK_SO="$SOUT/lib64/libbinder_ndk.so"

"$CLANG" --target=aarch64-linux-android34 -mno-outline-atomics \
  -std=c++20 -O2 -fPIE -nostdlib -nostdlibinc -fno-exceptions \
  -D__ANDROID_VNDK__ -D__ANDROID_VENDOR__ \
  -DHEALTH_CHARGING_CONTROL_CHARGING_PATH='"/sys/module/qpnp_adaptive_charge/parameters/upper_limit"' \
  -DHEALTH_CHARGING_CONTROL_CHARGING_ENABLED='"-1"' \
  -DHEALTH_CHARGING_CONTROL_CHARGING_DISABLED='"1"' \
  -DHEALTH_CHARGING_CONTROL_SUPPORTS_TOGGLE \
  -DHEALTH_FAST_CHARGE_NODE=std::nullopt \
  -DHEALTH_FAST_CHARGE_VALUE_NONE=std::nullopt \
  -DHEALTH_FAST_CHARGE_VALUE_FAST_CHARGE=std::nullopt \
  -DHEALTH_FAST_CHARGE_VALUE_SUPER_FAST_CHARGE=std::nullopt \
  $CXX_INC $BIONIC_INC $ANDROID_INC \
  -Wl,-dynamic-linker,/system/bin/linker64 -Wl,--gc-sections -pie \
  "$CRT_BEGIN" \
  "$WORK"/aidl_src/vendor/lineage/health/*.cpp \
  hardware/lineage/interfaces/health/aidl/default/ChargingControl.cpp \
  hardware/lineage/interfaces/health/aidl/default/FastCharge.cpp \
  hardware/lineage/interfaces/health/aidl/default/service.cpp \
  "$LIBBINDER_NDK_SO" "$LIBBASE_SO" "$LIBLOG_SO" "$LIBCXX_SO" "$LIBC_SO" "$LIBM_SO" "$LIBDL_SO" \
  "$CRT_END" \
  -o "$VOUT/bin/hw/vendor.lineage.health-service.default"

chmod 0755 "$VOUT/bin/hw/vendor.lineage.health-service.default"
cp hardware/lineage/interfaces/health/aidl/default/vendor.lineage.health-service.default.rc "$VOUT/etc/init/"
cp hardware/lineage/interfaces/health/aidl/default/vendor.lineage.health-service.default.xml "$VOUT/etc/vintf/manifest/"
chmod 0644 "$VOUT/etc/init/vendor.lineage.health-service.default.rc" "$VOUT/etc/vintf/manifest/vendor.lineage.health-service.default.xml"

echo "=== 4. SELinux (vendor_sepolicy.cil, precompiled_sepolicy, file_contexts.bin) ==="
mkdir -p "$ORIG_BACKUP"
if [ ! -f "$ORIG_BACKUP/vendor_sepolicy.cil" ] && ! grep -q "SCOUT_VENDOR_FIXES" "$VOUT/etc/selinux/vendor_sepolicy.cil"; then
    cp "$VOUT/etc/selinux/vendor_sepolicy.cil" "$ORIG_BACKUP/vendor_sepolicy.cil"
    cp "$VOUT/etc/selinux/vendor_file_contexts" "$ORIG_BACKUP/vendor_file_contexts"
    cp "$VOUT/etc/selinux/vendor_property_contexts" "$ORIG_BACKUP/vendor_property_contexts"
fi
if [ -f "$ORIG_BACKUP/vendor_sepolicy.cil" ]; then
    cp "$ORIG_BACKUP/vendor_sepolicy.cil" "$VOUT/etc/selinux/vendor_sepolicy.cil"
    cp "$ORIG_BACKUP/vendor_file_contexts" "$VOUT/etc/selinux/vendor_file_contexts"
    cp "$ORIG_BACKUP/vendor_property_contexts" "$VOUT/etc/selinux/vendor_property_contexts"
fi

if ! grep -q "SCOUT_VENDOR_FIXES" "$VOUT/etc/selinux/vendor_sepolicy.cil"; then
cat >> "$VOUT/etc/selinux/vendor_sepolicy.cil" << 'EOF'

;; === SCOUT_VENDOR_FIXES (Jiiov FP + Charging Control) ===
(allow vendor_moto_init_shell ctl_stop_prop_202604 (property_service (set)))
(allow vendor_moto_init_shell ctl_stop_prop_202604 (file (read getattr map open)))

(allow hal_fingerprint_default vendor_persist_fingerprint_file (dir (ioctl read write create getattr setattr lock rename open watch watch_reads add_name remove_name reparent search rmdir)))
(allow hal_fingerprint_default vendor_persist_fingerprint_file (file (ioctl read write create getattr setattr lock append map unlink rename open watch watch_reads)))
(allow hal_fingerprint_default ion_device_202604 (chr_file (ioctl read write getattr lock append map open watch watch_reads)))
(allow hal_fingerprint_default input_device_202604 (dir (ioctl read getattr lock open watch watch_reads search)))
(allow hal_fingerprint_default input_device_202604 (chr_file (ioctl read getattr lock map open watch watch_reads)))

(allow tee_202604 vendor_persist_fingerprint_file (dir (ioctl read write getattr lock open watch watch_reads add_name remove_name search)))
(allow tee_202604 vendor_persist_fingerprint_file (file (ioctl read write create getattr setattr lock append map unlink rename open watch watch_reads)))

(type vendor_sysfs_adaptive_charge)
(roletype object_r vendor_sysfs_adaptive_charge)
(typeattributeset fs_type (vendor_sysfs_adaptive_charge))
(typeattributeset sysfs_type (vendor_sysfs_adaptive_charge))
(genfscon sysfs "/module/qpnp_adaptive_charge/parameters" (u object_r vendor_sysfs_adaptive_charge ((s0) (s0))))
(allow hal_lineage_health_default vendor_sysfs_adaptive_charge (dir (ioctl read getattr lock open watch watch_reads search)))
(allow hal_lineage_health_default vendor_sysfs_adaptive_charge (file (ioctl read write getattr lock append map open watch watch_reads)))
EOF
fi

if ! grep -q "SCOUT_VENDOR_FIXES" "$VOUT/etc/selinux/vendor_file_contexts"; then
cat >> "$VOUT/etc/selinux/vendor_file_contexts" << 'EOF'

# === SCOUT_VENDOR_FIXES (Jiiov FP) ===
/vendor/bin/hw/android\.hardware\.biometrics\.fingerprint-service-jv                  u:object_r:hal_fingerprint_default_exec:s0
/dev/jiiov_fp                                                                           u:object_r:fingerprint_device:s0
/data/vendor/jiiov(/.*)?                                                                u:object_r:fingerprint_vendor_data_file:s0
/mnt/vendor/persist/jiiov(/.*)?                                                         u:object_r:vendor_persist_fingerprint_file:s0
/mnt/vendor/persist/fps(/.*)?                                                           u:object_r:vendor_persist_fingerprint_file:s0
/mnt/vendor/persist/goodix(/.*)?                                                        u:object_r:vendor_persist_fingerprint_file:s0
EOF
fi

if ! grep -q "SCOUT_VENDOR_FIXES" "$VOUT/etc/selinux/vendor_property_contexts"; then
cat >> "$VOUT/etc/selinux/vendor_property_contexts" << 'EOF'

# === SCOUT_VENDOR_FIXES (Jiiov FP) ===
vendor.anc.fingerprint.learning  u:object_r:vendor_mot_prop:s0
vendor.fingerprint.cali          u:object_r:vendor_mot_prop:s0
EOF
fi

"$TOOLS/secilc" -m -M true -G -c 30 \
  "$SOUT/etc/selinux/plat_sepolicy.cil" \
  "$SOUT/etc/selinux/mapping/202604.cil" \
  "$SEOUT/etc/selinux/system_ext_sepolicy.cil" \
  "$SEOUT/etc/selinux/mapping/202604.cil" \
  "$POUT/etc/selinux/product_sepolicy.cil" \
  "$POUT/etc/selinux/mapping/202604.cil" \
  "$VOUT/etc/selinux/plat_pub_versioned.cil" \
  "$VOUT/etc/selinux/vendor_sepolicy.cil" \
  -o "$VOUT/etc/selinux/precompiled_sepolicy" \
  -f /dev/null

cat \
  "$SOUT/etc/selinux/plat_file_contexts" \
  "$SEOUT/etc/selinux/system_ext_file_contexts" \
  "$POUT/etc/selinux/product_file_contexts" \
  "$VOUT/etc/selinux/vendor_file_contexts" \
  > "$WORK/merged_file_contexts"
"$TOOLS/sefcontext_compile" -o "$WORK/file_contexts.bin" "$WORK/merged_file_contexts"

cp "$OUT_SCOUT/obj/PACKAGING/vendor_intermediates/vendor_image_info.txt" "$WORK/vendor_image_info.txt"
sed -i "s|^vendor_selinux_fc=.*|vendor_selinux_fc=$WORK/file_contexts.bin|" "$WORK/vendor_image_info.txt"

echo "=== 5. Verify Base Vendor Hotfixes (Zygote, VNDK34 tinyxml2, milos DB, libmnl) ==="
sed -i 's/^ro\.zygote=zygote64_32$/ro.zygote=zygote64/' "$VOUT/build.prop"
cp prebuilts/vndk/v34/arm64/arch-arm64-armv8-a/shared/vndk-core/libtinyxml2.so "$VOUT/lib64/libtinyxml2.so"
if [ ! -d "$VOUT/bin/crossbuild/DataSet/SQLiteModule/db/tuning_DB/mot_scout_imx896_mipi_raw_milos" ]; then
    cp -a "$VOUT/bin/crossbuild/DataSet/SQLiteModule/db/tuning_DB/mot_scout_imx896_mipi_raw" \
          "$VOUT/bin/crossbuild/DataSet/SQLiteModule/db/tuning_DB/mot_scout_imx896_mipi_raw_milos"
fi
cp vendor/motorola/scout/proprietary/vendor/lib64/mt6878/libmnl.so "$VOUT/lib64/libmnl.so"
cp vendor/motorola/scout/proprietary/vendor/lib64/mt6878/libmnl.so "$VOUT/lib64/mt6878/libmnl.so"

echo "=== 6. Build vendor.img -> $OUTPUT_IMG ==="
"$TOOLS/build_image" "$VOUT" "$WORK/vendor_image_info.txt" "$OUTPUT_IMG" "$SOUT"
ls -lh "$OUTPUT_IMG"
rm -rf "$WORK"
echo "DONE: $OUTPUT_IMG"
