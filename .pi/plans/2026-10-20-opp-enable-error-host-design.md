# OPP regulator-enable error: bounded host-only repair design

Status: host-only scope approved by linux-ugoos-am6b-12w and executed. Baseline
reproduced; private candidate passed the same23cases/163checks atO0/O2/UBSan.
All4compiles/4executions consumed; do not rerun under12w. No production change.
Coordinator drd.80 and .82 stay open. Evidence and remaining gates:
`.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/opp-enable-error/CONTINUATION.md`.
Original pre-approval design snapshot remains frozen in the packet inputs.

## Evidence and applicability

Target S is a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea. Current parent HEAD is
8aae1a63c6630d881173065c3086daa46520a8c2. Read-only source examination:

- drivers/cpufreq/cpufreq-dt.c:set_target calls dev_pm_opp_set_rate; supply presence
  registers the regulator through standard OPP configuration.
- drivers/opp/core.c:_opp_set_regulators selects _opp_config_regulator_single
  for one regulator (lines2279–2281).
- _opp_config_regulator_single (1120–1148) returns voltage-setting errors but
  logs a negative regulator_enable result and unconditionally returns0.
- _set_opp (1297–1400) trusts callback status; an up/equal transition can continue
  into clock configuration, enabled=true and current_opp replacement after enable
  failure. A downward transition already changes clocks before this callback;
  propagating failure must not be described as full hardware rollback.
- drivers/regulator/core.c:3134–3226 returns negative errors from regulator_enable
  and requires balanced successful enable/disable ownership. This isn't an API
  that guarantees success; physical-already-enabled is not an excuse to hide errors.
- Current isolated AM6B+ candidate has no CPU supplies/OPPs. This is a shared target
  kernel defect/candidate for future power enablement, not observed board failure.
- Vendor tolerance/stepping/global mutex code is NOT used by S's cpufreq-dt path.
  Those vendor repairs would not repair this target kernel.

Historical intent checked from local Git:
8d45719caaf56c859be0172447f8559c0df40f93 introduced regulator enable/reference
ownership, preserving programming-before-enable for boot-enabled regulators.
c522ce8a08066b44539e0dd0998b8e3b277a759b moved the generic regulator helper and
explicitly removed incomplete voltage/frequency rollback because bandwidth and
required-OPP resources were not restored. Do not reintroduce generic rollback as
part of this small fix. No public issue/PR or installed-image claim.

## Proposed smallest implementation

Private portable patch against exact S, changing only
`drivers/opp/core.c:_opp_config_regulator_single`: retain existing warning and
return exact negative regulator_enable errno from its failure branch.
No order change, voltage choice, clock policy, consumer ABI, DTS/config, thermal
or already-enabled/success behavior change. Shared OPP scope: not board-local.
Preserve existing tracked PWM patch/series and native/production evidence.

Do not apply to tracked linux checkout or append to shipping patch series in this
host-only batch. Retain original source, baseline and candidate as separate files.
No fix before observed failing regression; if hypothesis is refuted, retain evidence
and stop candidate creation rather than weaken expectations.

## Host regression design

Use exact unchanged helper and `_set_opp` caller bodies extracted from pinned S,
with clearly identified minimal host structs/API stubs. Preserve original snippets
and hashes; test actual C control flow, not a Python reimplementation. No kernel
ABI, regulator core, CCF, PM or hardware claim from shim tests.

Freeze assertions before candidate creation:
- Inject enable errors -EIO/-EPERM/-ETIMEDOUT; require exact errno.
- Up/equal initial transition: no subsequent clock call, no enabled flag or
  current_opp success commit after helper error.
- Downward initial transition: preserve existing clock-first ordering, report
  error without success commit; make no rollback assertion.
- Success, already-enabled table (no extra enable), voltage-setting error,
  multi-regulator rejection and clock-error controls preserve behavior.
- Helper/caller old/new OPP references and call-order observations remain checked.

Baseline RED precedes any candidate edit. Same fixture then candidate O0/O2 and
UBSan where current host compiler supports it. At most4compiles/4executions,
30seconds per process,1MiB captured output per process; no installation or downloads.
Run focused patch zero-fuzz applicability and checkpatch against pinned S.
Independently review error/ownership and test seam before declaring host PASS.
Fresh frozen-evidence replay must prove original inputs unchanged.

## Authority and non-goals

Approval sought only for host-only private test/candidate artifacts under
`.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/opp-enable-error/`, this design and Beads
notes. No VM/container/SSH/board, native kernel build/boot, source checkout or patch
series modification, rail/OPP activation, package acquisition/install, deployment,
push, cleanup/deletion or old-grant renewal. No .80/.82 acceptance or closeout.

Kernel-native regression and pinned build/integration require a later separately
bounded scope; user currently excludes VM and board access. Do not convert host
shim success into native/hardware acceptance. Any unrelated source or ownership
change stops the batch. Keep the same session available for continued work.
