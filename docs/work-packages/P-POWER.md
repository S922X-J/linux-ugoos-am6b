# P-POWER — Regulators, clocks and DVFS

**Inventory owner:** `linux-ugoos-am6b-drd.26` · **Date:** 2026-10-17.
**Qualification/build:** `drd.80` (rails/CPU), `drd.81` (shared clocks/providers).
**Runtime acceptance:** `drd.27`, coordinated with P-THERM `drd.28/.29`.

Contract: [packet rules](../non-dolby-work-packages.md#packet-rules),
[acceptance](../non-dolby-acceptance.md), [platform evidence](../platform-evidence.md),
[B-FACTS](B-FACTS.md), [B-STABLE](B-STABLE.md), [P-ID](P-ID.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.26/P-POWER/` (E below).

## Decision and closure boundary

Reuse upstream regulator, PWM, OPP, cpufreq, clock and power-domain interfaces.
**No rail, OPP, requested clock-rate or shared-provider correction is selected.**
A narrow [PWM error-propagation correction](#pwm-clock-error-software-checkpoint)
is now integrated; it does not enable regulators or DVFS. Neither source voltage
envelope is established safe for this unit; even their common 1 GHz entries differ. Retaining source unchanged pending qualification is not an
approved no-change implementation.

The user selected: **“Split exact follow-ups; close .26 inventory only, then .24.”**
Accordingly, `drd.26` closes only on verified source/DT inventory, exact unresolved
scope and blocking handoff. `drd.80` and `drd.81` retain qualification,
implementation-or-justified-no-change, focused tests and pinned build/schema
requirements. Both directly block baseline `ocs.5`, power runtime `drd.27` and
final acceptance `drd.7`. No requirement is removed, no hardware result is
upgraded, and no reverse runtime prerequisite is added to offline analysis.

The original inventory changed this report and its package-map entry; later
checkpoints update this report. Private checks and Beads preserve exact evidence
and decisions. The later PWM checkpoint adds one portable driver patch and test
material; config, board activation and kernel gitlink remain unchanged.

## Source, stack and rights ledger

| Input | Exact identity and meaning |
| --- | --- |
| S | Linux v7.2.11 `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; selected stable, not refreshed here |
| U | Historical v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; earlier comparison, not silently retargeted |
| D22 | common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`; retained AM6B/W400/CoreELEC DTS sources, checked against Git blob IDs |
| K22 / C22 | linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878` / CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`; source-selection context from platform report, not reproduced binaries |
| R22 | Retained 2026-10-16 `drd.1-platform/evidence/live-detail.txt`; live-DT declarations and cached policy limits, not measured rails or transitions |
| Isolated AM6B+ candidate | S plus portable patch SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d` |
| Candidate DTB / config | SHA-256 `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc` / `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |
| Original AM6 comparison DTB | SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c`; retained B-STABLE artifact, not AM6B+ enablement |

`E/source-manifest.json` pins 21 S and six D22 files by revision, Git blob and
SHA-256. `E/inputs.json` freezes reused metadata, candidate inventory, patch,
DTB and config. No new network or target collection occurred. D22 capture
wrappers are removed only when the normalized bytes match their retained tree
blob; all S copies match immutable local Git objects.

S regulator/cpufreq/OPP code retains its per-file GPL notices; Meson PWM is
`GPL-2.0 OR BSD-3-Clause`; compared board DTS files carry `(GPL-2.0+ OR MIT)`.
PWM binding carries `GPL-2.0`. No vendor code or binary is imported. Driver/source
licenses do not grant loader/firmware distribution rights. No new external
firmware payload is selected; applicable loader/secure-firmware contract remains
with its owner. Raw calibration, credentials and unique identifiers stay private.
Historical V evidence remains in the matrix; its complete transition policy and
all board-supported clock variants are not resolved by this bounded comparison.

## PWM transfer: same API shape, different electrical claims

| Dimension | S AM6/W400 | D22/R22 AM6B description |
| --- | --- | --- |
| A53 / A73 control | AO-CD channel 1 / AB channel 0 | AO-CD channel 1 / AB channel 0 |
| Period | 1250 ns = 800000 Hz | 1500 ns = 2000000/3 Hz |
| Declared voltage bounds | 721000–1022000 µV | 680000–1040000 µV |
| Transfer encoding | Continuous `pwm-dutycycle-range = <100 0>`, default unit 100 | 37 discrete `(µV, percent)` rows, 10000 µV spacing, 0–100% inverse duty |
| Polarity cell | 0, normal PWM polarity | 0, normal PWM polarity |
| Handover flags | boot-on and always-on | D22 CPU regulators declare always-on; waveform/handover unmeasured |

Inverse voltage-to-duty mapping is **not** the PWM polarity flag. S
`pwm_regulator_set_voltage()` rounds the voltage fraction to an integer duty
unit; `pwm_set_relative_duty_cycle()` then rounds to nanoseconds. At the first
S OPP, A53 requests 731000 µV → 97% → 1213 ns, A73 requests 771000 µV →
83% → 1038 ns. These are modeled commands before Meson clock/counter
quantization, not output measurements or exact resulting voltages.

R22's 770000 µV and 820000 µV rows instead encode 76% and 62%, respectively,
at 1500 ns. All 37 rows match both D22 regulator tables. Upstream already
supports standard `voltage-table`; no vendor driver transplant is justified by
table presence. The [pinned vendor-driver audit](../vendor-power-driver-audit.md)
now traces selected K22/D22/C22 implementation and recipe context: initial-selector
inference, clock/count quantization, stepping and failure semantics differ.
Driver-semantic parity is not established. Vendor `max-duty-cycle` has no consumer
in the inspected regulator/PWM-core/provider bodies and is not a property to copy
into the S binding.

Important source effects:

- `drivers/regulator/pwm-regulator.c:pwm_regulator_probe` acquires PWM, sets any
  enable GPIO, calls `pwm_adjust_config()`, applies boot-on handling, then
  registers the regulator. Boot-on is not “leave firmware untouched”.
- `drivers/pwm/core.c:pwm_adjust_config` rescales duty when period changes,
  complements duty when polarity changes, and supplies zero duty for an unknown
  zero-period state. Preserved ratio is not proof of preserved analog voltage.
- `include/linux/pwm.h:pwm_get_state` returns cached requested state after an
  apply; it is not independent waveform readback. Meson additionally rounds
  source clock and integer high/low counts.
- `drivers/pwm/pwm-meson.c:meson_pwm_enable` logs a failed `clk_set_rate()` but
  continues programming; its void return cannot propagate that error to
  `meson_pwm_apply()`. This describes unmodified S; the later
  [PWM checkpoint](#pwm-clock-error-software-checkpoint) observes the failure with
  native CCF/PWM tests and integrates the narrow correction. No physical clock
  failure or electrical safety is established.
- The isolated candidate contains no fixed/PWM board regulators or CPU supplies,
  has all PWM controllers disabled and no CPU OPP-v2 links. Thus these regulator
  declarations are comparison evidence, not active candidate properties.

Actual regulator identity, feedback network, polarity, tolerance, ripple,
frequency dependence, ramp/settle bounds and firmware initial state remain
unresolved. MP1652/MP1653 comments do not establish populated parts. No “safe”
intersection or lower-frequency fallback is selected from inconsistent tables.

## Complete retained CPU OPP comparison

All values below are **DT descriptions**, not qualified operating points.
`—` means absent from this inspected table, not unsupported hardware.
A53 uses S `VDDCPU_B` / R22 `vddcpu0`; A73 uses S `VDDCPU_A` / R22 `vddcpu1`.

| Frequency (Hz) | S A53 (µV) | R22 A53 (µV) | S A73 (µV) | R22 A73 (µV) |
| --- | --- | --- | --- | --- |
| 500000000 | — | 770000 | — | 790000 |
| 666666666 | — | 770000 | — | 790000 |
| 1000000000 | 731000 | 770000 | 771000 | 820000 |
| 1200000000 | 731000 | 770000 | 771000 | 820000 |
| 1398000000 | 761000 | 800000 | 791000 | 830000 |
| 1512000000 | 791000 | 840000 | 821000 | 870000 |
| 1608000000 | 831000 | 880000 | 861000 | 910000 |
| 1704000000 | 861000 | 910000 | 891000 | 940000 |
| 1800000000 | — | 1020000 | 981000 | 830000 |
| 1896000000 | 981000 | — | — | — |
| 1908000000 | — | — | 1022000 | 860000 |
| 1992000000 | 1001000 | — | — | — |
| 2016000000 | — | — | — | 910000 |
| 2100000000 | — | — | — | 960000 |
| 2208000000 | — | — | — | 1030000 |

**Nonmonotonic A73 pair:** 1704 MHz / 940000 µV → 1800 MHz / 830000 µV.
D22 W400 supplies the former; `coreelec_g12b_common.dtsi` adds the latter, and
retained live DT agrees. This is not grounds to silently “repair” the vendor
table. Source selection, transition ordering, applicability and physical limits
need qualification. S `cpufreq-dt` converts kHz to Hz for `dev_pm_opp_set_rate()`;
OPP core orders regulator/clock operations by transition direction. A downward
voltage step on an upward frequency transition needs explicit review, not an
assumption that every table is monotonic or a claim of observed instability.
The [vendor-driver audit](../vendor-power-driver-audit.md#a73-inversions-are-not-normalized-by-the-driver)
finds seven inversion pairs across all rows. D22 v1 steps voltage selectors but
still orders by frequency direction; it does not normalize these inversions.
Its tolerance fallback and failure paths are not safety contracts to import.
Source mechanisms are now traced; intended electrical limits remain unresolved.

Retained policies report `arm-big-little`, CPUs 0–1 / 2–5, limits 500000–1800000
and 500000–2208000 **kHz**. Policy limits do not establish any completed
transition, actual clock accuracy or sustained load. Candidate CPU OPP isolation
also means passive CPU cooling cannot be restored by guessing a supply table;
`drd.80` coordinates actual cooling bindings/registration with P-THERM.

## USB-rail ownership follow-up — `drd.80`

User authorized read-only inspection of the existing CoreELEC reference unit.
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.80/USB-rails/`, including
`live/{target-lines.json,dt-topology.json,pinctrl-analysis.json}`. Identity checked
as UGOOS AM6B, CoreELEC, Linux 5.15.196. No GPIO line request/value operation,
register/debugfs/SMC access, role/power change, reboot or physical attachment.
This finishes a bounded evidence pass, **not `.80` qualification or closure**.

| Pin / boundary | Fresh observation and matching source | Limit |
| --- | --- | --- |
| GPIOA_8 | Vendor main-provider offset58: no GPIO consumer, v2 flags4 (`INPUT`). USB2 PHY driver is bound; live DT retains A_8 declaration, which matching V/D22 V2 driver does not consume | **Input flag is not hardware direction readback**, as explained below. Initial loader owner/state, mux and pulls remain unknown |
| GPIOH_8 | Vendor main-provider offset25: no GPIO consumer, flags4. Live VCC_5V fixed regulator is bound, but has no GPIO or `pinctrl-0`; boot/always-on and 70000µs delay remain declarations | Does not establish pin release, measured voltage, permanent-on rail or safe disable |
| GPIOAO_7 | AO-provider offset7: consumer `ffe09080.usb3phy`, flags9 (`USED\|OUTPUT`), active-low flag clear. Live DT provider and bound `amlogic-new-usb3-v2` driver agree | Driver ownership/output request established; current output value, switch wiring and backfeed protection not measured |
| USB topology | Hub `1a40:0101` at `1-1`, storage `0781:5567` at `1-1.3`, both 480Mbit/s; separate SuperSpeed root hub reports 5000Mbit/s | No external SuperSpeed device, physical connector mapping or rail-current measurement. Hub descriptor power flags and four downstream ports are declarations, not electrical topology |

**Correction to initial live-read shorthand:** D22
`drivers/gpio/pinctrl/pinctrl-meson.c:742–755` registers direction-input/output
callbacks but **no `get_direction`**. K22 `drivers/gpio/gpiolib.c:756–766`
initializes `FLAG_IS_OUT` from callback availability when readback is absent;
`drivers/gpio/gpiolib-cdev.c:2023–2105` exports descriptor direction/bias flags.
Thus “unclaimed inputs” meant framework metadata, not verified physical inputs.
A_8/H_8 may retain firmware state unknown to this interface. No GPIO request was
made to refresh it. Missing line names also match D22's disabled name-assignment
block. The legacy line-info ioctl returned EINVAL; v2 succeeded. Installed
configuration was not recovered, so the precise legacy rejection cause is open.

Live DT supplies no selected A_8/H_8 pull configuration. A_8's `pdm_din0_a`
group remains unreferenced, with no parent phandle or matching PDM consumer;
AO_7's JTAG group is referenced only by disabled `/jtag`. These facts exclude
those **declared active DT paths**, not firmware muxing or every possible writer.
K22 `drivers/regulator/fixed.c` uses empty normal fixed-voltage ops and optional
GPIO acquisition; the GPIO-less VCC_5V node is not a rail readback mechanism.

Comparative Hardkernel W400 source at
`7d5876d36f4120034f1902b12d6799b147bec884` narrows intended behavior but is not
matched Ugoos firmware. Its SCP `pwr_ctrl.c` releases H_8 output-enable for 5V on
and enables output for off; the off path does **not** explicitly clear the output
latch. This agrees with D22's “Output disable= Enable VCC5V” comment, not measured
AM6B+ behavior. Its loader USB callback selects **H_6**, so it cannot establish
A_8/AO_7 ownership. The historical V BL301 manager's `enable_system_power` setting
is sent through a sysfs-triggered SCPI handler, not argument parsing alone; no
current invocation or matching R22 firmware policy is established.

The primary [Silergy SY6280/SY6280A Rev1.0E datasheet](https://www.silergy.com/download/downloadFile?id=4369&type=product&ftype=note)
specifies active-high EN,
programmable ISET current limit, reverse blocking **after disable**, and
**no automatic output discharge for SY6280A**. The mainline part comment belongs
to A_8, not AO_7. Neither fitted part, ISET resistor, orientation, EN pulls,
bypass paths nor actual connector branches are established. Component protection
must not be promoted to board-wide backfeed safety.
[Ugoos's family USB FAQ](https://ugoos.com/usb-interface-tips-and-policy) supports
retaining OTG/PM investigation, but supplies no pin-level electrical contract.

**Remaining gate:** attributable A_8 initial hardware state and switch connection,
H_8 shared-rail control/loads, AO_7 topology and current/backfeed/discharge limits.
Metadata cannot resolve these. Matching board/loader evidence or a separately
bounded electrical investigation is required; no blind toggles or switching of
reference USB storage. Searches found comparison sources, not an attributable
AM6B+ schematic or matching initial-power implementation. No absence-of-hardware
claim, speculative candidate change, build exemption or dropped requirement follows.
`.24` retains USB candidate/port/role work; all broader `.80` obligations remain.

## Surviving shared-clock and power-provider effects

`drd.81` owns these candidate-specific effects. Source paths refer to S and the
hash-bound P-ID candidate, not only the original AM6/W400 description.

| Boundary | Confirmed static behavior | Unresolved qualification |
| --- | --- | --- |
| HHI power-controller assignments | Six entries: `VPU_0_SEL ← FCLK_DIV3`, `VPU_0 = 666666666 Hz`, `VPU ← VPU_0`, `VAPB_0_SEL ← FCLK_DIV4`, `VAPB_0 = 250000000 Hz`, `VAPB_SEL ← VAPB_0` | Actual firmware parents/rates/pipelines and safe transition; requests are not measured frequencies |
| Pre-probe defaults | `platform_probe()` calls `of_clk_set_defaults()` before driver probe; parents run before rates. Some setter failures log and continue | A failed later probe does not undo or disprove prior effects; final mux selection precedes branch rate requests |
| MPLL0–3 initialization | G12B omits G12A top-level init sequence, but shared MPLL registration still writes `0x40000033` to `HHI_MPLL_CNTL2/4/6/8`, enables fractional operation and clears spread-spectrum enable with these descriptors | Initial registers, shared consumers and allowed transitions; no same-value/no-effect assumption |
| Unused-clock cleanup | Root/orphan disable/unprepare uses software counts and exemptions. VPU/VAPB gates already have `CLK_IGNORE_UNUSED`; MPLL output gates do not | A leaf exemption is not blanket ancestor protection; firmware-only users may lack Linux counts |
| Shared core clocks | Critical `clk81` can select MPLL1/2 or FCLK_DIV3/4 and supplies essential peripheral gates; CPU/AO/reset/IRQ/thermal consumers survive | Removing providers or assignments globally can affect more than disabled media |
| Firmware-active VPU | `meson_ee_pwrc_init_domain()` enables clocks and sets `GENPD_FLAG_ALWAYS_ON`; comment warns about disabling an unattached active pipeline | Ownership/initial state, probe failures and handover policy |
| Shutdown | `meson_ee_pwrc_shutdown()` directly powers off active domains with state callbacks, including VPU/NNA/ISP; it does not consult `ALWAYS_ON`. Sleep/memory/isolation and clock operations follow. ETH lacks that callback | Shutdown policy with P-PM/D-MODE; disabled consumer nodes do not prove firmware domains are off |

Removing only assigned clocks leaves MPLL writes, provider enables, cleanup and
shutdown unresolved. Blind provider disable or `clk_ignore_unused` /
`pd_ignore_unused` workaround is not selected. A no-change conclusion needs an
applicable initial-state/shared-consumer contract plus build/test evidence.

## Shared-provider continuation — `drd.81`

**2026-10-17 offline checkpoint; qualification remains open.** Private evidence:
`.pi/runs/linux-ugoos-am6b-drd.81/P-POWER/` (E81), containing 25 immutable S
source copies, input hashes, `check-provider.py`, `static-check.json` and the
state/error ledger in `README.md`. No kernel, patch, config or gitlink changed.
The retained 502-node inventory and candidate DTB/config hashes above still apply;
this is a deeper source interpretation, not a newly built successor inventory.

### Initialization and assignment are separate effect boundaries

`drivers/clk/meson/meson-clkc-utils.c:29–57` registers every non-null clock in the
selected G12B table before publishing its provider. CCF invokes each `.init`
before resolving its parent and establishing critical-clock references
(`drivers/clk/clk.c:3958–4060`). The four MPLL initialization sequences therefore
remain even with no enabled audio/display client. Their helper checks regmap
acquisition, but does not propagate initialization write errors; success is not
verified hardware state (`clk-mpll.c:127–155`, `parm.h:30–42`).

**Additional initialization effects:** registered GP0 and HIFI PLL DCOs use
`meson_clk_pll_init()`, assert reset, write six CNTL1–6 constants and release
reset. Neither selected descriptor has `CLK_MESON_PLL_NOINIT_ENABLED`, so its
already-enabled bypass does not apply. HIFI's round-closest flag is unrelated.
See `g12a.c:397–451,537–592,4825–4826` and `clk-pll.c:310–340`.
GP0/HIFI can feed VPU/display paths; disabling Linux consumers is not permission
to disturb firmware use. These sequences also discard write errors. They extend
the original MPLL finding, not prove a glitch occurred. SYS/SYS1 have no such
initialization table; critical registration can still enable them. PCIe uses
regmap-only `.init`, not its later enable-time PLL sequence.

The six power-controller assignments execute only after clocks become resolvable,
through `platform_probe()` before domain attachment and driver probe. Exact order:
VPU_0_SEL parent, VPU final parent, VAPB_0_SEL parent, VAPB final parent, then
VPU_0 rate and VAPB_0 rate. Zero slots skip setters. Lookup/parse/allocation errors
can abort after earlier changes; parent/rate **setter** failures log and continue.
No transaction restores earlier assignments (`clk-conf.c:15–196`,
`drivers/base/platform.c:1413–1448`). A later probe failure is not an unchanged
clock tree; retry may reapply defaults. Requests remain 666666666/250000000 Hz,
not measured rates or approved limits.

### Shared-consumer and cleanup map

| Surviving boundary | Source-bound ancestry and protection | Remaining limit |
| --- | --- | --- |
| `clk81` | Read-only parent mux admits xtal, FCLK_DIV7, MPLL1, MPLL2, FCLK_DIV4, FCLK_DIV3, FCLK_DIV5; critical enable recursively counts its **selected** ancestors | Does not protect all possible parents, undo earlier MPLL init or establish actual selection |
| CPUs | Six DT declarations select CPU_CLK (A53) or CPUB_CLK (A73). G12B paths use SYS1/SYS respectively or dynamic xtal/FCLK_DIV2/FCLK_DIV3 paths. SYS/SYS1 DCO and FCLK_DIV2/3 are critical | Missing OPP/supply links do not eliminate provider registration effects; no DVFS transition qualified |
| AO and console | AO `mpeg-clk` input is `clk81`; AO peripheral gates, including UART, directly use that input. Selected UART obtains enabled pclk/xtal/baud handles | AO's separate read-only clk81 mux also admits RTC-derived input; do not conflate it with every AO gate. Firmware RTC/CEC users remain unknown |
| Reset, IRQ, buses | Main reset and GIC/GPIO-IRQ DT nodes have no explicit clock properties. HHI describes reset/GIC/DDR/bus gates under `clk81`, with `CLK_IGNORE_UNUSED` | Absence of DT clock edges is not absence of physical dependence or firmware users |
| Thermal | Both available sensors declare CLKID_TS, whose read-only divider uses xtal; thermal driver prepares/enables that gate | Not an MPLL path; divider state/calibration and cooling qualification remain P-THERM |
| VPU/VAPB | Branch gates retain `CLK_IGNORE_UNUSED`; firmware-on VPU initialization takes VPU/VAPB references | Leaf ignore flag alone does not acquire ancestor references. Firmware-off branch takes none |

Evidence: `g12a.c:207–325,856–917,1068–1414,2522–2579,2808–2929,3093–3235,
4154–4184,4398–4486`; `g12a-aoclk.c:41–69,294–322`;
`meson_uart.c:665–684`; selected reset/thermal sources in E81.
`static-check.json` preserves all 12 available DT nodes with `clocks` properties,
including both provider inputs and six CPU declarations—not 12 proven active
hardware consumers or a complete firmware consumer list.

Late clock cleanup visits children first, then each node's software counts and
ignore flag. Roots and orphans both participate. Critical references protect their
selected ancestor chain; an ignored child with no counts does not prevent another
ancestor from being gated (`clk.c:1445–1558`). Thus “all MPLLs will be disabled”
and “critical clk81 protects all MPLLs” are both unsupported. Firmware ownership,
selected parents and actual counts are needed; no ignore-unused workaround chosen.

### Domain states, normal cleanup, errors and shutdown

G12A-compatible power provider on G12B registers VPU, ETH, NNA and ISP. Only VPU
has the expected 11 resets and two clocks. Its state predicate reads sleep bit8;
NNA/ISP use masks16–17/18–19. **Any set masked bit is classified OFF**, including
partial two-bit states. Memory, isolation, reset and clock state are not checked;
`regmap_read()` errors are ignored. ETH has no predicate and initializes software
OFF without measuring or switching its memory state (`meson-ee-pwrc.c:85–125,
238–288,349–356,431–495`). Driver descriptors do not prove all IP is usable on S922X.

| Entry/state | Source behavior | Qualification gap |
| --- | --- | --- |
| VPU sleep-clear at init | Prepare/enable both clocks; set `GENPD_FLAG_ALWAYS_ON`; initialize genpd ON | Does not validate pipeline state or undo preceding assignments/PLL writes |
| VPU sleep-set at init | Initialize OFF, without clock enable or ALWAYS_ON | Inconsistent memory/isolation/clock state can remain unrecognized |
| NNA/ISP sleep-clear | Initialize ON without VPU's clock accounting/ALWAYS_ON | Firmware users lack a declared handover policy |
| Normal cleanup | With selected `CONFIG_PM_GENERIC_DOMAINS_OF=y`, initially-on domains receive `stay_on`; provider registration installs sync-state handling, which clears it and attempts normal power-off. Late unused-domain work also queues power-off | Exact sync/probe timing matters. ALWAYS_ON still protects VPU through normal genpd guards; NNA/ISP may become eligible after sync, even before shutdown |
| Power-on callback | Clear sleep, wait20µs; clear memory masks, wait20µs; assert reset; clear isolation; deassert reset; prepare/enable clocks | Register errors ignored. Reset/clock errors return after earlier writes, without whole-domain rollback |
| Power-off callback | Set sleep, wait20µs; set memory masks, wait20µs; set isolation; if clocks exist wait20ms then disable/unprepare | No reset assertion or checked register results; returns success. Clock decrement need not gate hardware if another reference remains |
| Init/provider failure | No driver-side removal of earlier initialized genpds or balancing of a successful VPU enable after later failure | Managed clock-handle release is not disable/unprepare. Bulk-enable failure unwinds its own references, not prior domain writes |
| Bound-driver shutdown | Directly call OFF for sleep-clear VPU/NNA/ISP; skip ETH | Bypasses ALWAYS_ON, `stay_on`, consumer/subdomain guards and genpd accounting. Failed probe is distinct: platform shutdown dispatch requires bound driver |

Evidence: `meson-ee-pwrc.c:359–575`; `drivers/pmdomain/core.c:950–1088,
1365–1387,2375–2459,2750–2846,3684–3702`; `clk-devres.c:240–276`;
`clk-bulk.c:178–248`. E81 distinguishes attempted effects from observed results.
No injected failure, register measurement, actual domain transition or damage is
claimed. These paths require focused C/state/failure tests before any fix; source
string/order assertions alone cannot qualify them.

### Candidate disposition and next boundary

**Retain candidate solely as unqualified evidence.** Neither a board-local
correction nor safe no-change is selected. Deleting assignments cannot resolve
PLL initialization, missing firmware references, sync-state cleanup or shutdown.
Blind shared-provider disable, guessed rates and blanket ignore flags remain out.

Required handover contract must bind the installed loader context and candidate
entry state, not current vendor runtime alone: all affected PLL/divider/mux/gate
states and consumers (including firmware-only display/AO paths); domain
sleep/memory/isolation/reset consistency; ownership transfer; permitted transitions,
error recovery and shutdown policy. [Retained P-LOADER evidence](P-ID.md#offline-disposition-and-explicit-follow-on-ownership)
associates the `0.5.4n` payload with three stored copies, but does not establish
these clock/domain entry fields. Its approved scope excludes mandatory exact
source/build ancestry, every internal stage/version and complete package
reconstruction; this checkpoint does not reinstate them. Console-dependent
qualification remains with `drd.79`. A comparable W400 implementation or version
string alone cannot supply the missing contract. Unknowns are not implicit OFF.

Next source-only work may resolve fields from attributable retained evidence;
otherwise separately scope a bounded pre-baseline diagnostic with exact
unit/loader/rootfs/source, lawful payloads, measurement uncertainty, effects,
limits, stop conditions and recovery/rollback **before approval**. No raw register,
SMC/debugfs, board, firmware acquisition/execution, VM or build authority is added.
Then review exact smallest correction/files and failing state tests; approved pinned
build/schema/target-DTB checks, original AM6 regression and refreshed combined
inventory remain mandatory even for no-change. `.81` keeps direct blockers on
`ocs.5`, `drd.27` and `drd.7`; PM/display owners retain `.36/.37` and `.61/.62`.
No inventory-only closure or reverse dependency on baseline boot is introduced.

## Vendor-side handover audit — `drd.81`

**2026-10-17 source-only continuation; qualification still open.** Evidence:
`E81/vendor-audit/{README.md,source-manifest.json,inputs.json,static-check.json}`.
Twenty-seven source/config/recipe copies are bound to D22, K22 or C22 Git blobs
and SHA-256. Public source retrieval only: no firmware acquisition, target
connection, register/SMC/debugfs access, VM/build or kernel change. Source notices
remain intact; no vendor implementation or binary is imported into the project.

C22's retained Amlogic-no config requests vendor G12A clocks, VPU and dynamic VPU
adjustment; it disables upstream `COMMON_CLK_G12A` and `MESON_EE_PM_DOMAINS`.
The recipe copies D22 into K22. These select the comparison path, not attest the
running binary or prove every package transformation. Cached live DT names
`amlogic,g12b-clkc`; it does not reveal clock parents, rates or reference counts.

### PLL settings and shared consumers

The [D22 clock provider][d22-clock] selects `g12b_hw_onecell_data` and registers
all its non-null entries through `meson_eeclkc_probe()`. Like S, G12B omits the
G12A-wide `HHI_MPLL_CNTL0` initialization but retains individual PLL initialization.
K22 calls clock `.init` before critical references are established.

| Boundary | Pinned vendor behavior | Meaning for candidate |
| --- | --- | --- |
| MPLL0–3 | Write `0x40000033` to CNTL2/4/6/8, set fractional enable bit30 and clear spread-spectrum bit29 in CNTL1/3/5/7. Initialization does not select `n2`/`sdm` coefficients. Output gates have neither critical nor ignore-unused flags | Same initialization intent as S, not evidence inherited values match or writes are harmless. No fixed MPLL frequency can be inferred |
| GP0 | Same six CNTL1–6 constants as S; helper asserts reset, writes sequence, releases reset | Already enabled is not an initialization bypass. No GP0 rate or lock outcome established |
| HIFI | Nine writes: CNTL0 `0x08010496`, `0x38010496`; CNTL1–6 `0x00010e56`, `0`, `0x6a285c00`, `0x65771290`, `0x39272000`, `0x56540000`; CNTL0 `0x18010496`, inside helper reset sequence | **Not S's sequence:** S initializes six CNTL1–6 registers and writes CNTL1=0. Vendor declares 19-bit fraction versus S's 17-bit descriptor. Difference requires consumer/state qualification, not copying constants or claiming silicon defect |
| Init exemption | Vendor `CLK_MESON_PLL_IGNORE_INIT` can skip PLL init, but selected GP0/HIFI descriptors do not request it | Generic RTOS/CPU comment is not evidence these PLLs are protected or an RTOS is active on this unit |
| `clk81` / AO | Critical `clk81` admits MPLL1/2 and fixed-clock parents; EE DDR/reset/GIC/UART gates descend from it. AO gates take `mpeg-clk` and use ignore-unused | Selected ancestry matters. A gate name or exemption does not establish all firmware consumers or protect all alternate MPLLs |
| Display ancestry | VPU branches can select MPLL1/GP0; VCLK parents additionally include HIFI. VPU/VAPB branch gates use ignore-unused; vendor VPU driver requests clock references | Linux-disabled media does not imply firmware-off hardware; references depend on actual successful binding and calls |

Source anchors: `drivers/clk/meson/g12a.c:1226–1288,1446–1524,1953–2226,
2447–2571,2896–3052,5165–5241,5549–5660,6660–6692`;
`clk-pll.c:549–572`; `clk-mpll.c:134–157`; `meson-eeclk.c:17–68`;
`g12a-aoclk.c:40–71`; K22 `drivers/clk/clk.c:3707–3712,3787–3810`.
K22 unused cleanup also traverses children before roots/orphans and checks counts,
ignore flags and provider sync-state handling (`clk.c:1330–1451`). D22 G12B
provider declares no sync-state callback. Neither vendor source nor retained
loader metadata supplies an actual active-consumer/refcount inventory.

### G12B VPU handover and shutdown differ from S

The AM6B include chain reaches D22 `mesong12b.dtsi:373–394`: enabled
`amlogic, vpu-g12b`, level8, and five handles—VAPB, interrupt gate, VPU branch0,
branch1 and final mux. [Vendor VPU][d22-vpu] selects `vpu_data_g12b`, whose
power callbacks directly use AO/HHI/reset registers, not the newer secure-domain
provider. That provider has no G12A/G12B compatible; its other-SoC NNA/ISP tables
cannot settle S922X ownership or physical capability.

| Phase | Vendor source behavior | Limit / comparison |
| --- | --- | --- |
| Initial-state test | Read final VPU mux bit31, then selected branch gate bit24 or bit8. Enabled means skip `vpu_power_init()` | Unlike S's sleep-bit predicate; neither checks complete sleep/memory/isolation/reset consistency |
| Probe clocks | Regardless of that test, enable VAPB/interrupt clock, request final VPU parent branch0 and enable VPU; then request configured VPU level | Not an untouched-firmware path. Parent selection can precede rate correction; errors are not consistently propagated |
| VPU rate | Level8 targets **666666667 Hz**, nominal FCLK_DIV3. Adjustment outside ±100000 Hz uses branch1 at default rate, switches there, changes branch0 rate, switches back | Source tolerance is driver policy, not approved hardware tolerance. Nominally matches S's 666666666 Hz request, not a measured result or transition-safety proof |
| VAPB rate | DTS provides `vapb_clk`, not `vapb_clk0/1`; driver fallback enables final VAPB handle without requesting rate/parent | Inspected path does **not** establish vendor VAPB=250 MHz or justify S's assignment |
| Conditional power init | If original selected gate was off: clear sleep, power memories, assert/release resets, remove isolation. G12B has no module-init table; `mem_pd_init_off()` is empty | Gate-only test can miss inconsistent domain states. Already-on path still receives earlier clock operations |
| Suspend/resume | G12B enters `chip_type >= VPU_CHIP_SC2` because SC2 enum is zero. Requests VPU25 MHz and later saved level. VAPB helper nominally targets50 MHz/restoration but rejects missing branch handles first | Caller ignores VAPB error; source does not prove VAPB reached50 MHz. PM behavior is not a permitted-transition contract |
| Shutdown | G12B `gp_pll_valid=0`, so VPU-disable branch is skipped; interrupt clock is disabled if acquired. This callback does not power off domain or disable VAPB | Material difference from S's direct VPU/NNA/ISP power-off. Other drivers/firmware may act; this is not a whole-system shutdown trace |

Source anchors: `vpu.c:81–138,2485–2526,2855–2856,2931–3059`;
`vpu_clk.c:265–298,332–430`; `vpu_power.c:18–34,52–184`;
`vpu_ctrl.h:18–21,50–53,77–92,123–136`; `vpu.h:14–41`;
`drivers/power/sec_power_domain.c:960–1061`. Clock API rates are derived software
values, not independent frequency measurements. No reported source error is
claimed to have occurred on this board; no PM/shutdown experiment was performed.

### Remaining facts and one bounded diagnostic proposal

Retained loader evidence still establishes **stored** `0.5.4n` payload association,
not selected/executed loader or clock/domain entry state. Saved `preboot` text
references `init_display`; saved display settings and comparable W400 calls to
VPU/VPP/HDMI initialization make a display owner plausible, not observed active.
Comparator: retained Hardkernel `7d5876d36f4120034f1902b12d6799b147bec884`,
`board/amlogic/g12b_w400_v1/g12b_w400_v1.c:685–693`, hash-checked against
P-LOADER's source manifest; **not installed Ugoos attribution**.
A current Linux clock summary would be **after** provider/consumer mutations and
cannot substitute for entry evidence. No extra firmware-stage reconstruction
requirement is introduced.

**Recommended next action:** when verified console or accepted equivalent becomes
available, have `drd.79` scope **one VPU/VAPB pre-kernel handover observation** with
`ocs.4` readiness. This is a conditional measurement specification, **not an
executable procedure or approval**; operational preparation remains parked under
`.79` while only SSH access is available.

- Bind exact private unit identity, stored-loader association and separately
  evidenced selected path, image/DT/config/rootfs hashes, plus observer identity.
  Observe after final loader clock/display actions and before kernel effects.
  A loader-prompt snapshot is insufficient unless intervening effects are resolved.
- Fixed requested fields: VPU/VAPB selected branches, parents, dividers and gates;
  their selected supplying PLL enable/reset/lock and rate inputs; VPU sleep,
  memory-power, isolation and reset state; display activity/owner acknowledgment
  if an attributable interface exposes it. Record each field's validity, read
  error, order and uncertainty; unavailable fields remain unknown.
- Bound to **one observation set**, no retry, sweep, toggle or candidate boot;
  no secure-content access, persistent writes, script fallthrough or shutdown
  test. No observer implementation, address allowlist or hardware read-safety
  contract is yet established. Those, duration/output caps and all boot/observer
  effects must be fixed before requesting execution approval—do not invent them.
- Stop before any effect on missing interface safety, identity/path mismatch,
  unavailable recovery or scope drift. Require explicit abort/return path,
  original-media protection and verified return checks beyond SSH. No automatic
  default boot/recovery route. If Linux instrumentation is required, seek explicit
  pre-baseline sequencing and separately scoped implementation/effect children.

Expected discriminator: establish whether a powered/display-active path and its
selected clock ancestry are present, absent, inconsistent or unobservable at
handover. A successful observation could narrow VPU/VAPB retention/order choices;
**it cannot prove safe transitions, all MPLL consumers, NNA/ISP policy or shutdown**.
Those contracts, focused failure tests and approved build/schema/combined inventory
remain open. Keep `.81` and direct `ocs.5`/`.27`/`.7` blockers; no inventory-only
closure, new reverse baseline dependency, workaround or safe no-change selected.

[d22-clock]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/clk/meson/g12a.c
[d22-vpu]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/media/common/vpu/vpu.c

## Other rails and full capability scope

[B-FACTS F3/F4](B-FACTS.md#f3--rails-pwm-transfer-and-initial-opps) retains the
complete source rail graph. `drd.80` owns its qualification, including:

- 12 V input, VDDAO 3.3/1.8 V, VCC 3.3/1.8/5 V, FLASH 1.8 V and vendor
  VDDQ/VDDIO descriptions. Names and fixed constants are not measured topology.
- S GPIOH_8 VCC5V control versus absent vendor/live control; shared loads,
  polarity, startup/shutdown and current/backfeed bounds remain unresolved.
- Vendor AO TEST_N/cell 15 VCC3V3 control cannot be copied into S's 0–14 AO
  provider. No guessed substitute or dummy supply.
- USB AO_7 versus S wrong main-provider GPIOZ_7 and GPIOA_8 branch controls:
  `drd.24` owns physical ports/provider correction; `drd.80` owns shared rail
  contract. Independent regulator probe can drive GPIO before USB use.
- SD supplies with `drd.20`; eMMC with `drd.22`; radio LPO/rails and audio clocks
  with existing shared owners. No shutdown of another active consumer.

Full supported peripheral clocks, both CPU clusters' transitions, startup,
thermal throttling and supported PM restoration remain required. This comparison
does not enumerate every board-supported peripheral rate or legacy policy.
Unknown cases remain with `drd.80/.81` and subsystem owners, not implicit exclusions.

## Exact implementation/build and runtime handoff

`drd.80` binds independent `meson-g12b-ugoos-am6b-plus.dts`, W400/S922X/common
comparisons, `drivers/regulator/{pwm-regulator,fixed,core}.c`,
`drivers/pwm/{pwm-meson,core}.c`, `include/linux/pwm.h`,
`drivers/cpufreq/{cpufreq-dt,cpufreq-dt-platdev}.c`, `drivers/opp/core.c` and
applicable regulator/PWM/OPP bindings. Electrical limits and initial OPPs remain
prerequisites for selecting power properties. The separately scoped PWM API
error-propagation correction below changes no rail/OPP selection.

`drd.81` binds the independent board/common/G12B DTS, `drivers/base/platform.c`,
`drivers/clk/{clk.c,clk-conf.c,meson/g12a.c,meson/clk-mpll.c,meson/meson-clkc-utils.c}`,
`drivers/pmdomain/amlogic/meson-ee-pwrc.c` and selected AO/reset provider paths
needed for shared-consumer mapping. It qualifies on/off, assignment, initialization,
cleanup, failure and shutdown states before selecting any correction.

Both preserve standard ABI and attributable portable patches against S. No
local-only gitlink advance. `tests/test-am6b-dts.py` retains its original isolated
fixture; add a distinct qualified candidate fixture, not deleted isolation checks.
Before implementation, freeze exact source/files and focused failing/repeatable
checks. Then approved case-sensitive pinned build, relevant binding and target-DTB
validation, original AM6 regression, Image/modules evidence and refreshed combined
static-effect inventory. No-change still needs those selected-feature checks.

Runtime `drd.27` retains instrumented voltage/frequency transitions and stability;
P-THERM supplies calibration/cooling safety before load. Before effects, freeze:
unit/power supply, rail test points and safe attachment, probe uncertainty and
waveform method, actual-frequency method (not policy target alone), each transition
and dwell/load bound, thermal/voltage/ripple/overshoot limits, stop conditions,
recovery/rollback and matched vendor/mainline expectations. No numeric tolerance,
load duration or overclock authority is invented here. Missing fixtures block
acceptance. PM/display/shared-clock regressions remain with their runtime owners.

## Verification and limits

From project root:

```sh
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.26/P-POWER/check-power.py
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.81/P-POWER/check-provider.py
PATH=/nix/store/52xxmh7wpswd3dwzvzpy6xng4rcacqg3-dtc-1.7.2/bin:$PATH \
python3 -I -B tests/test-am6b-dts.py \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/build-evidence/meson-g12b-ugoos-am6b-plus.dtb \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/closeout/candidate-source
```

Expected/actual source check: **PASS** for 27 immutable blobs, frozen inputs,
16 S and 22 R22 OPPs, both 37-row voltage tables, period/frequency units,
inverse-duty rounding, negative controls for wrong units/direction/monotonicity,
candidate regulator/CPU-OPP isolation and surviving provider assignments.
`E/numeric-evidence.json` retains complete derived tables. Assertions model source
arithmetic; they do not execute C or reproduce analog behavior. No TDD claim for
a production change: none was made.

The `.81` provider check additionally passes 25 pinned source blobs, frozen
candidate inputs, six compiled assignments, four MPLL descriptors, GP0/HIFI
initialization, critical ancestry/cleanup and domain source-order/lifetime
assertions, plus all 12 available DT clock-declaration nodes. This verifies the
static report, not executed C error handling, firmware ownership or safe handover.

Existing compiled-property checks use retained P-ID DTB and reconstructed source;
no new compilation/schema result is claimed. B-STABLE/P-ID builds remain their
historical evidence, not qualification of full power support. `E/README.md` and
`E/final-checks.txt` retain final commands, review and dependency verification.
No board/VM action, probe, firmware load, rail/frequency measurement or fresh
build occurred. Unresolved physical and firmware-state facts remain blocking
work in `drd.80/.81`, not conclusions drawn from schema or source constants.

## PWM clock-error software checkpoint

**2026-10-20, `drd.80`: scoped software validation and tracked integration.**
Broader `.80` and thermal `.82` remain open. Fresh authority `linux-ugoos-am6b-0je`
covered one offline production-validation session and this local integration;
its VM allowance is consumed. No board access, deployment or power enablement.

The second entry in `patches/linux/series`,
`0002-pwm-meson-propagate-clock-errors.patch`, changes only
`drivers/pwm/pwm-meson.c`: `meson_pwm_enable()` returns the exact `clk_set_rate()`
error before locking/writing PWM registers; both apply callers return it. Success
and ordinary disable behavior remain unchanged. This covers normal enable and
legacy inverted-disable; G12's hardware-polarity disable path is distinguished.
No CCF/PWM-core, regulator, DTS, requested rate, OPP or thermal correction is added.

- Patch SHA-256: `3c9f2f7e777c1828a04728e0f287dcde01119bd73a262460e6c3b77cc81431a7`.
- Corrected driver SHA-256: `0e333c9deec7a87bc959e05c9b47178678e40524f0b42ea8de91c89f003398e2`.
- Base: pinned S plus unchanged board patch `5accc63b…`; gitlink stays S.
- [Frozen native fixture and reproduction boundary](../../tests/kernel/README.md).

| Evidence | Observed result and limit |
| --- | --- |
| Native test-first regression | Four PWM veto cases produced 16 intended baseline failures before correction; same fixture then passed all ten PWM cases and 40 retained thermal cases. Real CCF/PWM APIs, synthetic clock and RAM MMIO; not physical probe/rail proof |
| Exact production source | All 94,874 pinned Git entries compared with retained inventory; board patch changes three paths, PWM patch one. Thermal driver restored to pure S; no test hooks or private thermal/HDMI fixes in production |
| Affected incremental build | Pinned ARM64 defconfig, Image, modules and both DTBs succeeded; actual PWM and thermal compilation/link steps recorded. Not a clean rebuild or complete historical provenance for every intermediate object |
| Artifact regression | 1,659 artifacts: config, both DTBs and 1,654 unaffected modules byte-identical to prior thermal cache. PWM module changed; Image changed from removing private thermal fixes |
| Fresh schema | PWM, fixed/PWM regulator, OPP, thermal and board binding checks; checked DTBs, direct validation and compiled-property checks passed with no build/schema diagnostics. Original AM6 DTB unchanged |
| Patch/test integration | Exact zero-fuzz/offset series application, unchanged reviewed C/fixture, checkpatch zero errors/warnings (`--no-tree --no-signoff`; no DCO assertion) |
| Operational bounds | One 138.59-second session, 106,602,496-byte guest growth (<512 MiB), minimum guest free 5,958,852,608 bytes (>5 GiB). Container/VM stopped, no OOM or teardown errors; context/profile preserved |

Production `CONFIG_PWM_MESON=m`: the correction is in `pwm-meson.ko`, **not built
into Image**. New Image SHA-256 is
`dab1b5cc0570d05efd73b3335447a47e7ae0e3605026e30bd922478d490baf56`;
PWM module is `dce37499d485bd1bb7fbd8ef972ca9e7f5136267180dc8e1a95c5cc64cd91873`.
Config remains `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`;
AM6B+/AM6 DTB hashes remain those in the source ledger above. No board PWM node,
CPU supply or OPP was activated. Existing shared-provider effects remain unresolved.

**Cache provenance changed deliberately.** Named private production cache
`/workspace/drd.82/g12-validation-01/{production-linux,production-out}` now holds
S + board + PWM, not `.82`'s four-thermal-fix candidate. Pure S thermal source
SHA-256 is `d52830cdfe8250131a4fdd1a54774aa471c78fb4a8d529716f4f6c340c602b12`.
The historical file named `source-original.json` actually describes S + board +
two earlier thermal fixes; it must not be treated as pristine S. New expected
production inventory replaces that thermal entry and adds PWM correction.
Retained native tree's 16-entry overlay, historical Images/archives and prior
PWM/thermal packet verifiers remained unchanged. Historical thermal evidence is
not evidence that those fixes remain in the current production cache.

Private packet:
`.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-production-integration/`.
It retains frozen inputs, source proof, exact commands, toolchain/config, fresh
artifact hashes, changed Image/module payloads, schema/DTB evidence and teardown.
Unchanged modules are retained in the prior archive and freshly hash-verified;
they are not duplicated in the new export. `verify.py` is read-only.

Independent controller discovery/fresh verification confirmed two stop-boundary
bugs before execution: killing only the Docker client did not cancel guest work,
and diagnostics were checked after subsequent phases. Focused tests reproduced
both; immediate failed-path container stop and immediate phase gates passed all
22 controller/export checks. No runtime retry or repair was needed. These are
sampled resource checks, not filesystem quotas.

Remaining `.80` requirements are unchanged: attributable rail/transfer/initial
state, vendor nonmonotonic OPP pair, safe full transition and cooling contract,
physical waveform/voltage stability and shared-consumer qualification. Native
error handling and successful compilation do not satisfy those gates or `.82`'s
calibration/protection/PM acceptance. No success closure of either task follows.
