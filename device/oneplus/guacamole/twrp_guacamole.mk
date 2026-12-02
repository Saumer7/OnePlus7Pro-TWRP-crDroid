TW_INCLUDE_NTFS_3G := false
TW_INCLUDE_REPACKTOOLS := false
TW_USE_TOOLBOX := false

# Inherit the verified lineage product (full module set), then TWRP
$(call inherit-product, device/oneplus/guacamole/lineage_guacamole.mk)
$(call inherit-product, vendor/twrp/config/common.mk)

PRODUCT_NAME := twrp_guacamole
PRODUCT_DEVICE := guacamole
PRODUCT_BRAND := OnePlus
PRODUCT_MODEL := GM1911
PRODUCT_MANUFACTURER := OnePlus

TW_INCLUDE_CRYPTO := true
TW_INCLUDE_CRYPTO_FBE := true
TW_INCLUDE_FBE_METADATA_DECRYPT := true
TW_USE_FSCRYPT_POLICY := 2
BOARD_USES_QCOM_FBE_DECRYPTION := true
TW_THEME := portrait_hdpi
RECOVERY_SDCARD_ON_DATA := true
TARGET_RECOVERY_QCOM_RTC_FIX := true
TW_EXCLUDE_DEFAULT_USB_INIT := true
TW_EXTRA_LANGUAGES := false
TW_INCLUDE_RESETPROP := true
TW_INPUT_BLACKLIST := "hbtp_vm"
TW_BRIGHTNESS_PATH := "/sys/class/backlight/panel0-backlight/brightness"
TW_DEFAULT_BRIGHTNESS := 1200
TW_Y_OFFSET := 80
TW_H_OFFSET := -80
TWRP_INCLUDE_LOGCAT := true
TARGET_USES_LOGD := true
TARGET_USES_MKE2FS := true
TW_NO_SCREEN_BLANK := true
TW_USE_LEDS_HAPTICS := true
TW_HAS_EDL_MODE := true
TW_EXCLUDE_PYTHON := true
TW_EXCLUDE_NANO := true
TW_EXCLUDE_BASH := true
TW_FRAMERATE := 60
# (recovery_device_modules: the ported HALs are copied with PRODUCT_COPY_FILES)

# TWRP is a partial product: ROM-only packages (display HAL, vendor blobs, tools)
# are intentionally absent.
PRODUCT_ENFORCE_PACKAGES_EXIST := false

# TWRP: LineageOS forces ro.debuggable=0 even for userdebug builds, which also
# disables the init triggers that start adbd (sys.usb.config=adb). Recovery
# needs working adb for debugging, so opt out.
PRODUCT_NOT_DEBUGGABLE_IN_USERDEBUG := false

# Make the QCACLD wifi namespace visible (needed by wpa_supplicant/libwifi_hal soong config)
PRODUCT_SOONG_NAMESPACES += hardware/qcom-caf/wlan hardware/qcom-caf/wlan/qcwcn


# adb authorization for debugging recovery
PRODUCT_COPY_FILES += device/oneplus/guacamole/prebuilt/adb_keys:recovery/root/adb_keys

# Vendor keymaster/gatekeeper/qseecom HAL for FBE decryption.
# Copied straight into the recovery ramdisk instead of being declared as Soong
# modules: cc_prebuilt_library_shared requires module name == DT_SONAME, and the
# recovery linker config only searches /system/lib64 (the prebuilts have no
# DT_RUNPATH), so everything lands under /system/.
PRODUCT_COPY_FILES += $(foreach f,$(shell find device/oneplus/guacamole/prebuilt/recovery-hal/system -type f),$(f):recovery/root/system/$(patsubst device/oneplus/guacamole/prebuilt/recovery-hal/system/%,%,$(f)))

