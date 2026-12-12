# LibreELEC (`S922X-J/LibreELEC.tv`) Patch Series for Ugoos AM6B+

This directory contains clean, zero-fuzz patches targeting
`S922X-J/LibreELEC.tv` `master` (verified against `e5bcf09`) for the
**Ugoos AM6B+** (`PROJECT=Amlogic DEVICE=Amlogic ARCH=aarch64
UBOOT_SYSTEM=ugoos-am6b-plus`).

> **Note:** Upstream LibreELEC `master` consolidated `DEVICE=AMLGX` into
> `PROJECT=Amlogic DEVICE=Amlogic`.

## Patch Series (`series`)

1. **`0001-Amlogic-add-ugoos-am6b-plus-target-and-S922X-J-mainl.patch`**
   - Adds `ugoos-am6b-plus` (`meson-g12b-ugoos-am6b-plus.dtb`) to
     `scripts/uboot_helper`.
   - Adds `LINUX=amlogic-s922xj` in `packages/linux/package.mk` pointing at
     `S922X-J/linux` (`AM6B_LINUX_REF`, defaulting to `am6b-v7.2.11`), enabling
     `CONFIG_DRM_MESON_DOVI=y`, `CONFIG_CMA_SIZE_MBYTES=512`, built-in
     `CONFIG_RC_MAP`/`CONFIG_IR_NEC_DECODER`, and `CONFIG_PSTORE_RAM/CONSOLE`.
   - Boots non-destructively via stock eMMC U-Boot 2015.01 `/cfgload` +
     `/uEnv.ini` (`0x08080000` kernel, `0x10000000` FDT) without writing
     mainline U-Boot over USB MBR or modifying eMMC.
   - Stages our verified `UGOOS-AM6B-PLUS` ALSA UCM2 profile (`HDMI1` LPCM,
     `HDMI2` IEC958/8ch HBR, `SPDIF` TOSLINK, `Line` ES8388).
2. **`0002-ffmpeg-enable-v4l2-drmprime-and-Amlogic-FBC-AM21C-AM.patch`**
   - Enables LibreELEC's `v4l2-drmprime` patch directory for
     `UBOOT_SYSTEM=ugoos-am6b-plus` and adds a minimal, zero-Dolby-Vision-code
     `0002` patch on top of `chewitt/ffmpeg` (`armsoc-9.0.2` + `0001`):
     - `V4L2_PIX_FMT_AM21C10` (`AM10`, 10-bit) -> `DRM_FORMAT_YUV420_10BIT` +
       `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, 0)` (`MEM_SAVING=0`)
     - `V4L2_PIX_FMT_AM21C` (`AM21`, 8-bit) -> `DRM_FORMAT_YUV420_8BIT` +
       `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, AMLOGIC_FBC_OPTION_MEM_SAVING)`
     - `V4L2_EVENT_SOURCE_CHANGE` format re-selection + direct
       `VIDIOC_G_SELECTION(V4L2_SEL_TGT_COMPOSE)` visible crop (`3840x2176 -> 3840x2160`).
3. **`0003-ci-add-dedicated-S922X-J-Ugoos-AM6B-LibreELEC-image-.patch`**
   - Adds `.github/workflows/build-am6b-plus.yml` (`ubuntu-24.04`, cached
     `sources/` + `.ccache`, resolves live `S922X-J/linux` SHA, builds
     `PROJECT=Amlogic DEVICE=Amlogic ARCH=aarch64 UBOOT_SYSTEM=ugoos-am6b-plus make image`,
     uploads `.img.gz` + `.tar` + `SHA256SUMS` artifacts, and publishes GitHub
     Releases on `v*` tags).

## Local Build Command

```sh
PROJECT=Amlogic DEVICE=Amlogic ARCH=aarch64 UBOOT_SYSTEM=ugoos-am6b-plus make image
```

## Verification Status

- Verified clean `--fuzz=0` and `git apply --check --whitespace=error-all`
  against `S922X-J/LibreELEC.tv` `master` (`e5bcf09`), clean apply of FFmpeg
  `0001` + `0002` against `chewitt/ffmpeg` `ad8c2e36ee2d`, and strict
  `YAML.safe_load` validation on `build-am6b-plus.yml`.
- Full LibreELEC cross-build and live AM6B+ boot pending CI execution.
