#!/bin/bash
# Build a test-signed vbmeta for a boot.img (verification/verity disabled).
#
#   ./scripts/12-make-vbmeta.sh <boot.img> <out-dir>
#
# flags=3 = VERIFICATION_DISABLED | HASHTREE_DISABLED.
# Descriptors for the extra partitions are included only when the image exists.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CR="${CR:-$ROOT}"
BOOT="${1:?boot.img}"
OUT="${2:-$ROOT/artifacts}"
KEY="$CR/src/external/avb/test/data/testkey_rsa4096.pem"

# Prefer the Python source. The host-tool copy under out/*/bin can be a
# compiled/ELF wrapper that `python3` cannot load.
AVB="$CR/src/external/avb/avbtool.py"
[ -f "$AVB" ] || AVB="$CR/src/external/avb/avbtool"
if [ ! -f "$AVB" ]; then
    for c in "$CR"/src/out/*/host/linux-x86/bin/avbtool; do
        [ -x "$c" ] && { AVB="$c"; break; }
    done
fi
[ -f "$AVB" ] || { echo "avbtool not found" >&2; exit 1; }

name=$(basename "${BOOT%.img}")
# bare boot.img: use the containing directory to keep names unique.
[ "$name" = "boot" ] && name="$(basename "$(dirname "$BOOT")")"
VB="$OUT/vbmeta-${name#boot-}.img"

args=()
for img in "$BOOT" "$CR/base/dtbo_a.img" "$CR/base/system_a.img" "$CR/base/vendor_a.img"; do
    [ -f "$img" ] && args+=(--include_descriptors_from_image "$img")
done

if [ "$(head -c2 "$AVB" 2>/dev/null)" = "#!" ] || [ "${AVB##*.}" = "py" ]; then
    python3 "$AVB" make_vbmeta_image "${args[@]}" \
        --flags 3 --key "$KEY" --algorithm SHA256_RSA4096 \
        --padding_size 65536 --output "$VB"
else
    "$AVB" make_vbmeta_image "${args[@]}" \
        --flags 3 --key "$KEY" --algorithm SHA256_RSA4096 \
        --padding_size 65536 --output "$VB"
fi
echo "wrote $VB"
