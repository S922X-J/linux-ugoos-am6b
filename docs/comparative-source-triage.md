# Comparative G12B source and configuration triage

**Work:** `linux-ugoos-am6b-drd.88` · **Date:** 2026-10-20.

## Decision and scope

Use vendor implementations as executable references, upstream as the integration
foundation, and related boards as comparative evidence. Work on one coherent
implementation at a time; share source research across its dependencies. A
configuration option is a lead to a selected implementation, not proof of board
support. Do not copy whole defconfigs, DTS files, firmware packages or patch queues.

This pass consolidates existing partial work and traces selected thermal/power
configuration paths. It does **not** change kernel/config/DTS/bootloader code,
acceptance criteria or dependency edges. No board access, VM, kernel build,
firmware acquisition/execution or hardware test occurred. Existing recovery and
runtime gates remain. Source analysis and software patches need not wait for
physical measurements unless the particular decision requires them.

## Partial work: resume from the delta

Suffixes below denote `linux-ugoos-am6b-drd.<suffix>`. Status reflects inspected
Beads and cited artifacts, not the original task description alone.

| Owner | Already established; do not repeat | Next bounded deliverable | Later hardware boundary |
| --- | --- | --- | --- |
| `.16/.78` memory | 3920 MiB extent, aggregate accounting and 12 KiB discrepancy reconciled. Later retained consumer collection supersedes “not executed” notes | Remaining allocation-owner/lifetime ledger; distinguish conditional estimates from observed ownership | Secure exclusions and actual handover remain unresolved; no guessed RAM or reservation changes |
| `.79` loader | Stored firmware/reference association and comparative reservation-fixup code | Separate remaining source questions from fields requiring pre-kernel observation; source work may continue without console | Operational preparation remains parked while console/recovery or accepted equivalent is unavailable |
| `.80` rails/DVFS | Vendor/upstream rail, PWM and OPP differences inventoried, including nonmonotonic vendor A73 pair | Trace matching regulator/PWM/cpufreq implementation and board supplies; share results with SD/USB | Source constants do not establish safe voltages, tolerances or initial state |
| `.81` shared clocks | Both upstream and vendor provider/VPU handover audits exist | Add only new applicability evidence; TS clock is xtal-derived, not an MPLL consumer | Selected pre-kernel VPU/VAPB ancestry and firmware-only consumers remain unknown |
| `.82` thermal | Private lifecycle/read-error patches, build evidence and native helper/probe/devres tests exist; two synthetic suspend-error cases remain RED | Reconcile evidence below, then one scoped G12 channel-selection correction design/test boundary | Calibration accuracy, readiness, protection and physical PM behavior remain unqualified |
| `.20` SD | Apparent card-detect polarity conflict is explained by vendor driver inversion: both source paths interpret low as present | Resolve VMMC/VQMMC and permitted timings using board/vendor references; do not flip shared upstream polarity | Matched card/slot, power and I/O tests remain |
| `.24` USB | Wrong GPIO-provider issue and vendor AO_7 ownership traced; `otg=0` still permits initial ID-driven routing | Board-local connector/ID/rail contract, sharing supply evidence with `.80`; not an AO-only enablement | Physical port, power-switch and backfeed behavior remain unqualified |

Sources: [memory](work-packages/P-MEM.md), [loader](work-packages/P-ID.md),
[power](work-packages/P-POWER.md), [SD](work-packages/P-SD.md),
[USB](work-packages/P-USB.md), [thermal](work-packages/P-THERM.md).
Older `.16`/`.20` descriptions retain already-resolved questions; older memory
report names `.77` where `.79` now owns console-dependent qualification. This
report corrects the continuation map without rewriting their original evidence.

### Private implementation is not absent implementation

Under `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/`:

- `lifecycle-candidate/` contains two provisional patches: enable/managed teardown
  ordering, then defensive read-error propagation. Its initial “not built” status
  is historical; `kernel-checks/` and later native packets record subsequent work.
- `native-probe-lifecycle/README.md` records native baseline ordering failures and
  candidate probe/devres plus helper/PM positives. It also preserves two unresolved
  suspend-error cases from `native-pm-instrumented/README.md`. Synthetic MMIO
  errors do not prove naturally reachable G12 hardware errors.
