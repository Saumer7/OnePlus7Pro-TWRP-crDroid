# Build & Flash

TWRP images are built from the crDroid source tree (`src/`) by selecting a profile.
See `patches/` and the device tree for the components and patches.

---

## Why a build per ROM is required

| Item | v12.13 261029 | v12.14 261127 | v13.1 261129 |
| --- | --- | --- | --- |
| Android / SDK | 16 / 36 | 16 / 36 | **17 / 37** |
| Build ID | `BP4A.251205.006` | `BP4A.251205.006` | **`CP2A.260605.016`** |
| Security patch | 2026-10-01 | 2026-11-01 | 2026-11-01 |
| Kernel | `gca3221338902` | `gdfebc885c82a` | `gd855a5c86cdd` |
| Prebuilt DTB sha256 | `b010cc97…` | `d0bf94f9…` | `d0bf94f9…` |
| Changed projects | — | 86 / 1187 | 849+ |

- TWRP keymaster authentication includes the OS version/security patch.
- 1127 differs from 1029 in 86 projects, so the **kernel/DTB and TWRP must match**.
- 13.1 changes most of `bootable/recovery`, `system/vold`, `system/security`,
  `system/keymaster`, and the device tree, requiring a **re-port**.
  This repository provides it in `patches/twrp-17.0/`.

---

## 1. Workspace

All paths are relative to the **directory where the repository was cloned**. The path and directory name are arbitrary.

| Purpose | Path |
| --- | --- |
| Source tree | `src/` (repo workspace) |
| Pinned manifests | `manifest/crDroid12.13_261029.xml`, `crDroid12.14_261127.xml`, `crDroid13.1_261129.xml` |
| TWRP patches | `patches/twrp-16.0/` (12.13/12.14), `patches/twrp-17.0/` (13.1) |
| TWRP components | `patches/twrp-16.0/components/`, `patches/twrp-17.0/components/` |
| Kernel/DTB (generated) | `prebuilt/<REV>/` — extracted from the ROM zip by `fetch-prebuilt.sh` |
| Build output | `src/out/<profile>/` |

Avoid spaces/special characters in the path, and `OUT_DIR` must be inside `src/`.

`bootable/recovery`, `system/vold`, and `vendor/twrp` are **TWRP forks**.
Do not revert them with `git checkout` in a TWRP profile.

### 1.1 Source

Each manifest reproduces the **installed ROM's `build-manifest.xml`** and pins
SHAs with `repo manifest -r`.

| Source | v12.13(261029) | v12.14(261127) | v13.1 |
| --- | --- | --- | --- |
| Android / SDK | 16 / 36 | 16 / 36 | 17 / 37 |
| Security patch | 2026-10-01 | 2026-11-01 | 2026-11-01 |
| Kernel | `gca3221338902` | `gdfebc885c82a` | `gd855a5c86cdd` |
| Prebuilt DTB sha256 | `b010cc97…` | `d0bf94f9…` | `d0bf94f9…` |
| Other projects | — | 86 / 1187 | 849+ |

---

## 2. One-shot build

Requirements: `repo`, a Linux build environment, the target ROM zip, and `payload-dumper-go`.

```bash
git clone https://github.com/Saumer7/OnePlus7Pro-TWRP-crDroid.git
cd OnePlus7Pro-TWRP-crDroid

# 1) Extract kernel/DTB from the ROM zip (all versions)
./scripts/fetch-prebuilt.sh 12.13 ~/Downloads/crDroidAndroid-16.0-20261029-guacamole-v12.13.zip
./scripts/fetch-prebuilt.sh 12.14 ~/Downloads/crDroidAndroid-16.0-20261127-guacamole-v12.14.zip
./scripts/fetch-prebuilt.sh 13.1  ~/Downloads/crDroidAndroid-17.0-20261129-guacamole-v13.1.zip

# 2) Build
./scripts/bootstrap-build.sh ./src 12.13
./scripts/bootstrap-build.sh ./src 12.14
./scripts/bootstrap-build.sh ./src 13.1
```

> `OnePlus7Pro-TWRP-crDroid` is only the **default `git clone` directory name**.
> To use another name, run `git clone <URL> mytwrp && cd mytwrp`.
> The scripts locate the repository root automatically and do not depend on the directory name.

`bootstrap-build.sh` does the following:

1. Initializes `manifest/` as a git repository
2. Runs `repo init/sync` (pinned SHAs)
3. Extracts the TWRP component tarball
4. Applies the matching `patches/twrp-*/apply.sh`
5. Copies the kernel/DTB from `prebuilt/<REV>/` (including `verify-prebuilt.sh`)
6. Stages the recovery HAL
7. Runs `mka bootimage`

