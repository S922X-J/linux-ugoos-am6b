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
- **Current patch series** (`patches/linux/series`):
  - `0001-arm64-dts-amlogic-fix-w400-usb-pwr-en-gpio-provider.patch` — fix
    upstream W400 `usb_pwr_en` GPIO controller (`&gpio_ao GPIOAO_7`)
  - `0002-arm64-dts-amlogic-add-ugoos-am6b-plus.patch` — full Ugoos AM6B+ DTS
    (S922X-J/A311D OPPs, 1500 ns PWM CPU regulators, 4 GiB memory window,
    BCM43752 SDIO Wi-Fi + UART-A BT, HYM8563 RTC, ES8388 analog + 8ch HDMI +
    GPIOA_11 S/PDIF audio, RTL8211F GbE, eMMC HS200, LED/key, passive thermal
    cooling; passes `CHECK_DTBS=y` with zero warnings)
  - `0003-pwm-meson-propagate-clock-errors.patch` — Meson PWM clock error
    propagation fix
- **Kernel config & build:** `configs/am6b-plus.fragment` + `scripts/build-am6b.sh`
  build `Image` (40 MB), `meson-g12b-ugoos-am6b-plus.dtb` (55 KB), and 1,652
  modules cleanly in `am6b-build`.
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
