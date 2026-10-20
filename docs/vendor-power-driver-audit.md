# Pinned vendor regulator, PWM and CPU-DVFS audit

**Source audit, not electrical qualification. `drd.80` and thermal `drd.82`
remain open.** No VM, container, SSH, board access, kernel build, rail activation
or production-driver change occurred. Public source retrieval and host Python
checks followed the user's instruction to continue the audit without routine
approval pauses. Earlier hash-bound evidence remains unchanged; a host Python
bytecode-cache side effect is recorded in the private packet.

## Sources and selection

| Label | Immutable revision | Scope |
| --- | --- | --- |
| S | `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` | Mainline comparison, plus separately reviewed PWM error patch in tracked series |
| K22 | `968a93c28223f72ff94e706eabb0277292bac878` | Vendor kernel regulator, PWM core, OPP and cpufreq core |
| D22 | `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` | Vendor PWM/cpufreq drivers and board descriptions |
| C22 | `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` | CoreELEC Amlogic-no config, package selection and patch context |

Forty source files are Git-blob/SHA-256 verified: 38 retrieved public bodies and
two previously available exact local blobs. Additional retained inputs include
54 earlier source-manifest entries. K22's truncated root is used only for present
entries/linkage, never absence claims; D22/C22 and K22 drivers lookup trees are
complete. Full source bodies and licenses stay in the private evidence packet.

C22 selects K22 and copies the separately pinned D22 package into it.
`REGULATOR_PWM=y` builds K22 `pwm-regulator.o`; `AMLOGIC_PWM_REGULATOR=y` enables
branches **inside that file**, not a separate replacement regulator driver.
`AMLOGIC_MODIFY=y`, `AMLOGIC_PWM_MESON=y` and `AMLOGIC_MESON_CPUFREQ=y` select
the compared provider/DVFS paths; upstream `PWM_MESON` and `CPUFREQ_DT` are unset.
G12 PWM match data is not removed by the selected ZAPPER configuration.

The cpufreq module builds and initializes v1 and v2. W400's
`"amlogic, cpufreq-meson"` matches v1; v2 requires
`"amlogic, aml-cpufreq-v2"`. A 14-file quoted DTS include closure contains the
former, not the latter. Angle-bracket binding headers were not preprocessed;
this is not a fresh compiled DT or installed-image attestation. The inspected
C22 project kernel/common-drivers package, project and device patch roots contain
only an HID/xpadneo patch, not a power-driver correction. Source selection does
not establish the running image's complete build history.

## Regulator and initial-state semantics

[K22 PWM regulator][regulator] differs materially from S despite sharing bindings:

| Behavior | Selected K22/D22 path | S comparison and consequence |
| --- | --- | --- |
| Table initialization | Exact cached duty-percent match selects that row; otherwise selects the preceding lower-duty row | S table mode requires an exact match. With this vendor table, K22 maps all integer 0–100% inputs; S would reject 64 unmatched inputs. S's existing board comparison uses continuous mode, not this table |
| Meaning of inferred voltage | Lower duty means a higher **table voltage label**; cached selector is reused after initialization and updated after successful apply | Neither inferred label nor cached requested duty is a voltage measurement |
| Delay/stepping extensions | Optional `amlogic,vsel-step`; optional global `amlogic,usleep-time` defaults to 200 µs and sleeps only when descriptor stepping is enabled | Both properties are absent from inspected board include closure. Do not claim regulator-driver delay is active solely because its config symbol is set |
| Probe handover | PWM request, optional enable GPIO, `pwm_adjust_config()`, regulator registration | Both cores' adjust helper bodies match after API rename. K22 lacks S's additional boot-on helper; neither means “leave firmware untouched” |
| `max-duty-cycle = <1500>` | Present in vendor DT, but no consumer in inspected regulator/PWM-core/provider bodies | Not evidence of a needed upstream extension; do not copy it into S bindings |

D22 PWM request can select its DT clock parent and enable it **before** K22 PWM
core calls provider `get_state()`. This is already an effect boundary, not a
passive firmware snapshot. K22's regulator inference then uses cached PWM state.
The standard APIs alone do not establish safe firmware-to-Linux handover.

## PWM transfer and quantization

