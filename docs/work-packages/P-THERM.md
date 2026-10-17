# P-THERM — Thermal sensors and cooling

**Owner:** `linux-ugoos-am6b-drd.28` · **Checkpoint:** 2026-10-17.
**Disposition:** partial offline audit; `.28` remains open. No safe boot,
implementation/no-change acceptance, calibrated measurement or thermal parity.

Contract: [packet rules](../non-dolby-work-packages.md#packet-rules),
[acceptance](../non-dolby-acceptance.md), [platform evidence](../platform-evidence.md),
[source keys](../non-dolby-completion-matrix.md#immutable-source-keys),
[B-STABLE](B-STABLE.md), [B-FACTS](B-FACTS.md),
[P-ID static effects](P-ID.md#candidate-specific-static-effect-inventory--2026-10-16),
[P-POWER](P-POWER.md). Private evidence:
`.pi/runs/linux-ugoos-am6b-drd.28/P-THERM/` (E below).

## Decision and safety boundary

Retain the existing upstream thermal driver and standard thermal/cpufreq/devfreq
interfaces as the implementation starting point. **No kernel, DTS, binding,
config, patch-series or gitlink change is selected or made.** Unchanged source
pending qualification is not an approved no-change implementation.

P-POWER `.26` closed an inventory, not a verified voltage/frequency/initial-state
contract. Its `.80/.81` qualification/build work remains required. The isolated
P-ID candidate retains two sensors and critical trips but removes CPU/DDR cooling
maps, omits CPU OPP/supply links and disables GPU. Passive cooling here means
software performance throttling, not a fan or heatsink. Neither this isolation
nor critical trips alone establishes safe operation, including idle boot.

Deeper work is now explicit: `.82` sensor/calibration/protection, `.83` dual-cluster
CPU cooling, `.84` GPU/zone cooling. These retain required implementation/build
and runtime gates; they do not reduce vendor parity or authorize effects.
No board access, temperature/register/calibration read, thermal emulation,
service change, firmware acquisition/load, VM startup, new kernel/DT build,
stress run or deployment occurred. Public-source retrieval is not firmware
acquisition. No prior transcript or unrelated Bead was recovered.

## Source, artifact and rights ledger

| Input | Exact identity / limits |
| --- | --- |
| S | Linux v7.2.11 `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`, selected by B-STABLE; no refresh here |
| U | Historical v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; never silently retargeted |
| V | linux-amlogic `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f`; local immutable thermal/board sources |
| D22 | common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`; retained DTS plus blob-verified [sensor][sensor], [cooling][cooling] and [Kconfig][kconfig] sources |
| K22 / C22 | linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878` / CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`; recipe/config context, not reproduced installed binaries |
| R22 | Retained 2026-10-16 platform DT/sysfs metadata; no current observation or temperature measurement |
| Candidate stack | S plus portable patch SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d` |
| Candidate DTB | SHA-256 `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc` |
| Resolved config | SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`; original retained ARM64 defconfig |
| Fixtures used | Immutable source bytes, retained compiled DTB/config and synthetic numbers; no physical fixture |

`E/source-manifest.json` freezes 37 source files by revision, Git blob and SHA-256.
S/V copies match local immutable Git objects. D22 files match the retained complete
Git tree response; fetch wrappers/newline are removed only on exact blob match.
`E/inputs.json` freezes patch, DTB/config and reused private metadata. This does
not attest that the installed vendor binary executed the inspected source.

S sensor code is `GPL-2.0+`; compared S DTS is `(GPL-2.0+ OR MIT)`, thermal
binding `(GPL-2.0 OR BSD-2-Clause)`. V preserves its GPL notice; fetched D22
sensor/cooling files carry `(GPL-2.0+ OR MIT)`. Keep per-file notices/authors for
any later patch. No vendor code or private ABI is imported. No new firmware
payload is selected; source licenses do not grant loader/firmware redistribution
rights. Real calibration, unique identifiers and credentials remain private;
this packet collects none. Firmware handover/ownership and lawful fixture use
remain prerequisites where applicable.

## Sensor, calibration and lifecycle audit

Addresses below are **source/DT descriptions, not register reads**.

| Property | S and candidate | V / D22 evidence |
| --- | --- | --- |
| CPU / DDR sensor registers | `0xff634800` / `0xff634c00`, size `0x50` | Same `reg` values; vendor unit-address names differ and must not substitute for `reg` |
| Calibration access | AO-secure base `0xff800140` plus CPU `0x128`, DDR `0xf0` → `0xff800268` / `0xff800230` | Second MMIO resource at those same addresses; D22 `cal_type=1` selects this path, not its SMC branch |
| Compatible / arguments | `amlogic,g12a-{cpu,ddr}-thermal`, fallback `amlogic,g12a-thermal`; zero sensor argument cells | `amlogic, r1p1-tsensor`; one argument, zone selectors 0/1 |
| Conversion constants | A=9411, B=3159, m=424, n=324; result in m°C | Same constants, V separate properties / D22 `cal_coeff=<324 424 3159 9411>` |
| Sampling | One masked 16-bit STAT0 read per callback | V/D22 software loop reads **one** range-checked sample (`R1P1_TS_VALUE_CONT=0x1`); code outside `0x1500..0x3500` becomes zero. Comments saying 16 do not match the loop; enabled hardware filter depth is unestablished |
| Sensor clock | Gate enable; `g12a_ts_div` uses read-only divider ops from xtal, no driver `clk_set_rate()` | D22 requests 500000 Hz, enables clock, clears sensor reset bits; successful actual clock not established |
| IRQ / hardware reboot | Driver supplies only `get_temp`; no IRQ request, hardware threshold/reboot programming or `hot` callback | V/D22 program high-temperature reboot and IRQ thresholds; DTS `rtemp=115000` m°C; D22 installs a vendor hot callback |

S `amlogic_thermal_probe_syscon()` is the G12 path. T7's
`amlogic_thermal_probe_sm()` is not selected by this candidate. Correctly matching
addresses and coefficients does not establish valid trim, sensor accuracy or
permission to access the secure syscon.

### Validity and numeric behavior

S accepts a version byte when **any** bit in `0x8c` is set. V/D22 initialization
requires a low `0x0c` bit **and** high `0x80` bit. Exhaustive synthetic version
checks yield 224 accepted byte values for S versus 96 for D22's initializer.
This is a source-policy difference, not proof of bad calibration in this unit.
D22 probe also ignores the initializer's return value; its stricter predicate
alone does not prove fail-closed probe behavior. `.82` must resolve the documented
G12 encoding and actual failure behavior before proposing a validity change.

The trim field uses sign plus magnitude in the inspected arithmetic; do not
reinterpret the entire low word as an ordinary signed two's-complement value.
Private modeling preserves C division toward zero, S unsigned negation and
32-bit narrowing. For eight synthetic trim words over all 65536 sample codes,
S and D22 type-1 formulas agree in **524288 modeled cases**. This is neither C
execution nor physical calibration; it establishes no accuracy range, valid
operating temperature or safe headroom. No real trim was used.

### Initialization, errors and PM remain qualification work

- S maps MMIO, obtains clock and reads trim, registers/enables the thermal zone
  and hwmon interface, then enables sensor clock/config. `thermal_of.c` enables
  the zone during registration, before the driver's final enable call. First
  sample validity and settling must be checked, not assumed.
- S ignores calibration/status `regmap_read()` and config `regmap_update_bits()`
  return values. Clock-enable failure does propagate. Determine reachable MMIO
  failures and cleanup/registration behavior with focused tests before changing
  error handling; no observed device fault is claimed.
- Remove/suspend clear enable bits and disable/unprepare the clock; resume
  re-enables it. No explicit trim re-read, divider setup, settling delay or
  hardware-reboot/IRQ restoration appears in that path. Qualify firmware reset,
  retention and resume state with P-POWER/P-PM rather than copying vendor writes.
- Lack of upstream reboot programming does **not** prove a firmware-programmed
  threshold is absent or preserved. V/D22's 115 °C declaration is not a safe
  rating. `.82` owns evidence-backed fail-safe parity or a reviewed alternative;
  no protection bypass or threshold experiment is authorized.

## Trips, governors and cooling inventory

All temperatures/hysteresis below are **DT constants**, not approved limits.
Polling properties are milliseconds; both references describe 1000 ms normal /
100 ms passive polling. Sensor values and trip temperatures use m°C, not °C.

| Zone | S / candidate trips | V / D22 / retained R22 descriptions |
| --- | --- | --- |
| CPU / SoC | 85000 passive, 95000 hot, 110000 critical; each hysteresis 2000 | 60000 and 75000 passive, 85000 hot, 110000 critical; hysteresis 5000/5000/5000/1000 |
| DDR | 85000 passive, 110000 critical; each hysteresis 2000 | Same four described trips as vendor SoC |

No numeric trip, test duration, ambient, accuracy tolerance or stop threshold is
approved by this comparison. Do not copy lower vendor trips as a presumed safe
fix, or equate critical/reboot constants with allowable sustained temperature.

| Capability / state | Positive evidence and limitation | Required owner |
| --- | --- | --- |
| Both temperature zones | Retained R22 has `soc_thermal`/`power_allocator` and `ddr_thermal`/`step_wise`; D22 parent spells status `okays` | `.82`: typo alone cannot negate observed zone existence; no temperature/plausibility measured |
| Dual-cluster CPU frequency cooling | R22 lists `cpufreq-cpu0` and `cpufreq-cpu2`; S cpufreq core registers cooling for a new flagged policy; cpufreq-dt sets `CPUFREQ_IS_COOLING_DEV` | `.83` with `.80/.81`: qualify both clusters and actual policy/cooling registration |
| Candidate CPU cooling | Six CPU cooling-cell declarations remain, but no OPP/supply links and **no cooling maps** | `.83`: declarations/config symbols alone cannot create functional throttling |
| Inherited S CPU maps | G12B maps all six CPUs to passive and hot trips; default `step_wise` explicitly skips HOT and CRITICAL; sensor supplies no `hot` callback | `.83`: restoring the hot map does not establish a second throttling stage |
| Vendor CPU-core / hot action | V/D22 DTS describe CPU-core cooling; D22 hot callback handles bound CPU-core/DDR/media types | `.83`: retained cooling-device list has no CPU-core entry; resolve supported action, do not infer absence or require a speculative hotplug driver |
| GPU frequency/core cooling | R22 lists `thermal-gpufreq-0` and `thermal-gpucore-0`; vendor SoC zone maps GPU frequency/core devices | `.84` with M-GPU: state changes, core semantics and standard equivalent remain unmeasured/unresolved |
| S DDR-zone GPU map | Common DTS maps DDR passive trip to Mali; it is **not DDR-frequency cooling**. Candidate removes map and disables GPU | `.84`: reconcile SoC versus DDR sensor ownership and available consumers; no fabricated DDR actuator |
| Generic DDR/media devices | C22 config selects generic D22 DDR/media cooling support; selected G12B DDR zone has no cooling map | `.82/.84`: investigate board-specific relevance before any support or exclusion claim |
| Governor/power model | Candidate default is `step_wise`; `power_allocator` is compiled but compilation does not select it. Vendor SoC describes `sustainable-power=3550` | `.83/.84`: source power-model constants are not measured board power; no copied governor/property shortcut |
| Critical action | S thermal core installs default critical callback and calls `__hw_protection_trigger`; retained emergency-poweroff delay is zero | `.82`: no independently timed fail-safe guarantee; do not validate by overheating |
| PM/restoration and concurrent loads | Sensor suspend/resume and cooling teardown paths exist; no matched runtime evidence | `.82/.83/.84` plus P-PM and runtime `.29`: restoration, sustained CPU/GPU/concurrent cases remain required |

S CPU cooling uses policy frequency constraints (`FREQ_QOS_MAX`), not an
independent rail controller. Working OPPs and qualified initial state must precede
its restoration. Panfrost calls `devfreq_cooling_em_register()` after devfreq
setup; registration failure is logged without failing GPU initialization.
A functioning renderer therefore cannot alone prove GPU thermal control.

## Exact continuation and dependency contract

| Bead | Bounded source and test scope | Gates |
| --- | --- | --- |
| `linux-ugoos-am6b-drd.82` | Both G12 sensors: calibration/version/sign/units, first sample, clock/reset handover, read/config failures, enable/unwind, suspend/resume, IRQ/hardware-reboot and critical fallback. `amlogic_thermal.c`, thermal core/OF/trip references, `kernel/reboot.c`, TS clock path, common/independent board DTS, thermal bindings | Directly blocks `.28`, `.83`, `.84`, power runtime `.27`, thermal runtime `.29`, baseline `ocs.5`, final `.7` |
| `linux-ugoos-am6b-drd.83` | A53/A73 policy registration and effective passive/hot/governor behavior; CPU-core disposition; independent board DTS, cpufreq/cooling/OF/governor paths, OPP/thermal bindings and separate qualified compiled fixture | Depends on `.82`, `.80`, `.81`; directly blocks `.28`, `.27`, `.29`, `ocs.5`, `.7` |
| `linux-ugoos-am6b-drd.84` | GPU devfreq/core equivalence, DDR/SoC sensor mapping, power model, registration failures and PM/teardown; Panfrost devfreq, devfreq cooling, OF/governor paths, GPU/OPP/thermal bindings | Depends on `.82`, M-GPU `.45`, `.81`; directly blocks `.29`, GPU runtime `.46`, `.7`; no new direct baseline prerequisite |

These are epic children discovered from `.28`, not terminal runtime leaves.
Existing `.29` remains the thermal terminal leaf and its direct `.7` gate is
retained, as is `.46` for GPU. No old edge was removed, no reverse runtime/boot
prerequisite was added to offline work, and `.28` was not closed as inventory-only.
GPU-disabled baseline work must not silently waive later GPU thermal parity.

Before code: freeze the selected source, exact correction and focused failing or
repeatable checks; obtain applicable implementation/build/environment authority.
Keep the original isolated `tests/test-am6b-dts.py` fixture intact. Add separate
qualified fixtures checking compiled sensor/trip phandles, m°C/ms units, consumer
availability, policy membership and cooling bounds. Model checks are not driver
fault injection; driver changes require executable focused tests and compilation.

Every selected candidate or justified no-change result needs approved pinned
case-sensitive Image/modules/DTB build, relevant thermal binding and target-DTB
checks/direct validation, original AM6 regression and refreshed combined static
effect inventory. Preserve atomic attribution, standard ABI and portable source
reachability. No implicit gitlink advance, remote creation, push or vendor import.

## Runtime protocol to freeze before approval

`drd.29` must bind exact kernel/config/patch/DTB, loader/rootfs/autoload policy,
unit identity, supply and ambient measurement, enclosure/heatsink condition,
reference instrument method/uncertainty, workload versions, duration/duty limits,
trip/governor/cooling-state expectations and independent stop/recovery procedure.
P-POWER supplies qualified voltage/frequency/initial-state and measurement bounds.
Calibration access/probe writes and physical instrument attachments are explicit
effects, even when the intended output is a temperature read.

Order: establish safe sensor/protection operation and plausible calibrated idle
samples first; verify both CPU policies and enabled GPU cooling bindings next;
only then execute separately approved bounded CPU, GPU and supported concurrent
loads at matched fixed ambient. Record temperature/time, actual frequency and
cooling state, throughput/integrity and recovery/restoration against the vendor
reference. No temperature emulation, trip writes, governor changes or forced
critical event is implicit. Invalid/missing/stale sensor data, missing cooling,
unexpected voltage/frequency, disagreement beyond frozen uncertainty, exceeded
stop limits or lost observation means stop by the reviewed safe procedure.
No UART/spare unit or accepted substitute is established by this packet.

## Reproducible checks and actual results

From project root:

```sh
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.28/P-THERM/check-thermal.py
PATH=/nix/store/52xxmh7wpswd3dwzvzpy6xng4rcacqg3-dtc-1.7.2/bin:$PATH \
python3 -I -B tests/test-am6b-dts.py \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/build-evidence/meson-g12b-ugoos-am6b-plus.dtb \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/closeout/candidate-source
```

Expected/actual thermal check: **PASS** for 37 immutable source blobs, frozen
inputs, both compiled sensor/secure-syscon address paths, trip units/hysteresis,
polling, missing maps/CPU OPPs, disabled GPU, selected config/source assertions,
256 version-byte predicates and 524288 synthetic conversion comparisons.
The retained candidate compiled-property suite also passes. These checks inspect
previously built bytes; **no new dtc/schema, kernel build, C driver execution or
hardware test** is claimed. B-STABLE/P-ID build results remain historical and do
not qualify full thermal support. `E/README.md`, `thermal-evidence.json`, check
logs and final verification preserve reproduction and limits.

[sensor]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/thermal/meson_tsensor.c
[cooling]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/thermal/meson_cooldev.c
[kconfig]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/thermal/Kconfig
