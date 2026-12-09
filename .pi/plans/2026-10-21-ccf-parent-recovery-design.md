# Checked parent-transition recovery — private pilot design

Issue: `linux-ugoos-am6b-drd.80.3`, within active `.80` session.
Status: broadened design authorized; implementation and native execution NOT authorized by this document. Review before implementation approval. No production integration.

## Goal and retained evidence

Correct both before-write parent/combined failures without breaking after-write handling or acquiring/releasing references speculatively. Preserve C and frozen native-hardening packet. Exact fixtures under `native-hardening/project/`:
- `clk-failure-test.c`: SHA256 `b89d91f18b632429e622cc94af6b129462fdfc9225410c0b1e188ba17b3c5dab` (22 cases).
- `g12a-clock-test.c`: SHA256 `907c44b3740daac9e319334bfd6b9db3ad21bb05e5f33e8e5d87dce91179bee3` (12 cases), unchanged in full.

Generic fixture permitted edits in a separate copy: new includes/declarations/callback wrappers, ops initializer entries, and registration/cleanup wiring in `failure_setup`/`failure_cleanup`. Original test/helper assertion bodies, setter bodies and case registrations stay byte-identical. Record exact reversible edits; inverse reconstruction must equal frozen fixture bytes. No changed expected errors/counts, disabled cases or rewrites of hardware outcomes.

Evidence root: `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/`.
- `candidate-03/source/drivers/clk/clk.c`: legacy migration changes topology before provider call, ignores acquisition returns, and always finishes success-side migration.
- `native-hardening/logs/boot-3-C-ccf.log`: two before-write parent/rate failures; after-write controls pass.
- `native-hardening/manifest.json`: SHA256 `832f090a2e6224de9722aad42877ef70094e9e902abeb80a56720f35b9f063ba`, 112-file retained verifier PASS; C32/34, ordinary52pass/38unchanged skips.
- Pinned `linux/include/linux/clk-provider.h`: `get_parent` is u8, documented initialization query without distinct read-error channel.
- Pinned `linux/drivers/clk/meson/clk-regmap.c`: regmap mux returns read errno through u8.
- Pinned `linux/drivers/clk/clk.c`: void unregister swaps to nodrv and calls terminate; kref/device/module ownership is not a driver-unbind interlock.

A valid provider read can be trusted under its contract; no API can detect an arbitrarily lying provider. Problem is missing explicit checked runtime/error contract, not a demand for impossible universal physical proof.

## Decision

Use an opt-in, lifecycle-cooperating **leaf-clock pilot**, initially only synthetic KUnit providers. No automatic adapter for legacy providers. No Meson/devm/removable provider conversion yet. Unconverted providers retain existing path and known limitations; this is not a global CCF recovery fix.

Rejected shortcuts:
- Always restore old software parent: breaks after-write control and can release active target references.
- Always retain target parent: existing before-write defect.
- Treat generic u8 get_parent as infallible runtime readback: missing error/lifecycle contract.
- Ledger-only repair: useful but leaves requested two failures unresolved.
- Synchronous provider recovery alone: cannot guarantee a readable endpoint after every bus/read error.

## Provider outcome contract

Proposed optional `clk_ops` interface, names/layout subject to implementation review:
- `transition_parent(hw, request, result)` owns one complete parent-changing rate operation: either combined setter, or parent-then-rate stages where required. It performs no retry/rollback; subsequent stage never runs after earlier failure. Framework must not repeat those setters afterward. For pure muxes the local-rate stage is absent/no-op. Adaptation of legacy setters is provider-specific, never generic.
- `read_parent_transition(hw, request, result)` is an explicit read-only recovery query. No writes, automatic retry or replay of original target.

Request contains operation kind, old/target parent indexes and captured parent rates, plus **CCF-planned output rate** from the invocation node. Original caller-requested rate is diagnostic/bookkeeping data, not the success comparison after rounding. Result is initialized by CCF to UNKNOWN. KNOWN requires both valid parent index and valid configuration-derived output rate from one coherent observation; neither field is optional. Parent rates are captured CCF configuration values, not analog frequency measurements. Provider-private partial register validity remains provider responsibility.

The provider must establish result from its checked actual configuration/model, not requested arguments, errno, cached core parent/rate or the legacy u8 callback. Rejection before any write may report a checked unchanged configuration. Combined partial changes may report a known endpoint with a rate different from requested.

Core validation:
- Known parent must be old or target; third/out-of-range index is unsupported/protocol fault, never guessed to mean old/new.
- Nonzero provider errno stays primary, including when snapshot validation/reentry later fails.
- Zero + UNKNOWN returns -EPROTO and quarantines.
- Zero + KNOWN succeeds only for target parent and exact CCF-planned output rate after the complete operation. Otherwise return -EPROTO, reconcile the known endpoint, and send ABORT rather than false POST. KNOWN error results may differ from planned rate without losing their state validity.
- Error + known old/new reconciles actual configuration but returns original error. Do not update successful-request bookkeeping on error.
- UNKNOWN does not assert which endpoint is active. Arbitrary third-parent physical effects violate pilot's old/target transition envelope; containment cannot guarantee power for an unacquired third source.

