#!/bin/bash
# Wait for fastboot, force slot a, flash a recovery test image, boot recovery, monitor.
# Usage: flash-recovery-test.sh <boot.img> <vbmeta.img>
set -u
T="$(cd "$(dirname "$0")/.." && pwd)"
BOOT="$1"; VBMETA="$2"
LOG="$T/logs/flash-test-$(date +%H%M%S).log"
mkdir -p "$T/logs"
exec > >(tee -a "$LOG") 2>&1

echo "=== waiting for fastboot $(date) ==="
for i in $(seq 1 600); do
    f=$(fastboot devices 2>/dev/null | grep -w fastboot | head -1)
    [ -n "$f" ] && break
    sleep 1
done
if [ -z "${f:-}" ]; then echo "no fastboot"; exit 1; fi
echo "fastboot: $f"

fastboot --set-active=a 2>&1 | tail -2
fastboot flash boot_a "$BOOT" 2>&1 | tail -2
fastboot flash vbmeta_a "$VBMETA" 2>&1 | tail -2
fastboot flash misc "$T/artifacts/misc-boot-recovery.img" 2>&1 | tail -2
fastboot reboot 2>&1 | tail -1

echo "=== monitoring adb $(date) ==="
for i in $(seq 1 90); do
    sleep 2
    line=$(adb devices 2>/dev/null | sed -n 2p)
    if [ -n "$line" ]; then echo "adb: $line"; break; fi
    q=$(lsusb | grep -w 05c6 | head -1)
    [ -n "$q" ] && { echo "EDL: $q"; break; }
done
adb devices
