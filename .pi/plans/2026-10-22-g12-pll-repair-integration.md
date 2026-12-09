# G12-only PLL repair and integration

Owner .80/.80.2. User explicitly approved continuing PLL logic repair and integration tests. Private implementation authorization supersedes preparation-only restriction; no production integration. Safe RED still precedes repair logic.15o ended; native activity requires fresh exact bounded grant.

Keep frozen g12-pll-recovery-preparation and original70 unchanged. New mutable packet cpu-clock-repair/g12-pll-integration. Preserve initial seven case/assertion bodies; additions to shared fixture setup/backend must have inverse preservation checks. Existing private E0 CCF and C G12 notifier remain unchanged.

## Provider contract

Introduce private built-in G12-only ops entry; no exported ABI, no blanket change to meson_clk_pll_ops, PCIe, secure or other SoCs. Admitted layout is SYS/SYS1 integer CTRL0: M/N, enable/reset/lock in one register, no frac/current/l_detect/init sequence. Capture checked old configuration before writes. Program requested configuration once; at most one nonrecursive restoration attempt. Preserve first provider errno; timeout remains EIO. Readiness requires checked configuration plus EN, !RESET, LOCK; cached rate is not lock proof. Preserve divider/unrelated fields, treat LOCK as read-only. Initially disabled enable failure should restore prior enable/reset state when I/O permits. If restoration I/O fails, do not claim rollback or usability. No generic failure-atomic lifetime guarantee from a void disable callback; critical/devm/physical qualification remains excluded.

## Baselines before implementation

F0: real original PLL ops and E0 CCF, finite lock schedules, original seven plus new CPU integration. Never supply read faults to original unchecked helpers. Two failed retunes recover on modeled third attempt, permitting bounded RED without permanent recursion.

FC: separate, explicitly unsupported private ops entry: enable/set_rate return EOPNOTSUPP before I/O; recalc/is_enabled return zero sentinel, disable no-op. This is capability-only RED, not execution of original failure paths. Stable test-owned wrapper ops use original functions only during fault-free fixture establishment/teardown; tested callbacks delegate to selected original/new ops without changing return values. Fault window surrounds selected callback exclusively and is disarmed before CCF implicit recalc/cleanup. Read-fault suite is forbidden under F0. Mandatory callback entry/exit, zero active depth, no outside-window faults and consumed-fault counts prevent a stub from passing. Scalar zero is unknown/unavailable, not physical stop/off.

F1: after verified F0/FC RED, replace unsupported ops with checked G12 implementation. Same tests/assertions and same wrapper. Candidate selects G12-only ops for SYS/SYS1 in separate private driver copy; real platform is not probed by QEMU fixture. No new CCF recovery engine edits.

## Integration requirements

Real PLL ops + real regmap divider + checked G12 notifier + CCF; only MMIO/CPU mux/dynamic source simulated. Both SYS/SYS1 offsets: requested success, target failure/healthy old restore, restoration exhausted/CPU stays parked. Assert transient writes only while parked, no unlocked PLL selection, exact parent/rate, PRE/POST/ABORT, owner cleared, explicit CPU/DCO holds and zero references before freeing. Modeled LOCK derives from reset release, never callback result fabrication. Explicit noncritical holds omit physical critical-clock lifetime qualification.

## I/O requirements

Initial snapshot read failure/no writes; programming write failure before and after modeled effect; lock-poll read failure; secondary restoration failure retaining first errno; disabled enable read/program errors; scalar recalc/is_enabled checked read failures. Faults occur only inside selected callbacks, never original setup/cleanup or unguarded legacy readers. Candidate must consume expected faults. Write-after-effect error is a robustness model, not proven MMIO fault reachability. Assertions precede teardown; teardown disarming is not driver recovery.

## Native boundary to bind later

Fresh current27 preflight65c87b25b4a57ee56bcf48d941c9606abac82d513de2b05a269ca43bd705c5f8; existing identity-verified VM/container, explicit context, offline cached tools, original production inventory. Baseline phase must export/stop and be independently checked before offline repair implementation. Candidate phase separately reviewed/frozen; exact exported phase1 overlay. Original70 and ordinary52pass/38 exact skips unchanged. Freeze runner, warning/assertion allowlists, source variants and cumulative bounds before startup. No implicit renewal, downloads, Git, board/rails or deployment.
