# Scout Build & Fast-Iteration Tools

The base ROM built from `device/motorola/scout` is **pure vanilla crDroid 17.0** (no GApps or Pixel feature XMLs baked in), so builders can stay degoogled, install microG, or opt into GApps.

These helper scripts live outside the AOSP/crDroid device tree and run against an existing `out/target/product/scout/` build tree for fast (~15–30 second) partition repacking without invoking Soong/Ninja graph regeneration.

## Tools Index

| File | Purpose | When to Use |
| :--- | :--- | :--- |
| `fetch_blobs.sh` | Downloads `scout-vendor-blobs-v1.0.tar.gz`, `scout-motcamera-blobs-v1.0.tar.gz`, and `scout-kernel-prebuilts-v1.0.tar.gz` from GitHub Releases (`v1.0-blobs`), verifies `SHA256SUMS.txt`, and extracts them. | Right after cloning the repo (or pass `/path/to/crdroid` to extract directly into your crDroid root). |
| `build_vendor_fixes.sh` | Direct (no-Soong) compile of `vendor.lineage.health-service.default` (`aidl` + `clang++`), updates `vendor_sepolicy.cil` / `precompiled_sepolicy` (`secilc`) and `file_contexts.bin` (`sefcontext_compile`), verifies VNDK 34/Jiiov/Wi-Fi/`milos`/`libmnl`/Zygote hotfixes, and builds `vendor_fixed.img`. | Fast iteration on vendor SELinux, Charging Control HAL, or vendor hotfixes without triggering a full Soong rebuild. |
| `build_camera_icon_overlay.sh` | Directly compiles `MotCameraIconOverlay.apk` with `aapt2` + `signapk.jar` (`-a 4096 --min-sdk-version 37`), strips any stale `.idsig`, verifies with `apksigner`, and optionally repacks `product_fixed.img`. | Updating or resigning `MotCameraIconOverlay` for Moto Camera 5 without re-running Soong. |
| `repack_product.sh` | Fast `build_image` repack of `out/target/product/scout/product` into `product_repacked.img` (with optional `ADB_KEYS_FILE=...` injection). | Quick `product.img` repacks after editing files under `out/target/product/scout/product/`. |
| `wslconfig.example` | Sanitized `16 GB` RAM / `32 GB` swap WSL2 configuration example. | Copy to `%UserProfile%\.wslconfig` on 32 GB Windows hosts to prevent Android 17 Soong/Ninja OOM kills. |
| `optional-gapps-pixel-ai/` | **100% optional** MindTheGapps 17.0 + Pixel AI `sysconfig` image packer (`build_gapps_images.sh` + `pixel_experience_scout.xml`). | Only if you want MindTheGapps 17.0 + Pixel AI features pre-packed into `product_gapps.img` and `system_ext_gapps.img` instead of vanilla crDroid. |

## Environment Variables

All shell scripts default to `CRDROID_ROOT=/root/crdroid` and write output images into `$CRDROID_ROOT/out/target/product/scout/` unless overridden:

```bash
export CRDROID_ROOT=/root/crdroid
export OUTPUT_IMG=/mnt/d/path/to/output.img   # optional override
export ADB_KEYS_FILE=/path/to/adbkey.pub      # optional (repack_product.sh / build_gapps_images.sh)
```

## Optional: MindTheGapps 17.0 + Pixel AI (`optional-gapps-pixel-ai/`)

The base ROM does **not** include Google Apps or `pixel_experience_scout.xml`. If you want GApps + Pixel AI (Google Photos Magic Eraser/Editor/Unblur/Portrait Light, Circle to Search, Google Dialer, Android System Intelligence, Next-Gen Assistant/Gemini):

1. Download **MindTheGapps 17.0 ARM64** separately (not committed to this repository due to its ~544 MB size):
   - **Release page:** <https://github.com/MindTheGapps/17.0.0-arm64/releases>
   - **Tested package:** `MindTheGapps-17.0.0-arm64-20261127_104311.zip`
   - **SHA256:** `3e4cbb79d9b5caf74ebbbfaacf2097a59c48ad9432eaeff4c879842fda3bbd75`
2. Verify the checksum and run:
   ```bash
   ./tools/optional-gapps-pixel-ai/build_gapps_images.sh /path/to/MindTheGapps-17.0.0-arm64-20261127_104311.zip
   ```
   Set `INCLUDE_PIXEL_AI=0` if you only want MindTheGapps without `pixel_experience_scout.xml`.
3. Flash `product_gapps.img` and `system_ext_gapps.img` in `fastbootd` (and format `userdata` once on initial GApps install so Play Services receives runtime permissions cleanly).