- The QTI HAL is not open source; it is taken from `vendor/oneplus/sm8150-common`.
- `prebuilt/$REV/{Image,guacamole.dtb}` uses the files extracted by `fetch-prebuilt.sh`.
- `OUT_DIR` must be inside `src/` (otherwise soong fsgen panics).

---

## 3. Build

```bash
OUT_DIR=$PWD/src/out/crDroid12.14_261127-twrp ./scripts/03-build.sh 12
OUT_DIR=$PWD/src/out/crDroid13.1_261129-twrp  ./scripts/03-build.sh 13
# result: src/out/<profile>/target/product/guacamole/boot.img
```

Internally:

```bash
export CCACHE_DIR=$PWD/ccache USE_CCACHE=1 TMPDIR=${TMPDIR:-/tmp}
export OUT_DIR=... LINEAGE_BUILD=guacamole SKIP_ABI_CHECKS=true
source build/envsetup.sh
lunch twrp_guacamole-bp4a-userdebug
mka bootimage -j12
```

| Variable | Reason |
| --- | --- |
| `OUT_DIR=src/out/<profile>` | **Outside `src` makes soong `fsgen` panic in `filepath.Rel`** |
| `LINEAGE_BUILD=guacamole` | Includes `device/lineage/sepolicy/common` only when set |
| `SKIP_ABI_CHECKS=true` | TWRP modifies platform libraries, so ABI checks are skipped |

- Do not run two `mka` jobs in the same `OUT_DIR` at the same time.

---

## 4. Kernel/DTB extraction (all versions)

Every version extracts the kernel/DTB from the target ROM zip. The repository does not ship prebuilts.

```bash
./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> <rom.zip>
# or an already dumped stock boot.img
./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> --boot <boot.img>
```

What `fetch-prebuilt.sh` does:

1. Extracts `payload.bin` from the zip
2. Dumps `boot.img` with `payload-dumper-go -p boot`
3. Splits kernel/DTB using the boot header's `kernel_size`/`ramdisk_size`/`dtb_size`
4. Saves `prebuilt/<REV>/{Image,guacamole.dtb}`
5. Verifies the FDT magic (`d00dfeed`) with `verify-prebuilt.sh`

**Do not use `tail -c <dtb_size> boot.img`.**
It yields only AVB padding (zeros) and the footer. The build passes because the size matches, but booting fails.

Required tools: `unzip`, `payload-dumper-go`, `python3`.

---

## 5. Verification

```bash
./scripts/verify-recovery-hal.sh src/out/crDroid13.1_261129-twrp/target/product/guacamole/boot.img
```

- Unpacks the ramdisk → checks HAL files/permissions, recursive NEEDED, stale files.
- Confirms the kernel/DTB match the ROM.
- For on-device verification, use `scripts/check-decrypt.sh`.

---

## 6. vbmeta / flashing

### 12.13 / 12.14

```bash
./scripts/12-make-vbmeta.sh artifacts/twrp/boot-crDroid12.14_261127.img artifacts/twrp

fastboot getvar current-slot          # e.g. b
fastboot flash boot_b   artifacts/twrp/boot-crDroid12.14_261127.img
fastboot flash vbmeta_b artifacts/twrp/vbmeta-crDroid12.14_261127.img
fastboot reboot
adb reboot recovery
```

### 13.1

```bash
fastboot flash boot_a artifacts/twrp/boot-crDroid13.1_261129.img
# do not flash vbmeta; keep the ROM's stock vbmeta
fastboot reboot
adb reboot recovery
```

- **Using a custom vbmeta on 13.1 causes `init_user0_failed`.**
- Check `fastboot getvar current-slot` before flashing.
- Flashing TWRP still boots Android on a normal reboot because of `force_normal_boot=1`.

### 6.1 `fastboot boot` does not work on this device.

- TWRP `fastboot boot` → stays in the bootloader
- Stock boot.img `fastboot boot` → boot loop

→ Always use **flash + recovery mode**.

---

## 7. Recovery (troubleshooting)

- From the bootloader, flash the stock crDroid images with fastboot.
- If only EDL is accessible, see: [o0xmuhe/play_with_oneplus7pro: use for unlock research](https://github.com/o0xmuhe/play_with_oneplus7pro)

---

## 8. Reverting the source

Keep the patched TWRP source tree in a separate `src/`; to revert, run `repo init/sync` again.
Do not mix it with an existing ROM build tree.

## 9. Build outputs/cache

```
src/out/crDroid12.13_261029-twrp     ~23GB
src/out/crDroid12.14_261127-twrp     ~23GB
src/out/crDroid13.1_261129-twrp      ~23GB
ccache                               1.5GB
```

You can delete `src/out/<profile>` for profiles you no longer need (they can be rebuilt).