## State machine and ownership

CLEAN -> ARMING -> ARMED -> WRITING -> KNOWN_OLD / KNOWN_TARGET -> CLEAN.
WRITING -> QUARANTINED -> explicit RECOVERING -> known settlement or QUARANTINED.

Allocate persistent-capable ledger and claim exact core/old/target/ancestor lifecycle closure BEFORE any callback-capable acquisition. Admission claims only interlock cooperative checked teardown/mutation; they are not acquired prepare/enable ownership, krefs, module/device pins, physical-power evidence or generic-unbind prevention. Separate successful-acquisition records govern release/transfer. Separate metadata references retain core records, not provider backing.

Invocation initially owns ledger. On UNKNOWN, transfer ownership exactly once to transition core's recovery-state pointer under prepare lock; retain backreferences on each claimed closure core so checked unregister finds old paths no longer in topology. Recovery lookup/settlement is prepare-lock serialized. Atomic-visible prepare/enable guards are published/cleared under enable lock, and cleared only after settlement. Do not free transferred ledger when invocation records are released.

Guard overlapping rate/parent mutations, registration attachment and unregister during arming/application. Claims carry opaque invocation identity: intended ancestor application and ledger helpers may act only through explicit internal owner-aware paths; a reentrant public call is a new invocation and cannot borrow that authority. Disjoint nested work remains allowed. No task-local blanket bypass. Recheck invocation/revision identity after callbacks.

Do not call legacy before/after migration helpers in checked path. Software topology stays old during provider call; checked providers receive explicit request values and cannot assume cached core parent already changed.

Record separate ownership slots for:
- a dedicated runtime-PM reference on transition core, retained through UNKNOWN even if outer request drops its own PM reference; recovery must not need a suspend/resume cycle that silently changes configuration;
- old and target temporary prepare-enable holds (both endpoints retained for checked pilot);
- core prepare pin and bridge enable when core was already prepared;
- target migration prepare-enable pair for prepared-core edge transfer;
- pre-existing old-edge ownership transferred on known-target commit, distinct from newly acquired holds;
- any additional outer UNGATE/parent-enable holds, never double-consumed by this ledger.

`clk_core_prepare_enable()` currently unwinds prepare after enable failure; grouped pair ownership may be recorded only after zero return. Do not duplicate its unwind. Admission requires every prepare/enable callback returning error to leave no retained acquire ownership or hardware effect needing later compensating disable/unprepare. No successful slot is recorded for that failed helper. Verify helper and provider contracts with source/tests. Framework reference balance is not proof arbitrary provider hardware rolled back on acquire error.

Pre-write failure: no transition setter, no topology move; unwind exactly successful acquisitions in reverse order, return first error, complete PRE receipts.

Known old: leave topology old, publish checked output rate, undo target migration and temporary pins without consuming original consumer references.
Known target: reparent under enable lock, transfer inherited prepared/enabled edge ownership once, publish checked rate, settle bridge/pins/temporary holds once. No hardware rollback.
UNKNOWN: transfer ledger and its lifetime claims out of invocation ownership. Retain all acquired holds, including core prepare pin paired with bridge enable. Never recompute releases from current cached parent or flags.

Tests must verify raw CCF counts and physical-model callbacks with prepared-only, enabled, UNGATE, PARENT_ENABLE and shared ancestors. Callback counts alone do not prove exact reference ownership.

## Quarantine, notification and observation

Initial scope admits only transition leaves; reject before transition write if children exist or lifecycle closure is unsupported. Prevent attachment/reparenting of new children while busy/quarantined. Ancestor/endpoint rate-parent mutations and teardown are blocked while claims exist. New prepare/enable of faulted leaf is rejected; unrelated consumers of known ancestors need not be denied merely for sharing a parent.

Allow consumer disable/unprepare of existing references. Core private pins prevent those releases from exhausting resources owned by recovery. Block conflicting hardware-mutating APIs and exclusive/range changes; audit prepare/enable, direct parent, hw_reparent, phase/duty, unused-clock walks and registration paths rather than claiming two entry checks contain everything.

Keep last-known cache only as historical bookkeeping while quarantined; never refresh through unknown state. Legacy scalar/pointer getters are NOT fresh-state evidence. Add private checked state query returning unknown/error; do not claim zero rate means physical stop or NULL means physically disconnected. Pilot consumers must honor mutation errors and checked state. No production consumer compatibility claim.

On failed original operation, retain already-completed upstream POST receipts; pending recipients receive ABORT exactly once. Do not synthesize POST for observed target after failure. Recovery sends no second terminal event for the completed failed request.

A checked known snapshot must not be overwritten by later generic unchecked refresh. Explicit recovery query may settle old/target endpoint and clear guards only after balances/cache are reconciled. Recovery success means configuration is known, not original target achieved; original operation remains failed. Repeated unknown query preserves ledger and does not write hardware.

