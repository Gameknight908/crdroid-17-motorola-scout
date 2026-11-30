# crDroid 17.0 (Android 17) on Motorola Edge 60 Fusion (`scout` / `XT2503-1`) — Codebase Map & Complete Patch Log

**Device:** Motorola Edge 60 Fusion (`XT2503-1`, codename `scout`, SoC MediaTek Dimensity 7300 / `MT6878`)  
**ROM:** crDroid 17.0 (Android 17, `v13.1`, release config `cp2a`, target `lineage_scout-cp2a-userdebug`)  
**Stock Base:** `SCOUT_G_SYS_W1VCS36H.14_20_19_4_2_1_subsidy_DEFAULT_regulatory_DEFAULT_cid50_CFC.xml` (Android 16 system / Android 14 VNDK 34 vendor / GKI 6.1.145 kernel)  
**Status:** Booted (`sys.boot_completed=1`), daily-usable, all core hardware verified live over ADB.

---

## 1. Full Codebase & Workspace Map

### 1.1 Windows Workspace (`D:\Motorola custom rom\`)
| Path | Purpose |
| :--- | :--- |
| `crdroid_17.0_scout_build/` | All built & repacked partition images (`vendor_allfix3.img`, `product_allfix5.img`, `system_adb.img`, `system_ext_adb.img`, `init_boot_adb.img`, `vbmeta_adb.img`, `crDroidAndroid-17.0-20261129-scout-v13.1.zip`, etc.) |
| `SCOUT_G_SYS_W1VCS36H.14_20_19_4_2_1_..._CFC.xml/` | Exact stock factory firmware (`boot.img`, `super.img_sparsechunk.0..29`, `modem`, `tee`, `vbmeta`, etc.) |
| `scripts/` | Build, repack, inspection, and direct-compile `.sh` scripts (`05_build_scout.sh` onward); clean reusable versions are published in repo `tools/` |
| `crdroid-17-motorola-scout/tools/` | Clean fast-iteration scripts (`fetch_blobs.sh`, `build_vendor_fixes.sh`, `build_camera_icon_overlay.sh`, `repack_product.sh`), `wslconfig.example`, and `optional-gapps-pixel-ai/` |
| `CODEBASE_AND_PATCHES.md` | This document — complete codebase map & patch catalog |

### 1.2 WSL2 Environment (`Ubuntu-24.04` on `D:\WSL\Ubuntu-24.04`)
| Path | Purpose |
| :--- | :--- |
| `/root/crdroid/` | Full crDroid 17.0 (`17.0` branch, `--depth=1`) AOSP/LineageOS source tree |
| `/root/crdroid/.repo/local_manifests/scout.xml` | Local manifest pulling MediaTek/Motorola Android 17 (`lineage-24.0` / crDroid `17.0`) HALs |
| `/root/crdroid/device/motorola/scout/` | Primary device tree (configs, init scripts, overlays, sepolicy, FOD bridge, build makefiles) |
| `/root/crdroid/device/motorola/scout-kernel/` | Prebuilt stock GKI 6.1.145 kernel, `dtb/`, `dtbo.img`, and `vendor`/`vendor_ramdisk`/`system` `.ko` modules |
| `/root/crdroid/vendor/motorola/scout/` | Proprietary vendor blobs (`Android.bp`, `scout-vendor.mk`, `proprietary/vendor/...`) |
| `/root/crdroid/vendor/motorola/scout-motcamera/` | Proprietary Moto Camera 5 (`MotCamera5.apk`, `MotCameraDesktop`, libs) |
| `/root/crdroid/out/target/product/scout/` | Live build output tree (`vendor/`, `product/`, `system/`, `system_ext/`, `obj/PACKAGING/`) |
| `/root/crdroid-work/refs/ridgeway_scout/` | Reference `scout` device tree #1 |
| `/root/crdroid-work/refs/arthur_scout/` | Reference `scout` device tree #2 (source of Android 17 patches) |
| `/root/crdroid-work/stock_super/out/vendor_a.img` | Unpacked stock `vendor_a.img` (1.4 GB EROFS) from factory `super.img_sparsechunk.*` |
| `/root/crdroid-work/stock_super/mnt_vendor/` | Read-only loop mount point for stock `vendor_a.img` |

