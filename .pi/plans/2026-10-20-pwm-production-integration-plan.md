# PWM production validation and tracked integration

**Issue:** linux-ugoos-am6b-drd.80; broader qualification remains partial.
**Date:** 2026-10-20.
**Branch:** main, HEAD 306d6f5043969dc6ba73c2e9d78cec744bb09646; same-checkout edits require fresh explicit approval below.
**Design:** Native-reviewed correction from `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-clock-error/README.md`.
**Status:** Approved by `linux-ugoos-am6b-0je`; single production VM batch passed and ended. Tracked integration follows its separate local commit gate below. The original approved plan (SHA256 `6af5fbf823e17e35d50d193132e1ce72a50e818d26bce2fdeacaecf6e4ef1b87`) remains immutable as private packet `plan.md`; this file adds observed continuation.

## Goal and boundary

Validate exact pinned S + tracked board patch + reviewed PWM correction, then
integrate only that PWM patch, reproducible test material and scoped documentation
in one task-owned parent local commit. Keep .80 and .82 open. This is neither full
power/thermal qualification nor deployment nor a clean production rebuild.

S: a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea.
Board patch SHA256: 5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d.
PWM patch SHA256: 3c9f2f7e777c1828a04728e0f287dcde01119bd73a262460e6c3b77cc81431a7.
PWM production C SHA256: 0e333c9deec7a87bc959e05c9b47178678e40524f0b42ea8de91c89f003398e2.
Patch bytes and C behavior stay unchanged; only tracked patch filename changes.

Fresh session direct-start .80 --claim succeeded. Recovered latest .80 comment
12cddf8c-c444-5238-bfeb-1966745cdac8 and .82 suspend-error continuation.
Read-only PWM verifier passed 289 artifact hashes, RED16 then GREEN50, bounds and
teardown; thermal verifier passed native and 1659-production-artifact evidence.
No consumed 8me/vjp/24m grant is renewed. Colima am6b-build is Stopped;
Docker context desktop-linux. Latest measured guest free 6065455104 bytes.

User selected: repurpose existing private production cache to exact tracked
series, preserving thermal evidence. This resolves source-boundary choice only;
fresh detailed environment/integration approval remains required.

## Exact cache transition

Existing private `/workspace/drd.82/g12-validation-01/production-linux` and
`production-out` contain S + board + FOUR PRIVATE thermal corrections, no PWM fix.
Preflight full source inventory against suspend-error-correction
`inputs/source-original.json` plus `project/production-delta.json`; verify complete
1659-member artifact membership/hashes using its
`guest-evidence/production-artifacts.sha256`, .config, thermal.o, PWM module/object
and vmlinux provenance available in retained evidence. Historical provenance for
all intermediate objects is NOT claimed.

Before edits, retain exact current thermal source and affected artifact hashes in
new evidence. Restore ONLY `drivers/thermal/amlogic_thermal.c` to verified S bytes;
replace ONLY `drivers/pwm/pwm-meson.c` with hash-bound reviewed production candidate.
Require full resulting tree to equal pinned S inventory plus board patch and
PWM correction, with no test includes or private thermal/HDMI changes. Rebuild
both affected drivers and required links using existing output, verifying actual
compile commands and linked/module results. Config unchanged; PWM_MESON=m,
AMLOGIC_THERMAL=y. Updated Image reflects thermal removal, PWM module reflects
PWM correction. Do not claim PWM built into Image or thermal fix retained there.

Never change retained native `/workspace/drd.82/native-kunit/linux` or any old
native outputs. Verify original full inventory + PWM checkpoint's 16-entry overlay
before/after. Old private host packets, Images and archives stay immutable.
After this operation .82 production cache no longer represents its candidate;
record exact new provenance in BOTH .80 and .82. Native and archived thermal
results remain valid historical evidence; no requirement/qualification is waived.

## Approved authority bounds

