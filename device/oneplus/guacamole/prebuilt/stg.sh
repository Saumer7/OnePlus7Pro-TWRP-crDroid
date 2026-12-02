#!/system/bin/sh
# Write a boot-stage marker into the misc partition (offset = seek * 512).
# Usage: stg.sh <TAG> <seek>
tag="$1"
seek="$2"
dev=""
i=0
while [ "$i" -lt 20 ]; do
  for p in /dev/block/by-name/misc /dev/block/bootdevice/by-name/misc; do
    if [ -e "$p" ]; then
      dev="$p"
      break
    fi
  done
  if [ -n "$dev" ]; then
    break
  fi
  sleep 0.5
  i=$((i+1))
done
if [ -z "$dev" ]; then
  exit 1
fi
echo "$tag" | /system/bin/dd of="$dev" bs=512 seek="$seek" conv=notrunc 2>/dev/null