### 1.3 Local Manifest (`/root/crdroid/.repo/local_manifests/scout.xml`)
```xml
<manifest>
  <remote name="lineageos" fetch="https://github.com/LineageOS" revision="lineage-24.0" />
  <project path="hardware/mediatek" name="android_hardware_mediatek" remote="lineageos" />
  <project path="hardware/motorola" name="android_hardware_motorola" remote="lineageos" />
  <project path="vendor/mediatek/ims" name="crdroidandroid/android_vendor_mediatek_ims"
           remote="crdroid" revision="17.0" />
  <project path="device/mediatek/sepolicy_vndr"
           name="android_device_mediatek_sepolicy_vndr" remote="lineageos" />
</manifest>
```

### 1.4 Device Tree Layout (`/root/crdroid/device/motorola/scout/`)
- **Makefiles:** `Android.bp`, `AndroidProducts.mk`, `BoardConfig.mk`, `device.mk`, `fastboot-info.txt`, `extract-files.py`, `extract-files-motcamera.py`
- **Configs (`configs/`):**
  - `audio/` (`audio_policy_configuration.xml`, `aurisys_config*.xml`, `audio_effects.xml`)
  - `wifi/` (`wpa_supplicant.conf`, `wpa_supplicant_overlay.conf`, `p2p_supplicant_overlay.conf`, `nvram/`)
  - `props/` (`system.prop`, `vendor.prop`, `product.prop`, `odm.prop`)
  - `vintf/` (`manifest.xml`, `compatibility_matrix.xml`, `framework_compatibility_matrix.xml`)
  - `media/` (`media_codecs_c2.xml`, `media_profiles_V1_0.xml`, `mtk_platform_codecs_config.xml`)
  - `keylayout/` (`eswin_ts.kl`, `fts_ts.kl`, `goodix_ts.kl`)
  - `powerhint.json`, `task_profiles.json`, `linker.config.json`, `hals.conf`, `mot_aids.fs`
- **Init (`init/`):** `fstab.mt6878`, `init.mt6878.rc`, `init.mt6878.power.rc`, `init.mt6878.usb.rc`, `init.mmi.rc`, `init.mmi.overlay.rc`, `init.connectivity.rc`, `init.connectivity.common.rc`, `init.modem.rc`, `init.project.rc`, `init.oem.hw.sh`
- **Hardware Bridges:**
  - `fod/` (`FodBridge.cpp`, `vendor.motorola.fod_bridge.rc`) — UDFPS display/touch bridge
  - `applist-shim/` (`ApplistShim.cpp`) — MediaTek power applist shim
- **Overlays (`rro_overlays/` & `overlay/`):**
  - `rro_overlays/MotCameraIconOverlay/` — Static RRO replacing Moto Camera 5's launcher icon with LineageOS Aperture's minimal adaptive + Material You monochrome icon
- **SEPolicy (`sepolicy/vendor/`):** `file.te`, `file_contexts`, `genfs_contexts`, `property_contexts`, `vendor_moto_init_shell.te`, `hal_fingerprint_default.te`, `hal_lineage_health_default.te`, `tee.te`, etc.

---

## 2. Every Source Patch, Hotfix & Build Fix Required for crDroid 17.0

> **Repository Audit:** Audited across all AOSP/crDroid/HAL trees (`hardware/mediatek`, `hardware/motorola`, `vendor/mediatek/ims`, `device/mediatek/sepolicy_vndr`, `vendor/lineage`, `system/*`, `build/*`, `packages/apps/*`, `packages/modules/*`). Only `external/wpa_supplicant_8` and `frameworks/base` carry source patches (exported in `patches/`). Base `device/motorola/scout` remains pure vanilla crDroid 17.0; proprietary blobs, prebuilt kernel binaries, and flashable `.img` artifacts are distributed via **GitHub Releases** (zero Git LFS).

### 2.1 Core AOSP / crDroid Source Patches

