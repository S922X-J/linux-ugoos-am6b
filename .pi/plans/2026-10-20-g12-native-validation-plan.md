# G12 native and production validation plan

**Issue:** linux-ugoos-am6b-drd.82 (remains open).
**Authority:** fresh linux-ugoos-am6b-ohc, current explicit user go-ahead recorded.
**Date:** 2026-10-20.
**Branch:** main unchanged; private packet/guest-only execution, no tracked edits.
**Design:** docs/comparative-source-triage.md and preceding g12-channel-selection packet.

## Outcome and boundary

Validate existing private selector correction, not redesign thermal protection.
Host packet: `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/g12-native-validation/`.
Guest root: `/workspace/drd.82/g12-validation-01`.
Baseline production SHA256 aac6b2c9617772a4fd413a8c4b8290b42cd57aabf687b385645e275f20ba0605;
candidate66e41c6580c243f302dc2705e5ea0276fdd75c2de321da64dfbb0f9074896e14.
All old packets immutable. Four existing untracked plans are task history, left intact.

## Sequence

1. Host preparation: verify68-file prior packet; freeze new test/build controller,
   exact source overlays, fixture/config/virtualDT/closure identities. Host tests
   and independent review before startup. No changed acceptance to fit results.
2. One dedicated `am6b-build`/`am6b-baseline` session; verify VM/container/volume
   identities and cached offline toolchain/QEMU, free space, profile/context.
3. Verify original full inventory plus job17 12-entry expected source overlay in
   `/workspace/drd.82/native-kunit/linux`. Replace only thermal test payloads;
   preserve existing HDMI correction/fixtures. Baseline is old lifecycle candidate,
   NOT original uncorrected upstream driver. Full before/after inventories.
4. Build baseline native Image with retained native-probe resolved config and
   unchanged virtual DT, validate sanitizer compiler options/references/linked
   definitions and source/config/artifact hashes. Boot32 positive/new cases:
   predicted72 selector assertions fail in4 cases, other28 pass. No gaps suite
   in this boot; no extra failures/skips/faults tolerated.
5. Only after exact baseline RED, change driver to scoped correction, build and
   audit candidate with identical fixture/config. Same32 cases must all pass.
   Third boot runs2 unchanged suspend-error cases separately; exact2 known
   error-reporting assertions remain RED. Not thermal-safety acceptance.
6. Conditional on native results, copy verified `/workspace/drd.82/linux` to new
   `production-linux`; replace only thermal driver. This production scope is
   S+existing isolated board patch+lifecycle/read-error+selector correction,
   not tracked HDMI integration. Original full source and native HDMI remain
   untouched. Fresh ARM64 defconfig, new output directory, Image/modules/both
   DTBs, thermal/board schemas, direct validation, original AM6/config hashes,
   unchanged compiled-property tests. Capture/hash artifacts and source delta.
7. Export bounded evidence; stop dedicated container then VM even on failure.
   Verify state/profile/context/store deltas, host artifact hashes and parser
   replay; record .82 continuation, no direct-closeout/handoff.

## Limits and stops

Existing VM aarch64/8CPU/16GiB/60GiB; container exact retained ID/image,
8CPU/14GiB memory+swap,no privilege/no-new-privileges,only2 named volumes,
no host/socket mounts/published ports/devices. No profile/disk resizing.
One startup;4h active+180s teardown;8workers;<=6GiB guest growth,
start>=11.5GiB/floor5GiB;hoststart48GiB/floor40GiB;
evidence512MiB/runtime64MiB. Separate new budget, no old ledger renewal.
Up to4 native Image attempts,2 successful Images,3TCGboots<=300s/2CPU/1GiB,
one full production build plus selected schema commands. Up to2 preboot
fixture/API/build-orchestration corrections, no production change, weakened
expectations or runtime retry; original failures retained. Controller currently
stops rather than automatically spending correction allowance.
Only frozen immutable project Nix snapshot(s); offline/no package builds,
substituters/builders disabled. No deletion/acquisition/board/SSH/firmware/
deployment/Git mutation. Stop on unexpected result, source/identity/config
mismatch, fault, exceeded bounds or missing caches. Preserve outputs.

## Verification commands

From packet root (host): `python3 -I -B -m unittest discover -s . -p 'test_*.py'`.
Producer: `python3 -I -B supervise.py` (one-time under ohc, never replay).
Read-only final verifier: `python3 -I -B verify.py`.
Exact subprocess commands, input hashes and results retained by controller.
No completion claim before final evidence verification and stopped environment.
Remaining calibration/readiness/protection/physical PM/recovery gates unchanged.
