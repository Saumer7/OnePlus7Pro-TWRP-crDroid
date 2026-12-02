# 빌드 & 플래시

TWRP 이미지는 crDroid 소스트리(`src/`)에서 프로필을 골라 빌드한다.
구성 요소와 패치는 `patches/`와 device tree를 참고한다.

---

## 왜 ROM별 빌드가 필요한가

| 항목                | v12.13 261029     | v12.14 261127     | v13.1 261129          |
| ------------------- | ----------------- | ----------------- | --------------------- |
| Android / SDK       | 16 / 36           | 16 / 36           | **17 / 37**           |
| Build ID            | `BP4A.251205.006` | `BP4A.251205.006` | **`CP2A.260605.016`** |
| Security patch      | 2026-10-01        | 2026-11-01        | 2026-11-01            |
| Kernel              | `gca3221338902`   | `gdfebc885c82a`   | `gd855a5c86cdd`       |
| Prebuilt DTB sha256 | `b010cc97…`       | `d0bf94f9…`       | `d0bf94f9…`           |
| 변경 프로젝트       | —                 | 86 / 1187         | 849+                  |

- TWRP의 keymaster 인증에는 OS version/security patch가 포함된다.
- 1127은 1029 대비 86개 프로젝트가 다르므로 **커널/DTB와 TWRP를 함께** 맞춰야 한다.
- 13.1은 `bootable/recovery`, `system/vold`, `system/security`,
  `system/keymaster`, device tree까지 대부분 변경되어 **재이식**이 필요하다.
  이 저장소는 `patches/twrp-17.0/`로 이를 제공한다.

---



## 1. 워크스페이스

모든 경로는 **저장소를 clone한 디렉터리** 기준이다. 경로와 디렉터리 이름은 자유다.

| 용도            | 경로                                                                                    |
| --------------- | --------------------------------------------------------------------------------------- |
| 소스트리        | `src/` (repo workspace)                                                                 |
| 고정 manifest   | `manifest/crDroid12.13_261029.xml`, `crDroid12.14_261127.xml`, `crDroid13.1_261129.xml` |
| TWRP 패치       | `patches/twrp-16.0/` (12.13/12.14), `patches/twrp-17.0/` (13.1)                         |
| TWRP 구성요소   | `patches/twrp-16.0/components/`, `patches/twrp-17.0/components/`                        |
| 커널/DTB (생성) | `prebuilt/<REV>/` — `fetch-prebuilt.sh`가 ROM zip에서 추출                              |
| 빌드 산출물     | `src/out/<profile>/`                                                                    |

경로에 공백/특수문자는 피하고, `OUT_DIR`은 반드시 `src/` 안쪽이어야 한다.

`bootable/recovery`, `system/vold`, `vendor/twrp`는 **TWRP 포크**다.
TWRP 프로필에서 `git checkout`으로 되돌리지 말 것.

### 1.1 소스 출처

각 manifest는 **설치된 ROM의 `build-manifest.xml`** 을 재현해 만들고,
`repo manifest -r`로 SHA를 고정했다.

| 소스                | v12.13(261029)  | v12.14(261127)  | v13.1           |
| ------------------- | --------------- | --------------- | --------------- |
| Android / SDK       | 16 / 36         | 16 / 36         | 17 / 37         |
| Security patch      | 2026-10-01      | 2026-11-01      | 2026-11-01      |
| Kernel              | `gca3221338902` | `gdfebc885c82a` | `gd855a5c86cdd` |
| Prebuilt DTB sha256 | `b010cc97…`     | `d0bf94f9…`     | `d0bf94f9…`     |
| 다른 프로젝트       | —               | 86 / 1187       | 849+            |

---

## 2. 한 번에 빌드

필요: `repo`, Linux 빌드 환경, 대상 ROM zip, `payload-dumper-go`.

```bash
git clone https://github.com/Saumer7/OnePlus7Pro-TWRP-crDroid.git
cd OnePlus7Pro-TWRP-crDroid

# 1) ROM zip에서 커널/DTB 추출 (모든 버전 공통)
./scripts/fetch-prebuilt.sh 12.13 ~/Downloads/crDroidAndroid-16.0-20261029-guacamole-v12.13.zip
./scripts/fetch-prebuilt.sh 12.14 ~/Downloads/crDroidAndroid-16.0-20261127-guacamole-v12.14.zip
./scripts/fetch-prebuilt.sh 13.1  ~/Downloads/crDroidAndroid-17.0-20261129-guacamole-v13.1.zip

# 2) 빌드
./scripts/bootstrap-build.sh ./src 12.13
./scripts/bootstrap-build.sh ./src 12.14
./scripts/bootstrap-build.sh ./src 13.1
```

> `OnePlus7Pro-TWRP-crDroid`는 `git clone`의 **기본 디렉터리 이름**일 뿐입니다.
> 다른 이름을 쓰려면 `git clone <URL> mytwrp && cd mytwrp`로 바꾸면 됩니다.
> 스크립트는 저장소 루트를 자동으로 찾으므로 디렉터리 이름에 의존하지 않습니다.

`bootstrap-build.sh`가 수행하는 일:

1. `manifest/`를 git repo로 초기화
2. `repo init/sync` (SHA 고정)
3. TWRP 구성요소 tar 추출
4. 해당 버전의 `patches/twrp-*/apply.sh` 적용
5. `prebuilt/<REV>/`의 커널/DTB 복사 (`verify-prebuilt.sh` 검사 포함)
6. recovery HAL 스테이징
7. `mka bootimage`