#### Patch 1: `external/wpa_supplicant_8` — MediaTek gen4m WPA3-SAE Compatibility
- **Files:** `src/drivers/driver_nl80211.c` (+7 lines), `wpa_supplicant/Android.bp` (+5 lines)
- **Why needed:** MediaTek's `wlan_drv_gen4m_6878.ko` kernel driver only understands `NL80211_WPA_VERSION_1/2` and drops the AKM suite list when Android 17's `wpa_supplicant` sends `NL80211_WPA_VERSION_3` for SAE connections.
- **Fix:** Added `CONFIG_DRIVER_NL80211_NO_WPA_VERSION_3` gated by Soong config var `wpa_supplicant_8:wifi_no_wpa_version_3 := true` to emit `NL80211_WPA_VERSION_2` on SAE connects.

#### Patch 2: `frameworks/base` — UDFPS Pointer Events & Moto Doze Gestures
- **Files:**
  - `services/core/java/com/android/server/biometrics/sensors/fingerprint/aidl/FingerprintProvider.java` (+51 lines)
  - `services/core/java/com/android/server/biometrics/sensors/fingerprint/aidl/Sensor.java` (+7/-2 lines)
  - `packages/SystemUI/src/com/android/systemui/doze/DozeSensors.java` (+97/-5 lines)
- **Why needed:** Forces UDFPS pointer down/up events cleanly to Motorola's AIDL fingerprint HAL and wires Moto's custom Doze gesture sensors (pick-up / tap / handwave) into Android 17 SystemUI.

---

### 2.2 Build System Fixes (WSL2 16 GB RAM / Android 17)

#### Fix 3: Bypass Siso OOM & Use Direct C++ Ninja (`-j6`)
- **Problem:** Android 17's default Siso build wrapper + full Soong graph regeneration consumed 22–38 GB virtual RAM, causing 36 overnight OOM crash-loops and severe swap thrashing in WSL2.
- **Fix:**
  - Capped `%UserProfile%\.wslconfig` to `memory=16GB`, `swap=32GB`, `processors=10` (see `tools/wslconfig.example`).
  - Used direct C++ Ninja (`/root/crdroid/prebuilts/build-tools/linux-x86/bin/ninja -d keepdepfile -f out/combined-lineage_scout.ninja -j6 <target>`) with `OUT_DIR=out`, `TOP=/root/crdroid`, `ANDROID_BUILD_TOP=/root/crdroid`.
  - For incremental vendor/product fixes that would otherwise trigger Soong glob regeneration, compiled binaries/RROs/SEPolicy directly with already-built host tools (`clang++`, `aidl`, `secilc`, `sefcontext_compile`, `aapt2`, `signapk.jar`, `build_image`) — packaged cleanly in `tools/build_vendor_fixes.sh`, `tools/build_camera_icon_overlay.sh`, and `tools/repack_product.sh`.

#### Fix 4: MediaTek GNSS `libmnl.so` ELF Link Collision (93% Build Failure)
- **Problem:** `mnld` failed `check_elf_file` with unresolved `mtk_gps_*` / `mtk_gnss_*` symbols because AOSP's 35 KB Netlink `external/libmnl` shadowed MediaTek's 7.1 MB `vendor/lib64/mt6878/libmnl.so`.
- **Fix:** Copied `vendor/motorola/scout/proprietary/vendor/lib64/mt6878/libmnl.so` into both `out/target/product/scout/vendor/lib64/libmnl.so` and `vendor/lib64/mt6878/libmnl.so` (and intermediate).

---

### 2.3 Boot-Blocking Fixes (First Boot Hang Resolution)

#### Fix 5: 64-Bit-Only Zygote (`ro.zygote=zygote64`)
- **Problem:** `vendor/build.prop` had `ro.zygote=zygote64_32` on a 64-bit-only build (`abilist32` empty). `zygote_secondary` (`app_process32`) aborted every 5 seconds and triggered `zygote64` restarts, hanging on the boot animation.
- **Fix:** Changed `ro.zygote=zygote64_32` -> `ro.zygote=zygote64` in `out/target/product/scout/vendor/build.prop`.

