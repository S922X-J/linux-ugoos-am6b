# Linux for Ugoos AM6B+

Modern mainline Linux kernel port (`v7.2.11`+) for the **Ugoos AM6B+**
(Amlogic S922X-J / G12B), aiming for full hardware feature parity with vendor
and CoreELEC kernels using clean, maintainable patches.

Dolby Vision (`dovi.ko`) reverse engineering and reconstruction lives in the
sibling repository `../dovi-ko-reverse-eng`.

## Current Status

- **Baseline kernel:** Unmodified upstream Linux `v7.2.11` pinned in `linux/`
  (with upstream and CoreELEC vendor history refs preserved).
- **Build environment:** Working ARM64 Colima VM (`am6b-build`) + Nix
  `am6b-baseline` container. Clean builds of `Image`, DTBs, and 1,655 modules
  reproduce deterministically and pass DT-schema checks
  ([docs/work-packages/B-STABLE.md](docs/work-packages/B-STABLE.md)).
- **Current patch series** (`patches/linux/series`, 61 mainline-formatted patches on `v7.2.11`):
  - **Board & platform (`0001`–`0004`):** upstream W400 USB3 GPIO bank fix,
    `ugoos,am6b-plus` DT binding + full AM6B+ DTS (S922X-J/A311D OPPs, 1500 ns
    PWM CPU regulators, 4 GiB memory window, BCM43752 SDIO Wi-Fi + UART-A BT,
    HYM8563 RTC, ES8388 analog + 8ch HDMI + GPIOA_11 S/PDIF audio, RTL8211F GbE,
    eMMC HS200, LED/key, passive thermal cooling), and Meson PWM clock-error
    propagation.
  - **Display, Deep Color & HDR (`0005`–`0026`):** `drm_bridge_connector` max-bpc
    reset fix, `dw-hdmi` & `drm/meson` 10-bit/12-bit deep-color output, BT.2020
    Colorspace property, G12A/GXL/GXM deep-color PLL/clock entries, 4:2:0-only
    TMDS limit check, DDC/CSC/GCP fixes, and flicker-free HDR DRM InfoFrame
    updates without modesets.
  - **Audio, HDMI HBR & Clocks (`0027`–`0041`):** `dw-hdmi` S/PDIF & 8-channel
    HBR (DTS-HD MA / TrueHD) input support, `axg-spdifout` non-PCM & 8-channel
    support, `g12a-tohdmitx` streaming/8ch fixes, VDEC/audio PLL isolation,
    `amlogic,meson-dw-hdmi` indexed `#sound-dai-cells`, and AM6B+ HDMI S/PDIF
    DAI wiring (`<&hdmi_tx 0>` I2S + `<&hdmi_tx 1>` S/PDIF).
  - **Video Decode (`0042`–`0054`, `0060`):** `meson-vdec` 10-bit bitstream
    handling, HEVC codec + DVB/CRA/POC robustness fixes, G12A/G12B HEVC MMU
    workspace resume fix, `V4L2_PIX_FMT_HEVC` enablement on G12A/G12B
    (`g12a_hevc_mmu.bin`), and HEVC `HEVC_SEI_DAT` acknowledgment + per-frame
    `HEVC_AUX_DATA_SIZE` reset for Dolby Vision UNSPEC62 streams.
  - **Dolby Vision (`0055`–`0059`, `0061`):** `dw-hdmi` raw 24-byte VSI InfoFrame
    helpers + Dolby Vision AVI (BT.2020 / full range) and HDR DRM InfoFrame
    coordination (`0055`, `0058`), opt-in clean-room G12A/G12B Dolby Vision
    engine (`CONFIG_DRM_MESON_DOVI`: RPU bitstream parser, integer-only
    ST 2084/BT.1886/HLG LUT & Core 1A/2A/3 register synthesizer, Core 1A/2A/3
    VCBUS programming with Core 1A reset and safe bypass), `drm/meson` CRTC
    `DOVI_OUTPUT_MODE`/`DOVI_RPU_METADATA` properties, EDID VSVDB parsing,
    VSYNC commit, zero-CSC/zero-dither TV-LED `RGB888_1X24` and LLDV
    `UYVY12_1X24` HDMI bus-format negotiation, synchronous CRTC teardown, and
    G12A/G12B `meson_vd2_el_plane` VD2 overlay plane feeding Profile 7 FEL
    enhancement-layer frames directly into Core 1A composer (`0061`).
- **Kernel config & build:** `configs/am6b-plus.fragment` + `scripts/build-am6b.sh`
  layer boot essentials (built-in PWM, RTC, watchdog, `STMMAC_ETH` /
  `STMMAC_PLATFORM` / `DWMAC_MESON` / G12A MDIO mux, `PSTORE_RAM` +
  `PSTORE_CONSOLE` ramoops capture, compressed `.xz`/`.zst` firmware loader,
  `squashfs` LZ4/LZO/XZ/ZSTD, `overlayfs`, `fuse`, `uas`, `exfat`, `zram`,
  200 ms thermal emergency poweroff delay, and `CONFIG_DRM_MESON_DOVI=y`)
  onto ARM64 `defconfig`.
- **Host & target test tools:** `tests/test-patch-series.py` (60-patch zero-fuzz
  apply), `tests/test-meson-dovi.py` (compiles kernel `meson_dovi_rpu.c` +
  `meson_dovi_ctrl.c` directly on host and verifies bit-exact parity across
  synthetic + real studio RPUs and live LG OLED VSVDB), and
  `tools/dovi-drm-test.c` (zero-dependency ARM64 atomic DRM DV smoke-test utility).
- **Hardware status:** Live AM6B+ is currently accessed via SSH to running
  CoreELEC 22 (kernel 5.15.196); no mainline hardware boot has occurred yet.

## Repository Layout

- `linux/` — pinned upstream Linux `v7.2.11` (sparse checkout on macOS; full
  tree in build VM)
- `patches/linux/` — ordered quilt-style patch series applied on top of `linux/`
- `scripts/` — reproducible kernel build scripts (`build-baseline.sh`)
- `tests/` — host patch guards, DT-schema checker, and kernel unit fixtures
- `docs/` — hardware inventory, vendor-vs-mainline feature audit, and
  per-subsystem findings (`docs/work-packages/`)

## Development Environment

Review `.envrc` and enable Nix/direnv (`direnv allow` or `nix develop`).
On case-insensitive macOS volumes, **do not** run `git submodule update --init`
directly — see [docs/linux-sources.md](docs/linux-sources.md) for the sparse
checkout setup.

Full kernel builds run inside the dedicated ARM64 Colima VM (`am6b-build`)
using `nix develop .#kernel`.

## Key Reference Docs

- [docs/linux-sources.md](docs/linux-sources.md) — pinned upstream/vendor git
  refs and sparse checkout setup
- [docs/feature-matrix.md](docs/feature-matrix.md) &
  [docs/mainline-audit.md](docs/mainline-audit.md) — AM6B+ hardware features
  and upstream driver coverage
- [docs/delivered-software-22.md](docs/delivered-software-22.md) — CoreELEC 22
  / kernel 5.15.196 live software & hardware inventory
- [docs/comparative-source-triage.md](docs/comparative-source-triage.md) —
  vendor vs. mainline driver/config triage
- [docs/work-packages/](docs/work-packages/) — detailed subsystem notes
  (memory, loader, power, thermal, SD, USB, audio, radio)
