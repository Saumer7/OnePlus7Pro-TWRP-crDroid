# extra/libion.so, extra/libxml2.so

이 두 파일은 QTI proprietary blob이 아니라 AOSP 계열 빌드 산출물이다.

| 파일 | 원본 | 라이선스 |
|---|---|---|
| `libion.so` | AOSP `system/core/libion` | Apache-2.0 |
| `libxml2.so` | AOSP `external/libxml2` (ICU-free vendor variant) | MIT |

TWRP recovery 램디스크의 `libdrmfs.so`/`libQSEEComAPI.so` 체인에서 필요하다.
라이선스 고지에 따라 재배포한다.
