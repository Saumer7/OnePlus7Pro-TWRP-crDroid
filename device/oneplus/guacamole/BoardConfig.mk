#
# Copyright (C) 2018-2019 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Include the common OEM chipset BoardConfig.
include device/oneplus/sm8150-common/BoardConfigCommon.mk

DEVICE_PATH := device/oneplus/guacamole

# Display
TARGET_SCREEN_DENSITY := 560

# Kernel
BOARD_KERNEL_CMDLINE += androidboot.boot_devices=soc/1d84000.ufshc
TARGET_KERNEL_CONFIG += vendor/oplus_non_dynamic.config

# Partitions
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_DTBOIMG_PARTITION_SIZE := 25165824
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3640655872
BOARD_USERDATAIMAGE_PARTITION_SIZE := 115601780736
BOARD_VENDORIMAGE_PARTITION_SIZE := 1073741824

# Properties
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/product.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
BOARD_USES_RECOVERY_AS_BOOT := true
TARGET_NO_RECOVERY := true
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/init/fstab.qcom

# Include the proprietary files BoardConfig.
include vendor/oneplus/guacamole/BoardConfigVendor.mk

# Export make variables (kernel paths etc.) to soong for the lineage generator plugins
include vendor/lineage/config/BoardConfigSoong.mk

# TWRP adds its own soong plugins
BUILD_BROKEN_PLUGIN_VALIDATION := soong-libtar_defaults soong-libtwrpminui_defaults soong-twrp_recovery_defaults soong-vold_defaults

# TWRP relink lists ROM modules that no longer exist on Android 16
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true

# TWRP: the keymaster/gatekeeper/qseecom prebuilts are copied into the recovery
# ramdisk with PRODUCT_COPY_FILES (see twrp_guacamole.mk). Soong modules cannot
# be used: the module names would collide with vendor/oneplus/sm8150-common.
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

TARGET_KERNEL_VERSION := 4.14

# TWRP: use the ROM's exact prebuilt 4.14 kernel instead of building from source
TARGET_KERNEL_SOURCE :=
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image
BOARD_PREBUILT_DTBIMAGE_DIR := $(DEVICE_PATH)/prebuilt/dtb

# crDroid boot.img has no recovery dtbo; avoid rebuilding dtbo.img
BOARD_INCLUDE_RECOVERY_DTBO :=

# Export TWRP soong config variables (TW_* flags)
TW_EXCLUDE_APEX := false
TW_INCLUDE_NTFS_3G := false
TW_INCLUDE_REPACKTOOLS := false
TW_USE_TOOLBOX := false
# FBE metadata/DE/CE decryption (requires the vendor TEE HAL staging).
TW_INCLUDE_CRYPTO := true

# Must be non-empty and set before the TWRP BoardConfigSoong include: the list is
# exported to soong as twrpGlobalVars.recovery_device_modules and expanded inside
# the recovery module's `required` (an empty list becomes an invalid "" module).
TARGET_RECOVERY_DEVICE_MODULES += system_manifest.xml

include vendor/twrp/config/BoardConfigSoong.mk

# TWRP: gzip ramdisk is ~4 MiB smaller (ABL payload limit)
BOARD_RAMDISK_USE_LZ4 := false

# TWRP: the recovery policy only contains platform types (no vendor sepolicy),
# so the ported keymaster/gatekeeper/qseecom HALs cannot get their vendor
# domains. Recovery must run permissive until a merged recovery policy exists.
# NOTE: androidboot.selinux=permissive must NOT be added here: guacamole has no
# recovery partition, so this boot image also boots the installed Android
# (force_normal_boot=1) and Android's own init would honor the flag too, leaving
# the installed system permissive. Instead system/core/init/selinux.cpp returns
# permissive only when androidboot.mode=recovery.
