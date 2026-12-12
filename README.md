# Linux for Ugoos AM6B+

Modern mainline Linux kernel port (`v7.2.11`+) for the **Ugoos AM6B+**
(Amlogic S922X-J / G12B), achieving hardware feature parity with vendor and
CoreELEC kernels using clean, upstreamable patches and a clean-room open-source
Dolby Vision engine (zero proprietary `dovi.ko`).

- **Project site & parity matrix:** [https://s922x-j.github.io/](https://s922x-j.github.io/)
- **Organization repositories:** [https://github.com/S922X-J](https://github.com/S922X-J)
  (`linux`, `armbian-build`, `ffmpeg`, `alsa-ucm-conf`, `linux-ugoos-am6b`,
  `dovi-core`, `LibreELEC.tv`, `buildroot`, `S922X-J.github.io`)
- **Clean-room Dolby Vision core & reverse-engineering workspace:**
  sibling repository `../dovi-ko-reverse-eng` (`dovi-core`)

## Current Live Silicon Status (Verified on Ugoos AM6B+)

Mainline Linux `v7.2.11` boots directly on live Ugoos AM6B+ silicon (both
one-shot USB initramfs and standalone headless **Armbian Ubuntu 24.04 Noble**
USB boot with zero eMMC modification):

- **Dolby Vision (7/7 modes verified on LG OLED):**
  - TV-LED CMv2.9 (`16x` 12-bit RGB tunneling, CRC-verified HDMI VSIF)
  - TV-LED CMv4.0 (`dm_version=4` + L254/L3/L8/L9/L11/L255)
  - TV-LED + Profile 7 FEL dual-layer (`VD1` BL + `VD2` EL -> Core 1A composer)
  - LLDV (`YUV422 12-bit`, `0x1b` VSIF) & LLDV + Profile 7 FEL
  - DV -> HDR10 fallback (ST 2084 + Dynamic HDR DRM InfoFrame)
  - Clean SDR baseline restore on teardown
- **Hardware & Subsystem Parity (live-verified on Armbian Noble):**
  - **Storage:** eMMC HS200 `165 MB/s` sequential read (vanilla `v7.2.11`
    `meson-gx-mmc`), microSD UHS-I, USB 3.0 xHCI
  - **GPU / CPU / Thermal:** Panfrost Mali-G52 (zero dummy-regulator warnings),
    A53+A73 EAS (`sched_energy_aware=1`), `amlogic_thermal` (`0067` 3-bit
    `TSENSOR_CFG_REG1` fix)
  - **Video Decode:** `meson-vdec` 10-bit HEVC/VP9 Amlogic scatter FBC
    (`V4L2_PIX_FMT_AM21C10` / `AM21C`, `0062`), time-sliced multi-instance HEVC
    (`0065`), zero-copy `VD1`/`VD2` AFBC scanout (`0063`)
  - **Audio & Input:** 8-channel HDMI HBR (TrueHD / DTS-HD MA via `dw-hdmi`
    S/PDIF input, `0027`–`0041`), ES8388 3.5 mm analog (`0068`), upstream ALSA
    UCM2 profiles (`UGOOS-AM6B-PLUS`), HDMI-CEC (`/dev/cec0`), Ugoos UR-01 IR
    (`meson-ir` + `rc-khadas`), BCM43752 Wi-Fi 6 (`wlan0`) + Bluetooth 5.0
    (`hci0`), RTL8211F GbE (`end0`)
- **Userspace & Distro Packaging:**
  - Generic FFmpeg 6.1.1 V4L2-M2M `DRM_PRIME` + `AM21C`/`AM21C10` patch &
    Noble `.deb` builder (`patches/ffmpeg/`, zero DV userspace logic)
  - Reproducible Armbian Noble USB image builder (`scripts/build-armbian-am6b.sh`,
    keeping `armbian/` submodule clean) with opt-in Native Jellyfin kiosk
    scaffolding (`armbian-overlay/`, PipeWire/WirePlumber UCM2, stock `mpv`
    DRMPRIME overlay, `cage` <-> `mpv` VT/DRM-master handoff, disabled by
    default so headless SSH first-boot stays untouched)
- **Upstream Submissions:** standalone upstream patch kits prepared under
  `upstream-submissions/` (`linux-pm`, `linux-sound`, `linux-amlogic`,
  `alsa-ucm-conf`, `dri-devel-meson`, `dri-devel-panfrost`, `mesa-panvk`;
  `02-linux-mmc` withdrawn).

## Patch Series Overview (`patches/linux/series`)

- **Board & platform (`0001`–`0004`):** W400 USB3 GPIO fix, `ugoos,am6b-plus`
  DT binding + full AM6B+ DTS (S922X-J OPPs, EAS power coefficients, `vdd_ee`
  Mali supply, `analog_amp` GPIOAO_2, Wi-Fi/BT, HYM8563 RTC, ES8388 + HDMI +
  S/PDIF audio, GbE, eMMC HS200, IR, thermal), Meson PWM clock-error fix.
- **Display, Deep Color & HDR (`0005`–`0026`):** `drm_bridge_connector`
  `max-bpc`, `dw-hdmi` & `drm/meson` 10/12-bit deep color, BT.2020 Colorspace,
  deep-color PLL/clock entries, 4:2:0 TMDS checks, DDC/CSC/GCP fixes,
  flicker-free HDR DRM InfoFrame updates.
- **Audio, HDMI HBR & Clocks (`0027`–`0041`, `0068`):** `dw-hdmi` S/PDIF &
  8ch HBR passthrough, `axg-spdifout` non-PCM/8ch, `g12a-tohdmitx` fixes,
  VDEC/audio PLL isolation, indexed HDMI DAI wiring, ES8388 slave-mode MCLK.
- **Video Decode & AFBC (`0042`–`0054`, `0060`, `0062`–`0063`, `0065`–`0066`, `0073`):**
  `meson-vdec` 10-bit HEVC/VP9, MPEG-4 Part 2 / H.263, `AM21C`/`AM21C10`
  scatter FBC output, compose crop `g_selection`, `VD1`/`VD2` AFBC scanout,
  multi-instance HEVC, `VPU_CLKB` clocks.
- **Clean-Room Dolby Vision, Auto-DV/FEL & HDR10+ (`0055`–`0059`, `0061`, `0064`, `0069`–`0072`):**
  `dw-hdmi` raw 24-byte VSI & HDR10+ VSIF helpers, `CONFIG_DRM_MESON_DOVI`
  Core 1A/2A/3 RPU/DM/composer engine, EDID VSVDB parsing, VSYNC commit,
  `meson_vd2_el_plane` FEL plane, transparent `meson-vdec-sideband` Auto-DV /
  Auto-FEL / integer HDR10+ -> DV P8.1 bridge.
- **Thermal, 10-bit OSD1 AFBC & Panfrost 1.7 (`0067`, `0074`–`0075`):**
  `amlogic_thermal` 3-bit `TSENSOR_CFG_REG1` calibration mask fix, G12A/G12B
  10-bit `ABGR2101010`/`XBGR2101010` AFBC `OSD1`, and `panfrost` UAPI `1.7`
  (`PANFROST_BO_CONTIG` + native `DRIVER_SYNCOBJ_TIMELINE`).

## Repository Layout

- `linux/` — pinned upstream Linux `v7.2.11` (sparse checkout on macOS; full
  tree in ARM64 build environment)
- `armbian/` — pinned Armbian build framework submodule (kept clean)
- `patches/linux/` — ordered quilt-style kernel patch series on `v7.2.11`
- `patches/armbian/` — Armbian board/family integration patches
- `patches/ffmpeg/` — generic FFmpeg 6.1.1 V4L2-DRMPRIME + `AM21C`/`AM21C10`
  patch and Noble `.deb` build helper
- `armbian-overlay/` — `customize-image.sh`, ALSA UCM2 profiles, WirePlumber
  rules, stock `mpv` DRMPRIME config, and opt-in Native Jellyfin kiosk
- `upstream-submissions/` — standalone LKML / ALSA submission kits
- `scripts/` — kernel build (`build-am6b.sh`), Armbian builder
  (`build-armbian-am6b.sh`), hardware verification (`hw-verify.sh`), and
  register oracle (`hw-reg-oracle.py`)
- `tools/` — target utilities (`dovi-drm-test.c`, `dovi-fel-play.c`,
  `vdec-test.c`, `am6b-hw-probe.c`)
- `tests/` — host patch-series, DTS, DT-schema, and `meson_dovi` unit tests
- `docs/` — live hardware parity matrix (`docs/parity-matrix.html`),
  subsystem audits, and work packages

## Development & Verification

```sh
python3 tests/test-patch-series.py
python3 tests/test-am6b-dts.py
python3 tests/test-meson-dovi.py
```

On case-insensitive macOS volumes, **do not** run `git submodule update --init`
directly on `linux/` — see [docs/linux-sources.md](docs/linux-sources.md) for
the sparse checkout setup.

## Licensing

This repository is licensed under **GPL-2.0-only** ([LICENSE](LICENSE)),
matching the Linux kernel. Exceptions:

- `upstream-submissions/05-alsa-ucm-conf/` and
  `armbian-overlay/usr/share/alsa/ucm2/` are licensed under **BSD-3-Clause**
  per upstream `alsa-ucm-conf`.
- `patches/ffmpeg/` targets FFmpeg (`LGPL-2.1-or-later`).