# QCOM TEE device nodes (/dev/qseecom, /dev/ion, ...) need vendor permissions
# in recovery as well; only /system/etc/ueventd.rc and /vendor/etc/ueventd.rc
# are parsed in recovery mode.
PRODUCT_COPY_FILES += device/oneplus/guacamole/prebuilt/recovery-hal/etc/ueventd.recovery.rc:recovery/root/vendor/etc/ueventd.rc

# VINTF device manifest: without it hwservicemanager decides "HIDL is not
# supported on this device" and disables itself, which breaks keymaster HIDL.
PRODUCT_COPY_FILES += $(foreach f,$(shell find device/oneplus/guacamole/prebuilt/recovery-hal/vendor -type f),$(f):recovery/root/$(patsubst device/oneplus/guacamole/prebuilt/recovery-hal/%,%,$(f)))

# keystore2 resolves the key namespace (vold = 100) through the SELinux
# keystore2 key contexts. Recovery has no /system/etc/selinux, and libselinux
# falls back to /plat_keystore2_key_contexts, so ship the platform file there.
PRODUCT_COPY_FILES += system/sepolicy/private/keystore2_key_contexts:recovery/root/plat_keystore2_key_contexts

# libion.so cannot go through PRODUCT_COPY_FILES: soong still emits a (dead)
# recovery install rule for it, which would collide ("overriding commands").
# Also drop leftovers of the qseecomd stack: recovery/root is never cleaned
# between builds, so files copied by older revisions stay there.
BOARD_RECOVERY_IMAGE_PREPARE += rm -f \
    $(TARGET_RECOVERY_ROOT_OUT)/system/bin/hw/vendor.qti.hardware.qseecom@1.0-service \
    $(TARGET_RECOVERY_ROOT_OUT)/system/etc/init/vendor.qti.hardware.qseecom@1.0-service.rc \
    $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/vendor.qti.hardware.qseecom@1.0.so ; \
    cp -f device/oneplus/guacamole/prebuilt/recovery-hal/extra/libion.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/libion.so ; \
    cp -f device/oneplus/guacamole/prebuilt/recovery-hal/extra/libxml2.so $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/libxml2.so ; \
    sed -i 's/^ro.debuggable=0$$/ro.debuggable=1/' $(TARGET_RECOVERY_ROOT_OUT)/prop.default ; \
    sed -i 's/^ro.adb.secure=1$$/ro.adb.secure=0/' $(TARGET_RECOVERY_ROOT_OUT)/prop.default ; \
    rm -f $(TARGET_RECOVERY_ROOT_OUT)/adb_keys ; \
    rm -f $(TARGET_RECOVERY_ROOT_OUT)/system/etc/vintf/manifest.xml ; \
    cp -f device/oneplus/guacamole/prebuilt/adb_keys $(TARGET_RECOVERY_ROOT_OUT)/adb_keys ; \
    cp -f $(TARGET_OUT)/lib64/libkeymint_fake_latest.so \
          $(TARGET_OUT)/lib64/lib_android_keymaster_keymint_utils_fake_latest.so \
          $(TARGET_OUT)/lib64/liburingutils.so \
          $(TARGET_OUT)/lib64/logd_flags_c_lib.so \
          $(TARGET_OUT)/lib64/dropboxmanager_aidl-cpp.so \
          $(TARGET_RECOVERY_ROOT_OUT)/system/lib64/ 2>/dev/null || true




# Optional debug probe (source in kmchars/): dumps Keymaster authorizations of a
# key blob. Not built by default; add PRODUCT_PACKAGES += kmchars when needed.

# Trim recovery-only tools to stay under the ABL payload limit.
# NOTE: fastbootd and update_engine_sideload stay in the ramdisk because the
# recovery module pulls them as required dependencies (GUI fastboot page / OTA
# sideload). The filter-out below is best-effort for the other tools.
PRODUCT_PACKAGES := $(filter-out nano vim bash htop lsof openvpn powertop mkfs.ntfs mount.ntfs fsck.ntfs mkshrc_vendor toybox_vendor sh_vendor,$(PRODUCT_PACKAGES))
