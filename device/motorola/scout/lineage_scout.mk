#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from scout device
$(call inherit-product, device/motorola/scout/device.mk)

# Inherit some common Lineage stuff.
# Note: crDroid maps the vendor/lineage path to crdroidandroid/android_vendor_crdroid,
# so this resolves to crDroid's config, not LineageOS's.
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)
# Release signing (optional; absent for builders without vendor/lineage-priv).
$(call inherit-product-if-exists, vendor/lineage-priv/keys/scout-apex.mk)
ifneq ($(wildcard vendor/lineage-priv/keys/releasekey.x509.pem),)
PRODUCT_OTA_PUBLIC_KEYS := vendor/lineage-priv/keys/releasekey
endif
PRODUCT_SYSTEM_PROPERTIES += apexd.config.dm_create.timeout=5000

ifeq ($(TARGET_BUILD_VARIANT),userdebug)
# This Make flag is true for any nonempty value.
PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG :=
PRODUCT_SYSTEM_PROPERTIES += persist.sys.usb.config=adb
# Keep the early-boot kernel log (SCP/ADSP bring-up) instead of losing it to the
# default 256 KiB ring while bringing up the port.
PRODUCT_SYSTEM_PROPERTIES += ro.logd.size.kernel=8M
PRODUCT_ADB_KEYS := $(wildcard vendor/lineage-priv/keys/scout-adbkey.pub)
endif

PRODUCT_DEVICE := scout
PRODUCT_NAME := lineage_scout
PRODUCT_BRAND := motorola
PRODUCT_MODEL := motorola edge 60 fusion
PRODUCT_MANUFACTURER := motorola

PRODUCT_GMS_CLIENTID_BASE := android-motorola

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="scout_g_sys-user 16 W1VCS36H.14-20-19-4-2-1 release-keys" \
    BuildFingerprint=motorola/scout_g_sys/scout:16/W1VCS36H.14-20-19-4-2-1/45d3dc:user/release-keys