- `lifecycle-candidate/research/findings.md` already records S922X document
  identity/page references, filter/channel fields and bootloader calibration
  examples. Those are recovered prior findings, **not new discoveries here**.

Closed `.87` separately delivered the private six-line HDMI 420-only ceiling fix
with baseline RED and unchanged native GREEN evidence. Packet:
`.pi/runs/linux-ugoos-am6b-drd.82/operating-wave/17-hdmi-fix-9c5/`.
Tracked integration, physical HDMI and complete D-MODE acceptance are not done.
Do not reopen the solved repair or treat it as thermal progress. Historical
execution grants are consumed; none is renewed by this source survey.

## Reference map and configuration provenance

| Key / exact input | Useful evidence | Reuse limit |
| --- | --- | --- |
| **S** Linux `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` | Current project pin; existing G12 sensor, clocks, cpufreq and cooling framework | Not a refreshed latest-stable audit or tested board stack |
| **C22** CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`; **D22** common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` | Selected Amlogic-no recipe config and matching vendor sensor/clock sources | Recipe requests, not recovered final running `.config` or reproduced image |
| **HK** Hardkernel Linux `0e658067af67835a625e41e289effc4ee390d62f` (`odroidg12-4.9.y` at retrieval) | [odroidg12 config][hk-config], thermal Kconfig/Makefile/driver, N2 and G12B DTS | Related-board source; N2 fan, supplies, OPPs and trip policy are not AM6B wiring or limits |
| **HKUB** Hardkernel U-Boot `7d5876d36f4120034f1902b12d6799b147bec884` | [W400 config header][hk-header], G12B CPU header, thermal commands and register definitions | Comparative implementation, not installed Ugoos loader attribution or permission to run commands |
| **BUB** BayLibre U-Boot `5a63778feeab46b31fa4a9fa96834cd424dcfc71` | Historical branch linked by [W400 docs][w400]; G12A precursor evidence | Complete retrieved tree has **zero G12B paths**; documented `g12b_w400_v1_defconfig` is absent at this revision. Do not claim recipe reproducibility |
| [Beelink community repository][beelink] | Firmware-container and Android customization leads | Not a kernel/U-Boot source release; low priority for this sensor/config question |

W400 documentation points to a 2018 Amlogic Buildroot archive for bootloader
components. The archive was not fetched or inspected in this pass. A build recipe
using that archive does not establish open source for every included firmware
component. [GT-King U-Boot documentation][gtking] explicitly distinguishes older
SDK sources detecting 2 GiB from newer firmware detecting 4 GiB: same SoC alone
is insufficient to transfer DDR setup. Keep existing Ugoos boot firmware initially.

### Configuration-to-code trace

| Question | Evidence | Consequence |
| --- | --- | --- |
| Which sensor driver? | HK `CONFIG_AMLOGIC_TEMP_SENSOR=y` / `AMLOGIC_GX_TEMP_SENSOR=y` lead through `drivers/amlogic/thermal/Makefile` to `meson_tsensor.o`; its DT match includes `amlogic, r1p1-tsensor`. C22 requests D22 `CONFIG_AMLOGIC_AMLOGIC_THERMAL=y`; D22 Makefile links `meson_tsensor.o` into `amlogic-thermal` | “GX” in an option name does not exclude G12B. Follow Makefile and compatible, not spelling |
| Same name means same path? | C22 config also lists `CONFIG_AMLOGIC_THERMAL=y`. S uses that name for `amlogic_thermal.o`, whose G12 CPU/DDR compatibles differ from vendor `r1p1-tsensor` | Merely finding `AMLOGIC_THERMAL=y` in both inputs does not establish identical driver binding |
| Why absent from upstream defconfig text? | S `AMLOGIC_THERMAL` defaults to `ARCH_MESON`, depends on OF/ARCH_MESON/MESON_SM; retained resolved baseline has `CONFIG_AMLOGIC_THERMAL=y` and `MESON_SM=y` | Defconfig omission is not disabled support. Compare resolved configurations and dependency/default logic |
| Timed shutdown fallback? | C22 requests `CONFIG_THERMAL_EMERGENCY_POWEROFF_DELAY_MS=200`; retained S baseline resolves to **0**. S thermal core passes it to `__hw_protection_trigger`; nonpositive delay suppresses the delayed forced-action work | Real configuration-policy delta for `.82`. Zero does not remove orderly shutdown; 200 ms is a vendor choice, not an approved safe deadline or independent hardware watchdog |
| Cooling support? | HK/C22 request `CPU_THERMAL`, `DEVFREQ_THERMAL` and multiple governors; they also request vendor GPU/core cooling. S baseline includes standard CPU/devfreq cooling | Compile-time availability is not active governor, cooling map, CPU policy or actuator. Do not import N2 fan or vendor core-off policy |
| CPU frequency / PWM? | C22 selects vendor `AMLOGIC_MESON_CPUFREQ`, `AMLOGIC_PWM_MESON`, `AMLOGIC_PWM_REGULATOR`; `CPUFREQ_DT` and upstream `PWM_MESON` are unset. S baseline has `CPUFREQ_DT=y`, `REGULATOR_PWM=y`, `PWM_MESON=m` | Map required behavior to standard drivers. Names and module availability do not supply rail topology or safe transition values |
| Reset support? | C22 requests `AMLOGIC_RESET_MESON=y` while upstream `RESET_MESON` is unset; D22 sensor asks for named `ts_rst`, but inspected G12B sensor nodes contain no reset specifiers | Enabling a reset-controller option does not create a consumer binding or establish that external reset is required. Sensor CFG_REG1 reset bits are a distinct mechanism |