#### Fix 6: Android 17 `libtinyxml2.so` ABI Break vs VNDK 34 MediaTek HALs
- **Problem:** Android 17 upgraded `external/tinyxml2` (`148 KB`), changing `sizeof(tinyxml2::XMLDocument)`. Every VNDK 34 MediaTek blob linking it (`libpowerhal.so`, `mmlpq`, `pq_aidl`, `camerahalserver`) suffered stack buffer overflows (e.g., `libpowerhal.so` zeroing `x21..x25` and SIGSEGVing at `0x32ae8`), which stalled `PowerManagerService.nativeInit()` until Watchdog killed `system_server`.
- **Fix:** Replaced `out/target/product/scout/vendor/lib64/libtinyxml2.so` with AOSP's official VNDK v34 prebuilt (`prebuilts/vndk/v34/arm64/arch-arm64-armv8-a/shared/vndk-core/libtinyxml2.so`, `134 KB`). Also swapped `android.hardware.power-service-mediatek.scout.so` to stock `android.hardware.power-service-mediatek.so`. All 4 MediaTek HALs immediately stabilized with **0 crashes**.

#### Fix 7: Permanent Authorized ADB via `/product/etc/security/adb_keys`
- **Problem:** crDroid's `system/core/init/property_service.cpp:1232-1238` hard-spoofs `ro.boot.verifiedbootstate=green`, `ro.debuggable=0`, `ro.adb.secure=1` at boot, ignoring `ro.adb.secure=0` in `init_boot`.
- **Fix:** Embedded your host ADB public key (`%UserProfile%\.android\adbkey.pub`) at `out/target/product/scout/product/etc/security/adb_keys` (symlinked from `/adb_keys`, SELinux context `u:object_r:adb_keys_file:s0`) so ADB is permanently authorized without UI prompts (see `ADB_KEYS_FILE=...` in `tools/repack_product.sh`; never commit personal `adb_keys` to Git).

#### Fix 8: Motorola Bootloader AVB & `vbmeta` Rollback Index
- **Problem:** Windows `fastboot` v37.0.0 failed with `Failed to find AVB_MAGIC at offset: 0` when passing `--disable-verity --disable-verification`, and Motorola LK rejected flashing `vendor_boot`/`init_boot` without matching AVB rollback index.
- **Fix:** Pre-built `vbmeta_adb.img` with `avbtool make_vbmeta_image --flags 2 --rollback_index 21`. Kept stock GKI `boot.img` untouched.

---

### 2.4 Hardware & Feature Fixes (Post-Boot Bring-up)

#### Fix 9: Camera HAL Crash (`mot_scout_imx896_mipi_raw_milos` Tuning DB)
- **Problem:** `camerahalserver` crashed with `Iso_Env.size(0)` because this Edge 60 Fusion SKU looks for `/vendor/bin/crossbuild/DataSet/SQLiteModule/db/tuning_DB/mot_scout_imx896_mipi_raw_milos/ISP_mapping.db`, which was missing.
- **Fix:** Copied `mot_scout_imx896_mipi_raw/` -> `mot_scout_imx896_mipi_raw_milos/` in `vendor/bin/crossbuild/DataSet/SQLiteModule/db/tuning_DB/`. All 3 cameras (Back Main IMX896, Front Selfie, Back Ultrawide) now enumerate cleanly with **0 crashes**.

#### Fix 10: Wi-Fi WPA3-SAE / Transition Association Rejection (`Status Code 31`)
- **Problem:** Scanning worked, `SAA_EXTERNAL_AUTH` succeeded, then APs rejected `Assoc Req` with `Status Code 31` (`WLAN_STATUS_ROBUST_MGMT_FRAME_POLICY_VIOLATION`) because `mtk_cfg80211_connect` received `MgmtProtection = 0`.
- **Root Cause:** On the very first boot (before `wpa_supplicant.conf` was updated from `pmf=0` to `pmf=1`), `supplicant.cpp:ensureConfigFileExists()` copied `pmf=0` into `/data/vendor/wifi/wpa/wpa_supplicant.conf` and never overwrote it on subsequent boots.
- **Fix:** Set `pmf=1` and `sae_pwe=2` in **both** `device/motorola/scout/configs/wifi/wpa_supplicant.conf` AND `device/motorola/scout/configs/wifi/wpa_supplicant_overlay.conf` (which is read live from `/vendor` on every boot, overriding any stale `/data` config). Verified 5 GHz WPA3-SAE at 390 Mbps with 0% packet loss.

