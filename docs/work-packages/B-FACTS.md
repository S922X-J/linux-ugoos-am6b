# B-FACTS — baseline board and electrical safety

**Work:** `linux-ugoos-am6b-drd.10` · **Date:** 2026-10-16
**Disposition:** offline inventory complete; current B-STABLE image/DTB **rejected
as a boot candidate**. No electrical limits or hardware capabilities accepted.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Inputs:
[B-STABLE](B-STABLE.md), [platform](../platform-evidence.md),
[peripheral](../peripheral-evidence.md),
[installation identity](../delivered-software-22.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.10/B-FACTS/`.

## Decision and boundary

Reuse existing drivers; **no kernel, DTS, binding, configuration, source pin or
public interface changes** in this packet. The smallest defensible outcome is
an explicit rejection with source-resolved hazards and named resolution owners,
not guessed voltages or a superficially conservative boot configuration.
Disabling an unsafe consumer is a future candidate change, not something done
here. Missing hardware facts prevent acceptance; they do not remove parity scope.

Only `drd.9`, `drd.10` and their cited artifacts were recovered. No other Bead or
prior transcript was read. No board connection, measurement, register/memory read,
firmware acquisition/load, service change, VM start, new kernel build or deployment
occurred. Local inspection of the retained source and build archive supplies the
checks below. Historical collection authority and B-STABLE's VM approval do not
carry forward.

## Exact evidence identities and limits

| Input | Identity / meaning |
| --- | --- |
| S, selected stable | v7.2.11, `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; tree `f485a526dbd9650749eb6c88b10d725cca615da2`; empty patch stack |
| U, historical comparison | v7.2, `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; never retargeted |
| S source | Official stable URL and reachability evidence in B-STABLE; this packet performs no fetch |
| S target DTB | `amlogic/meson-g12b-ugoos-am6.dtb`, SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c` |
| S resolved config | ARM64 defconfig, SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |
| S build evidence | B-STABLE's two matching clean builds, 1,658 artifact/config hashes, binding/DTB/direct-schema checks; exact GCC/Nix/tool identities remain in that report |
| R22 historical observation | CoreELEC 22.0-Piers_rc1, Linux 5.15.196; selected metadata collected 2026-10-16, **not re-observed here** |
| C22 / K22 / D22 | CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`; linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878`; common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| R22 artifact hashes | [18-entry manifest](../delivered-software-22.sha256); installed boot DT and live FDT differ; neither proves selected loader input or its transformations |
| Physical fixture | No PCB revision/markings, regulator part verification, rail/waveform measurement, selected-loader identity or serial electrical survey supplied in recovered evidence |

Private `source-manifest.json` pins inspected S files by Git blob and SHA-256;
`inputs.sha256` pins reused reports/raw evidence. `nodes.json` retains all 565
nodes of the hash-verified S DTB. `consumers.tsv` lists all 141 compatible,
reservation and GPIO-provider entries, including disabled nodes. Availability
means own and ancestor status allow it; it does **not** assert actual driver
binding, probe order or successful operation. Non-compatible PHY, memory, thermal
maps and pinctrl dependencies remain visible in the full tree and ledger below.

The complete six-file AM6 include chain is byte-unchanged from U at S:
`meson-g12b-ugoos-am6.dts` → `meson-g12b-w400.dtsi` →
`meson-g12b.dtsi` / `meson-g12b-s922x.dtsi` → `meson-g12.dtsi` →
`meson-g12-common.dtsi` (under `arch/arm64/boot/dts/amlogic/`).
S922X also includes G12B. The DTB is byte-identical to the historical build;
refresh repaired none of these board-description conflicts.

## Facts resolved in source; physical gates still open

### F1 — board, loader and console

R22 reports model `UGOOS AM6B`, compatible `amlogic, g12b`, DT ID
`g12b_AM6b_b4g`; S reports `Ugoos AM6`, `ugoos,am6`, `amlogic,s922x`,
`amlogic,g12b`. Neither identifies PCB revision, installed regulator variants or
actual RAM population. D22's AM6B 4g → AM6B 2g → AM6 2g → W400 inheritance is a
candidate source correspondence, not a reproduced selected DT.

**Gate:** P-ID (`drd.15`) must bind PCB/SoC evidence, exact image/DT bytes,
loader/version and fixup behavior to the intended unit. Do not invent an AM6B
compatible/filename yet. `ocs.4` retains serial connector voltage/pin/isolation,
backup/recovery and nonpersistent loader procedure; no duplicate recovery work.
S's `serial0:115200n8` and AO UART at `0xff803000` establish software settings,
not safe attachment. UART-A at `0xffd24000` is the separate Bluetooth path.

### F2 — CPU, DRAM and secure reservations

S describes two A53 and four A73 CPUs, PSCI SMC and literal 1 GiB memory. R22
reported CPUs `0-5`, memory `reg` size `0xed000000` = 3792 MiB,
`linux,usable-memory` `0xf5000000` = 3920 MiB, and MemTotal 3,873,504 KiB.
The descriptions differ by 128 MiB; MemTotal is 9,504 KiB below the `reg` size.
These arithmetic differences do not identify omitted memory or allocation policy.

| Reservation | S description, half-open range | Conflict / required resolution |
| --- | --- | --- |
| BL31 | `[0x05000000, 0x05300000)`, 3 MiB, `no-map` | D22 AM6 override requests 3 MiB; R22 secmon requests 4 MiB with allocation range `[0x05000000, 0x05400000)` and `no-map` |
| BL32 | `[0x05300000, 0x07300000)`, 32 MiB, `no-map` | S's two ranges are adjacent, not overlapping. The alternate R22 secmon interval intersects S's BL32 label by 1 MiB but lies within their combined reservation. This does not prove BL32 presence, size or compatibility |
| Default CMA | Dynamic reusable 256 MiB, 4 MiB alignment | No fixed base; not another secure carveout and not necessarily subtracted from MemTotal like `no-map` |
| R22 fixed descriptions | DMC monitor `[0,0x80000)`; defendkey `[0x04e00000,0x04f00000)`; iotrace `[0x04f00000,0x05000000)`; ramoops `[0x07400000,0x07500000)` | Not reserved by S's explicit fixed ranges; determine whether installed firmware requires them before reuse, rather than copying vendor nodes |
| R22 media pools | Codec CMA 432 MiB; heap-fb/gfx 272/88; ion/galcore 64/16; ISP/VDIN1 84/20; meson-fb 8 MiB with allocation window | Partial prior collection, not complete allocation accounting. Zero-sized/dynamic pools, consumers and loader changes remain unresolved; never sum these as disjoint physical allocations |

**Gate:** P-MEM (`drd.16`) must explain every required firmware reservation,
selected-DT transformation and usable-memory layer, with non-overlap assertions
on the eventual candidate. No arbitrary 4 GiB fixup, literal 1 GiB fallback,
secure-memory probe/dump or copied vendor pool is approved. Preserve secure
contents as inaccessible; use attributable loader/firmware documentation and
sanitized DT/serial accounting under later authority. Six-CPU source support and
non-overlap of S's two ranges do not establish safe memory use.

### F3 — rails, PWM transfer and initial OPPs

S's rail graph is a software claim: 12 V → VDDAO_3V3 → VCC_3V3 →
VCC_1V8/FLASH_1V8; VDDAO_3V3 → VDDAO_1V8; 12 V → VCC_5V →
USB1_POW/USB_PWR_EN; both CPU PWM regulators name 12 V as supply.

- VCC_5V uses main-provider `GPIOH_8`, active-high/open-drain. D22 W400 instead
  comments out that GPIO and declares boot/always-on plus 70 ms startup delay.
  R22's collected VCC_5V node has no GPIO. Whether driving it low cuts a shared
  rail is unresolved, not made safe by leaving HDMI or USB unused.
- S VCC_3V3 has no enable GPIO and a `VDDCPU_B_EN` FIXME. D22 W400 specifies
  AO-provider `GPIO_TEST_N` and 70 ms startup delay; R22 records AO cell 15.
  S's AO provider has 15 lines (offsets 0–14). Do not copy vendor cell 15 into
  S or substitute a guessed pin. Main/always-on rail dependencies need evidence.
- Both S CPU regulators declare 721000–1022000 µV, period 1250 ns (800 kHz),
  inverse duty range 100→0; A53 uses AO-D and A73 uses PWM-A. R22 describes
  680000–1040000 µV, 1500 ns (~666.667 kHz), discrete voltage/duty tables.
  Part names MP1652/MP1653 in S comments are not verified population.
- S A53 OPPs span 1000–1992 MHz, A73 1000–1908 MHz. R22 spans 500–1800 and
  500–2208 MHz. Even the common 1000 MHz description differs: S requests
  731000/771000 µV (A53/A73), R22 770000/820000 µV. Choosing a lower frequency
  does not validate the transfer function or startup voltage.
- Config has `CPUFREQ_DT=y`, default `SCHEDUTIL=y`, `REGULATOR_PWM=y`,
  `PWM_MESON=m`. Module deferral is not a safety policy: later module loading
  can activate PWM and cpufreq. `pwm_regulator_probe()` calls
  `pwm_adjust_config()` and boot-on initialization before registration;
  `boot-on` does not mean untouched firmware state.

**Gate:** P-POWER (`drd.26`) must establish actual rail dependencies, polarity,
transfer curve, tolerance, ramp/settle bounds, loader handover and safe initial
frequency/voltage before a boot proposal. No measured conservative numeric
voltage/frequency/timing envelope exists here; **none is selected**. Source
limits remain comparison data only. P-THERM (`drd.28`) must establish calibrated
sensors, cooling and trip/stop limits before load. S thermal 85/95/110 °C CPU
and 85/110 °C DDR trips are not physical safety ratings. No overclocking.

### F4 — USB provider and probe-time GPIO effects

S W400 literally uses `<&gpio GPIOAO_7 GPIO_ACTIVE_HIGH>` for USB_PWR_EN.
S header defines `GPIOAO_7=7` and `GPIOZ_7=7`; compiled phandle resolves to
main bank `/soc/bus@ff600000/bus@34400/pinctrl@40/bank@40`, **GPIOZ_7**, not AO.
R22/D22 describe AO GPIOAO_7. Schema success cannot catch this in-range semantic
mistake. Correct symbolic translation, **if physical AO wiring is confirmed**,
would use `&gpio_ao GPIOAO_7`; that is not yet an approved patch.

`drivers/regulator/fixed.c:reg_fixed_voltage_probe()` requests its GPIO as
`GPIOD_OUT_HIGH` or `GPIOD_OUT_LOW` according to boot-on state. The inherited
USB regulators have no boot-on flag. Probe can therefore drive the wrong GPIO
before a USB device is attached or controller starts. Disabling only `&usb`,
omitting firmware, or leaving ports empty does not remove this effect. Any
future isolation must cover independent regulator nodes and shared consumers;
disabling a shared supply blindly can also break the board.

**Gate:** P-USB (`drd.24`) and P-POWER must resolve AO_7, main GPIOA_8 USB1_POW,
GPIOH_8 upstream rail, physical ports/roles and backfeed/power bounds. Keep the
current candidate rejected until correction/isolation is reviewed and built.
480 Mbit/s cached device evidence and a 5000 Mbit/s root hub do not establish
external SuperSpeed parity.

### F5 — SD, eMMC and symbolic translation

S removable SD uses main `GPIOC_6` offset 47, active-low; R22 uses its main
provider's offset 48, active-high. This resolves a source conflict, not polarity.
S declares both SD supplies as fixed VDDAO_3V3, 4-bit and 50 MHz maximum; that
cannot prove board voltage switching or safe timing. P-SD (`drd.20`) must bind
physical detect behavior, bias, supplies and safe boot-media mode before boot;
full insertion/removal/timing/I/O parity follows in `drd.21`.

S enables eMMC at 8-bit/100 MHz with BOOT_12 reset, VCC_3V3 and FLASH_1V8;
R22 declares HS200/200 MHz. Merely keeping eMMC unmounted does **not** prevent
host enumeration, reset, power or mode commands. P-ID must disable or obtain an
evidenced authorized baseline disposition for controller and pwrseq; P-EMMC
(`drd.22/.23`) retains full read-parity work. No eMMC writes/installers.

Translate each bank symbol against its own provider/header: S BOOT_12=37,
GPIOC_6=47, GPIOA_8=57, GPIOX_6=71, GPIOX_17=82, GPIOH_8=24.
D22 shifts several main-bank offsets; equal integers across trees are not pin
identity. Pwrseq registration can request reset GPIOs independently of MMC use;
consumer-only disabling needs a source/effect audit.

## Complete inherited-consumer disposition

**All currently available entries below block boot acceptance.** “Reuse” means
existing implementation, not safe hardware operation. P-ID owns the combined
minimal baseline and must resolve each group, including dependencies without a
`compatible`, before `ocs.5`; specialist owners supply facts. The full private
node inventory prevents an enabled-by-default block from being overlooked.
`m` drivers may autoload; absence of a userspace test is not isolation.

| Group / S nodes | Probe/use boundary and disposition owner |
| --- | --- |
| Board root, six CPUs, caches, CPU/GPU OPP tables, memory, BL31/BL32/CMA | F1–F3; P-ID/P-MEM/P-POWER. Memory/CPU initialization and CMA policy are boot effects, not optional peripheral tests |
| All eleven fixed/PWM regulator nodes; PWM AB/AO-CD/EF; `wifi32k` | F3/F4 and B-RADIO. Include orphan regulator probe, boot/always-on constraints, PWM pinmux, shared rail and LPO lifetime; no safe rail shutdown inferred |
| SDIO host, `wifi@1`, `sdio-pwrseq`; UART-A/Bluetooth | B-RADIO (`drd.11`) and R-WIFI/R-BT (`drd.39/.41`): inherited GPIOX_6 reset conflicts with R22 GPIOAO_10 power; LPO double-PWM vs 30518 ns single PWM unresolved. Wrong BCM43438 compatible, reset/wake and firmware rights unresolved. Baseline isolation must include pwrseq/clock/rail nodes, not only network drivers |
| SD host | F5; P-SD/P-ID; exact removable medium and approved effects required |
| eMMC host and `emmc-pwrseq` | F5; P-ID/P-POWER/P-EMMC. No internal mount/write; enumeration itself needs disposition |
| USB glue, DWC2/DWC3, both USB2 PHYs, USB3/PCIe PHY, USB supply nodes | F4; P-USB/P-POWER. Audit PHY registration/init and every independent supply, not host node alone |
| Ethernet MAC/MDIO, MDIO mux, external PHY at address 0 (no compatible), internal PHY at address 8 | P-ETH (`drd.18`) with P-ID/P-POWER: reset GPIOZ_15 active-low/open-drain, IRQ GPIOZ_14, 10/80 ms reset timing and 2 ns RGMII delay unverified. MDIO/PHY reset and negotiation are effects; enabled mux survives disabling MAC |
| AO UART console | F1; `ocs.4`/P-ID. Pinmux/console output plus physical attachment require gates |
| IR receiver and CEC-B; HDMI TX, VPU, CVBS/HDMI connectors | P-ID with P-IR/D-MODE/D-CEC. Unknown handset/keymap; pinmux, CEC signaling, HPD/DDC and display/5 V power are not passive. Inherited CVBS connector is not proof of supported physical composite output; investigate, do not silently exclude |
| Sound card, SPDIF DIT, TDM_B iface/output, FRDDR A/B/C, audio arbiter/clock, SPDIF A/B, TOHDMITX | B-AUDIO (`drd.12`) with P-ID: assigned PLL rates, clock/reset/DMA/output pins can change. HDMI/optical graph does not prove connector or analog topology; no ES8388 dummy-supply shortcut |
| GPU, VDEC, canvas, DDR PMU | P-ID/P-MEM/P-POWER with media owners: clocks/domains, DMA/reservations, optional firmware and performance-counter activity require isolation or explicit audited effects. No media launch or raw-memory/PMU probing here |
| CPU/DDR thermal sensors and zones/cooling maps | F3; P-THERM/P-POWER. Built-in driver configures sensors and uses secure calibration; preserve raw calibration privacy, do not disable cooling to evade missing facts |
| Efuse/NVMEM, secure monitor, AO secure syscon, PSCI | P-MEM/P-ID/P-PM (`drd.36`). Secure calls, shared-memory mapping, calibration/chip-info paths and possible user interfaces need effect/privacy review. DT `read-only` is not permission to expose efuse data; no secure-memory inspection |
| Watchdog, virtual RTC | P-ID/P-PM. Watchdog probe programs timebase/timeout, may inherit running watchdog; omitting its module cannot prove no reset. VRTC is not HYM8563: probe registers wake capability; suspend/resume can program wake time. No alarm/suspend/reboot inferred |
| Remaining core providers: buses, GIC/GPIO IRQ, both pinctrl/GPIO banks, reset, HHI/AO clock/syscon, power domains, timer, 24 MHz crystal, RNG, clock measurement | P-ID/P-POWER/P-MEM. Standard SoC reuse, but boot initialization/clock or domain changes, RNG use and exposed measurement interfaces require reviewed candidate policy; no blanket harmless-provider exemption |
| Explicitly disabled: simplefb CVBS/HDMI, PCIe, analog codec, PDM/TODDR/TDMIN/SPDIFIN, TDM_A/C and unused outputs, TOACODEC, CEC-A, AO-B/main B/C UART, all I²C, unused PWM pairs, SARADC, DSI/MIPI PHYs, NPU | Keep disabled in the candidate unless separately reviewed. This is source state, not measured electrical quiescence; loader fixups/firmware state can differ. No HYM8563, ES8388, power-key or LED board node exists in S. Their later required behavior remains with R-RTC/A-ANALOG/P-KEY/P-LED |

Remaining core providers are deliberately blocked pending review, not claimed
safe from incomplete driver analysis. No blanket driver audit or confirmed
physical absence is asserted. Non-DT kernel paths (cpufreq, firmware/SoC-info,
regulator late cleanup, module loading and rootfs policies) must join the exact
candidate's effect audit; DT enumeration alone cannot cover them.

## Selected files, rights and future implementation boundary

Only this report is added to tracked project files; historical evidence stays
unchanged. Private evidence/checks stay in the named run directory. No caller,
export, fixture, config or API change is required. Inspection scope includes:

- The six DTS/include files above; `include/dt-bindings/gpio/meson-g12a-gpio.h`.
- Probe-effect confirmation: `drivers/regulator/fixed.c`, `pwm-regulator.c`,
  `drivers/mmc/core/pwrseq_emmc.c`, `pwrseq_simple.c`,
  `drivers/rtc/rtc-meson-vrtc.c`, `drivers/watchdog/meson_gxbb_wdt.c`,
  `drivers/nvmem/meson-efuse.c`, `drivers/firmware/meson/meson_sm.c`.
- R22 selected metadata and D22 board-source captures cited by platform and
  peripheral reports. Prior metadata collection was selective; no new full
  live DT or private unit identifiers are introduced.

DTS sources retain `(GPL-2.0+ OR MIT)` notices and attribution; kernel driver
licenses remain per file. This report does not import vendor code, grant rights
to firmware/bootloaders or establish source-to-binary attestation. R-WIFI/R-BT
retain per-payload firmware/NVRAM/CLM/HCD license and ABI gates. RTC and ES8388
reuse does not require new external firmware under prior source audit, but
wiring, supplies and probe writes still block integration. Keep raw calibration,
unique IDs and credentials private. No payload copied or renamed.

No new deeper implementation is selected: existing P-ID, P-MEM, P-SD, P-USB,
P-POWER and P-THERM packages already own these bounded conflicts. No speculative
driver or duplicate recovery child is created. If their evidence establishes a
larger gap, create exact implementation/build children before coding and attach
terminal validations directly to `drd.7` as required by packet rules.

## Resolution and validation handoff

The [recorded dependency map](../non-dolby-work-packages.md#blocking-dependency-snapshot)
places B-FACTS, B-STABLE, P-ID, P-MEM, P-SD, P-USB, P-POWER, P-THERM and
`ocs.4` before boot `ocs.5`; `ocs.6` remains first board-integration pilot.
This packet does not modify/remove edges or recover other Beads' current state.
Offline inventory closure unlocks **investigation**, not a safe boot or waived
facts. Existing feature runtime leaves and `ocs.5` remain final-acceptance gates.

| Owner | Evidence required to discharge this packet's blocker |
| --- | --- |
| `drd.15` P-ID + `ocs.4` | Unit/PCB/loader/selected-DT correspondence; safe console/recovery; final status/provider/module/rootfs effect audit for every ledger group, including independently probing supply/pwrseq nodes |
| `drd.16` P-MEM | Full required secure/reserved range and loader-fixup accounting; explained RAM layers; no secure content reads |
| `drd.26` P-POWER + `drd.28` P-THERM | Attributable rail/transfer/timing/initial-OPP facts and calibrated cooling/stop bounds; observed metadata alone cannot pass |
| `drd.20` P-SD | Physical detect polarity and bias, supplies, boot timing and exact removable-media procedure |
| `drd.24` P-USB | Symbolic provider correction justified by wiring; power/backfeed and shared-rail disposition even when USB is isolated |
| `drd.11/.12/.38` | Shared radio/audio facts and RTC population/CLKOUT/supply/bias prerequisites; conditional time-read pilot unchanged |

Users may supply existing schematics, PCB photos/markings, loader documentation
or measurements with unit/revision, method, uncertainty and provenance. New
collection requires separate bounded authority; do not request ad hoc pin pokes,
rail loads or secure-memory access. Absence of this evidence is a blocker, not
permission to estimate. No runtime tolerances or acceptance modes are invented.

Before a future candidate is accepted: freeze source/patch/config/rootfs/DT and
loader identities; run focused provider/polarity/range/unit assertions, relevant
bindings and target-DTB/direct validation, then approved reproducible builds.
Review final flattened DT and built-in/module probe effects. Only then request
unit/media-specific boot authority through existing gates. Full parity tests
remain required after baseline isolation; passing a reduced boot configuration
cannot close feature validation.

## Checks, expected results and actual limitations

Commands run locally; private evidence retains exact checks and hashes:

```sh
python3 .pi/runs/linux-ugoos-am6b-drd.10/B-FACTS/inventory.py
python3 .pi/runs/linux-ugoos-am6b-drd.10/B-FACTS/check-facts.py
python3 .pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/verify-artifacts.py
```

- **Expected:** exact S source/config/DTB identities, complete node traversal,
  unchanged include chain, symbolic provider/polarity and range/unit checks;
  unsafe facts remain rejected rather than a green boot-safety result.
- **Actual:** local artifact extraction checks both DTB/config hashes; traversal
  covers 565 nodes and 141 inventory entries. USB main-bank offset 7, SD offset
  47/active-low, 1 GiB memory, six CPUs and S secure ranges are asserted. Tests
  intentionally confirm the defects, not approve their use.
- **Reused build evidence:** B-STABLE owns the two clean builds and schema runs.
  Fresh archive verification checks their retained artifacts; no new build or
  schema execution is claimed for this documentation-only, no-change packet.
- **Diagnostic limits:** installed host dtc 1.7.2 decoding emits five warnings
  (two `unit_address_vs_reg`, two `simple_bus_reg`, one
  `avoid_unnecessary_addr_size`). This is decoding, not B-STABLE's schema pass;
  warnings are retained, not silently treated as a clean validation. Initial
  inventory assertion used `bank@0`; source/decoded DT show `bank@40`; the
  checker was corrected, then passed. No source defect was changed.
- **Independent review:** boundary review returned no findings; structured output
  validates in private `review.json` (retained delegate reference
  `runtime:delegated-results/b759bdf6-262b-4def-9587-e1723018c96d/child-0.json`).
  Final project/diff gates are recorded in private `final-checks.txt`.
- **Not verified:** physical wiring/limits, exact loader transformations,
  complete live memory allocations, actual boot probe order and any hardware
  behavior. **Release/boot readiness remains rejected.**
