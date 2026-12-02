#!/usr/bin/env bash
# Apply the TWRP 17.0 patch set, falling back to 3-way merge.
# Conflicted projects are reported and left with conflict markers for review.
set -uo pipefail
SRC="${1:?usage: apply-3way.sh <android-src>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
conflicts=()

apply_one() {
    local proj="$1" patch="$2" out
    if git -C "$SRC/$proj" apply --binary --check "$patch" 2>/dev/null; then
        git -C "$SRC/$proj" apply --binary "$patch" && { echo "OK        $proj"; return 0; }
    fi
    if out=$(git -C "$SRC/$proj" apply --binary --3way "$patch" 2>&1); then
        echo "3WAY-OK   $proj"; return 0
    fi
    local files
    files=$(git -C "$SRC/$proj" diff --name-only --diff-filter=U | tr '\n' ' ')
    echo "CONFLICT  $proj ${files}"
    conflicts+=("$proj")
    return 1
}

for p in "$HERE"/small/*.patch; do
    n=$(basename "$p" .patch)
    case "$n" in
        system_core) proj=system/core ;; system_keymaster) proj=system/keymaster ;;
        system_security) proj=system/security ;; system_tools_aidl) proj=system/tools/aidl ;;
        system_hardware_interfaces) proj=system/hardware/interfaces ;;
        hardware_interfaces) proj=hardware/interfaces ;; external_freetype) proj=external/freetype ;;
        external_libchrome) proj=external/libchrome ;; external_libvpx) proj=external/libvpx ;;
        external_libwebm) proj=external/libwebm ;; external_libxml2) proj=external/libxml2 ;;
        external_scrypt) proj=external/scrypt ;; external_sqlite) proj=external/sqlite ;;
        vendor_lineage) proj=vendor/lineage ;; platform_testing) proj=platform_testing ;;
        *) echo "unknown patch: $n" >&2; continue ;;
    esac
    apply_one "$proj" "$p"
done

for p in bootable/recovery system/vold; do
    n=$(echo "$p" | tr / _)
    apply_one "$p" "$HERE/forks/$n.patch"
done

apply_one "device/oneplus/guacamole" "$HERE/device/tracked.patch"
tar -xzf "$HERE/device/untracked.tar.gz" -C "$SRC/device/oneplus/guacamole"
mkdir -p "$SRC/device/oneplus/guacamole/prebuilt"
: > "$SRC/device/oneplus/guacamole/prebuilt/adb_keys"

echo
echo "conflicted projects: ${#conflicts[@]}"
printf '  %s\n' "${conflicts[@]}"
