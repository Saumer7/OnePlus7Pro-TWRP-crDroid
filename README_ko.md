# TWRP for OnePlus 7 Pro (guacamole) — crDroid

> ⚠️ **중요 안내**
> 이 이미지와 소스는 **AI가 작업**했으며, 기능이 충분히 검증되지 않았습니다.
> **안전을 보장할 수 없습니다.** 플래시 전 데이터 백업과 원본 `boot_<slot>`/`vbmeta_<slot>`
> 보관을 권장합니다. 사용에 따른 책임은 사용자에게 있습니다.

OnePlus 7 Pro (GM1911, A/B)용 TWRP 빌드입니다. TWRP 포크는 `3.7.1_16-0`입니다.

| ROM                      | 커널            | 이미지                                                            |
| ------------------------ | --------------- | ----------------------------------------------------------------- |
| crDroid 12.13 / 20261029 | `gca3221338902` | `boot-crDroid12.13_261029.img` + `vbmeta-crDroid12.13_261029.img` |
| crDroid 12.14 / 20261127 | `gdfebc885c82a` | `boot-crDroid12.14_261127.img` + `vbmeta-crDroid12.14_261127.img` |
| crDroid 13.1 / 20261129  | `gd855a5c86cdd` | `boot-crDroid13.1_261129.img` (**vbmeta는 stock 유지**)           |

> **ROM 버전에 맞는 이미지를 사용하세요.** v12.13용 TWRP를 v12.14에 쓰면 `/data` 복호화 실패.
> **v13.1 TWRP는 crDroid의 vbmeta를 그대로 사용.** 
> 커스텀 vbmeta를 플래시하면 keymaster 바인딩이 깨져 `init_user0_failed` 발생.

저장소: https://github.com/Saumer7/OnePlus7Pro-TWRP-crDroid

## 검증된 기능

- TWRP 부팅 (12.13 / 12.14 / 13.1)
- `/data` FBE 복호화 (metadata + DE + CE, 잠금화면 없음)
- `/sdcard` 마운트, 사용자 파일 접근
- recovery adb (root), MTP (opt-in)
- 배터리 용량/충전 상태 표시 (12.13 제외)
- Data 백업 크기 산출 및 백업

## 설치

```bash
adb reboot bootloader
fastboot getvar current-slot          # a or b 슬롯확인
fastboot flash boot_x   boot-crDroid12.14_261127.img
fastboot flash vbmeta_x vbmeta-crDroid12.14_261127.img # v13.1은 건너뛰기 
```

`current-slot`에 맞춰 `boot_a`/`boot_b`, `vbmeta_a`/`vbmeta_b`를 사용하세요.
`fastboot boot`로 TWRP를 작동시킬 수 없습니다. 이 기기에서 작동하지 않는 듯합니다.

## 빌드

빌드 절차는 [`docs/BUILD-AND-FLASH.md`](docs/BUILD-AND-FLASH.md)에 정리되어 있습니다.
요약: ROM zip에서 `fetch-prebuilt.sh`로 커널/DTB를 추출한 뒤 `bootstrap-build.sh`로 빌드합니다.

## 문서

| 문서                      | 내용                               |
| ------------------------- | ---------------------------------- |
| `docs/BUILD-AND-FLASH.md` | 빌드, vbmeta, 플래시, 복구         |
| `manifest/`               | 12.13 / 12.14 / 13.1 고정 manifest |

## 알려진 제한

- recovery는 permissive입니다(vendor HAL 이식 때문). Android는 enforcing입니다.
- **복원 실동작은 미검증**입니다. 백업은 실기기에서 검증했습니다.
- Data 백업은 내부 저장소(`/data/media`), DSU, KSU 모듈 이미지를 포함하지 않습니다.
- fastbootd는 비활성입니다.
- OTA(ZIP) 실제 설치/ADB sideload, PIN/패턴 잠금 복호화는 미검증입니다.
- OTA(ZIP) 설치 후 TWRP가 자동 재설치되지는 않습니다.

## 라이선스 / 고지

- TWRP: GPLv2
- kernel (prebuilt): GPLv2 — 원본 소스는 crDroid/LineageOS 커널 저장소를 참고
- device tree: Apache-2.0 (crDroid/LineageOS 원본 고지 유지)
- Qualcomm/OnePlus proprietary HAL 바이너리는 포함하지 않았습니다.
- `adb_keys`는 빈 placeholder입니다. 필요하면 자신의 공개키를 넣으세요.