One offline startup/session of existing Colima profile am6b-build and existing
container am6b-baseline, ID
6aa9fe51a4909a4ae8af78519d227efbbb30297f9b6cbccabd46b5d2bc1261f8,
image sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba.
Require exact prior CPU/memory/security/mount identity; only named existing
am6b-build-nix and am6b-build-work volumes. No new VM/container/image or profile changes.
New guest packet `/workspace/drd.80/pwm-production-01`; fresh schema-out there.
Host evidence `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-production-integration/`.

2h active plus 180s teardown; 8 build workers, 2 schema workers; guest startup
free >=5.5GiB, absolute free floor 5GiB, growth <=512MiB; host startup >=48GiB,
floor40GiB; host evidence <=512MiB, runtime <=64MiB. Measure startup overhead as
well as job growth. Preserve existing guards, active-deadline/export polling and
archive-plus-expansion headroom. If insufficient, stop without cleanup or resizing.

At most one completed production Image/modules/two-DTB build and one fresh schema
batch. Up to two build invocations total and one pre-build orchestration repair
within same session/time/resource limits; unexpected compiler/schema/test failures
stop, not permission for production code changes or acceptance weakening.
No native/QEMU boots, SSH/board/firmware/rail/OPP/provider changes, network
acquisition, installation, deployment, deletion, resizing or volume/profile changes.
Only cached tools/Nix closure plus one frozen project-source Nix snapshot allowed.
Host preparation: up to20 controller/static-test invocations <=120s each;
focused negative tests before new guard code. Read-only artifact verifiers and
required offline project checks may run; independent read-only reviews allowed.

Stop on identity/source/config/fixture mismatch, unexpected diagnostics/fault,
resource/deadline breach, unrelated tracked changes, HEAD divergence, preview drift
or revoked/expired authority. Stop dedicated container/VM on every path, verify
not OOM, context/profile/default-VM and Nix-store delta. No destructive rollback.
On failure preserve partial state/evidence and record exact cache transition;
restoration is separately scoped rather than silently replaying old producers.

## Production validation

- Pin source/toolchain/config/reproducible build environment and exact commands.
- Use command-line KERNELRELEASE=7.2.11, retained SOURCE_DATE_EPOCH/build identity
  and prefix maps. No version-script Git queries; no scripts/build-baseline.sh
  on patched source (its clean-S/new-output semantics remain unchanged).
- Build Image, modules, AM6B+ and original AM6 DTBs; compare config/module membership.
- All1655 modules except drivers/pwm/pwm-meson.ko must remain byte-identical;
  PWM module must change and correspond to reviewed driver source/compile command.
  Both DTBs/config unchanged; Image change attributable to thermal restoration.
- Fresh separate schema output: selected Meson PWM, board and relevant inherited
  regulator/OPP/thermal bindings; require applicable check stamps/examples,
  CHECK_DTBS builds, direct schema validation of both DTBs, compiled-property and
  original AM6 checks. Freeze exact existing schema filenames before execution.
- No voltage/OPP/regulator/PWM-node activation; refresh static effects and state
  that original isolated board remains unqualified, with retained provider effects.
- Full source inventories/config and old packet hashes after execution; preserve
  output manifests and export evidence within caps. Evidence may retain hashes
  rather than duplicate old unchanged modules where needed; exact membership and
  fresh guest hashing remain required. Do not weaken bounds to fit archives.

## Tracked integration (only after validation PASS)

Request explicit edits in current shared main checkout and one local atomic commit,
without branch/merge/push/gitlink operations. Expected initial parent HEAD above.
Exact task-owned paths:

- `patches/linux/0002-pwm-meson-propagate-clock-errors.patch` (unchanged patch bytes).
- `patches/linux/series` (append only).
- `tests/kernel/pwm-meson-test.c` (unchanged native fixture bytes).
- `tests/kernel/README.md` (reproduction/instrumentation and limitations).
- `tests/test-pwm-patch.py` (host exact-application/source/fixture checks, not native proof).
- `docs/work-packages/P-POWER.md` (scoped observed evidence and remaining gates).
- `docs/linux-sources.md` and `README.md` (series/build scope references).
- This new plan, if included, only as task-owned documentation; prior seven untracked
  plans remain untouched/uncommitted. Private runtime artifacts never committed.

