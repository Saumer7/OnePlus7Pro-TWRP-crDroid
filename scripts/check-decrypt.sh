#!/bin/bash
# One-shot recovery decryption status report over adb.
# Usage: ./scripts/check-decrypt.sh
set -u
T="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$T/logs/decrypt-check-$(date +%H%M%S).txt"
mkdir -p "$T/logs"

{
  echo "=== date: $(date) ==="
  adb devices

  echo "--- services"
  adb shell 'for s in adbd hwservicemanager qseecomd keymaster-4-0 gatekeeper-1-0 keystore2; do
               echo "$s=$(getprop init.svc.$s)"
             done
             echo "hwservicemanager.disabled=$(getprop hwservicemanager.disabled)"
             echo "listeners.registered=$(getprop vendor.sys.listeners.registered)"'

  echo "--- data"
  adb shell 'mount | grep " /data "
             echo "decrypt_done=$(getprop twrp.decrypt.done)"
             echo "is_encrypted=$(getprop twrp.is_encrypted)"
             echo "is_decrypted=$(getprop twrp.is_decrypted)"'

  echo "--- decrypt markers (tail)"
  adb shell 'tail -25 /metadata/twrp-meta.log 2>/dev/null'

  echo "--- keymaster/keystore2 log (tail)"
  adb shell 'grep -iE "keymaster|keymint|keystore2|fscrypt_mount_metadata|DecryptDevice|EXT4-fs|createOperation" /tmp/recovery.log 2>/dev/null | tail -30'

  echo "--- latest backups"
  adb shell 'ls -lt /data/media/0/TWRP/BACKUPS 2>/dev/null | head -3'
} | tee "$OUT"

echo
echo "saved: $OUT"
