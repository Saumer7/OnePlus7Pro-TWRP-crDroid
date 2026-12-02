#!/usr/bin/env bash
# Pull the QTI TEE HAL stack from a connected device into prebuilt/recovery-hal.
# Text configs (rc files, manifest, ueventd, helper script) are already in the
# device tree; this script only fills the proprietary binaries.
set -euo pipefail
DEST="${1:-prebuilt/recovery-hal}"
mkdir -p "$DEST"/{system/bin/hw,system/lib64/hw,extra}

adb root >/dev/null 2>&1 || true

pull() { # <device-path> <dest-path>
  mkdir -p "$(dirname "$2")"
  if adb pull "$1" "$2" >/dev/null 2>&1; then echo "ok   $1"; else echo "skip $1"; fi
}

pull /vendor/bin/qseecomd "$DEST/system/bin/qseecomd"
pull /vendor/bin/hw/android.hardware.keymaster@4.0-service-qti "$DEST/system/bin/hw/android.hardware.keymaster@4.0-service-qti"
pull /vendor/bin/hw/android.hardware.gatekeeper@1.0-service-qti "$DEST/system/bin/hw/android.hardware.gatekeeper@1.0-service-qti"
for lib in libQSEEComAPI libqtikeymaster4 libkeymasterdeviceutils libkeymasterutils \
           libqcbor libspcom libdiag libdrmfs librpmb libssd; do
  pull "/vendor/lib64/$lib.so" "$DEST/system/lib64/$lib.so"
done
pull /vendor/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so "$DEST/system/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so"
pull /system/lib64/libion.so "$DEST/extra/libion.so"
pull /vendor/lib64/libxml2.so "$DEST/extra/libxml2.so"

echo "done: verify file list/versions against the installed ROM"