Retained baseline config SHA-256:
`c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`.
It is the earlier built project baseline, not the board's running config or a new
configuration selection. The existing isolated board candidate removes CPU
OPP/supply links and cooling maps; enabling symbols alone cannot restore cooling.

## Thermal contract: what comparison actually changes

### G12B code activation, not just a matching function name

Prior `.82` research identified G12B cases inside code guarded by
`CONFIG_AML_MESON_G12A`, but left complete activation unproven. HKUB now supplies
a concrete **W400 source-selection chain**:

1. `board/amlogic/defconfigs/g12b_w400_v1_defconfig` selects
   `TARGET_MESON_G12B` and `G12B_W400_V1`.
2. Board Kconfig selects `SYS_SOC="g12b"` and config name `g12b_w400_v1`.
3. That config header includes `<asm/arch/cpu.h>` and defines `CONFIG_CMD_CPU_TEMP`.
4. [G12B CPU header][hk-cpu] defines **`CONFIG_AML_MESON_G12A`**; common Makefile
   selects `cmd_cpu_temp.o`, whose guard enables `R1P1_TSENSOR_MODE`.

This resolves the apparent family-name contradiction at source level. No U-Boot
build, generated config or installed-loader match is claimed. The thermal command
and secure-register-header blobs are **identical** to those retained from another
Hardkernel revision in prior `.82` research; that corroboration is not independent
hardware validation.

### Calibration and startup

[HKUB thermal command][hk-temp] uses bit 7 as calibrated/valid, bits 3:2 for the
two-sensor case, and G12B producer cases `0x88`, `0x89`, `0x8b`. It corroborates
sign/magnitude arithmetic and the Linux constants. It does not settle standalone
DDR-version validation, all silicon revisions or accuracy. Its consumer checks
CPU-side version before reading both sensors. Preserve the existing distinction
between observed implementation and a complete calibration specification.

The read path writes CFG_REG1=`0x62b` and TS clock=`0x130`, waits 5 ms, then
collects range-filtered samples. It is **not a passive read command**; trim paths
also invoke calibration services. None was run. Its averaging can divide by zero
if every sample is rejected, another reason to extract facts rather than import
implementation wholesale.

D22 clears CFG_REG1 reset bits 12/11, requests 500 kHz and waits 5 ms after enable.
The older HK sensor implementation does not contain those same rate/wait/reset
steps. Repeated vendor values are useful clues, not universal contracts.
Both **S and D22** describe a read-only TS divider and a gate without parent-rate
propagation. A D22 `clk_set_rate(500000)` request alone does not prove divider
programming or achieved rate. Do not conflate this local xtal-derived path with
all `.81` MPLL/VPU handover questions.

For scale only: interpreting HKUB's `0x130` with S's divider model and described
24 MHz xtal gives divider field 48, divisor 49, framework rate **489796 Hz**,
not exactly 500000 Hz. This is conditional source arithmetic, **not a measurement
or hardware divider specification**. Resolve model/firmware applicability before
selecting clock changes or a startup deadline.

### Protection

