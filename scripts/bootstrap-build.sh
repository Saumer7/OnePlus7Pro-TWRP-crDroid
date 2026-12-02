#!/usr/bin/env bash
# End-to-end: manifest repo -> repo sync -> apply TWRP patches -> stage HAL -> build.
#
#   ./scripts/bootstrap-build.sh [source-dir] [12.13|12.14|13.1]
#
# Requires: repo, git, a crDroid build environment (see README).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/src}"
ROM="${2:-12.13}"
JOBS="${JOBS:-$(nproc)}"

case "$ROM" in
    12.13|1213|1029|crDroid12.13_261029) REV=crDroid12.13_261029 ;;
    12.14|1214|1127|crDroid12.14_261127) REV=crDroid12.14_261127 ;;
    13.1|131|261129|crDroid13.1_261129)  REV=crDroid13.1_261129 ;;
    *) echo "unknown ROM: $ROM (use 12.13, 12.14 or 13.1)" >&2; exit 1 ;;
esac
case "$REV" in
    crDroid13.1_261129) PATCHES="$ROOT/patches/twrp-17.0" ;;
    *)                  PATCHES="$ROOT/patches/twrp-16.0" ;;
esac
MANIFEST="$ROOT/manifest"
MF="$REV.xml"

command -v repo >/dev/null || { echo "repo not found in PATH" >&2; exit 1; }
[ -f "$MANIFEST/$MF" ] || { echo "missing $MANIFEST/$MF" >&2; exit 1; }
[ -f "$PATCHES/apply.sh" ] || { echo "missing $PATCHES/apply.sh" >&2; exit 1; }

# repo init needs the manifest to be a git repository.
if ! git -C "$MANIFEST" rev-parse --git-dir >/dev/null 2>&1; then
    git -C "$MANIFEST" init -q -b master
    git -C "$MANIFEST" add -A
    git -C "$MANIFEST" -c user.name=twrp -c user.email=twrp@localhost \
        commit -q -m "crDroid guacamole manifest"
fi

mkdir -p "$SRC"
cd "$SRC"
repo init -u "file://$MANIFEST" -b master -m "$MF"
mkdir -p .repo/local_manifests
cp "$PATCHES/components/twrp-components.xml" .repo/local_manifests/
repo sync -j"$JOBS" --force-sync

# vendor/extra is a local build allowlist, not an upstream repo.
mkdir -p vendor
tar -xzf "$PATCHES/components/vendor-extra.tar.gz" -C .

"$PATCHES/apply.sh" "$SRC"

# Every ROM needs its own kernel/DTB. Nothing is tracked in git:
# fetch it once from the ROM zip (or a stock boot.img).
if [ ! -f "$ROOT/prebuilt/$REV/Image" ] || [ ! -f "$ROOT/prebuilt/$REV/guacamole.dtb" ]; then
    echo "error: $REV needs the ROM kernel/DTB at" >&2
    echo "       $ROOT/prebuilt/$REV/{Image,guacamole.dtb}" >&2
    echo "       run: ./scripts/fetch-prebuilt.sh $ROM <rom.zip>" >&2
    exit 1
fi
bash "$ROOT/scripts/verify-prebuilt.sh" "$REV"
mkdir -p "$SRC/device/oneplus/guacamole/prebuilt/dtb"
cp -f "$ROOT/prebuilt/$REV/Image" "$SRC/device/oneplus/guacamole/prebuilt/Image"
cp -f "$ROOT/prebuilt/$REV/guacamole.dtb" \
    "$SRC/device/oneplus/guacamole/prebuilt/dtb/guacamole.dtb"

"$PATCHES/device/stage-recovery-hal-from-vendor.sh" \
    "$SRC" "$SRC/device/oneplus/guacamole"

export CCACHE_DIR="${CCACHE_DIR:-$ROOT/ccache}" USE_CCACHE=1
export OUT_DIR="$SRC/out/$REV-twrp" LINEAGE_BUILD=guacamole SKIP_ABI_CHECKS=true
set +u
source build/envsetup.sh
lunch twrp_guacamole-bp4a-userdebug
export LINEAGE_BUILD=guacamole
mka bootimage -j"$JOBS"

mkdir -p "$ROOT/out"
cp -f "$OUT_DIR/target/product/guacamole/boot.img" "$ROOT/out/boot-$REV.img"
echo "built: $ROOT/out/boot-$REV.img"
