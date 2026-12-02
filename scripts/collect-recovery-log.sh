#!/bin/bash
# Pull the TWRP recovery log right after a decrypt attempt.
# Usage: ./scripts/collect-recovery-log.sh [outdir]
set -u
T="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$T/logs/device-$(date +%H%M%S)}"
mkdir -p "$OUT"

echo "waiting for adb..."
for i in $(seq 1 60); do
    adb devices 2>/dev/null | grep -q "recovery" && break
    sleep 2
done
adb devices

ulimit -c 0
adb shell "getenforce; cat /proc/mounts | grep -E ' /vendor | /data ' ; ls -l /dev/qseecom /dev/ion 2>&1; getprop | grep -E 'init.svc.(keystore2|hwservicemanager|keymaster|gatekeeper|qseecom|vendor.qseecomd)|keymaster_ver'" > "$OUT/state.txt" 2>&1

for f in /tmp/recovery.log /cache/recovery/last_log /tmp/dmesg.log /proc/last_kmsg; do
    adb pull "$f" "$OUT/$(basename "$f")" 2>/dev/null
done
adb shell dmesg > "$OUT/dmesg.txt" 2>/dev/null
adb shell "logcat -d" > "$OUT/logcat.txt" 2>/dev/null

echo "--- state ---"; cat "$OUT/state.txt"
echo "saved to $OUT"