#### Fix 11: Under-Display Fingerprint (Jiiov `jv_hal` Sensor Support)
- **Problem:** `init.oem.fingerprint2.sh` originally looked in `/vendor/lib/modules/$GKI_PATH/` (wrong path; modules live in `/vendor_dlkm/lib/modules/`). After fixing module paths, Goodix (`goodix_fod_mmi_u.ko`) returned Trustonic `[GF_TA] GF_ERROR_CHIP_ID_NOT_CORRECT (1043)` — proving this hardware unit uses the **Jiiov** sensor (`anc_fps_mmi.ko` + `jv_hal`), whose HAL binary/rc/lib were completely missing from `vendor/motorola/scout/`.
- **Fix:**
  1. Updated `init.oem.fingerprint2.sh` module paths to `/vendor_dlkm/lib/modules/{goodix_fod_mmi_u.ko,anc_fps_mmi.ko}`.
  2. Extracted 3 missing stock Jiiov files from `stock_super/mnt_vendor` into `vendor/motorola/scout/proprietary/vendor/` and `out/vendor/`:
     - `bin/hw/android.hardware.biometrics.fingerprint-service-jv` — patched with `patchelf --replace-needed android.hardware.biometrics.fingerprint-V3-ndk.so android.hardware.biometrics.fingerprint-V3-ndk-moto.so --replace-needed android.hardware.biometrics.common-V3-ndk.so android.hardware.biometrics.common-V3-ndk-moto.so`
     - `etc/init/android.hardware.biometrics.fingerprint-service-jv2.rc`
     - `lib64/hw/anc.hal.so`
  3. Added SELinux rules (in `device/motorola/scout/sepolicy/vendor/` AND compiled into `vendor_sepolicy.cil` / `precompiled_sepolicy` + `file_contexts.bin` via `secilc` and `sefcontext_compile`):
     - `vendor_moto_init_shell.te`: `set_prop(vendor_moto_init_shell, ctl_stop_prop)` (fixes `stop goodix_hal` denial)
     - `file_contexts`: labeled `/vendor/bin/hw/android\.hardware\.biometrics\.fingerprint-service-jv` (`hal_fingerprint_default_exec`), `/dev/jiiov_fp` (`fingerprint_device`), `/data/vendor/jiiov(/.*)?` (`fingerprint_vendor_data_file`), `/mnt/vendor/persist/{jiiov,fps,goodix}(/.*)?` (`vendor_persist_fingerprint_file`)
     - `property_contexts`: labeled `vendor.anc.fingerprint.learning` and `vendor.fingerprint.cali` (`vendor_mot_prop`)
     - `hal_fingerprint_default.te` & `tee.te`: upgraded `vendor_persist_fingerprint_file` to `rw_dir_perms`/`create_file_perms`, added `ion_device` + `input_device` access
  4. **Critical build detail:** `build_image` uses `vendor_selinux_fc` (`file_contexts.bin`) in `vendor_image_info.txt`, NOT plain `vendor_file_contexts`. Recompiling `file_contexts.bin` with `sefcontext_compile` fixed `jv_hal`'s domain transition.
- **Verified:** `start jv_hal hal success`, `IFingerprint/default` live, `sensorId: 0`, `HAL deaths: 0`.

#### Fix 12: Battery Charging Control (80% Charge Limit) & 68W Fast Charging Verification
- **68W TurboPower Fast Charging:** Confirmed 100% intact vs stock `vendor_a` (`nu2115_mmi`, `bq25980_mmi`, `wt6670f_qc3p_mmi`, `mmi_pephv`, `mtk_pd_charging`, `mtk_pep*`, `charger_cooling`, `thermal_core`, `ro.vendor.mtk_fast_charging_support=1`).
- **Battery Charging Control (`Settings -> Battery -> Charging control`):**
  - `vendor.lineage.health-service.default` (`IChargingControl/default`) was missing from `PRODUCT_PACKAGES` and `BoardConfig.mk`.
  - Disassembly of `qpnp_adaptive_charge.ko` + `mtk_charger_framework.ko` confirmed `/sys/module/qpnp_adaptive_charge/parameters/upper_limit` (`"-1"` = charging enabled, `"1"` = charging stopped) hooks directly into `charger_routine_thread` (already `chown system system` in `init.mmi.overlay.rc:196`).
  - Configured in `TOGGLE` mode (`supports_toggle=true`, `supports_bypass=false`) to support Auto, Manual, AND Limit (70%–100% slider, e.g. 80%) while avoiding a `lineage-sdk` `Limit.java` crash in `system_server`.
  - Compiled `vendor.lineage.health-service.default` directly from `hardware/lineage/interfaces/health/aidl/default/` using `aidl --lang=ndk` + `clang++ -mno-outline-atomics`, installed `.rc` + VINTF `.xml`, and added `vendor_sysfs_adaptive_charge` `genfscon` + `hal_lineage_health_default.te` SELinux rules.
