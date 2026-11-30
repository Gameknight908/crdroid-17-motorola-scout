# crDroid 17.0 for Motorola Edge 60 Fusion (`scout`)

Unified device tree, local manifest, source patches, and fast-iteration tools for **crDroid 17.0** (Android 17, v13.1, `cp2a`) on the **Motorola Edge 60 Fusion** (`XT2503-1`, codename `scout`, MediaTek Dimensity 7300 / `MT6878`).

This repository is **100% zero-LFS**: all multi-hundred-MB proprietary blobs and prebuilt kernel binaries are hosted as standard `.tar.gz` assets on [GitHub Releases (`v1.0-blobs`)](https://github.com/Gameknight908/crdroid-17-motorola-scout/releases/tag/v1.0-blobs) and fetched automatically with [`tools/fetch_blobs.sh`](tools/fetch_blobs.sh).

> **Maintenance Status:**
> This repository is a personal daily-driver port shared as-is and is **only maintained when the author feels like it**. If something breaks on the author's own device, fixes will be pushed; otherwise, do not expect regular updates, active support, or ETAs. **Forks and pull requests are welcome.**

## Device & ROM Overview

- **Device:** Motorola Edge 60 Fusion (`XT2503-1`, codename `scout`)
- **SoC:** MediaTek Dimensity 7300 (`MT6878`)
- **ROM Base:** crDroid 17.0 (Android 17, `v13.1`, release config `cp2a`, target `lineage_scout-cp2a-userdebug`)
- **Kernel / Vendor Base:** Stock GKI 6.1.145 + Android 14 VNDK 34 vendor (`SCOUT_G_SYS_W1VCS36H.14_20_19_4_2_1`)

## Verified Working Features

- **Wi-Fi (2.4 / 5 GHz, WPA2 & WPA3-SAE):** Connected with `pmf=1` / `sae_pwe=2` overlay and `driver_nl80211.c` WPA3 compatibility patch (`wlan_drv_gen4m_6878.ko`)
- **Under-Display Fingerprint (UDFPS):** Supports both **Jiiov (`jv_hal`)** and **Goodix** hardware variants on `XT2503-1` (see sensor note below) + `FodBridge` + `frameworks/base` pointer/HBM support
- **Camera (Moto Camera 5):** All 3 cameras (Back Main IMX896 with `milos` tuning DB, Front Selfie, Back Ultrawide) + clean Aperture-style adaptive & Material You monochrome icon RRO (`MotCameraIconOverlay`)
- **Charging:** 68W TurboPower dual charge-pump stack + LineageOS Charging Control (`vendor.lineage.health-service.default` / `IChargingControl/default` supporting 80% cap)
- **Cellular / Telephony:** Dual-SIM 5G (`NR_SA`) / LTE / VoLTE (`mtkIms` / `IRadioIms`)
- **Connectivity & Sensors:** Bluetooth, NFC, GPS/GNSS (`IGnss/default`, MediaTek `libmnl.so`)
- **Display & Audio:** 120 Hz HDR display (`1220x2712`), Audio HAL, Moto Doze gestures (`DozeSensors.java`)
- **Base ROM:** Pure vanilla **crDroid 17.0** (no GApps or Pixel feature XMLs baked into `device/motorola/scout`, so you can run vanilla/degoogled, microG, or add GApps + Pixel AI via `tools/optional-gapps-pixel-ai/`)
- **Extras:** crDroid GameSpace

> **Sensor Note (`XT2503-1` UDFPS — Jiiov `jv_hal` vs Goodix):**
> Motorola `XT2503-1` units ship with either a **Goodix** or **Jiiov** under-display optical fingerprint sensor. Stock `init.oem.fingerprint2.sh` originally looked for kernel modules in `/vendor/lib/modules/$GKI_PATH/` instead of `/vendor_dlkm/lib/modules/`, and Goodix fails with `GF_ERROR_CHIP_ID_NOT_CORRECT (1043)` on Jiiov hardware. Both `device/motorola/scout` and the `v1.0-blobs` release include the patched module paths, `anc_fps_mmi.ko`, `android.hardware.biometrics.fingerprint-service-jv`, `anc.hal.so`, and matching SELinux contexts/rules so **Jiiov `jv_hal`** (`IFingerprint/default`) and **Goodix** units are both supported cleanly.

## Repository Structure

```text
.
├── .gitignore
├── LICENSE                                # Apache License 2.0 (device tree, patches, scripts)
├── README.md
├── local_manifests/
│   └── scout.xml                          # LineageOS / crDroid MediaTek & Motorola HAL repos
├── patches/
│   ├── external_wpa_supplicant_8.patch
│   ├── frameworks_base.patch
│   └── apply-patches.sh                   # Helper script to apply AOSP/crDroid tree patches
├── tools/
│   ├── README.md                          # Fast-iteration repacking & build helper guide
│   ├── fetch_blobs.sh                     # 1-command downloader + SHA256 verifier for v1.0-blobs
│   ├── build_vendor_fixes.sh              # Direct no-Soong health HAL, SELinux, and vendor.img builder
│   ├── build_camera_icon_overlay.sh       # Direct aapt2 + signapk.jar MotCameraIconOverlay builder
│   ├── repack_product.sh                  # Fast product.img repacker
│   ├── wslconfig.example                  # Recommended 16 GB RAM / 32 GB swap WSL2 host config
│   └── optional-gapps-pixel-ai/           # 100% optional MindTheGapps 17.0 + Pixel AI image packer
│       ├── build_gapps_images.sh
│       └── pixel_experience_scout.xml
├── docs/
│   └── CODEBASE_AND_PATCHES.md            # Complete codebase map & engineering log
└── device/motorola/
    └── scout/                             # Primary vanilla device tree (configs, init, sepolicy, RROs, bridges)
```

Downloaded and extracted via [`tools/fetch_blobs.sh`](tools/fetch_blobs.sh) (gitignored):
- `vendor/motorola/scout/` — Proprietary vendor blobs (`scout-vendor-blobs-v1.0.tar.gz`)
- `vendor/motorola/scout-motcamera/` — Proprietary Moto Camera 5 APK & libraries (`scout-motcamera-blobs-v1.0.tar.gz`)
- `device/motorola/scout-kernel/` — Prebuilt stock GKI 6.1.145 kernel, DTB/DTBO, and `.ko` modules (`scout-kernel-prebuilts-v1.0.tar.gz`)

## Build Instructions

### 1. Clone This Repository & Fetch Proprietary Blobs

```bash
git clone https://github.com/Gameknight908/crdroid-17-motorola-scout.git
cd crdroid-17-motorola-scout
chmod +x tools/fetch_blobs.sh
./tools/fetch_blobs.sh
```

This downloads `scout-vendor-blobs-v1.0.tar.gz`, `scout-motcamera-blobs-v1.0.tar.gz`, `scout-kernel-prebuilts-v1.0.tar.gz`, and `SHA256SUMS.txt` from the `v1.0-blobs` GitHub Release, verifies SHA256 checksums, and extracts `vendor/motorola/*` and `device/motorola/scout-kernel` into the repo (or pass `/path/to/crdroid` as the first argument to extract directly into your crDroid root).

### 2. Sync crDroid 17.0 & Local Manifest

Initialize your crDroid 17.0 (`17.0` branch) workspace, copy `local_manifests/scout.xml` into `.repo/local_manifests/`, and sync:

```bash
mkdir -p .repo/local_manifests
cp /path/to/crdroid-17-motorola-scout/local_manifests/scout.xml .repo/local_manifests/scout.xml
repo sync -c --no-clone-bundle --no-tags -j$(nproc)
```

### 3. Copy Device & Vendor Trees

```bash
mkdir -p /path/to/crdroid/device/motorola /path/to/crdroid/vendor/motorola
cp -a /path/to/crdroid-17-motorola-scout/device/motorola/* /path/to/crdroid/device/motorola/
cp -a /path/to/crdroid-17-motorola-scout/vendor/motorola/* /path/to/crdroid/vendor/motorola/
```

### 4. Apply Source Patches

```bash
chmod +x /path/to/crdroid-17-motorola-scout/patches/apply-patches.sh
/path/to/crdroid-17-motorola-scout/patches/apply-patches.sh /path/to/crdroid
```

### 5. Build

```bash
cd /path/to/crdroid
source build/envsetup.sh
lunch lineage_scout-cp2a-userdebug
mka bacon
```

> **Note:** On 16 GB RAM hosts (e.g., WSL2), cap Ninja parallelism (`-j4` to `-j6`) or bypass Siso with direct Ninja (`out/combined-lineage_scout.ninja`) to prevent Soong/Ninja OOM. See [tools/wslconfig.example](tools/wslconfig.example), [tools/README.md](tools/README.md), and [docs/CODEBASE_AND_PATCHES.md](docs/CODEBASE_AND_PATCHES.md) for details.

### 6. Optional: GApps + Pixel AI (`tools/optional-gapps-pixel-ai/`)

The base build above is **pure vanilla crDroid 17.0**. If you want Google Apps and Pixel AI features pre-packed into `product_gapps.img` and `system_ext_gapps.img` (without polluting `device/motorola/scout`), download **MindTheGapps 17.0 ARM64** separately and run `tools/optional-gapps-pixel-ai/build_gapps_images.sh`. See [tools/README.md](tools/README.md) for exact package details and SHA256.

## Flashing Instructions (`fastbootd`)

> **CRITICAL SAFETY WARNINGS:**
> - **NEVER** flash, erase, or modify `preloader`, `modem`, `efuse`, `nvdata`, `persist`, `seccfg`, `logo`, or stock `boot` (unless building a matching GKI 6.1.145 kernel).
> - **AVB Rollback Index:** Keep `vbmeta` rollback index `>= 21` (`avbtool make_vbmeta_image --flags 2 --rollback_index 21`). Do not downgrade rollback index.

1. Reboot into userspace `fastbootd` (from live ADB or bootloader):
   ```bash
   adb reboot fastboot
   fastboot getvar is-userspace   # must return "yes"
   ```
2. Flash partitions on the active slot (e.g., `_a`):
   ```bash
   fastboot flash vbmeta vbmeta.img
   fastboot flash vbmeta_system vbmeta_system.img
   fastboot flash dtbo dtbo.img
   fastboot flash vendor_boot vendor_boot.img
   fastboot flash init_boot init_boot.img
   fastboot flash system system.img
   fastboot flash system_ext system_ext.img
   fastboot flash system_dlkm system_dlkm.img
   fastboot flash vendor vendor.img
   fastboot flash vendor_dlkm vendor_dlkm.img
   fastboot flash product product.img
   ```
3. On a clean install (or first GApps sideload), format userdata once (`fastboot -w` or **Factory reset -> Format data** in recovery), then reboot:
   ```bash
   fastboot reboot
   ```

## License

- The device tree (`device/motorola/scout`), source patches (`patches/`), local manifest (`local_manifests/`), documentation (`docs/`), and helper scripts (`tools/`) are licensed under the **Apache License 2.0** — see [LICENSE](LICENSE).
- Proprietary vendor binaries, Moto Camera 5 prebuilts, and prebuilt stock kernel/modules distributed via the `v1.0-blobs` GitHub Release belong to **Motorola Mobility** and **MediaTek**.

## Documentation

- [Codebase Map & Complete Patch Log](docs/CODEBASE_AND_PATCHES.md)
- [Fast-Iteration Tools & Optional GApps Guide](tools/README.md)
