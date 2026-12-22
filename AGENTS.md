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
- Load the **`linux-kernel-dev`** skill via `domain-runbooks`
  (`~/.agents/knowledge/skills/linux-kernel-dev/SKILL.md`) whenever writing,
  fixing, reviewing, or preparing kernel patches, DT bindings, or upstream
  submissions.
- Maintain Linux mainline patch hygiene per the full in-tree process docs
  (`Documentation/process/coding-assistants.rst`, `generated-content.rst`,
  `submitting-patches.rst`, `submit-checklist.rst`, and subsystem handbooks):
  atomic commits, clean C/DTS style, accurate SPDX headers and provenance,
  `Assisted-by:` attribution, explicit disclosure of anything not built or
  hardware-tested, and **human-only `Signed-off-by:`** (never forge DCO
  certification as an AI agent; leave `Signed-off-by:` for explicit human
  review and sign-off).
- Run pre-submission checks before handing off patches: `checkpatch.pl --strict`,
  `W=1` builds, `CHECK_DTBS=y`, plus `masoncl/review-prompts` (`/kreview`) and
  `sashiko-cli local --force-local` when installed.
- Bias toward writing, compiling, and verifying real patches over writing
  meta-plans or tracking tickets. Keep docs concise and factual.
- Stop at major milestones or hardware-risk boundaries for user input.

## Safety & Repository Rules

- **Case-insensitive macOS:** Do **not** run ordinary `git submodule update
  --init` on `linux/`. Linux has case-colliding filenames; keep the host
  checkout sparse (`docs/linux-inspection.sparse`) and run full builds inside
  the case-sensitive ARM64 Colima VM (`am6b-build`).
- **Hardware access:** AM6B+ (`root@10.11.0.22`) boots from a backed-up CoreELEC
  USB stick with one-shot auto-reverting `/flash/cfgload` + 90s SSH watchdog for
  mainline `uInitrd` testing. Direct SSH inspection and non-destructive tests on
  the AM6B+ do not require prompting; prefer plain single `ssh` / `scp` commands
  (without `&&` chains or `$(...)`) so CLI prefix auto-approval works cleanly.
  Still ask before touching eMMC, flashing partitions, or modifying CoreELEC's
  core files (`kernel.img`, `dtb.img`, `SYSTEM`, `sda2`).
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
