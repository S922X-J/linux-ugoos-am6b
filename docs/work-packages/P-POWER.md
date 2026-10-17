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
**No rail, OPP, clock-rate or provider correction is selected.** Neither source
voltage envelope is established safe for this unit; even their common 1 GHz
entries differ. Retaining source unchanged pending qualification is not an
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
and decisions. Kernel, tests, patch series, config and gitlink remain unchanged.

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
table presence. This does **not** prove matching vendor driver semantics:
`drd.80` must inspect the selected K22/D22 regulator/PWM/cpufreq implementation
and recipe selection before claiming that correspondence. Vendor
`max-duty-cycle` is not a property to copy into the S binding.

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
  `meson_pwm_apply()`. `drd.80` must qualify applicability and add an exact failing
  regression before any proposed fix. No observed failure or generic fix claimed.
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
applicable regulator/PWM/OPP bindings. It resolves electrical limits and initial
OPPs before choosing properties or any error-path fix.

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