- QTI HAL은 오픈소스가 아니며 `vendor/oneplus/sm8150-common`에서 가져온다.
- `prebuilt/$REV/{Image,guacamole.dtb}`는 `fetch-prebuilt.sh`가 ROM에서 추출해 둔 것을 사용한다.
- `OUT_DIR`은 반드시 `src/` 안쪽이어야 한다(soong fsgen panic).

---

## 3. 빌드

```bash
OUT_DIR=$PWD/src/out/crDroid12.14_261127-twrp ./scripts/03-build.sh 12
OUT_DIR=$PWD/src/out/crDroid13.1_261129-twrp  ./scripts/03-build.sh 13
# 결과: src/out/<profile>/target/product/guacamole/boot.img
```

내부적으로 하는 일:

```bash
export CCACHE_DIR=$PWD/ccache USE_CCACHE=1 TMPDIR=${TMPDIR:-/tmp}
export OUT_DIR=... LINEAGE_BUILD=guacamole SKIP_ABI_CHECKS=true
source build/envsetup.sh
lunch twrp_guacamole-bp4a-userdebug
mka bootimage -j12
```

| 변수                        | 이유                                                    |
| --------------------------- | ------------------------------------------------------- |
| `OUT_DIR=src/out/<profile>` | **`src` 밖이면 soong `fsgen`이 `filepath.Rel` panic**   |
| `LINEAGE_BUILD=guacamole`   | 이 값이 있을 때만 `device/lineage/sepolicy/common` 포함 |
| `SKIP_ABI_CHECKS=true`      | TWRP가 플랫폼 라이브러리를 수정하므로 ABI 검사 생략     |

- 같은 `OUT_DIR`에서 `mka`를 **동시에 두 개** 돌리지 말 것.

---

## 4. 커널/DTB 추출 (모든 버전)

모든 버전은 대상 ROM zip에서 커널/DTB를 추출한다. 저장소에는 prebuilt를 넣지 않는다.

```bash
./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> <rom.zip>
# 또는 이미 뽑아둔 stock boot.img
./scripts/fetch-prebuilt.sh <12.13|12.14|13.1> --boot <boot.img>
```

`fetch-prebuilt.sh`가 하는 일:

1. zip에서 `payload.bin` 추출
2. `payload-dumper-go -p boot`로 `boot.img` 덤프
3. boot 헤더의 `kernel_size`/`ramdisk_size`/`dtb_size`로 kernel/DTB 분리
4. `prebuilt/<REV>/{Image,guacamole.dtb}`에 저장
5. `verify-prebuilt.sh`로 FDT 매직(`d00dfeed`) 검사

**`tail -c <dtb_size> boot.img`로 자르면 안 된다.**
AVB 패딩(0)과 푸터만 나온다. 파일 크기가 DTB와 같아 빌드는 통과하지만 부팅에 실패한다.

필요 도구: `unzip`, `payload-dumper-go`, `python3`.

---

## 5. 검증

```bash
./scripts/verify-recovery-hal.sh src/out/crDroid13.1_261129-twrp/target/product/guacamole/boot.img
```

- 램디스크 언팩 → HAL 파일/권한, 재귀 NEEDED, stale 파일 확인.
- 커널/DTB가 ROM과 일치하는지 확인한다.
- 실기 검증은 `scripts/check-decrypt.sh` 사용.

---

## 6. vbmeta / 플래시

### 12.13 / 12.14

```bash
./scripts/12-make-vbmeta.sh artifacts/twrp/boot-crDroid12.14_261127.img artifacts/twrp

fastboot getvar current-slot          # 예: b
fastboot flash boot_b   artifacts/twrp/boot-crDroid12.14_261127.img
fastboot flash vbmeta_b artifacts/twrp/vbmeta-crDroid12.14_261127.img
fastboot reboot
adb reboot recovery
```

### 13.1

```bash
fastboot flash boot_a artifacts/twrp/boot-crDroid13.1_261129.img
# vbmeta는 플래시하지 않는다. ROM의 stock vbmeta를 유지한다.
fastboot reboot
adb reboot recovery
```

- **13.1에서 커스텀 vbmeta를 쓰면 `init_user0_failed`가 발생한다.**
- 플래시 전 `fastboot getvar current-slot` 확인
- TWRP를 플래시해도 `force_normal_boot=1` 때문에 일반 재부팅은 Android로 부팅한다.

### 6.1 `fastboot boot`는 이 기기에서 작동하지 않는다.

- TWRP `fastboot boot` → 부트로더에 머무름
- 기기 원본 boot.img `fastboot boot` → 부트루프

→ 반드시 **플래시 + recovery 모드**로 한다.

---

## 7. 복구(문제 발생 시)

- bootloader에서 fastboot명령어로 crDroid의 순정 이미지 플래시.
- EDL만 진입되는 경우 참고 : [o0xmuhe/play_with_oneplus7pro: use for unlock research](https://github.com/o0xmuhe/play_with_oneplus7pro)

---

## 8. 소스 되돌리기

TWRP 패치를 적용한 소스트리는 별도 `src/`에 두고, 필요하면 새로 `repo init/sync`해
되돌린다. 기존 ROM 빌드 트리와 섞지 않는 것을 권장한다.

## 9. 빌드 산출물/캐시

```
src/out/crDroid12.13_261029-twrp     ~23GB
src/out/crDroid12.14_261127-twrp     ~23GB
src/out/crDroid13.1_261129-twrp      ~23GB
ccache                               1.5GB
```

필요 없는 프로필의 `src/out/<profile>`은 지워도 된다(재빌드 가능).
