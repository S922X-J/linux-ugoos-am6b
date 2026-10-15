# AM6B+ porting milestones: approved review contract

Issue: `linux-ugoos-am6b-ocs.2`. Date: 2026-10-15. Branch: `main`.
Design basis: [feature inventory](../../docs/feature-matrix.md).

## Human decisions

The user explicitly selected and approved:

- **Staged full-feature goal:** safe baseline first; media and Dolby remain
  eventual goals pending feasibility, not prerequisites for the first build.
- **Baseline:** build unmodified upstream v7.2 at
  `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` first. Use targeted ports,
  preserving upstream interfaces, rather than rebasing the entire vendor tree.
  Review a maintained stable/LTS release and security-update policy before
  deployment; this inspection pin is not a maintenance commitment.
- **Components:** prefer open drivers. Documented legally usable firmware and
  binaries may be considered after component-specific rights and compatibility
  review. This does not authorize acquisition, redistribution or loading of
  unknown binaries, nor bypassing protection mechanisms.
- **Hardware:** no board access now. Build-only work may proceed. Exact PCB,
  SoC/RAM, radio, stock firmware, live DT, bootloader, serial and recovery facts
  remain unknown; product specifications are not unit identification.
- **Pilot:** conditional HYM8563 RTC time-read integration, as bounded below.
- **Recording scope:** documentation and Beads only in this task. User extended
  the initial recovery limit to permit reading/updating `ocs.3` and `ocs.4`
  solely to align follow-up scope and blockers.

Required first milestone: reproducible unmodified ARM64 build, not boot or
feature parity. Deferred implementation includes media/Dolby, Wi-Fi/Bluetooth,
analog audio, suspend/wake and remaining parity work. None is dropped from the
broad goal. Exact Dolby profiles/FEL, decode formats, HDR depth, audio formats,
radio performance and wake sources remain unspecified and must be selected
before their subsystem work; full parity is not promised.

Targeted ports reuse existing drivers and give attributable tests. A whole-tree
rebase would import unrelated changes without supplying external media binaries.
Media-first feasibility work was offered; the user chose staged baseline work.

## Build milestone — linux-ugoos-am6b-ocs.3

Inspect source requirements, then propose and pin the smallest reproducible
ARM64 cross-toolchain and case-sensitive full Linux workspace. Preserve the
existing sparse macOS inspection checkout; do not build there or disable its
sparse rules. Environment choice, resource bounds, exact storage/VM identity,
rollback and any required startup approval belong to this follow-up.

Build unmodified `Image`, modules and
`arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dtb`. Record source/toolchain
and environment versions, defconfig/config delta, exact commands, logs and
artifact SHA-256s. Run relevant DT-schema checks; identify existing warnings
separately from regressions. Capture repeat-build/reproduction evidence or
explicit blockers. Build success proves neither safe AM6B+ wiring nor support.
No device access, kernel port, proprietary-module loading or deployment.

## Hardware gate — linux-ugoos-am6b-ocs.4

Blocked pending board access and evidence. Before readiness, establish exact
unit/PCB/SoC/RAM identity, stock firmware/build fingerprint, bootloader, selected
DT, partition layout, relevant wiring/power/OPP assumptions, safe serial
voltage/pinout and capture, verified backups and validated recovery route.
Keep unique identifiers and credentials private. Prefer approved read-only
acquisition; obtain exact-target approval for hardware effects. Documentation
alone is not tested recovery.

Future first boot, after separate authorization: reviewed removable-media boot
path to minimal serial initramfs; observe RAM, CPUs, clocks, plausible
temperatures and removable-media reads. Keep eMMC unmounted/unwritten; no
persistent bootloader changes, BL301 injection, overclocking or stress tests.
Review actual loader/scripts for hidden persistent writes. Stop on unknown
wiring, unsafe power/thermal behavior, missing backups/recovery or scope drift.
Ethernet and then other smoke tests follow a stable serial baseline, not vice
versa. No boot is authorized by this review.

## Conditional pilot — HYM8563 RTC

Only after stable baseline and board evidence confirms the populated HYM8563,
I²C bus and address (vendor candidate: I²C3, `0x51`), supplies and wiring:

- Add only the minimal board-specific DTS description using existing upstream
  `drivers/rtc/rtc-hym8563.c` and applicable binding; no speculative nodes or
  wholesale vendor DTS import. Exact DTS identity/file is selected after
  hardware identification, not invented here.
- Preserve standard Linux RTC class and `/dev/rtcN` ABI (`RTC_RD_TIME`);
  no private ioctls, vendor ABI compatibility layer or new driver.
- Initial behavior: time reads only. Do not set RTC time, system-clock policy,
  alarm or wake; no persistence/backup-battery guarantee. Driver probe may
  perform hardware initialization writes, so this is not a physically
  read-only deployment and still requires later hardware approval.
- Preserve upstream driver license and source provenance. Vendor DTS lacks a
  per-file license header; review rights before copying. Prefer independently
  evidenced board description, without treating that as a license waiver.
- Acceptance: binding/schema and build results, confirmed probe/device identity,
  repeated plausible advancing RTC reads with serial evidence, and unchanged
  baseline boot behavior. Compilation alone cannot accept this pilot.
- Stop for missing population/wiring evidence, unexpected bus/probe behavior,
  invalid time needing writes, licensing ambiguity or baseline regressions.
  Retain/rebuild the unmodified baseline without the RTC node. Do not silently
  substitute LED/key, radio, audio or media work; return for scope review.

## Documentation and verification

This task changes this decision record, README checkpoint, bootstrap checkpoint
and the inventory's next-decision link. Source pins/configs stay unchanged.
Beads retains task state: `ocs.3` gets selected build acceptance; `ocs.4` remains
blocked for hardware access. No new runtime dependency, kernel code or test
fixture is needed for this documentation-only decision.

Verify local document links and agreement with explicit answers, then run:

```sh
test -f .pi/plans/2026-10-15-porting-milestones-design-plan.md
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git diff --check
git diff --cached --check
```

Commit task-owned documentation and close `ocs.2` only after decisions and
follow-up gates are recorded. Next execution is build preparation (`ocs.3`),
not hardware work. No VM startup, build, boot, device writes or feature-support
verification occurred in this review.
