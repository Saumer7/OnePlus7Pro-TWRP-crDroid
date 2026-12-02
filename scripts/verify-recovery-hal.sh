#!/bin/bash
# Verify the recovery ramdisk contains the QCOM TEE stack and that every
# DT_NEEDED of the ported HALs can be resolved inside the ramdisk.
#
#   ./scripts/verify-recovery-hal.sh [boot.img]
#
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BOOT="${1:-$ROOT/src/out/twrp/target/product/guacamole/boot.img}"
CR="${CR:-$ROOT}"
HOSTBIN="$(find "$CR/src/out" -type d -path '*/host/linux-x86/bin' 2>/dev/null | head -1)"
[ -n "$HOSTBIN" ] || HOSTBIN="$CR/src/out/twrp/host/linux-x86/bin"
WORK=$(mktemp -d /tmp/opencode/ramdisk-XXXXXX)

unpack() {
    # boot header v2: kernel at 4096, ramdisk follows (size in header)
    python3 - "$BOOT" "$WORK" <<'EOF'
import struct, sys, os, gzip
boot, out = sys.argv[1], sys.argv[2]
d = open(boot, 'rb').read()
magic, ksize, kaddr, rsize, raddr, ssize, saddr, tags, page = struct.unpack('<8sIIIIIIII', d[:40])
assert magic == b'ANDROID!', magic
off = page
kernel = d[off:off+ksize]; off += (ksize + page - 1)//page*page
ramdisk = d[off:off+rsize]
open(os.path.join(out, 'ramdisk.img'), 'wb').write(ramdisk)
for name, blob in (('kernel', kernel), ('ramdisk', ramdisk)):
    if blob[:2] == b'\x1f\x8b':
        open(os.path.join(out, name + '-raw'), 'wb').write(gzip.decompress(blob))
    elif blob[:4] == b'\x02\x21\x4c\x18':
        import lz4.block
        open(os.path.join(out, name + '-raw'), 'wb').write(lz4.block.decompress(blob[4:], uncompressed_size=1<<30))
    else:
        open(os.path.join(out, name + '-raw'), 'wb').write(blob)
print('kernel', ksize, 'ramdisk', rsize)
EOF
}

unpack || exit 1
mkdir -p "$WORK/root"
( cd "$WORK/root" && cpio -idm --quiet < "$WORK/ramdisk-raw" ) || exit 1
R=$WORK/root

echo "== files =="
for f in \
    system/bin/hw/android.hardware.keymaster@4.0-service-qti \
    system/bin/hw/android.hardware.gatekeeper@1.0-service-qti \
    system/bin/qseecomd \
    system/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so \
    system/lib64/libion.so \
    system/lib64/libqtikeymaster4.so \
    system/lib64/libQSEEComAPI.so \
    system/lib64/libdiag.so \
    system/lib64/libdrmfs.so \
    system/lib64/librpmb.so \
    system/lib64/libssd.so \
    system/lib64/libxml2.so \
    system/lib64/libkeymasterdeviceutils.so \
    system/lib64/libkeymasterutils.so \
    system/lib64/libqcbor.so \
    system/lib64/libspcom.so \
    system/lib64/libkeymint_fake_latest.so \
    system/lib64/lib_android_keymaster_keymint_utils_fake_latest.so \
    system/etc/init/android.hardware.keymaster@4.0-service-qti.rc \
    system/etc/init/android.hardware.gatekeeper@1.0-service-qti.rc \
    system/etc/init/qseecomd.rc \
    vendor/etc/ueventd.rc ; do
    [ -e "$R/$f" ] && printf '  ok   %s (%s)\n' "$f" "$(stat -c %a "$R/$f")" || printf '  MISSING %s\n' "$f"
done

echo "== stale HIDL qseecom service leftovers =="
found=$(find "$R" -name 'vendor.qti.hardware.qseecom@1.0-service*' -o -name 'vendor.qti.hardware.qseecom@1.0.so' -o -name 'vendor.qti.hardware.qseecom@1.0-impl.so' | head)
[ -z "$found" ] && echo "  none" || echo "$found"

echo "== HAL binaries: NEEDED closure =="
rc=0
for b in "$R"/system/bin/hw/*-qti "$R"/system/bin/hw/vendor.qti.* "$R"/system/bin/qseecomd; do
    [ -f "$b" ] || continue
    while read -r n; do
        [ -z "$n" ] && continue
        if ! find "$R/system/lib64" "$R/system/bin" -maxdepth 1 -name "$n" | grep -q .; then
            echo "  MISSING $n  (needed by $(basename "$b"))"; rc=1
        fi
    done < <(readelf -d "$b" | awk '/NEEDED/{gsub(/[\[\]]/,"",$NF); print $NF}')
done
[ $rc -eq 0 ] && echo "  all NEEDED libs present"

echo "== ueventd qseecom rule =="
grep -n "qseecom" "$R/vendor/etc/ueventd.rc" 2>/dev/null || echo "  MISSING /vendor/etc/ueventd.rc qseecom rule"

echo "== recursive NEEDED closure (HAL binaries + all ported libs) =="
python3 - "$R" <<'EOF'
import subprocess, os, sys, collections
R = sys.argv[1]
def needed(p):
    out = subprocess.run(["readelf","-d",p],capture_output=True,text=True).stdout
    return [l.split("[")[1].split("]")[0] for l in out.splitlines() if "NEEDED" in l]
roots = [p for p in [
    "system/bin/hw/android.hardware.keymaster@4.0-service-qti",
    "system/bin/hw/android.hardware.gatekeeper@1.0-service-qti",
    "system/lib64/hw/android.hardware.gatekeeper@1.0-impl-qti.so",
] if os.path.exists(os.path.join(R,p))]
q = collections.deque(os.path.join(R,p) for p in roots)
seen, missing = set(), collections.defaultdict(set)
while q:
    f = q.popleft()
    if f in seen: continue
    seen.add(f)
    for n in needed(f):
        for d in ("system/lib64", "system/bin"):
            c = os.path.join(R, d, n)
            if os.path.exists(c):
                q.append(c); break
        else:
            missing[n].add(os.path.basename(f))
print(f"  checked {len(seen)} ELF objects")
if missing:
    for n, deps in sorted(missing.items()):
        print(f"  MISSING {n}  <- {sorted(deps)}")
    sys.exit(1)
print("  OK: nothing missing")
EOF
rc=$?

echo "workdir: $WORK"
exit $rc
