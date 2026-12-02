#!/usr/bin/env bash
# Apply the TWRP 17.0 (crDroid 13.1) patch set with 3-way fallback.
set -uo pipefail
SRC=$1
[ -n "$SRC" ] || { echo "usage: apply.sh <android-src>" >&2; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
CONFLICTS=$(mktemp)

apply_one() {
    proj=$1; patch=$2
    if git -C "$SRC/$proj" apply --binary --check "$patch" 2>/dev/null; then
        git -C "$SRC/$proj" apply --binary "$patch" && { echo "OK        $proj"; return 0; }
    elif git -C "$SRC/$proj" apply --binary --3way "$patch" 2>/dev/null; then
        echo "3WAY-OK   $proj"; return 0
    fi
    echo "CONFLICT  $proj"; echo "$proj" >> "$CONFLICTS"; return 1
}

while read -r proj; do
    [ -z "$proj" ] && continue
    patch="$HERE/port/$(echo "$proj" | tr / _).patch"
    if [ -f "$patch" ]; then apply_one "$proj" "$patch"; else echo "missing $proj"; echo "$proj" >> "$CONFLICTS"; fi
done < "$HERE/port/projects.txt"

apply_one "device/oneplus/guacamole" "$HERE/port/device_tracked.patch"
tar -xzf "$HERE/device/untracked.tar.gz" -C "$SRC/device/oneplus/guacamole"
mkdir -p "$SRC/device/oneplus/guacamole/prebuilt"
: > "$SRC/device/oneplus/guacamole/prebuilt/adb_keys"
echo "conflicted projects: $(wc -l < "$CONFLICTS")"
cat "$CONFLICTS"
