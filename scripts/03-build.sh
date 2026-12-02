#!/usr/bin/env bash
# Build the TWRP boot image from the crDroid 16.0 tree.
#
#   ./scripts/03-build.sh [jobs]
#
# Output: artifacts/boot-<timestamp>.img + vbmeta-<timestamp>.img
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CR="${CR:-$ROOT}"
SRC="$CR/src"
JOBS="${1:-12}"
STAMP="$(date +%Y%m%d-%H%M%S)"
LOG="$ROOT/logs/build-$STAMP.log"

mkdir -p "$ROOT/artifacts" "$ROOT/logs"
export TMPDIR="${TMPDIR:-/tmp}"

cd "$SRC"
set +u
export CCACHE_DIR="$CR/ccache" USE_CCACHE=1
export OUT_DIR="${OUT_DIR:-$SRC/out/twrp}"
export LINEAGE_BUILD=guacamole
# TWRP modifies platform libraries; ABI checks do not apply to this build.
export SKIP_ABI_CHECKS=true
source build/envsetup.sh
lunch twrp_guacamole-bp4a-userdebug
export LINEAGE_BUILD=guacamole     # lunch may clear it

echo "build log: $LOG"
mka bootimage -j"$JOBS" 2>&1 | tee "$LOG"

BOOT="$OUT_DIR/target/product/guacamole/boot.img"
[ -f "$BOOT" ] || { echo "boot.img not found: $BOOT" >&2; exit 1; }

mkdir -p "$ROOT/artifacts/builds"
cp -f "$BOOT" "$ROOT/artifacts/builds/boot-$STAMP.img"
"$ROOT/scripts/12-make-vbmeta.sh" "$ROOT/artifacts/builds/boot-$STAMP.img" "$ROOT/artifacts/builds"
sha256sum "$ROOT/artifacts/builds/boot-$STAMP.img" "$ROOT/artifacts/builds/vbmeta-$STAMP.img"
ls -lh "$ROOT/artifacts/builds/boot-$STAMP.img" "$ROOT/artifacts/builds/vbmeta-$STAMP.img"

# The host-tool setup removes these legacy symlinks during the build; restore
# them so the source tree stays clean (they are not used by the TWRP build).
git -C "$CR/src/prebuilts/build-tools" checkout -- path 2>/dev/null || true
