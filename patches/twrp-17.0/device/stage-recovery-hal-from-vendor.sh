#!/usr/bin/env bash
# Copy the QTI TEE HAL binaries from the synced crDroid vendor repo into the
# device tree. These are proprietary prebuilts, not open-source code.
#
#   ./stage-recovery-hal-from-vendor.sh <crDroid-src> <device-tree>
set -euo pipefail
SRC="${1:?usage: $0 <crDroid-src> <device-tree>}"
DEV="${2:?usage: $0 <crDroid-src> <device-tree>}"
V="$SRC/vendor/oneplus/sm8150-common/proprietary/vendor"
R="$DEV/prebuilt/recovery-hal"
[ -d "$V" ] || { echo "vendor repo not found: $V" >&2; exit 1; }
mkdir -p "$R"/{system/bin/hw,system/lib64/hw,extra}

cp -f "$V/bin/qseecomd" "$R/system/bin/qseecomd"
cp -f "$V/bin/hw/android.hardware.keymaster@4.0-service-qti" "$R/system/bin/hw/"
cp -f "$V/bin/hw/android.hardware.gatekeeper@1.0-service-qti" "$R/system/bin/hw/"
for lib in libQSEEComAPI libqtikeymaster4 libkeymasterdeviceutils libkeymasterutils \
           libqcbor libspcom libdiag libdrmfs librpmb libssd; do
  [ -f "$V/lib64/$lib.so" ] && cp -f "$V/lib64/$lib.so" "$R/system/lib64/"
done
[ -f "$V/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so" ] && \
  cp -f "$V/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so" "$R/system/lib64/hw/"

# Vendor libxml2 (ICU-free) and libion may not be in the vendor repo.
for pair in "libxml2.so:extra/libxml2.so" "libion.so:extra/libion.so"; do
  name=${pair%%:*}; dest=${pair#*:}
  if [ -f "$V/lib64/$name" ]; then
    cp -f "$V/lib64/$name" "$R/$dest"
  else
    if [ -f "$DEV/prebuilt/recovery-hal/$dest" ]; then
      echo "keep: $dest (included in the patch tarball)"
    else
      echo "WARN: $dest missing; extract it from the installed ROM" >&2
    fi
  fi
done
echo "staged HAL binaries into $R"
