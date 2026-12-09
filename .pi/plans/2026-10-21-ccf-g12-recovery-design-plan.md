# CCF and G12 failure-completion repair — approved private design-plan

**Issue:** linux-ugoos-am6b-drd.80.2; session remains linked to parent .80.
**Date:** 2026-10-21
**Branch:** main; tracked checkout remains untouched. Prototype uses private copies.
**Design approval:** User selected “Proceed with coordinated private repair
(recommended)” in clock-repair-scope. Covers design/prototype preparation only.
One consolidated native execution scope must be approved separately. No production
integration, generic rollback, new public clock API or renewed historical grant.

## Goal and established RED

Propagate a returned clock-provider failure and finish outstanding notification
obligations without blindly switching CPU onto an unusable PLL.

Evidence: `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-native/`;
manifest d11de3433128b2f255db33387c2aa55f186ecbaf80d6f8ff194e18c6414f90ba.
Actual native CCF/original G12A notifier, synthetic providers: two controls passed;
failed-retune case returned0 with PLL1.8GHz but CPU1GHz, PRE1 POST0 ABORT0.
Original parent/rate restoration assertions both failed. Preserve that evidence;
do not silently change its assertions into successful containment.

S=a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea. Current private native cache is original
inventory plus **19-entry** `cpu-clock-native/guest-evidence/expected-next-source-delta.json`. Production cache is separate and remains untouched. VM exists, stopped;
physical circuit-board access is unavailable. ygn batch ended, not reusable.

## Selected architecture and rejected shortcuts

1. CCF rate application reports the first operation error and stops unstarted
   applications. Return failure to caller; do not commit successful requested-rate
   bookkeeping. Reconcile observable rates without inventing hardware rollback.
2. An invocation-owned record identifies clock notifier chains that actually got
   PRE and whether they already got a terminal event. Outstanding chains receive
   ABORT on failure even if callbacks moved clocks out of live traversal. Already
   completed nodes retain POST and their applied state, not duplicate ABORT.
3. G12 notifier owns its parking/restoration state. Parking failure must veto
   retune. On failure, original parent can be restored only with checked evidence
   that original configuration/path recovered. Otherwise do not blindly reattach.
   Unknown/unreadable status must not be treated as ready. Parent-set errors cannot
   be described as successful restoration or guaranteed unchanged hardware.
4. Keep APIs and event names. This is not a global transaction/rollback redesign.

Reject unconditional POST after provider error: public clk.h defines POST as
successful completion. Reject ABORT-only G12 edit: current CCF sends no ABORT here.
Reject cached-rate or unchecked enabled-bit readiness inference. Actual lock,
enable/reset and relevant old configuration must be checked with error-reporting
reads; no electrical safety claim follows from software flags.

Focused design review cfdfd155-2df8-4ce9-812e-e94be669546a recommended error/ABORT
completion, warned against speculative reattachment. Its claim that
clk_hw_is_enabled always uses software counts is incorrect: clk.c:313–358 calls
provider is_enabled when present, otherwise counts. Nevertheless bool return and
Meson parm_read discarding regmap errno do not supply a checked readiness contract.
No proposed change to generic parm.h or PLL recursion in this scope.

## Exact boundaries

Host workspace: `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/`.
Expected candidate source paths, all private until separately approved integration:
- `drivers/clk/clk.c`: application/error propagation, owned completion bookkeeping.
- `drivers/clk/clk_test.c`: include focused private regression fixture; existing
  generic suites retained, not replaced.
- `drivers/clk/clk-failure-test.c`: private generic error/completion tests.
- `drivers/clk/meson/g12a.c`: owned parking state, checked recovery/restoration.
- `drivers/clk/meson/g12a-clock-test.c`: extend retained native fixture.
- Existing private `drivers/clk/meson/Kconfig` test option stays default-off.
- `include/linux/clk.h`: only if clarification of existing notification contract
  proves necessary; no new event/signature without a new boundary decision.

No `clk-pll.c` recovery-loop redesign, OPP/regulator ownership changes, vendor
transplant, production tree, board DT, firmware, physical register/SMC operations,
source acquisition or unrelated cleanup. Do not use live physical MMIO to validate
software readiness: native tests use RAM-backed regmap/synthetic providers.

## Dependency-ordered work

### 1. Extend failing contract tests before candidate

