# TWRP for OnePlus 7 Pro (guacamole) — crDroid

> ⚠️ **Important**
> This image and source were produced with **AI assistance**, and have not been fully validated.
> **No safety guarantee is provided.** Back up your data and keep the original `boot_<slot>`/`vbmeta_<slot>` images before flashing.
> You use them at your own risk.

TWRP builds for the OnePlus 7 Pro (GM1911, A/B). The TWRP fork is `3.7.1_16-0`.

| ROM                      | Kernel          | Image                                                             |
| ------------------------ | --------------- | ----------------------------------------------------------------- |
| crDroid 12.13 / 20261029 | `gca3221338902` | `boot-crDroid12.13_261029.img` + `vbmeta-crDroid12.13_261029.img` |
| crDroid 12.14 / 20261127 | `gdfebc885c82a` | `boot-crDroid12.14_261127.img` + `vbmeta-crDroid12.14_261127.img` |
| crDroid 13.1 / 20261129  | `gd855a5c86cdd` | `boot-crDroid13.1_261129.img` (**keep stock vbmeta**)             |

> **Use the image that matches your ROM version.** Using the v12.13 TWRP on v12.14 will fail to decrypt `/data`.
> **v13.1 TWRP uses the crDroid vbmeta as-is.**
> Flashing a custom vbmeta breaks the keymaster binding and causes `init_user0_failed`.

Repository: https://github.com/Saumer7/OnePlus7Pro-TWRP-crDroid

## Verified features

- TWRP boots (12.13 / 12.14 / 13.1)
- `/data` FBE decryption (metadata + DE + CE, no lock screen)
- `/sdcard` mount, access to user files
- recovery adb (root), MTP (opt-in)
- Battery capacity/charging status (except 12.13)
- Data backup size calculation and backup

## Installation

```bash
adb reboot bootloader
fastboot getvar current-slot          # check slot a or b
fastboot flash boot_x   boot-crDroid12.14_261127.img
fastboot flash vbmeta_x vbmeta-crDroid12.14_261127.img # skip for v13.1
```

Use `boot_a`/`boot_b` and `vbmeta_a`/`vbmeta_b` according to `current-slot`.
`fastboot boot` cannot start TWRP; it does not appear to work on this device.

## Building

The build procedure is documented in [`docs/BUILD-AND-FLASH.en.md`](docs/BUILD-AND-FLASH.en.md).
In short: extract the kernel/DTB from the ROM zip with `fetch-prebuilt.sh`, then build with `bootstrap-build.sh`.

## Documentation

| Document                     | Contents                                  |
| ---------------------------- | ----------------------------------------- |
| `docs/BUILD-AND-FLASH.en.md` | Build, vbmeta, flashing, recovery         |
| `manifest/`                  | Pinned manifests for 12.13 / 12.14 / 13.1 |

## Known limitations

- Recovery runs in permissive mode (because of the ported vendor HAL). Android runs in enforcing mode.
- **Actual restore has not been verified.** Backups have been verified on a real device.
- Data backups exclude internal storage (`/data/media`), DSU, and KernelSU module images.
- fastbootd is disabled.
- Actual OTA (ZIP) installation, ADB sideload, and decryption with a PIN/pattern lock have not been verified.
- TWRP is not automatically reinstalled after an OTA (ZIP) installation.

## License / notices

- TWRP: GPLv2
- Kernel (prebuilt): GPLv2 — see the crDroid/LineageOS kernel repositories for the original source
- Device tree: Apache-2.0 (original crDroid/LineageOS notices retained)
- No Qualcomm/OnePlus proprietary HAL binaries are included.
- `adb_keys` is an empty placeholder. Add your own public key if needed.
