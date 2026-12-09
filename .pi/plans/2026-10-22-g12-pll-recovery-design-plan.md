# G12 PLL recovery — private design and fixture preparation

Issue: linux-ugoos-am6b-drd.80.2, active parent .80.
Date: 2026-10-22. Git: stealth; no Git operations.
Authority: human approved host-only design and fixture preparation. No repair logic before safe baseline; no compilation, VM, board or production effects.15o ended.

## Outcome and smallest useful seam

Exercise selected ordinary Meson PLL implementation, rather than adding another synthetic-only mux adapter. G12 SYS/SYS1 DCOs select meson_clk_pll_ops in linux/drivers/clk/meson/g12a.c:209-305. Pinned clk-pll.c:418-463 recursively restores old cached rate after lock failure with no depth bound. Its enable path writes enable/reset then returns EIO on lock timeout without undoing those writes. These are source contracts, not board failures.

Existing checked-parent pilot cannot be enabled on real CPU topology unchanged: CPU clocks have children, both system PLLs and some dynamic-source ancestors are critical, and devm unregister cannot honor refusal. Do not remove those admission safeguards. Real MMIO backend reports ordinary clk_enable errors before access; synthetic write-after-effect errors are robustness probes, not established board fault reachability.

Recommended future provider design, not implementation authority:
- Separate G12-specific opt-in behavior; do not change every Meson/PCIe/secure PLL.
- Capture checked old register configuration and enable/reset state before writes. Never use cached rate alone as restoration evidence.
- One requested programming attempt, at most one restoration attempt, no recursive setter call.
- Preserve first provider error. Confirm restored configuration and lock before checked G12 notifier can reattach CPU; failed/unreadable recovery must not claim a usable PLL.
- Preserve divider/unrelated fields; never write observed lock bit as though writable configuration.
- An initially disabled standalone enable failure needs explicit old-state restoration contract. This does not authorize disabling an in-use critical PLL.
- No claim that a bounded loop alone solves failed-acquisition ownership, global teardown, descendants or physical rail safety.

## Preparation files

Private root: .pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/g12-pll-recovery-preparation/.
Retain pinned original PLL/header/regmap/parm sources and hash-bind current parent candidate, native result and all70 fixture sources. Baseline CCF is executed E0 from native-parent-candidate/project/variants/E0/drivers/clk/clk.c, NOT pristine S CCF: E0 already propagates provider errno. New project/g12-pll-provider-test.c tests unchanged S meson_clk_pll_ops through that real CCF and a RAM-backed REGCACHE_NONE map. Append its include only to a separate copy of current private g12a.c under existing default-off COMMON_CLK_G12A_KUNIT_TEST. No PLL provider implementation edits or new Kconfig/interface. No alteration of existing70 cases or archived packets.

Initial provider matrix:
1. Boot-enabled no-op: no provider writes or lock attempts.
2. Successful rate change: actual m/n, old unrelated fields, one lock attempt.
3. Failed target, restored old lock: EIO, two attempts, old configuration/rate.
4. Two consecutive lock failures: require at most two attempts; original is bounded by model making third attempt lock successfully, exposing extra recursion without permanent-failure input.
5. Initially disabled enable timeout: EN/reset restored, no acquired CCF reference after error.
6. Initially disabled enable success: one acquisition and balanced release.
7. Disabled rate programming: no implicit enable or lock attempt.

Run SYS and SYS1 register layouts where relevant. Model lock bit is read-only and derived from reset/enable transitions and finite lock schedule; it does not manufacture driver return values. Existing CCF/provider code determines errors, programming and accounting. No permanent lock failure is fed into original recursive set_rate. Standalone enable timeout is intrinsically bounded by original5000x20us poll and has no recursive caller in that case. Hold explicit releasable CCF references rather than marking synthetic clocks critical. This omits actual critical-clock lifecycle qualification.

## Required next integration matrix — repair-campaign blocker

Before proposing repair execution, add real PLL + private checked G12 notifier integration for target success, healthy old restoration, exhausted restoration remaining parked, both SYS/SYS1; assert transient as well as final parent selection and exact real CCF holds. Existing12 G12 cases use synthetic DCO setters and cannot substitute.

Do not inject read errors into original meson_parm_read/recalc/is_enabled: helper discards errno and can consume uninitialized data. Checked-read/write requirements need a separately reviewed safe baseline seam before such tests can execute. Required cases: initial snapshot failure/no writes, lock-query read failure, programming failure preserving first errno, restoration failure, unchanged divider/unrelated fields and no false successful bookkeeping. No throwaway unchecked adapter or fake successful readback.

Read/enable errors also affect CCF recalc and teardown. Test-only fault disarming happens after all outcome assertions and is not driver recovery. Refused/unsafe CCF teardown retains backing rather than freeing referenced objects; mark such a test failed. When all framework refs are zero, unregistering providers/map and freeing this exclusively owned inert RAM model is valid even if a simulated EN bit remained set. No device, worker or hardware activity exists behind that bit. This destruction is not driver rollback and must not be generalized to real hardware.

## Native gates — not granted

Keep VM stopped. Preserve current native27-entry expectation65c87b25b4a57ee56bcf48d941c9606abac82d513de2b05a269ca43bd705c5f8. New runner/allowlists and bounded human grant required. A separately authorized baseline-only diagnostic may run the initial seven cases plus unchanged70/reference matrix before the integration/read-error matrix is ready; it grants no repair implementation or candidate validation. Expected initial baseline: five controls pass; restore-budget has excess-attempt/LOCK assertions RED and enable-failure has register-restoration assertion RED. These intentional RED expectations are not fixture defects. Do not expand a baseline-only grant into repair work. Expected existing pr_warn messages from finite baseline lock failures must be explicitly enumerated in that grant; no blanket warning exemption, and no WARN_ON/panic/sanitizer waiver. Independent review must validate lock-script termination before original code executes.

Baseline RED must precede repair logic. Freeze all tests/expected outcomes; preserve old sources. Later candidate must pass new matrix plus unchanged70 focused and ordinary52pass/38 exact skips. Full matching private build only; no module ABI or production acceptance inferred. No downloads, real MMIO/SMC, clock/rail pokes, deployment, Git or cleanup deletions.

## Host verification

Source hashes/Git blob identities computed in Python without Git. Check fixture style with pinned scripts/checkpatch.pl --no-tree --strict --no-signoff --file. This is not C compilation or executable proof. Verify saved plan with test -f and wc -l. Static peer review must distinguish implemented initial cases from missing integration/read-error cases; those remain blockers, never silently waived.