## Teardown admission — hard boundary

Private checked registration/unregister protocol for pilot:
- Register providers under explicit cooperation contract; no devm-managed backing lifetime.
- Checked unregister returns -EBUSY BEFORE nodrv/terminate/free if any arming/quarantine ledger references that core or its acquired closure, including old parents no longer in current topology.
- Caller must keep provider backing state alive after refusal. Claims are separate from normal CCF count/metadata references.
- Successful unregister requires every claim settled; no silent reference drop or synthetic physical rollback.
- All relevant root/aux/transition providers in fixture adopt protocol, not just leaf.

This does NOT make void platform remove refuse unbind. Legacy unregister/devm cleanup can violate the cooperation protocol; admission must exclude such providers. Module/device/kref pins alone are insufficient. Real Meson conversion is blocked until actual teardown and regmap lifetime can meet contract. Unsupported closure is rejected before transition writes, not discovered after a fault.

No hardware access is allowed after provider backing is released. Removal while unknowable cannot be declared successful by this pilot. Deliberately leaked pins, skipped cleanup or fake success are not acceptance.

## Files and prototype boundaries

Future separate private candidate, never overwrite C:
- copy of `drivers/clk/clk.c`: checked rate-parent path, ledger, state guards, reconciliation and lifecycle claims;
- copy of `include/linux/clk-provider.h`: optional explicit outcome/request callbacks;
- private internal header for pilot registration/unregister/recovery/query helpers; no exported module ABI initially;
- copied generic KUnit fixture: registration and wrapper wiring only for original cases; original assertion/setter bodies preserved;
- new separate parent-recovery KUnit cases/independent hardware model;
- no edits to G12 logic, PLL recursion, OPP, DT, shipping patches or production caches.

All dependent clock operations retain existing legacy path unless explicitly opted in. Admission plumbing must not silently change unrelated providers. Full matching kernel build required; no mixed old/new module ABI claim.

## Required regression matrix

Retain all existing 34 cases and original assertions, including after-write controls, reentry, PM, G12 and reference suites. Additional cases:
1. Each acquisition failure point: no setter/topology write, exact reverse release, original errno and terminal accounting.
2. Prepared-only/enabled/UNGATE/PARENT_ENABLE combinations and shared ancestors: preserve consumer counts across known-old/new settlement and later disable/unprepare.
3. Combined known partial rate differing from requested: cache actual checked configuration; original errno, ABORT, no successful request bookkeeping.
4. UNKNOWN before/after possible write and zero-return UNKNOWN: retain exact holds; block conflicting operations; no stale refresh, retries or extra setters.
5. Invalid/third index and legacy-valid-but-untrustworthy getter: never substitute plain u8/cached data for checked result; contract breach stays contained without claiming third-source power safety.
6. Explicit recovery known-old and known-target: no provider write; exact ledger settlement, future operation resumes; no extra terminal event.
7. Recovery still unknown: no reference consumption or setter replay.
8. Checked unregister refuses transition/old/target/ancestor objects while unresolved; backing stays live, then successful cleanup after reconciliation.
9. Overlapping callback reentry refused before mutation, first provider errno preserved; disjoint work still possible.
10. Non-leaf/unsupported lifetime closure rejected before setter; no new child attaches while held.
11. Legacy providers remain unconverted; no claim their original ambiguity is fixed.

Independent fake hardware/model state must be separate from CCF cache and requested state. Checked wrappers may call preserved old fixture setters, but cannot echo request to manufacture GREEN.

## Execution and completion gates

No candidate implementation yet. Review design, then obtain explicit preparation approval. Tests precede repair logic. Original two behavioral REDs remain frozen C evidence.

Safe new-feature baseline: add private checked-interface/plumbing stubs that reject opt-in checked requests with -EOPNOTSUPP before any legacy migration, checked acquisition, topology write or transition setter. This is **missing-capability RED**, not execution/reproduction of legacy failed-acquisition behavior. New model tests must fail expected behavioral assertions against those stubs before implementing ledger/recovery. Preserve an unchanged-C control run/reference when validating changed fixture wiring. No unsupported request may silently fall back to unsafe legacy migration.

An isolated legacy expected-warning repro is optional and requires explicit fresh authority; never silently weaken candidate zero-warning/sanitizer gates. All new native execution requires fresh bounded grant. Unchanged C controls and original S reference matrix remain required.

Do not adapt ended amg runner as live authority. Future preflight still uses native-hardening 23-entry delta SHA256 `ae07e58471a19c2fa3ecde394aed799b33ff3dcc5cedcdac29f22b37d9bfd690`. New grant must include source/header/fixture changes and warning-safe baseline handling for acquisition faults; baseline unchecked cleanup can WARN, so do not blindly execute unsafe fault cases.

Acceptance means named known-state, unknown-state, recovery and lifecycle checks pass, not merely 34/34. This private pilot does not close hardware qualification or authorize real-driver adoption. Broader descendants, generic unbind, raw-MMIO/SMC behavior and actual PLL/rail safety remain separate integration gates.
