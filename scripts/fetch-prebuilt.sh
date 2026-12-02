#!/usr/bin/env bash
# Extract the ROM's stock kernel/DTB for a TWRP build.
#
#   ./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> <rom.zip>
#   ./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> --boot <boot.img>
#
# Output: prebuilt/<REV>/{Image,guacamole.dtb}
# Requires: unzip, payload-dumper-go (zip mode), python3.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROM="${1:-}"; shift || true

case "$ROM" in
    12.13|1213|1029|crDroid12.13_261029) REV=crDroid12.13_261029 ;;
    12.14|1214|1127|crDroid12.14_261127) REV=crDroid12.14_261127 ;;
    13.1|131|261129|crDroid13.1_261129)  REV=crDroid13.1_261129 ;;
    *) echo "usage: $0 <12.13|12.14|13.1> <rom.zip|--boot boot.img>" >&2; exit 1 ;;
esac

OUT="$ROOT/prebuilt/$REV"
mkdir -p "$OUT"
WORKROOT="$ROOT/tmp"
mkdir -p "$WORKROOT"
TMP="$(mktemp -d "$WORKROOT/fetch-prebuilt.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

BOOT=""
if [ "${1:-}" = "--boot" ]; then
    BOOT="${2:?--boot needs a boot.img}"
    [ -f "$BOOT" ] || { echo "not found: $BOOT" >&2; exit 1; }
elif [ -n "${1:-}" ]; then
    ZIP="$1"
    [ -f "$ZIP" ] || { echo "not found: $ZIP" >&2; exit 1; }
    command -v unzip >/dev/null || { echo "unzip is required" >&2; exit 1; }
    command -v payload-dumper-go >/dev/null || {
        echo "payload-dumper-go is required for zip mode." >&2
        echo "  https://github.com/ssut/payload-dumper-go" >&2
        echo "or pass --boot <boot.img> if you already dumped the boot partition." >&2
        exit 1
    }
    echo "== extract payload.bin"
    unzip -p "$ZIP" payload.bin > "$TMP/payload.bin"
    echo "== dump boot"
    payload-dumper-go -p boot -o "$TMP" "$TMP/payload.bin" >/dev/null
    BOOT="$TMP/boot.img"
else
    echo "usage: $0 <12.13|12.14|13.1> <rom.zip|--boot boot.img>" >&2
    exit 1
fi

[ -f "$BOOT" ] || { echo "boot image not found: $BOOT" >&2; exit 1; }

echo "== extract kernel/dtb"
python3 - "$BOOT" "$OUT/Image" "$OUT/guacamole.dtb" <<'PY'
import struct, sys
boot, kout, dout = sys.argv[1], sys.argv[2], sys.argv[3]
b = open(boot, 'rb').read()
if b[:8] != b'ANDROID!':
    sys.exit("not an Android boot image: " + boot)
ks  = struct.unpack('<I', b[8:12])[0]
ras = struct.unpack('<I', b[16:20])[0]
ss  = struct.unpack('<I', b[24:28])[0]
ps  = struct.unpack('<I', b[36:40])[0]
hv  = struct.unpack('<I', b[40:44])[0]
rds = struct.unpack('<I', b[1632:1636])[0] if hv >= 1 else 0
ds  = struct.unpack('<I', b[1648:1652])[0] if hv >= 2 else 0
if ps == 0:
    ps = 4096
if ds == 0:
    sys.exit("boot image has no DTB (header v%d)" % hv)
pg = lambda x: (x + ps - 1) // ps
ko = ps
ro = ko + pg(ks) * ps
so = ro + pg(ras) * ps
do = so + pg(ss) * ps + pg(rds) * ps
k = b[ko:ko + ks]
d = b[do:do + ds]
if len(k) != ks or len(d) != ds:
    sys.exit("truncated boot image")
if d[:4] != b'\xd0\x0d\xfe\xed':
    sys.exit("DTB magic is not d00dfeed (wrong offset)")
open(kout, 'wb').write(k)
open(dout, 'wb').write(d)
print("kernel %d bytes, dtb %d bytes" % (ks, ds))
PY

bash "$ROOT/scripts/verify-prebuilt.sh" "$REV"
echo "== done: $OUT"
