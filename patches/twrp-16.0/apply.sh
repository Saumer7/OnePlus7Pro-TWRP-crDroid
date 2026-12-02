#!/usr/bin/env bash
# Apply the TWRP patch set to a crDroid 16.0 source tree.
set -euo pipefail
SRC="${1:?usage: apply.sh <android-src>}"
HERE="$(cd "$(dirname "$0")" && pwd)"

for p in "$HERE"/small/*.patch; do
    n=$(basename "$p" .patch)           # system_core
    proj=${n/_//}                       # best effort below
    case "$n" in
        system_core) proj=system/core ;;
        system_keymaster) proj=system/keymaster ;;
        system_security) proj=system/security ;;
        system_tools_aidl) proj=system/tools/aidl ;;
        system_hardware_interfaces) proj=system/hardware/interfaces ;;
        hardware_interfaces) proj=hardware/interfaces ;;
        external_freetype) proj=external/freetype ;;
        external_libchrome) proj=external/libchrome ;;
        external_libvpx) proj=external/libvpx ;;
        external_libwebm) proj=external/libwebm ;;
        external_libxml2) proj=external/libxml2 ;;
        external_scrypt) proj=external/scrypt ;;
        external_sqlite) proj=external/sqlite ;;
        vendor_lineage) proj=vendor/lineage ;;
        platform_testing) proj=platform_testing ;;
        *) echo "unknown patch: $n" >&2; exit 1 ;;
    esac
    echo "apply $proj"
    git -C "$SRC/$proj" apply --binary "$p"
done

for p in bootable/recovery system/vold; do
    n=$(echo "$p" | tr / _)
    echo "apply $p"
    git -C "$SRC/$p" apply --binary "$HERE/forks/$n.patch"
done

echo "apply battery sysfs fallback"
git -C "$SRC/bootable/recovery" apply --binary "$HERE/battery-sysfs.patch"

echo "apply device tree"
git -C "$SRC/device/oneplus/guacamole" apply --binary "$HERE/device/tracked.patch"
tar -xzf "$HERE/device/untracked.tar.gz" -C "$SRC/device/oneplus/guacamole"
# The public tarball excludes the user-specific adb key. Keep an empty
# placeholder so twrp_guacamole.mk's PRODUCT_COPY_FILES is satisfied.
mkdir -p "$SRC/device/oneplus/guacamole/prebuilt"
: > "$SRC/device/oneplus/guacamole/prebuilt/adb_keys"
echo "done"