Start with provider errno, no-op/nominal controls, stop-after-ancestor-error, and
partial completion where parent already got POST but child returns error even
though inherited actual rate equals target. Preserve caller errno versus rate
mismatch distinction. These must fail meaningfully against unmodified S CCF.

Then cover moved PRE recipients and planned new_child, nested notifier-driven
parent transactions, disjoint nested rate requests, prepared parents, runtime-PM
and temporary enable/ungate balances. Define overlapping nested-rate behavior from
baseline evidence rather than silently rejecting all recursive rate requests.

G12 fixture must distinguish recovered/readable old PLL, not-locked, unreadable,
changed old configuration, failed parking and failed restoration. Add prepared
clock usage and an explicit held DCO reference representing an already-used PLL;
unprepared fake clocks alone are insufficient. Prefer real regmap divider with a
preset RAM-backed map where readiness needs raw divider/DCO state. clk_regmap_init
supports preset maps. Real CCF and original notifier remain in baseline.

### 2. Implement bounded private CCF candidate only after observed RED

Return first error; unwind exactly acquired temporary references. Do not commit
success caches. Record actual PRE chains per invocation, not one mutable pending
bit/shared new_rate fields overwritten by nested operations. Keep completion
tracking independent of clocks' current parent membership.

Implementation gate: specify receipt lifetime, nested transaction ownership,
allocation failure handling, terminal order and partial set_parent/
set_rate_and_parent outcomes before patching those paths. Do not guess physical
rollback after an error. If correctness requires an unbounded framework redesign,
new public interface or unsupported reference-lifetime assumption, stop at that
concrete boundary rather than shipping a narrow test-only success.

### 3. Implement G12 recovery policy against checked status

Capture original parent/configuration before parking. Read failures and unready
PLL must inhibit reattachment. Checked status is software evidence, not physical
qualification. Failed parking vetoes before programming; failed restoration remains
reported/contained, never silently called restored. Retain healthy recovery's
original parent/rate assertions. Keep not-ready containment separately named.

G12 code must not reinterpret a successful rate change as failure or undo another
invocation's parking. Tests must cover its nested direct-parent notifications.

### 4. Validate coordinated result before portability/integration decision

Run focused CCF and G12 suites, then existing generic CCF suites and neighboring
prepared-parent/PM cases. Keep first RED, exact candidate diff, full KTAP, pinned
source/config/Image/object hashes and source-overlay evidence. Independent review
must examine pending versus completed recipients and hardware-state uncertainty.
No production integration or .80/.82 acceptance follows automatically.

## Acceptance and failure gates

- Provider errno reaches caller; no false-success request-state commit.
- Unstarted providers are untouched after failure.
- PRE chains receive correct terminal completion; completed nodes get no duplicate
  ABORT. Clock-level chain semantics do not promise individual callbacks were all
  reached when a notifier veto terminated a chain.
- Healthy G12 recovery restores original path/rate; unhealthy or unreadable
  recovery never triggers blind PLL reattachment.
- Existing nominal/no-op behavior and balanced references/PM remain verified.
- Original native RED stays immutable; changed success expectations need explicit
  policy and separate test identity, not weakened assertions.
- Generic error propagation is not fail-atomic hardware rollback. Unresolved
  partially-applied parent-operation/lifetime contracts block integration.

## Verification commands and execution boundary

Safe retained replay now:
```bash
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-native/verify.py
```

After a fresh consolidated native grant, use existing pinned offline Nix kernel
shell and QEMU virtual platform. Commands remain standard:
```bash
make -C "$src" O="$out" KCONFIG_ALLCONFIG="$fixture_config" allnoconfig
make -C "$src" O="$out" -j8 Image
```
Select each suite with existing `kunit.filter_glob` boot parameter; use separate
boots if needed rather than inventing multi-filter syntax. Initial new generic
suite name: `clk-failure-completion`; G12 suite: `g12a-clock-recovery`.
Enable existing CONFIG_CLK_KUNIT_TEST only in private native config. Existing
CONFIG_COMMON_CLK_G12A_KUNIT_TEST remains private/default-off. Preserve sanitizers,
no guest networking/disks/device passthrough and bounded shutdown/evidence export.

## Execution handoff

Design approved; prototype preparation may proceed. New baseline tests must run
before candidate implementation. Native execution authority is not yet granted.
Recommended skills: test-driven-development, systematic-debugging,
verification-before-completion. No session-final outcome on intermediate work.