No thermal/HDMI tracked integration, sparse linux/ edits, config/dependency or
baseline-helper change. Preserve all seven existing untracked plan files exactly.
Review independent patch/application/test/documentation boundary before commit.
Run focused host tests, zero-fuzz full series application and exact C comparison,
pinned checkpatch (no invented DCO signoff), unchanged fixture comparison, then
stage exact task-owned paths and inspect staged/untracked boundaries. Required
project shell/Nix checks run offline with cached dependencies; no acquisition.
If project source-check/connectivity gate applies, run read-only from pinned
unmodified sparse linux/ and preserve pin/history/26 exclusions.

## Acceptance and continuation

Scoped PASS requires exact production-series source proof, affected incremental
build/module/schema/DTB evidence, original AM6 regression, frozen reviewed patch
and fixture integration, independent review, clean task-owned commit and teardown.
Keep .80 partial/in_progress and .82 open; retain all electrical/rail/initial-state,
OPP/cooling/calibration/protection/physical qualification blockers.
Record continuation and new cache provenance in Beads; no success direct-closeout
or automatic handoff for broader .80. No old execution grant replay.

Read-only inherited evidence commands:

```sh
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-clock-error/verify.py
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.82/P-THERM/suspend-error-correction/verify.py
```

## Observed production checkpoint

Batch0je completed in138.59s; one build invocation, no native boot/runtime retry.
Read-only packet verifier passed188hashes at production checkpoint; later manifests
also include integration evidence. Full source/artifact/schema/DTB gates passed.
Image SHA256dab1b5cc0570d05efd73b3335447a47e7ae0e3605026e30bd922478d490baf56;
PWMmodule dce37499d485bd1bb7fbd8ef972ca9e7f5136267180dc8e1a95c5cc64cd91873.
All1654othermodules/config/bothDTBs unchanged. Native16overlay and historical
packets unchanged. Guestgrowth106602496B; minimumfree5958852608B; VM/container
stopped, no OOM/shutdown errors, context/profile unchanged. No acquisition.

Preparation clarified historical `source-original.json`: retained base contains
board patch AND first2thermal fixes, not pristine S. Full94874Git-entry comparison
plus exact3fileboardpatch proves target; production explicitly restores pureS
thermal d52830cdfe8250131a4fdd1a54774aa471c78fb4a8d529716f4f6c340c602b12.
This correction implements approved exact-series boundary, not scope expansion.
Read-only original/native inventory checks continue to use historical base unchanged.

Independent boundary discovery97d102e3/freshverifier7b3d59a9 confirmed B1 andB2.
Focused RED->GREEN fixed immediate failure cancellation and phase diagnostic stops
before startup. Final10controller+12exportchecksPASS. On failure, immediate guest
stop takes precedence over unavailable final guest store/space observations; do not
claim those checks passed without evidence. No failure occurred during execution.
A later read-only progress query raced completed teardown and found Docker context
absent; host state confirmed stopped, no restart or repair performed.

Tracked integration retains exact reviewed patch/fixture bytes. Host series check
first failed missing second series entry, then passed after integration. Production
cache now excludes all private thermal fixes; .82 remains open and retains native
and historical evidence. No further VM allowance under0je.

## Approved patch-format amendment

Fresh `linux-ugoos-am6b-13r` approves one additional tracked path, `.gitattributes`,
for the same atomic commit (ten paths total). Staged whitespace gate initially
failed only on legitimate unified-diff context prefixes before kernel tabs.
Add `-space-before-tab` alongside existing `-blank-at-eol` solely for
`patches/linux/*.patch`; actual C/fixture bytes and source whitespace policy stay
unchanged. Host checker now runs `git apply --check --whitespace=error-all`
outside parent Git discovery before applying each patch. Exact patch passes;
private malformed added-source indentation fails128 with "space before tab".
No VM allowance renewed; no new source/build or broader acceptance scope.