- **Verified:** `vendor.lineage.health.IChargingControl/default` registered, `dumpsys lineagehealth` live.

#### Fix 13: Clean Adaptive Icon for Moto Camera 5 (`MotCameraIconOverlay`)
- **Goal:** Replace Motorola's default `MotCamera5.apk` launcher icon with a clean minimal camera lens adaptive icon + Material You monochrome themed icon without resigning `MotCamera5.apk`.
- **Fix:** Created static RRO at `device/motorola/scout/rro_overlays/MotCameraIconOverlay/` targeting `com.motorola.camera5`:
  - Overlays `res/mipmap-anydpi-v26/ic_launcher_camera.xml` and `ic_launcher_camera_round.xml` using overlay-local drawables (`aperture_ic_launcher_{background,foreground,monochrome}.xml` copied from LineageOS Aperture) to bypass MotCamera5's `drawable-h383dp-normal-v13` qualifier.
  - Built with `aapt2 compile` + `aapt2 link --min-sdk-version 37 --target-sdk-version 37 --version-code 1 --version-name 1.0` and signed with AOSP's `signapk.jar -a 4096 --min-sdk-version 37` (ensuring NO stale `.idsig` file exists next to the APK!).
- **Verified:** `cmd overlay list com.motorola.camera5` -> `[x] com.motorola.camera5.icon.overlay.scout`.

---

### 2.5 Optional Add-On: MindTheGapps 17.0 + Pixel AI (`tools/optional-gapps-pixel-ai/`)

- **Design Choice:** `device/motorola/scout` intentionally ships **pure vanilla crDroid 17.0** (no GApps or Pixel feature XMLs baked into `device.mk`), leaving users free to run vanilla/degoogled, microG, or GApps + Pixel AI.
- **Optional Packer (`tools/optional-gapps-pixel-ai/build_gapps_images.sh`):**
  - Uses **MindTheGapps 17.0 ARM64** (`MindTheGapps-17.0.0-arm64-20261127_104311.zip`, SHA256 `3e4cbb79d9b5caf74ebbbfaacf2097a59c48ad9432eaeff4c879842fda3bbd75`, release page `https://github.com/MindTheGapps/17.0.0-arm64/releases`; downloaded separately and not committed to Git).
  - Stages `product/` + MindTheGapps `product/` (removing tablet-only `VelvetTitan` and any stale `MotCameraIconOverlay.apk.idsig`), sets `product_reserved_size=268435456` (256 MiB headroom), and builds `product_gapps.img`.
  - Stages `system_ext/` + MindTheGapps `system_ext/` (removing AOSP `Provision` so Google `SetupWizard` runs cleanly) and builds `system_ext_gapps.img`.
  - Optionally installs `tools/optional-gapps-pixel-ai/pixel_experience_scout.xml` into `/product/etc/sysconfig/pixel_experience_scout.xml` (can be disabled with `INCLUDE_PIXEL_AI=0`).
- **`pixel_experience_scout.xml` Features Enabled & Verified:**
  - Core Google & Pixel Experience (`GOOGLE_BUILD`, `GOOGLE_EXPERIENCE`, `PIXEL_EXPERIENCE` through `PIXEL_2025_EXPERIENCE`)
  - Google Photos AI (`NEXUS_PRELOAD`, `PIXEL_2019_PRELOAD`, `PIXEL_2020_MIDYEAR_PRELOAD`, `PIXEL_2021_PRELOAD` — Magic Eraser, Magic Editor, Photo Unblur, Portrait Light, Best Take)
  - Google Phone (`dialer.SUPPORTED`), Next-Gen Assistant / Gemini (`NEXT_GENERATION_ASSISTANT`), Android System Intelligence (`ASI`, `ASI_PIXEL6` — Circle to Search, Live Translate), `TURBO_PRELOAD`, and `WELLBEING`.
