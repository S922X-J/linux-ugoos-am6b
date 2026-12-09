# Project Instructions

## Purpose

Build a modern, full-featured mainline Linux kernel (currently targeting stable
`v7.2.11`+) for the Ugoos AM6B+ (Amlogic S922X-J / G12B), porting board-specific
device tree definitions and vendor features cleanly to upstream standards, and
eventually supporting related G12B boards and Dolby Vision integration with
`../dovi-ko-reverse-eng`.

## Engineering Workflow

- Work autonomously toward concrete, runnable milestones:
  1. Complete AM6B+ device tree and defconfig/fragment so mainline `v7.2.11` has
     real board support (memory, UART, SD/eMMC, Ethernet, USB, power/clocks,
     thermal, HDMI/display, audio, Wi-Fi/BT, RTC).
  2. Build, DT-schema-check, and boot-test (QEMU/offline first; real hardware
     only with an explicit safe boot/recovery plan).
  3. Port missing vendor media/display/codec capabilities (HEVC 10-bit, deep
     color/HDR, audio, hardware video pipeline) cleanly on top.
- Maintain Linux mainline patch hygiene: atomic commits, clean C/DTS style,
  accurate provenance and license headers, and `Signed-off-by` only where
  appropriate.
- Bias toward writing, compiling, and verifying real patches over writing
  meta-plans or tracking tickets. Keep docs concise and factual.
- Stop at major milestones or hardware-risk boundaries for user input.

## Safety & Repository Rules

- **Case-insensitive macOS:** Do **not** run ordinary `git submodule update
  --init` on `linux/`. Linux has case-colliding filenames; keep the host
  checkout sparse (`docs/linux-inspection.sparse`) and run full builds inside
  the case-sensitive ARM64 Colima VM (`am6b-build`).
- **Hardware access:** Currently **SSH-only to running CoreELEC** (no UART or
  physical SD card swap). Read-only SSH inspection of the running AM6B+ is fine.
  Never flash, overwrite boot partitions, or reboot the device into an untested
  kernel without explicit user confirmation and a verified recovery path.
- Never commit build products, VM disks, credentials, or proprietary firmware
  blobs.
- Never push to remotes or rewrite shared history without asking.

## Environment & Verification

- Host inspection shell: `nix develop` (Git, `ripgrep`, Python).
- Kernel builds & DT schema validation: ARM64 Colima VM `am6b-build` +
  `am6b-baseline` Nix container (`scripts/build-baseline.sh`,
  `tests/check-dtschema.py`).
- Always verify patches apply cleanly against pinned `linux/` (`v7.2.11`),
  compile cleanly, and pass DT schema checks where applicable.
