# G12 integration preparation design-plan

Issue: linux-ugoos-am6b-drd.80 / .80.2; .80.3 remains separate parent-outcome work.
Date: 2026-10-22. Branch: unchanged; no Git operations.
Approval: user approved host-only coherent integration design and missing bootstrap/dynamic-path fixture preparation. No driver repair, production edits, compiler/C execution, VM/container/board access or renewed native authority.

## Outcome and boundary

Create separate `cpu-clock-repair/integration-preparation/` under .80/P-POWER. Bind native-pll-candidate's358-hash PASS packet, current36-entry cache expectation and frozen sources. Preserve all95 existing tests/assertions byte-for-byte. Append new default-off test includes to a copied private G12 source only; do not alter any driver body or existing wrapper. New fixtures remain uncompiled/unrun.

Production has G12A/MESON_PLL built-in, MODULES and OF_OVERLAY enabled, KUNIT disabled. Existing private routing therefore selects legacy PLL ops. New notifier requires matching CCF payload/terminal semantics; partial transplant is invalid. Current built-ins do not have module ownership; module-owned rejection is not the current-profile blocker. Actual G12 still lacks cooperative parent-pilot registration and has critical closure members.

## Proposed dependency series (design only)

1. Coherent CCF provider-error/receipt/terminal implementation plus private notifier identity contract. Treat CCF and consuming G12 notifier as one rollout unit even when split into reviewable patches. Preserve completed-node POST, pending ABORT and first provider errno; no generic hardware rollback promise.
2. Checked SYS/SYS1 notifier and bounded G12 PLL ops with explicit non-test activation policy. Keep legacy unrelated PLL bodies unchanged. Built-in production profile is first target; module exports/linkage and G12A/G12B/SM1 shared-data blast radius require explicit disposition before broader support.
3. Close dynamic-clock notifier failure contract and bootstrap gaps before proposing production acceptance. This preparation changes no such logic.
4. Keep experimental checked-parent API/ledger outside the shipping scope. Do not wholesale-copy E0 or remove its tests. Extraction/isolation is a future reviewed change, not validated by existing95 results. The two original legacy rejected-parent assertions remain blockers, not waived by wired-pilot passes. Real G12 outcome/lifetime adoption remains .80.3.
5. Production-profile compilation and OF-aware ordinary CCF regression gates must supplement focused tests.38 prior skips are noncoverage; no complete-kernel, module or real-DT acceptance follows from allnoconfig.

## New fixture contracts

### Direct PLL bootstrap

Separate helper, never replace frozen dispatch wrappers. Call new ops directly for preset-map init, invalid layout, exact/clamped determine requests and parent-rate arithmetic guards. Exercise actual CCF noncritical registration using new ops. No fault injection through original unchecked accessors.

Two critical success controls use separate static boot-lifetime contexts/maps/parent arrays/init descriptors and uniquely named clocks: already locked SYS, valid disabled SYS1 with lock on first attempt. Do not disable/unprepare/unregister/put their registration handles or destroy maps. No live KUnit pointer or KUnit-managed allocation is reachable after return. Bounded intentional lifetime lasts until disposable test-kernel shutdown; this is not devm teardown qualification. Do not replace critical flags with ordinary explicit holds and call it critical coverage.

Critical enable failure, unreadable bootstrap and failed-probe/devm unwind remain design-only: core cleanup may warn, and no warning/native authority exists. Missing-map firmware/syscon discovery, transient scalar read failure and initial-state policy remain explicit gates.

### Real dynamic path

Use unchanged g12a_cpu_clk_dyn_notifier_cb, real CCF, actual meson_clk_cpu_dyndiv_ops, real regmap muxes and read-only divider over RAM REGCACHE_NONE. Model active bank0 and parking bank1 with actual field layout, known fixed input rates and explicit consumer/bank0 holds. Cover both CPU/CPUB offsets. Read callbacks always succeed; only bounded, one-shot before-effect writes fail. This avoids unsafe legacy meson_parm_read faults.

Controls: no-op and success. Requirements: late PRE veto restores active bank; each of three parking steps failing stops source programming; bank0 divider update failure preserves errno and remains parked if the real provider already set DYNDIV enable, because unchanged divider bits alone do not establish readiness; failed POST restoration keeps known parking and surfaces failure through caller outcome rather than inventing POST notifier errno. Record PRE/POST/ABORT, raw banks, cached parents/rates, fault consumption, source programming while unparked and prepare/enable accounting. Preserve test assertions on the unchanged baseline; expected RED is not yet observed.

No guessed restoration of partially written/unknown banks. After-effect errors, nested prefix ownership, unreadable mux state and real firmware races need additional explicit contracts/tests before integration qualification. A passing initial fixture subset cannot waive them.

## Preparation phases

Bind inputs and retain integration review/advisory with controller disposition. Create fixtures and append-only assembler. Validate exact source inversion, existing95 input hashes, declarations/case inventory, host Python syntax, patch applicability and strict no-tree checkpatch. Independent review must inspect fault boundaries and boot-lifetime cleanup. Freeze a preparation snapshot with README/continuation and Beads references.

No C RED/GREEN claimed. Native execution needs a separately frozen runner, baseline expectations and fresh bounded approval. Any repair must follow observed baseline failure; no fresh shipping series or production activation is emitted here.

## Verification

Planned host-only entrypoint: `python3 -I -B .pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/integration-preparation/check-static.py`.
Final read-only snapshot replay will use `integration-preparation/verify.py` after freeze. Neither command may compile or start a VM. Existing `native-pll-candidate/verify.py` verifies retained evidence only.