[D22 provider][pwm] uses a cached source-clock rate, rounded divider/count
arithmetic and direct register programming. Normal interior duty uses
`hi = duty_cnt - 1`, `lo = cnt - duty_cnt - 1`; endpoint requests use constant
mode. Its enable function does not call `clk_set_rate()`. S instead asks CCF for
a rounded rate and uses different count arithmetic. The already-integrated S
clock-error fix must not be treated as evidence of identical vendor behavior.

Both CPU PWM nodes request `xtal`; its DT declaration is 24 MHz. Under that
**source-model assumption**, 1500 ns gives divider 0 and 36 period counts.
All 37 vendor `(µV, percent)` rows map to distinct duty counts 0–36. This explains
the table's count coverage; it does not establish analog voltages or clock accuracy.

Request cache and hardware re-import also differ. D22's back-trace conversion
rounds one 24-MHz tick to 42 ns, reporting a modeled 1512-ns period. Relative duty
is then rounded to integer percent. In a synthetic write→hardware-reimport model,
24 of 37 rows receive a different inferred voltage label:

- 940000 µV row → 29% requested → 10/36 counts → 28% reported → K22 infers
  the preceding 950000 µV row.
- An ordinary successful apply instead caches requested 29% and the selected
  940000 µV row; it does not perform that hardware re-import each time.

This is source arithmetic, **not a measured 10-mV rail error**. Firmware's actual
registers, parent state, quantization, transfer curve and uncertainty remain
qualification inputs. No period, table, polarity or tolerance change is selected.

## A73 inversions are not normalized by the driver

W400 `opp07` remains 1704 MHz / 940 mV; CoreELEC adds 1800 MHz / 830 mV.
The source merge agrees with retained live-DT text. Across all retained rows,
seven higher-frequency endpoints have lower voltage labels:

| Lower-frequency endpoint (MHz / mV) | Higher-frequency endpoint (MHz / mV) |
| --- | --- |
| 1512 / 870 | 1800 / 830 |
| 1512 / 870 | 1908 / 860 |
| 1608 / 910 | 1800 / 830 |
| 1608 / 910 | 1908 / 860 |
| 1704 / 940 | 1800 / 830 |
| 1704 / 940 | 1908 / 860 |
| 1704 / 940 | 2016 / 910 |

[D22 v1][cpufreq] selects an available ceiling OPP and orders operations by
**frequency direction**, not voltage direction. It does not walk intervening
OPPs or repair monotonicity. Its voltage helper walks at most three selector
indices per call, requesting a 190–200 µs sleep after each call:

- Nominal 940→830 mV: 910, 880, 850, 830 mV, before the upward frequency change.
- Nominal 830→940 mV: 860, 890, 920, 940 mV, after the downward frequency change.

Thus stepping does not resolve the endpoint-voltage question. Above the default
1-GHz threshold the clock helper switches to the existing low parent, programs
the high parent, then switches back. Upward voltage changes happen **before**
that temporary switch. The low parent's rate is not invariably 1 GHz: earlier
transitions may have changed it.

Optional maximum-frequency limits, alternate tables, firmware values and runtime
policy may restrict selectable endpoints. The inspected DTS closure has no
`cpufreq_voltage_set_skip`, `cpu_reg_use_buck`, `cpu_supply_external_used`,
`multi_tables_available` or `mid-rate` override. This establishes conditional
source reachability, not which transitions actually occurred.

The packet enumerates 72 A53 plus 156 A73 directed non-self description pairs,
including 14 directions across these seven inversions. They are **not validated
hardware transitions**. No vendor voltage is accepted, silently corrected or
selected as a safe fallback.

## Failure and initialization findings

These are concrete source-level failure scenarios, not observed board failures.
They concern pinned vendor code; no matching defect in S is inferred.

1. **Tolerance argument broadens fallback unexpectedly.** D22 passes
   `regulator_set_voltage_tol(reg, temp_uv, temp_uv + tol_uv)`. The pinned
   [K22 helper][tolerance] interprets its third argument as a tolerance, not an
   upper voltage bound. With zero DT tolerance and a 940000 µV target, it first
   requests `[940000, 1880000]`; on error it retries `[0, 1880000]`.
   For an uncoupled PWM regulator permitting voltage changes, with the retained
   680000–1040000 µV constraints, no other consumer raising the minimum and a
   successful retry, the fallback can
   select **680000 µV and return success**. This is not an approved fallback.
   Normal first-call success still selects the nominal target under those assumptions.

