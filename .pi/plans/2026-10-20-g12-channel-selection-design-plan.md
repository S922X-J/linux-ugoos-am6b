# G12 channel-selection correction — design and plan

**Issue:** linux-ugoos-am6b-drd.82 (remains open).
**Authority:** fresh linux-ugoos-am6b-des, host-only; historical grants consumed.
**Date:** 2026-10-20.
**Branch:** unchanged; no Git mutations or integration authorized.
**Design:** docs/comparative-source-triage.md, latest .88/.82 continuation.

## Goal and exact boundary

Prepare one private third thermal patch on production candidate SHA256
`aac6b2c9617772a4fd413a8c4b8290b42cd57aabf687b385645e275f20ba0605`.
Read source from `P-THERM/native-probe-lifecycle/attempts/02/inputs/candidate.c`
under `.pi/runs/linux-ugoos-am6b-drd.82/`.
New packet: `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/g12-channel-selection/`.
No original source, prior evidence or guest-tree changes.

G12 CPU/DDR enable must program selector bits2:0 to3 from all8 inherited states.
Use match-data enable mask separated from existing programmed value: G120x62f,
A1/T7 legacy0x62b, value0x62b for all. Specify masks for all four match entries;
keep existing common enable value and disable mask. No calibration/rate/reset/
trip/protection changes. Existing successful-enable idempotence remains: no extra
write if already enabled; normalization occurs on actual enable/resume.

Disable retains existing0x62b mask/value0. It does not newly clear bit2: software
successfully enabling G12 already cleared it, while external changes are not a
reason to broaden shutdown behavior. Tests explicitly inject bit2 before disable
and require preservation. Shared full-mask disable was rejected as unnecessary
additional behavior; shared mask-as-value widening would wrongly select7.

## Tasks (serial)

1. Freeze baseline source, old host fixture and exact native fixtures. Write new
   host matrix first; compile unchanged lifecycle candidate and observe expected
   selector failures. Never label existing Python arithmetic native RED.
2. Add only enable mask field/documentation, per-match initializers and enable
   call mask selection. Emit ordered third patch; verify exact zero-fuzz apply.
3. Same host fixture on candidate O0/O2/UBSan. Retain existing142 host assertions;
   add CPU/DDR/A1/T7 x8 selectors x3 unrelated-bit patterns, enable, resume,
   legacy disable, clock/config error unwind and shared-clock ownership.
4. Prepare additive native tests using existing real regmap/CCF helper fixture;
   retain all15 helper/PM positives,9 probe/devres cases and2 separate unresolved
   suspend-error RED bodies byte-identically. This grant does not compile or run
   native fixtures. Future native run must baseline-test old lifecycle candidate
   with new fixture, then unchanged fixture on correction. Existing native images
   cannot prove these new tests.
5. Independent read-only review, host packet verifier, explicit .82 continuation.

## Acceptance and commands

- Host baseline failures limited to selector normalization; old142 checks pass.
- Same frozen tests pass candidate O0/O2/UBSan without diagnostics.
- A1/T7 behavior and unrelated bits unchanged; portable patch exact.
- Existing evidence unchanged; native additions explicitly NOT VERIFIED.
- Broader .82 stays open. No commit/direct-closeout/handoff.

From project root, `E=.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/g12-channel-selection`:

```sh
python3 -I -B "$E/run.py" baseline O0
python3 -I -B "$E/run.py" candidate O0
python3 -I -B "$E/run.py" candidate O2
python3 -I -B "$E/run.py" candidate ubsan
python3 -I -B "$E/verify.py"
```

Run commands are bounded one-time evidence producers, not a reusable grant.
Verifier is read-only. Max8 compilations/8 executions,120s per subprocess,
32MiB packet, existing /usr/bin/clang only. No dependencies acquired. Stop on
unexpected result/source/effect/budget drift; preserve failed evidence.

## Remaining gates

Fresh separately approved pinned native/build/schema/regression checks; future
private-tree preflight requires full original inventory plus job17
`operating-wave/17-hdmi-fix-9c5/expected-next-source-delta.json` (12 entries),
not thermal-only overlay. Preserve HDMI correction and all thermal entries.
No VM/container/kernel build/board/SSH/firmware/deployment/deletion/Git mutation
in this grant. Hardware accuracy/readiness/protection and suspend-error gaps
remain unresolved. No release or thermal-safety acceptance.
