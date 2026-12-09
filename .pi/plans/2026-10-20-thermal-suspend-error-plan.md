# Thermal suspend-error correction and validation

**Issue:** linux-ugoos-am6b-drd.82; remains open.
**Authority:** fresh linux-ugoos-am6b-24m, current user okay; prior grants consumed.
**Date:** 2026-10-20.
**Branch:** unchanged main, private packet/guest cache only; no Git mutations.
**Packet:** `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/suspend-error-correction/`.

## Contract and source diagnosis

Base production66e41c6580c243f302dc2705e5ea0276fdd75c2de321da64dfbb0f9074896e14
already includes lifecycle/read-error/G12 selector corrections. Disable ignores
regmap errno, releases clock and clears ownership; suspend returns0. Pinned PM
core sets is_suspended only on successful callback and skips resume otherwise.
Returning errno after dropping ownership would therefore be incomplete.

Smallest selected change: make disable helper return int. Inactive returns0;
regmap failure returns exact errno without releasing clock/ownership; success
clears configuration with unchanged mask then releases clock and ownership.
Suspend returns helper result. Terminal managed action cannot abort removal:
on helper failure, release owned clock and clear ownership anyway, preserving
prior best-effort terminal behavior. No new warning policy or register restore.

G12 MMIO normally returns0 and cannot report all bus faults. Synthetic read/write
errors test API handling, not observed hardware fault. Generic write failure does
not prove hardware unchanged; retained ownership does not prove sensor enabled,
accurate,ready or protective. No calibration/reset/rate/trip/protection changes.

## Test-first sequence

1. Freeze baseline, old2362-assertion host regression and all32 native positives.
2. Host failing PM errno/ownership/retry/shared/terminal checks before correction;
   candidate same fixture O0/O2/UBSan. Native read errors use actual regmap bus.
3. Old2gap tests mix desired errno with characterization of clock loss and cannot
   all turn green after this repair. Preserve historical packet unchanged; new
   test-only copy removes that obsolete suite, adds independent desired-behavior
   suspend suite. Preserve15helper+9probe+8selector/shared positive bodies exactly.
4. Independent review and host controller checks; new native baseline on selector
   candidate with new frozen acceptance tests BEFORE new candidate build. Then
   same fixture/config on correction; no runtime retry or changed expectations.
5. Conditional affected production build: verify prior full source/config/all
   artifacts, update only driver in named private production cache, incremental
   Image/modules/DTBs. Fresh separate schema output/config/DTBs, direct schema,
   original AM6/config/compiled-property/module comparisons. Do not claim clean
   rebuild. Original host archive remains immutable; no cleanup/deletion.
6. Exact source/artifact/KTAP/instrumentation verification, mandatory teardown,
   durable .82 continuation. No broad acceptance/commit/success closeout/handoff.

## Exact execution scope

Guest `/workspace/drd.82/suspend-validation-01`; native source retained
`/workspace/drd.82/native-kunit/linux`, original inventory+g12-native-validation
13entryoverlay before edits. Preserve HDMI/selector/source outside thermal delta.
Production source/output reused by fresh grant:
`/workspace/drd.82/g12-validation-01/production-linux` and `production-out`.
Prior Image/modules/DTBs/config preserved in earlier host artifact archive.
Fresh schema output under new guest root. Initial VM stopped, desktop-linux,
default absent. Exact existing container ID/image/mount/resource checks retained.

One existingVM/container session,2hactive+180steardown,8workers,1GiBguestgrowth,
start>=6.25GiB/floor5GiB,hoststart48GiB/floor40GiB,evidence512MiB/runtime64MiB.
At most2successful nativeImages/2TCGboots300s2CPU1GiB,1affectedproductionbuild,
selected fresh schema commands;up to4nativeImageattempts/2prebootfixture/API/
orchestration corrections only. No runtime retries/production scope changes.
Host<=8compiles/8executions120s each. Offline cached tools, exact frozen project
snapshot(s), no acquisition/board/SSH/firmware/deployment/Git mutation/deletion.
Stop on identity/source/cache/config mismatch, unexpected test/fault/effect or
bounds. Preserve evidence and stop dedicated container/VM on every path.

## Verification

Host runner and native supervisor are one-time producers under24m, never replay.
`python3 -I -B <packet>/verify.py` will be read-only final proof.
Native/bootstrap and host checks are recorded with exact commands/results; do
not replace native RED/GREEN with host arithmetic or tests changed after boot.
