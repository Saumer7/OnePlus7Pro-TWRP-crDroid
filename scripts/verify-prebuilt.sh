#!/usr/bin/env bash
# Validate prebuilt kernel/DTB before copying them into the device tree.
# Catches the "padded boot.img tail" mistake: a file whose size matches the
# DTB but whose content is zeros plus an AVB footer (magic is not d00dfeed).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

check_one() {
    local rev="$1"
    local img="$ROOT/prebuilt/$rev/Image"
    local dtb="$ROOT/prebuilt/$rev/guacamole.dtb"

    if [ ! -s "$img" ]; then
        echo "ERROR: missing kernel: $img" >&2
        fail=1
    fi
    if [ ! -s "$dtb" ]; then
        echo "ERROR: missing DTB: $dtb" >&2
        fail=1
        return
    fi

    local magic size
    magic="$(xxd -p -l4 "$dtb" | tr -d '\n')"
    size="$(stat -c%s "$dtb")"
    if [ "$magic" != "d00dfeed" ]; then
        echo "ERROR: $dtb is not a device tree (magic=$magic, size=$size)." >&2
        echo "       A padded boot.img tail is all zeros plus an AVB footer ('AVBf')." >&2
        echo "       Extract with unpack_bootimg.py (header offsets), never 'tail -c'." >&2
        fail=1
    else
        echo "OK: $rev DTB ($size bytes, FDT magic $magic)"
    fi
}

if [ "$#" -gt 0 ]; then
    for rev in "$@"; do check_one "$rev"; done
else
    for d in "$ROOT"/prebuilt/*/; do
        [ -d "$d" ] || continue
        check_one "$(basename "$d")"
    done
fi

exit "$fail"
