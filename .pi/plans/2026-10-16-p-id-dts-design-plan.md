# P-ID independent board description — design and implementation boundary

**Bead:** linux-ugoos-am6b-drd.15

**Date:** 2026-10-16

**Source:** S, Linux v7.2.11 / a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea

**Authority:** User requested all five P-ID steps; machine inspection remains read-only. Build-environment startup and any boot remain separately gated.

## Goal and evidence

Provide an independently named, deliberately incomplete AM6B+ source candidate and test it without treating it as boot-ready. User identifies product as AM6B+; D22 AM6B source advertises that product, and cached/live root IDs match the unique b4g entry in installed four-entry AML v2 gzip bundle. This establishes product/software correspondence, not PCB revision, physical population or executed loader attestation. See private P-ID `stored-live-dt-final.json`, `step1-loader-private.json` and `loader-source/source-checks.json`.

Choose `meson-g12b-ugoos-am6b-plus.dts`, model `Ugoos AM6B+`, compatible `ugoos,am6b-plus`, `amlogic,s922x`, `amlogic,g12b`. Do not claim compatibility with `ugoos,am6` or relabel its users. Both radio drivers derive board-qualified lookup from first compatible; document new conditional names for radio-contract owners. Neither radio is enabled or given firmware here.

## Smallest source boundary

Add independent board file including only `meson-g12b.dtsi`; add one binding enum and one Makefile target. Preserve AM6/W400 and all shared includes unchanged. Add focused `tests/test-am6b-dts.py`; update P-ID packet and private evidence. Do not change drivers, dependencies, config, lock, source pin or baseline build script. Historical script intentionally continues targeting AM6; candidate receives an explicit separate target command, not silent retargeting.

Enable only UART-AO external interface using existing pin group and serial alias. No board supplies, pwrseq, memory size, reset GPIOs, GPIO polarity, PWM transfer or new clock values. Omit board RAM node until loader handover is established. Keep inherited secure reservations visible but unvalidated: observed live 4MiB secmon cannot be copied over 3MiB BL31 without reconciling adjacent BL32.

Explicitly disable default-available USB PHYs, MDIO mux, GPU/VDEC/VPU/canvas, DDR PMU, efuse, RNG, clock measurement, virtual RTC and watchdog. Other controllers stay disabled through SoC include. Core clock/reset/pinctrl/power/IRQ/PSCI/thermal providers remain available and still require effect review; disabled DT status does not prove electrical quiescence or stop firmware-owned hardware.

Remove G12B CPU103's sole OPP reference instead of importing S922X voltage tables. No CPU receives an OPP table. Remove CPU/DDR cooling maps whose CPU/GPU cooling implementations are unavailable, retain sensors and critical trips. **Passive cooling is unavailable; this candidate must not boot until P-POWER/P-THERM establish safe DVFS/cooling and initial state.** This is explicit temporary isolation, never a reduction of required parity. Do not describe lack of CPU supply as DVFS isolation.

## Verification and sequencing

First make focused check fail because board target is absent. Implement only named source files and verify source assertions plus unchanged AM6/W400 hashes. In separately approved existing case-sensitive Linux build environment: build candidate and original AM6 DTBs, relevant binding checks, CHECK_DTBS and direct dt-validate; inspect compiled properties/effective status and compare unchanged AM6 artifact hash. Use existing pinned toolchain/config; preserve source-to-artifact and patch hashes. Candidate-specific DTS edits do not themselves require new C drivers or a full repeated Image/modules build, but any required broader build evidence must be explicitly recorded, not inferred.

Commands before build approval:

```sh
python3 tests/test-am6b-dts.py
```

Commands inside approved kernel environment will bind exact source/output paths before execution:

```sh
make -C "$SRC" ARCH=arm64 O="$OUT" DT_SCHEMA_FILES=arm/amlogic.yaml dt_binding_check
make -C "$SRC" ARCH=arm64 O="$OUT" CHECK_DTBS=1 DT_SCHEMA_FILES=arm/amlogic.yaml amlogic/meson-g12b-ugoos-am6b-plus.dtb
python3 /workspace/drd.15/project/tests/test-am6b-dts.py "$OUT/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb" "$SRC"
```

Independent review and fresh final checks precede any completion claim. Offline drd.15 closeout requires its completed provenance/static-effect packet and attributable implementation/build evidence; it has no recovery/boot runtime dependency. Actual selected-loader/image/DT and serial boot evidence belong to ocs.5. Relevant hardware facts, nonpersistent handover and rootfs/config effects still gate boot through ocs.4/ocs.5 and the P-MEM/P-POWER/P-THERM owners. PCB photographs and physical markings collection are outside this work plan, not closure prerequisites. User has no UART or spare test board; no alternative observation/recovery method is accepted yet. Do not confuse offline closeout with full P-ID row/hardware acceptance. Beads owns progress; this file records design, not an alternate task tracker.

Source-preservation decision `linux-ugoos-am6b-140` subsequently selected `patches/linux/series` and the exact built patch, with official gitlink unchanged. `docs/linux-sources.md` documents explicit application and test inputs; no automatic patch framework or remote is introduced. Existing inspection edits are retained until a separately reviewed cleanup; this choice does not itself authorize deletion.
