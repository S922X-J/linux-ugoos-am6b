# PWM clock-error correction — bounded design and execution plan

**Issue:** linux-ugoos-am6b-drd.80; broader qualification remains open.
**Date:** 2026-10-20.
**Branch:** unchanged main; private evidence/candidate only; fresh8me supersedes unconsumedvjp.
**Source:** Linux S a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea.
**Packet:** `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-clock-error/`.

## Outcome and boundary

Propagate clk_set_rate errors through meson_pwm_enable and both callers in
meson_pwm_apply: normal enable and legacy inverted-disable. Return before subsequent
PWM counter/misc-register writes. Preserve successful programming and ordinary
disable. No voltage/OPP/DTS/clock-core/regulator/thermal/HDMI changes. No board access.
Only production candidate file: drivers/pwm/pwm-meson.c, private copy/portable patch.
No tracked source, gitlink, patch-series integration, commit or deployment in this
checkpoint. Keep .82 and broader .80 open; native software proof is not rail safety.

Pinned clk_change_rate ignores provider set_rate callback errors. Injecting that
callback alone cannot prove consumer errno propagation. Real CCF PRE_RATE_CHANGE
notifier veto returns -EBUSY through clk_core_set_rate_nolock. Requested rounded rate
must differ from current rate, or CCF short-circuits before notifier dispatch.

## Frozen acceptance and order

1. Verify S host driver/core headers and retained native source inventory: original
   full inventory plus suspend-error-correction expected-next-source-delta.json
   (14 entries). Preserve prior packets and thermal/HDMI fixes and fixtures.
2. Prepare native KUnit fixture using actual registered CCF clock, notifier, PWM
   chip and pwm_apply_might_sleep/pwm_get_state. RAM-backed MMIO and synthetic clock
   are fixture boundaries, not physical waveform proof. Test-only source includes/
   Kconfig/Makefile/config changes confined to PWM selection and new fixture.
3. Cover both PWM channels, normal enable and legacy inverted-disable veto; assert
   exact -EBUSY, notifier PRE/ABORT, provider set_rate not called, unchanged PWM
   registers and every public cached-state field. Distinguish private channel
   calculation scratch from public PWM state; no private-scratch rollback claim.
4. Success controls: real accepted rate change, normal and inverted enable,
   legacy inverted-disable, ordinary disable, polarity-capable disable, retry
   after veto. Verify actual register values, public cache and neighbor preservation.
   Register snapshots alone do not prove zero same-value writes: instrument PWM
   MMIO writes in test-only compilation, keeping real CCF/PWM core unmodified.
5. Freeze test/config/expected failures before baseline. Run uncorrected S native
   test and observe only intended assertion failures, with success controls passing.
   No production correction written before observed native RED.
6. Then smallest correction: enable returns int, immediate errno return on clock
   failure, zero on success; both apply callers return helper result. SAME frozen
   fixture/config on candidate must pass. Run40 retained thermal cases; preserve HDMI source/fixture hashes and historical
   evidence, without claiming native HDMI execution under this config.
7. Independent review of correction, test boundary, parser and execution controller.
   Validate source hashes, exact patch application, checkpatch and native KTAP,
   instrumented-driver linkage and teardown. Save limitations and next preflight
   overlay in packet/Beads. No overall qualification or successful Bead closeout.

## Approved execution grant — linux-ugoos-am6b-8me

One offline session of existing dedicated am6b-build Colima VM and am6b-baseline
container; exact identity from prior g12-native-validation inputs/container-identity.json:
container 6aa9fe51a4909a4ae8af78519d227efbbb30297f9b6cbccabd46b5d2bc1261f8,
image sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba.
No new VM/container/image, downloads, installs, profile/volume changes or deletion.
Retained native source under /workspace/drd.82/native-kunit/linux reused only after
full inventory verification; fresh out-baseline/out-candidate below new guest root. New guest evidence /workspace/drd.80/pwm-clock-error-01.
Only native PWM driver/test/build-selection delta; prior thermal/HDMI unchanged.
Existing production source/output untouched.

At most two successful native Images/two TCG boots, each <=300s, 2 vCPU/1GiB;
at most four Image attempts/two preboot fixture/API/orchestration repairs, no
runtime retry or post-RED acceptance changes. 2h active +180s teardown, eight
workers, <=512MiB guest growth, guest start>=5.75GiB/free floor5GiB; host start>=48GiB/
free floor40GiB; evidence<=512MiB/runtime<=64MiB. Bounds sampled, not quotas.
Host preparation uses cached tools and frozen project Nix snapshots only; no C
host-shim result substituted for native CCF/PWM tests. Host controller unit checks
bounded to ten runs <=120s each. No production build/schema in this grant.

Stop on identity/source/config mismatch, unexpected failure/fault, changed scope
or resource bounds. Mandatory stop dedicated container/VM on every path; preserve
Docker context, default VM absence and profile. Preserve evidence, no destructive
rollback. Prior native sources reconstructible from original inventory plus latest
14-entry overlay; old host artifacts immutable. No SSH/board/firmware/rail/OPP/DTS/
clock-core writes, deployment, Git mutation or cleanup.

## Verification evidence

Before launch, freeze exact commands, source/test hashes, named cases/expected RED,
controller review and resource/identity guards into packet. Final read-only verifier
must verify artifacts without replaying execution. Record exact build/boot commands,
observed RED before correction, same-fixture GREEN, retained regressions and teardown.
Production build/schema/DTB regression and tracked integration remain later gates;
this checkpoint cannot close .80 or .82.

## Capacity amendment

Latest retained guest available6215676KiB=5.93GiB prompted fresh8me before any
startup.8me supersedes unconsumedvjp; only one total VM session.512MiBgrowth cap
and5.75GiBstarting threshold preserve5GiBfloor. No cleanup or resizing.
