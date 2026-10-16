# B-RADIO — shared radio power, LPO and reset contract

**Work:** `linux-ugoos-am6b-drd.11` · **Date:** 2026-10-16
**Disposition:** source inventory complete; **integration remains blocked**.
No electrical timing, physical topology, radio capability or boot accepted.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Direct prerequisite:
[B-FACTS](B-FACTS.md). Evidence: [peripherals](../peripheral-evidence.md),
[historical radio audit](../rtc-radio-dependencies.md),
[retained stable builds](B-STABLE.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.11/B-RADIO/`.

## Decision and scope

Reuse MMC pwrseq, regulator/clock frameworks, `brcmfmac` and `hci_bcm` first.
**No kernel/DTS/binding/config/pin changes.** No speculative power/clock driver,
GPIO alias, copied vendor PWM channel or invented delay. This packet records
source semantics and the conditional consumer contract, not an implementable
board wiring description. Required physical facts remain missing.

Recovered only `bd show linux-ugoos-am6b-drd.10`, `bd show
linux-ugoos-am6b-drd.11` and referenced artifacts; no prior transcript or unrelated
Bead recovery. Local retained sources/artifacts only: no network collection,
board access/probe/write, radio startup/scan/HCI/rfkill, firmware acquisition/load,
service change, VM startup or deployment. Historical permissions do not transfer.

Tracked scope: this report and the package-map follow-up entry. Private assertions
and manifests live in the run directory. No callers, exports, production tests,
fixtures or configuration require changes. Downstream consumers are P-ID,
R-WIFI/R-BT, R-RTC, P-PM and B-REG; none may treat inventory closure as clearance.

## Evidence identities and rights

| Input | Exact identity and limit |
| --- | --- |
| S, selected stable | v7.2.11 `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`, tree `f485a526dbd9650749eb6c88b10d725cca615da2`, empty patch stack; no refresh/fetch here |
| U, historical upstream | v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; GPIO header checked equal to S; each inspected S file records equality/difference separately |
| D22, board/glue | common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| W22, SDIO caller | ap6xxx-aml `f0130717e2cdfc0d339a10e5b430ef15ee6b0c29`, `bcmdhd.101.10.591.x/dhd_gpio.c` |
| R22, retained observation | CoreELEC 22.0-Piers_rc1 / Linux 5.15.196, selected metadata collected 2026-10-16; not re-observed or binary-attested here |
| S config | ARM64 defconfig, SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |
| S target DTB | `amlogic/meson-g12b-ugoos-am6.dtb`, SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c`; still rejected for boot by B-FACTS |
| Physical fixtures | No verified PCB/module schematic, rail measurements, LPO waveform/accuracy/retention record, external RTC consumer inventory or calibrated instrument supplied |

Private `source-manifest.json` records 16 exact S files and seven cached D22/W22
source blobs. Vendor source bodies were checked against complete cached Git trees,
allowing only the collection helper's extra terminal newline. `inputs.sha256`
pins reports, selected observations, trees, config and DTB. Sources and observed
metadata establish software intent, not physical connectivity or measured limits.

Per-file source licenses/attribution remain unchanged: inspected DTS/header
notices include `(GPL-2.0+ OR MIT)`; pwrseq/clock drivers are GPL-2.0-only;
radio bindings use GPL-2.0 OR BSD-2-Clause. No vendor code imported. R-WIFI
(`drd.39`) owns exact Wi-Fi binary/NVRAM/CLM rights, ABI, module/antenna/calibration;
R-BT (`drd.41`) owns HCD rights/controller compatibility. Recipe GPL labels and
installed hashes grant no payload rights. No payload contents, raw calibration,
credentials or unique unit identifiers copied into this packet.

## Rail, pin and direction ledger

D22 main GPIO header includes virtual `GPIOV_0`; several offsets differ from S/U.
Always pair symbolic pin with its own provider; numeric equality is not identity.
R22 phandles 29/30 resolve to main/AO providers respectively, not global GPIO IDs.

| Signal / source evidence | D22 provider, offset → S/U symbolic mapping | Disposition |
| --- | --- | --- |
| Wi-Fi `power_on-gpios`, AM6 override and R22 | AO `GPIOAO_10`, 10 → `&gpio_ao GPIOAO_10`, 10 | D22 default push-pull on=high/off=low. Determine whether WL_REG_ON, actual shared supply switch or another function; name is not topology |
| Inherited W400 Wi-Fi enable/reset | Main `GPIOX_6`, 72 → `&gpio GPIOX_6`, 71 | D22 W400 power line is overridden by AM6 AO_10; S retains X_6 active-low `reset-gpios`. Different bank/pin, not polarity-only discrepancy; do not drive X_6 as a substitute |
| Wi-Fi OOB interrupt | Main `GPIOX_7`, 73 → 72 | Vendor configures input; DT GPIO flag high but separate `IRQF_TRIGGER_LOW`. Candidate standard `host-wake` IRQ requires verified wiring/level/bias and GPIO IRQ support; in-band SDIO IRQ is distinct |
| LPO PWM_E | Main `GPIOX_16`, 82 → 81 | D22 pinmux group `pwm_e`; S pinctrl maps same group to X_16. Actual module clock input, fanout and waveform unmeasured |
| BT vendor `reset-gpios` | Main `GPIOX_17`, 83 → 82 | D22 default off=low/on=high. S names it active-high `shutdown-gpios` (BT_REG_ON). Establish REG_ON versus BT_RST_N electrically; do not copy vendor property spelling |
| BT vendor `hostwake-gpios` | Main `GPIOX_19`, 85 → 84 | D22 drives **output high** in `bt_device_init()` and output in `host_wake_bt()`. Candidate **device-wakeup**, not host-wakeup IRQ. Physical polarity/bias unresolved |
| BT `btwakeup-gpios` | Absent from R22 node | D22 would configure input. No evidenced pin to assign a host-wakeup interrupt; absence does not prove unsupported wake |
| UART-A TX/RX/CTS/RTS | X_12/13/14/15, 78/79/80/81 → 77/78/79/80 | S pinctrl confirms symbols/directions; R22 groups include all four. `/serial@ffd24000`, not console UART-AO. Voltage and actual flow-control/baud behavior remain unverified |
| SDIO data0–3/clock/command | X_0–5; S pinctrl maps each explicitly | S host: 4-bit, 100 MHz maximum, `vmmc=VDDAO_3V3`, `vqmmc=VDDAO_1V8`; R22 describes 200 MHz. Neither rate nor rail constant is a physical rating |
| BT VBAT/VDDIO | No supplies in R22 BT node; S board BT node likewise omits them | Actual shared/separate rail graph unknown. Do not substitute dummy supplies or infer common VBAT from SDIO vmmc |
| HYM8563 CLKOUT | R22 address 0x51, output name `xin32k`, no phandle | Zero DT clock references is not proof of no external/non-DT consumer; RTC probe disables output |

Provider check: D22 `mesong12b.dtsi` describes AO range 16 and main range 85;
S `meson-g12-common.dtsi` describes AO 15 and main 86. **Additional source
conflict:** D22 header/live X_19 offset 85 lies beyond its source DTS main
`gpio-ranges` interval [0,85). This does not prove running driver rejection:
selected live provider range and vendor pinctrl implementation were not established
here. Preserve discrepancy for child qualification; never copy 85 into S (where
X_19 is 84). Source/provider checks are not a measured pin survey.

B-FACTS rail hazards still apply independently of radio: shared VDDAO/VCC rail
ownership, enable polarity, bootloader handover and voltage limits remain open.
No safe numerical electrical envelope selected.

## LPO and timing: descriptions are not equivalence

| Path | Exact source behavior | What remains unproved |
| --- | --- | --- |
| D22 dual PWM | Vendor EF channels 0/2; periods 30541/30500 ns, duty 15270/15250 ns, `times` 10/12. `pwm_double_channel_conf()` configures both, calls `pwm_set_times()` and enables both; comment describes two outputs using one GPIO | Repetition encoding, resultant waveform/jitter/accuracy, hardware rounding, consumer tolerance and PM retention. No weighted-average frequency asserted |
| S `pwm-clock` | One PWM specifier only; W400 channel 0, 30518 ns, declared 32768 Hz; driver sets half duty. Frequency check accepts integer floor/ceiling of 1e9/rate: 30517 or 30518 ns at 32768 Hz | D22 periods fail that check when declared as 32768 Hz. S Meson provider has two channels (0/1), not vendor channel 2; no repetition interface in this binding. Reported fixed rate is not measured pin frequency |
| W22 Amlogic SDIO on | `extern_wifi_set_enable(0)` → `mdelay(200)` → enable(1); hibernation branch adds another 200 ms and reinit. Off calls enable(0) | 200 ms is an **off interval**, not a post-on settling requirement or proven minimum board rating; actual compiled/running path not attested |
| D22 shared helper | `usb_power_control()` holds mutex; first user powers on, sleeps 200 ms, reinitializes SDIO; stores Wi-Fi/BT bits. Last user off powers down and sleeps 200 ms; some BT transitions wait even with peer present | A bit per class is not arbitrary client refcounting. Crucially, `extern_wifi_set_enable()` calls `set_wifi_power()` directly, bypassing that mutex/bitmask. Shared safety cannot be inferred from helper existence |
| D22 BT default | `bt_device_on(...,200,200)` calls off/on helpers. Delays depend on `CONFIG_AMLOGIC_RFKILL_INIT_SW_UNBLOCK`; recipe config enables it, running config unavailable. `CONTROL_POWER_EN_LINUX` is defined, compiling shared-power calls out of default helpers | Other power-event/exported-helper paths can call shared power; `power_down_disable` changes behavior. Neither universal 200/200 timing nor active shared arbitration proved |
| S pwrseq | Pre-on: acquire clock then assert reset. Post-on: deassert reset then optional `post-power-on-delay-ms`. Off: assert reset → optional `power-off-delay-us` using `usleep_range(n,2n)` → release clock | Off delay is before MMC host removes power, not measured supply-off duration. First probe assertion has no guaranteed 200 ms interval. No blind conversion to either delay property |
| S `hci_bcm` | On: enable VBAT/VDDIO, set LPO 32768, enable LPO/TXCO, set shutdown/device-wakeup, sleep 100–120 ms. Off: deassert shutdown/wake, release clocks/supplies, same sleep | Not vendor 200/200 sequence; correctness depends on actual chip/line/timing requirements. No driver delay patch justified yet |

`mmc_power_up()` calls pre-on before host power-up, waits host power delay,
then post-on before starting initialization clock. `mmc_power_off()` calls pwrseq
off **before** host power-off. Therefore regulator off-on timing, reset assertion
time, LPO setup time and post-deassert delay are four different requirements.
They cannot be collapsed into one 200 ms property.

Historical 4.9 observations corroborate AO_10 and dual PWM but do not upgrade
current runtime proof. RTC historical 57-reference/phandle result is superseded
for R22 by 61 fully decoded properties, no RTC phandle, no hits/errors. Neither
result licenses disabling a possibly externally wired CLKOUT.

## Conditional standard consumer and sequencing plan

These are review invariants, **not approved DTS values or execution steps**.
Follow-up `linux-ugoos-am6b-radio-contract` must resolve facts before choosing a candidate:

1. **One supply owner per real switch.** If AO_10 is WL_REG_ON only, use an
   evidenced Wi-Fi-local pwrseq reset/enable representation, not shared VBAT.
   If it switches a shared rail, model one real regulator with both actual
   consumers and reviewed voltage/enable/off-on timing. Do not request the same
   GPIO from pwrseq and regulator, or from two radio nodes. Distinct per-radio
   REG_ON/reset lines stay local. Neither branch is selected from source alone.
2. **One LPO provider with explicit lifetimes.** If measured PWM_E satisfies
   both consumers, retain one standard provider referenced by MMC pwrseq
   `ext_clock` (needed before SDIO enumeration) and BT `lpo`. CCF reference
   counting preserves another active consumer's clock, provided each consumer
   actually owns a reference. Do not use two PWM owners or vendor direct calls.
   `brcmfmac/of.c` can also acquire optional `lpo` at probe; do not rely on this
   late acquisition to power enumeration or add an unexplained duplicate lifetime.
   If standard PWM cannot meet evidenced waveform requirements, stop and split an
   exact provider/API implementation child; do not invent a new clock driver now.
3. **Reset and wake semantics follow electrical function.** Wi-Fi pwrseq uses
   logical reset assertion; BT `shutdown` means active-high BT_REG_ON, `reset`
   means active-low BT_RST_N. BT binding allows reset only for specific existing
   compatibles; no 4362/43752-specific compatible exists in S. R-BT must resolve
   controller/quirks and any narrow binding change. GPIOX_19 remains candidate
   output device-wakeup; no fabricated input IRQ. Wi-Fi OOB and in-band IRQ,
   device wake and system wake remain separate requirements.
4. **RTC is a separate effect boundary.** If any external/non-DT consumer needs
   HYM8563 CLKOUT, current probe's disable is incompatible until separately
   reviewed. Do not substitute RTC for PWM or expand time-read pilot. R-RTC
   `drd.38` / `ocs.6` retain explicit external-consumer gate.

| Transition cases to freeze before implementation/runtime | Required shared-resource contract / expected result |
| --- | --- |
| Cold start Wi-Fi only; BT only; both in either order | Known loader initial state; evidenced rails/LPO/reset ordering and delays. Each client acquires its own shared references; only its local enable/reset changes. SDIO enumeration and BT init remain separate effects |
| Start second radio while first active | No rail/LPO interruption or peer reset; first radio's traffic/profile continuity preserved. Vendor direct power-cycle behavior is not automatically safe to reproduce |
| Stop/restart Wi-Fi with BT active; reciprocal BT stop/restart | Release only stopping client's references; retain shared supply/LPO for active peer; local reset only. Reject any required whole-module power cycle while peer must remain active |
| Last consumer stop, then restart | Establish actual reset/rail-off/LPO order and minimum off time at physical consumer. Disable shared resources only when all consumers, including external ones, permit it; firmware retention requirements honored |
| Probe defer, missing clock/supply, failed enable, firmware failure, unbind/rebind | No leaked/double references, unsafe GPIO transient or peer shutdown; retry cannot bypass timing. Source tests/build must cover each selected error path before effect approval |
| Supported idle/suspend/resume/off and wake | State-specific retained rails/LPO, wake directions/bias and restoration under P-PM. `keep-power-in-suspend`, OOB declaration or missing IRQ alone neither proves nor excludes supported wake |

All cases currently **blocked**, not passed or waived. R-WIFI/R-BT must enumerate
supported bands/security/rates/regulatory behavior, profiles/remotes/baud and
actual concurrency combinations from union of historical/current board evidence.
No Wi-Fi generation, throughput floor, wake coverage or profile inferred from
02d0:aae8 or BCM4362A2 patch-name logs. P-PM owns state-specific wake execution;
B-REG tests one combined stack, not incompatible per-radio passes.

## Probe and failure effect audit

- `mmc-pwrseq-simple` probe can request GPIO reset asserted (`GPIOD_OUT_HIGH`)
  independently of host startup; S also attempts shared reset-control acquisition
  for one reset GPIO. Consumer-only disabling is insufficient isolation.
- `clk-pwm` probe acquires PWM and registers a clock; its consumer callbacks apply
  output state. PWM acquisition itself enters Meson request/parent-clock handling;
  pinctrl binding can change mux. Do not label provider probe electrically inert.
- `hci_bcm` resource acquisition requests shutdown, reset and device-wakeup with
  `GPIOD_OUT_LOW`; active-low reset means logical zero is physical deassertion.
  Later power setup changes them again. Audit initial transients, not only final
  on/off values. GPIO/clock/supply activity precedes successful patch download.
- S pwrseq ignores `clk_prepare_enable()` result and sets `clk_enabled=true`;
  GPIO helper silently returns on bitmap-allocation failure. These existing
  failure paths prevent a blanket rollback guarantee. Child must test/review
  selected configuration and split a focused fix if required; no fix made here.
- Fixed-regulator probe/late cleanup, MMC host enumeration, module autoload and
  rootfs startup policies remain independent effects. Disabling `brcmfmac`,
  omitting firmware, or not scanning cannot prove electrical isolation.
- Vendor Wi-Fi setup drives default power on and enables dual PWM at probe;
  BT init drives wake output; hciattach/rfkill service transitions can reset and
  download patchram. Retained service-active evidence is not permission to repeat.
- RTC probe writes CTL1/CTL2 and disables CLKOUT. The first `RTC_RD_TIME` being a
  read does not make insertion/probe read-only.

## Follow-up, exact source scope and acceptance gate

Created **`linux-ugoos-am6b-radio-contract`**, shared-resource qualification and
candidate build gate, under the project epic. Explicit prerequisites are this
inventory `drd.11` and P-ID `drd.15`; it blocks **both** runtime leaves `drd.40/.42`.
No terminal leaf added; both existing leaves still directly block `drd.7`.
R-WIFI/R-BT offline investigation can proceed without pretending shared electrical
facts are resolved.

Closeout repair: originally nested as `drd.11.1`, this follow-up prevented Beads
from closing its completed inventory parent. Reparenting alone left the dotted-ID
dependency check treating it as a child. Renamed it and replaced that hierarchy
with an explicit prerequisite; no validation gate or requirement was removed,
no force-close used. Original creation evidence retains the historical ID.

Follow-up must not close on another blocker inventory: require resolved physical
facts, reviewed exact consumer/state design, focused checks and approved pinned
candidate build (or justified no-change build). Missing facts keep child open.
If evidence establishes deeper provider/API/driver changes, split exact children
before coding and preserve terminal/final acceptance edges. It owns no payload
acquisition or duplicate radio-driver implementation. RTC's separate facts and
first-pilot ordering remain unchanged.

Selected source-review files at S (no edits):

- `arch/arm64/boot/dts/amlogic/meson-g12b-{ugoos-am6.dts,w400.dtsi}` and
  `meson-g12-common.dtsi`; `include/dt-bindings/gpio/meson-g12a-gpio.h`;
  `drivers/pinctrl/meson/pinctrl-meson-g12a.c`.
- `drivers/mmc/core/{core.c,pwrseq_simple.c}`, `drivers/clk/clk-pwm.c`,
  `drivers/pwm/pwm-meson.c`, `drivers/bluetooth/hci_bcm.c`,
  `drivers/net/wireless/broadcom/brcm80211/brcmfmac/of.c`,
  `drivers/rtc/rtc-hym8563.c`.
- Under `Documentation/devicetree/bindings/`: `mmc/mmc-pwrseq-simple.yaml`,
  `clock/pwm-clock.yaml`, `net/bluetooth/brcm,bluetooth.yaml`,
  `net/wireless/brcm,bcm4329-fmac.yaml`.

At this inventory's original closeout P-ID had not selected a board identity.
P-ID has since delivered the independent candidate and naming handoff below.
The original S no-change decision means **retain for analysis**, not that current
DTS suffices for radio parity. Future changes need
relevant binding/target-DTB checks, reviewed built-in/module effects, exact
source/config/patch/toolchain identity and bounded build authority. Source
reachability/attribution gates still apply before any gitlink change.

## P-ID candidate handoff — 2026-10-16

[P-ID's built candidate and static effect inventory](P-ID.md#candidate-specific-static-effect-inventory--2026-10-16)
now select `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dts`, first
compatible `ugoos,am6b-plus`, then `amlogic,s922x`, `amlogic,g12b` (no AM6
fallback). This names the user-identified product, not measured PCB/population.
Base remains S `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; ordered portable
[`patches/linux/series`](../../patches/linux/series) contains patch SHA-256
`5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d`.
Built DTB SHA-256 is
`221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc`;
config remains `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`.
This supersedes “name not yet selected” only; it grants no enablement or build
permission and does not claim radio qualification or payload rights.

Both transport controllers are disabled; no Wi-Fi/BT child, board supply,
pwrseq, LPO provider or `brcm,board-type` override exists in this candidate.
Inherited W400 radio nodes are not candidate nodes. Existing AM6/W400 files
remain comparison inputs, not the place to apply AM6B-specific wiring changes.
`radio-contract` must consume this exact identity/patch before selecting its
shared candidate; R-WIFI `drd.39` and R-BT `drd.41` retain payload/driver work.

At S, `brcmfmac/of.c` defaults board type to **first root compatible**;
`sdio.c` maps BCM43752 requests to `brcmfmac43752-sdio`, and `firmware.c` tries
board-qualified paths before canonical fallback. Future names include:

```text
brcm/brcmfmac43752-sdio.ugoos,am6b-plus.bin
brcm/brcmfmac43752-sdio.ugoos,am6b-plus.txt
brcm/brcmfmac43752-sdio.ugoos,am6b-plus.clm_blob
```

These are source-derived lookup candidates, not selected or compatible files.
Request optionality/NVRAM fallback is not evidence of valid calibration or rights.
Wi-Fi's explicit `brcm,board-type` override, if later justified, does **not**
control Bluetooth. `btbcm_get_board_name()` independently uses root compatible.
For UART **only if** controller subversion maps to `BCM4362A2` (`0x1111`), order is:

```text
brcm/BCM4362A2.ugoos,am6b-plus.hcd
brcm/BCM4362A2.hcd
brcm/BCM.ugoos,am6b-plus.hcd
brcm/BCM.hcd
```

No HCI command established that subversion here. Changing only `model` would not
change these paths. Do not rename/copy payloads or substitute another board's
NVRAM; generic fallback does not prove compatibility. Exact binary/NVRAM/CLM/HCD
hashes, ABI, calibration provenance and attributable use/redistribution terms
remain R-WIFI/R-BT gates. Shared AO_10/X_6, X_17/X_19, LPO waveform/lifetime and
RTC CLKOUT conflicts above remain unresolved. No dependency or runtime gate
removed; `radio-contract` cannot close on this naming handoff.

Private fresh source/config/DTB checks and handoff record:
`.pi/runs/linux-ugoos-am6b-drd.15/P-ID/static-effects/`.

## Reproducible checks and actual evidence

Run locally from project root:

```sh
python3 .pi/runs/linux-ugoos-am6b-drd.11/B-RADIO/check-radio.py
python3 .pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/verify-artifacts.py
```

Expected: exact source/blob/config/DTB identities; bank-aware mapping, timing
units and retained contradictions; local links and explicit integration blockers.
Actual source assertions passed before report creation; report assertion then
failed with `B-RADIO packet missing`. This is a documentation/source check, not
production-code TDD or a simulated hardware test. Final results are retained in
`radio-check.txt`, `archive-check.txt` and `final-checks.txt`.

S config has `PWRSEQ_SIMPLE=y`, `COMMON_CLK_PWM=y`, `PWM_MESON=m`,
`BRCMFMAC=m`/SDIO, `BT_HCIUART=m`/BCM. Retained B-STABLE two matching builds and
schema evidence cover this unchanged baseline, not a corrected radio topology.
Fresh archive verification checks all 1,658 retained artifact/config hashes.
**No new kernel build**, schema run or waveform test is claimed here.

No physical fixtures, durations, limits or tolerances were invented. Before
runtime approval, owners must freeze unit/module/peer identities, instrument
calibration and safe attachment, legal payload/fixture hashes, measurement
method/duration, expected waveform and transition bounds, stop/recovery procedure
and exact effects. Measurements require separate authority; no ad hoc pin pokes.
Independent review and final project gates are recorded privately. Offline
inventory success does not clear boot, radio integration, RTC CLKOUT or release.