Vendor code programs high-temperature reset/IRQ thresholds; S sensor driver does
not. Existing `.82` diagnostics already show vendor OR-based programming can
preserve old threshold bits. Neither copying that code nor choosing a nonzero
Linux forced-shutdown delay establishes independent fail-safe protection.

The prior manufacturer-document summary supplies channel/reset/filter-lock field
leads, not complete lock timing or unit-specific accuracy. Preserve its document
identity, page references and restrictions; do not substitute a copied 110/115°C
constant for a qualified trip policy.

## Next implementation boundary

**Recommendation for `.82`: design/test a G12-only channel-selection correction
on top of the exact existing lifecycle candidate.** This is a proposal, not an
implemented or boot-qualified patch.

S currently uses channel mask `GENMASK(1, 0)` inside its enable mask. Prior S922X
register documentation describes channel field bits **2:0**, selected value 3;
HKUB's full `0x62b` write also leaves bit 2 clear. With inherited bit 2 set, S's
masked update produces selector **7**, not 3. This is a concrete inherited-state
problem, not a request to reverse engineer every startup register first.

- Files: `drivers/thermal/amlogic_thermal.c` match data/enable helper and existing
  private native thermal fixture; preserve portable patch ordering.
- Keep mask and programmed value separate. Simply changing the shared enable
  constant from `GENMASK(1,0)` to `GENMASK(2,0)` would **set** all three bits and
  is wrong. Scope new field behavior to justified G12 match data; preserve A1/T7
  behavior unless independently justified. Define disable semantics explicitly.
- Before implementation, add baseline-failing CPU/DDR checks for all eight
  inherited selector values, unrelated-bit preservation, enable/unwind and resume
  behavior; retain existing lifecycle/shared-clock tests and separate suspend-error
  RED cases. Source arithmetic in this pass is not native RED/GREEN evidence.
- No calibration-predicate, voltage, rate, reset, trip, polling, protection-policy
  or bootloader change bundled into this correction. Do not rewrite entire vendor
  sensor driver or repeat completed lifecycle fixes.
- Review exact patch/test/build scope under existing `.82` authority rules before
  coding or starting a VM. Fresh build/schema/regression evidence is required;
  no historical execution allowance is inherited.

Separately, `.82` must select a justified forced-shutdown policy and resolve
readiness/protection/PM questions. `.80` continues shared rail evidence;
`.81/.79` retain genuinely handover-dependent work. Those remain final acceptance
requirements, not claims that this bounded software correction cannot be written.

## Verification and continuation

Private evidence: `.pi/runs/linux-ugoos-am6b-drd.88/`. `source-manifest.json`
contains 35 source files with immutable revisions, Git blobs and SHA-256; new raw
fetches match tree/directory blob identities, reused text matches retained
manifests, and S copies match local Git objects. Complete BUB/HKUB trees and scoped
HK subtrees were checked for truncation. `S-resolved.config` matches its retained
hash. `comparison-checks.json` records source/config assertions and explicitly
synthetic channel/divider arithmetic. No compiler, board or native test ran here.

The source map is bounded, not an exhaustive survey of all G12B projects or an
endorsement of external scripts. Research stops here with a concrete next patch
boundary. Existing Beads remain owners; no duplicate qualification tree or lowered
hardware acceptance was created. README links this report so private milestones
and already-resolved questions need not be rediscovered next session.

[hk-config]: https://raw.githubusercontent.com/hardkernel/linux/0e658067af67835a625e41e289effc4ee390d62f/arch/arm64/configs/odroidg12_defconfig
[hk-header]: https://raw.githubusercontent.com/hardkernel/u-boot/7d5876d36f4120034f1902b12d6799b147bec884/board/amlogic/configs/g12b_w400_v1.h
[hk-cpu]: https://raw.githubusercontent.com/hardkernel/u-boot/7d5876d36f4120034f1902b12d6799b147bec884/arch/arm/include/asm/arch-g12b/cpu.h
[hk-temp]: https://raw.githubusercontent.com/hardkernel/u-boot/7d5876d36f4120034f1902b12d6799b147bec884/common/cmd_cpu_temp.c
[w400]: https://docs.u-boot-project.org/en/latest/board/amlogic/w400.html
[gtking]: https://docs.u-boot-project.org/en/stable/board/amlogic/beelink-gtking.html
[beelink]: https://github.com/murziksasha/beelink_gt_king