2. **Stepping and rollback do not form a transaction.** The voltage loop continues
   after errors and returns only its last result. A failed early step can be hidden
   by a later success. After a clock error, the purported voltage rollback passes
   `volt_old` as both old and new; with a valid selector and non-buck path it makes
   no setter call. Its result is ignored. Other regulator-core best-effort rollback
   does not repair this caller-level behavior.

3. **Error paths have lock/accounting defects.** A final voltage error during a
   frequency decrease returns without releasing global `cpufreq_target_lock`.
   A clock readback discrepancy above 10 MHz releases the cluster mutex, sets
   `-EIO`, then releases it again through the error branch. High-parent enable
   errors are logged but overwritten by the following parent-switch result.

4. **Initial pairing is not qualified.** Initialization clamps reported voltage
   only to table-wide extrema and ignores its setter result. The high-initial-rate
   branch computes `freq_hz` but does not apply it. K22 cpufreq core later checks
   unlisted initial frequencies; that does not validate voltage for an already
   listed frequency or protect earlier initialization effects.

Source anchors: D22 `meson-cpufreq.c:218–366,427–554,847–891,1105–1121`;
K22 `include/linux/regulator/consumer.h:654–662`,
`drivers/regulator/helpers.c:292–318`,
`drivers/regulator/core.c:3502–3560,3718–3780,3884–3923` and
`drivers/cpufreq/cpufreq.c:1455–1500`. Synthetic models preserve error witnesses;
they do not execute Linux C, MMIO, CCF, PM or concurrency.

## Integration decision and remaining work

**Do not transplant the vendor regulator/provider/cpufreq stack.** S already
provides standard regulator/PWM/OPP/cpufreq interfaces. Preserve the narrow reviewed
S PWM error patch; no new production patch is justified by copying vendor
fallback, selector inference, timing constants or locking behavior.

Source semantics now explain which guarantees are missing, not which voltages
are safe. Before enabling CPU supplies/OPPs, resolve:

- Populated regulator/feedback network, shared consumers, polarity and actual
  PWM transfer versus period; voltage accuracy, ripple, tolerance and settling.
- Initial firmware PWM/rail/clock state and a reviewed handover contract.
- A justified full supported OPP envelope, including the nonmonotonic descriptions,
  temporary clock states, failure recovery and PM restoration.
- Thermal calibration/protection/cooling and existing recovery/stop gates.

Further source work can trace S's CPU clock-provider transition/failure contract
against the pinned vendor clock path using retained `.81` evidence. That does not
require a board or VM. Electrical acceptance remains blocked by missing facts;
source constants, sleeps and policy targets are not substitutes for measurement.

## Verification and evidence

Private packet: `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/vendor-driver-audit/`.
`source-manifest.json` binds public bodies and exact tree entries;
`inputs.json` freezes 79 earlier inputs; `dts-include-closure.json` records quoted
include edges; `models.json` records all 228 nominal transition sequences,
37 PWM count/re-import models and explicit failure assumptions.

`check-vendor.py` verifies those hashes and source anchors, replays previous audit
arithmetic, and checks new models including controls rejecting exact-tolerance,
adjacent-only and unquantized-readback interpretations. No native C, kernel build,
schema, physical measurement or test-first production correction is claimed.
A fresh independent source verifier confirmed all four failure/initialization
findings under their stated conditions and found no documentation error. Its
structured report passed schema validation. These are confirmed vendor-source
findings, not newly observed device failures or fixes delivered to S.

[regulator]: https://raw.githubusercontent.com/CoreELEC/linux-amlogic/968a93c28223f72ff94e706eabb0277292bac878/drivers/regulator/pwm-regulator.c
[pwm]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/pwm/pwm-meson.c
[cpufreq]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/cpufreq/meson-cpufreq.c
[tolerance]: https://raw.githubusercontent.com/CoreELEC/linux-amlogic/968a93c28223f72ff94e706eabb0277292bac878/include/linux/regulator/consumer.h
