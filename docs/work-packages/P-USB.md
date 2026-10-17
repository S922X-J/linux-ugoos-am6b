# P-USB — USB providers, ports and roles

**Work:** `linux-ugoos-am6b-drd.24` · **Date:** 2026-10-17
**Disposition:** verified offline source/retained-DTB checkpoint; task remains
open. No USB-enabled candidate, safe no-change decision, electrical qualification
or hardware acceptance. Full acceptance and existing blocking edges stay unchanged.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Inputs:
[B-STABLE](B-STABLE.md), [B-FACTS](B-FACTS.md), [P-ID](P-ID.md),
[P-POWER](P-POWER.md), [platform evidence](../platform-evidence.md),
[historical inventory](../feature-matrix.md),
[source keys](../non-dolby-completion-matrix.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.24/P-USB/`.
Only `.26`, `.24` and their referenced artifacts were recovered; no transcript.

## Outcome and change boundary

The apparent W400 GPIO defect is confirmed at selected stable S, not just
historical U: `usb_pwr_en` uses main `&gpio` with `GPIOAO_7`, numerically 7,
which selects **GPIOZ_7**. Vendor V/D22 describe AO-provider GPIOAO_7 instead.
This resolves the software mismatch, **not actual wiring**. An in-range wrong
bank can pass DT schema validation.

Do not repair only the token and enable USB. GPIOA_8, shared VCC_5V GPIOH_8,
physical port mapping, polarity, initial state, current limits and backfeed
remain unqualified. P-ID's independent candidate contains no board regulators,
and disables USB glue and all three PHYs. It avoids this inherited DT consumer
path; it does not prove firmware stopped USB or rails are electrically safe.

Tracked change: this report and package-map checkpoint only. Private check and
source manifests supplement existing tests; no callers, exports, public API,
config, fixtures, driver, binding, patch series or gitlink change. Existing
standard drivers remain first choice. No new driver gap is established and no
speculative implementation child is created. Remaining qualification and
candidate/build work stays in `.24`; this checkpoint cannot close it.

No board connection/probe, physical attachment, USB role/power write, firmware
acquisition/load, VM startup, new build/schema run, service change, deployment
or push occurred. Earlier read-only and VM grants are not reused.

## Frozen evidence and rights

| Input | Identity and limit |
| --- | --- |
| S | Linux v7.2.11, `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; B-STABLE's selected pin, not a new latest-release check |
| U | Historical v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; AM6/W400 include chain unchanged at S per B-FACTS/P-ID |
| V | Historical linux-amlogic `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f`; four retained board/W400 files, not current installed kernel |
| C22 / K22 / D22 | CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`; linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878`; common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| R22 | Prior passive CoreELEC 22.0-Piers_rc1 / Linux 5.15.196 observations, not re-collected; installed/selected/executed identities remain distinct |
| S AM6 DTB | SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c`; USB-enabled inherited comparison, rejected for boot |
| P-ID AM6B+ DTB | SHA-256 `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc`; USB isolated, not feature validation |
| P-ID patch / config | Patch SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d`; config `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |
| Build context | Prior B-STABLE/P-ID GCC 16.2.0, binutils 2.46, dtschema 2026.9 and pinned Nix inputs; not rerun here |

`source-manifest.json` records **29 source blobs**: 18 S, seven D22, four V,
with revision/path/blob/SHA-256 and exact local bytes. S/V are checked against
local Git objects; D22 against the retained complete immutable tree, removing
only the fetch helper's extra terminal newline when necessary. `inputs.json`
freezes retained DTBs/config/patch and passive evidence. No new source fetch.

S DTS notices retain GPL-2.0+ OR MIT; glue/PHY drivers GPL-2.0; fixed-regulator
and PHY core GPL-2.0-or-later; inspected DWC2 files GPL-2.0+ OR BSD-3-Clause;
USB binding GPL-2.0 OR BSD-2-Clause. Preserve exact per-file notices and authors
for any later patch, not a blanket license for V/D22. No vendor code imported.
No external firmware request appears in the inspected USB glue/PHY/DWC2 files;
this is bounded source evidence, not a guarantee about every attached device,
boot firmware or gadget function. External test-device firmware, userspace,
fixture content and any distribution still need exact identities and rights.
No payload, credential, device serial, calibration or storage contents exported.

## Provider, supply and probe trace

Paths below are relative to S. Exact sources are retained privately.

| Boundary | Source/compiled fact | Consequence, not electrical proof |
| --- | --- | --- |
| `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi:139–149` | `regulator-usb-pwr-en/gpio` resolves to main bank `/soc/bus@ff600000/bus@34400/pinctrl@40/bank@40`, offset 7, active-high | GPIOZ_7, not AO_7. S pinctrl also lists GPIOZ_7 as RGMII RXD3; potential ownership conflict, not observed pin damage |
| V/D22 AM6 base USB overrides | USB2 uses `&gpio GPIOA_8`; USB3 uses `&gpio_ao GPIOAO_7`, active-high. R22 reports corresponding provider cells | Candidate AO provider is `/soc/bus@ff800000/pinctrl@14/bank@14`. Same numeric offset is not same provider/pin; no physical wiring confirmation |
| `regulator-usb1-pow` | Main GPIOA_8 is S offset 57, D22 offset 58; 5 V description, upstream comment names SY6280A | No verified switch population, current setting, fault wiring or shared-port membership |
| `regulator-vcc-5v` | Main GPIOH_8, S offset 24, flags 6 = single-ended/open-drain; active-high. Both USB regulators reference this supply; HDMI also references it | Not a private USB rail. D22/R22 omit that GPIO control per P-POWER; arbitrary rail disable is unsafe |
| AM6/W400 `&usb` / `&usb2_phy0/1` | Glue `vbus-supply` is USB_PWR_EN; **both USB2 PHYs** use USB1_POW as `phy-supply` | Disabling AO_7 alone does not establish all-port VBUS off or independent switching |
| `drivers/regulator/fixed.c:reg_fixed_voltage_probe` | No boot-on flag on these three regulators; probe requests output level according to boot-on, including `GPIOD_OUT_LOW` when absent | Supply node can drive GPIO independently of controller probe or attached devices |
| `drivers/phy/phy-core.c` | Gets `phy-supply`; `phy_power_on/off` enables/disables that regulator with framework accounting | PHY supplier effects are not contained in USB glue's single VBUS switch |
| USB2 / USB3-PCIe PHY probes | USB2 deasserts reset during probe; USB3-PCIe obtains enabled reference clock. Init/power paths change PHY/reset/register state | Controller-only disable does not isolate independent PHY probes; shared USB3/PCIe lane ownership must remain consistent |

The candidate's glue, DWC2/DWC3 descendants and both USB2 plus USB3/PCIe PHYs
are unavailable through own/ancestor status. DWC3 has **no own status property**:
checking only that property would incorrectly classify it as usable. Candidate
has no root board-regulator nodes, no glue VBUS supply or USB2 PHY supplies.
These assertions are rerun directly against retained compiled bytes, not only
copied inventory JSON. Firmware state, shared clock-provider cleanup, loader
fixups and rootfs/module/overlay policy remain outside that DT isolation claim.

## Roles: source capability differs from physical permission

S `Documentation/devicetree/bindings/usb/amlogic,meson-g12a-usb-ctrl.yaml`
describes DWC3 as **USB2/USB3 host-only**, DWC2 as **USB2 peripheral-only**,
with USB2 PHY1 rerouted by glue. This is not a SuperSpeed gadget path.
`meson-g12-common.dtsi:2469–2510` matches those child modes; AM6 overrides
glue to host. Defconfig has DWC3 Meson glue, DWC2, role-switch and both G12A
PHY drivers built-in; dual-role Kconfig alone establishes no physical connector
capability. Gadget/configfs support exists but no function/backing store is
selected or exposed here.

Source findings in `drivers/usb/dwc3/dwc3-meson-g12a.c`:

- Probe enables optional VBUS **before** reading `dr_mode`, initializes/powers
  PHYs and populates children. Setting peripheral mode is not proof of no
  source-VBUS interval; any device-mode proposal needs this sequence audited.
- `dwc3_meson_g12a_otg_init()` registers a userspace-controllable role switch
  outside its `USB_DR_MODE_OTG` condition. Host mode suppresses ID-driven setup,
  **not all manual role changes**. `role_set()` has no host-only policy guard.
- Host/device transition changes the glue VBUS regulator and PHY1 routing.
  Both USB2 PHYs' other supply remains a separate consumer graph. A failed
  transition must not be treated as proof that power state is unchanged.
- `USB_ROLE_NONE` returns success without changing mode or power. It is **not
  a power-off command**. System suspend/resume alters VBUS in host mode and
  PHY state; runtime PM gates clocks. Coordinate those cases with P-PM.

Historical V AM6 declares `otg = <1>` and `default-host`; current D22 inherits
CoreELEC `otg = <0>`. W400's DWC2 `controller-type = <3>` is outside its adjacent
comment's documented 0–2 values. Do not translate that number into standard
`dr_mode` without matching vendor-driver semantics. R22 DWC3 host metadata does
not settle gadget/OTG support on the physical board. Neither current host-only
configuration nor historical OTG strings justify silently excluding supported
roles or connecting two powered hosts. No new driver fix is selected from
these static observations alone.

## Capability and fixture ledger

Historical [product inventory](../feature-matrix.md) records advertised
**one USB3 and three USB2 ports**. Reused advertisement, not a fresh physical
survey. The recovered evidence does not map chassis connectors to PHYs, hub
ports or supply branches. Use four provisional case slots below, not invented
chassis locations or a controller-port-to-connector bijection.

| Required case / investigation | Positive evidence | Negative or unresolved evidence / acceptance gate |
| --- | --- | --- |
| Advertised USB3 connector | S USB3 PHY/host path; R22 SuperSpeed root hub | No external SuperSpeed device observed. Identify connector/cable/device and require device-level 5000 Mbit/s negotiation plus integrity/performance; root hub alone fails |
| Advertised USB2 connectors 1, 2, 3, individually | R22 hub `1a40:0101` at `1-1`, 480 Mbit/s; `0781:5567` at `1-1.3`, 480 Mbit/s | Bus path is historical topology, not chassis mapping. Cannot assign that device to any one physical connector or call all three tested |
| USB2 fallback on USB3, low/full/high-speed devices | G12 host architecture supports investigation; cached high-speed path exists | No per-connector fallback/1.5/12/480 Mbit/s matrix or actual-device fixture set. Establish board-supported combinations; no automatic all-mode cross-product |
| Host startup, hotplug and simultaneous ports | Existing vendor USB-mounted OS per P-ID | No matched transfer/error, aggregate load/current or independence proof. Existing boot medium must never be used as a disposable test fixture or disconnected/power-cycled |
| Peripheral/gadget, automatic/manual roles | V OTG/default-host; S DWC2/role-switch implementation | D22 OTG disabled; connector/ID wiring, supported function, peer/VBUS isolation, safe direction and role transitions unresolved. ROM recovery USB is separate, not Linux gadget parity |
| Power on/off, unpowered peer/board, externally powered hub | Software GPIO/supply declarations only | No current/backfeed/discharge/settle limits, polarity, switch/fault topology or actual isolation. No connection or power test until qualified |
| Suspend/resume/wake and disconnect/error recovery | S PM/role mechanisms | Each supported state/source and restoration case needs P-PM coordination and separate bounded approval; no wake claim from source presence |

No row is declared unsupported. Every established board-supported combination
remains required, including supported concurrent ports; unknown cases block
acceptance rather than disappearing. No minimum throughput, load, duration or
voltage tolerance is invented.

Before runtime approval, freeze private unit identity, reference/mainline stack,
physical connector map, host/peer, hub and device VID/PID/revision and private
unique identity, cable, power source, meter/analyzer and lawful content hashes.
Specify exact device/endpoint or disposable removable medium and bounded file
or byte range, not a wildcard block device. Keep eMMC and reference OS media
unwritten; no gadget mass-storage export of internal storage. Physical attachment,
hotplug, driver binding, power/role writes, loads and PM are explicit effects.

## Remaining work and bounded verification contract

`.24` continues to own the following before it can close:

1. **Electrical/port qualification:** resolve AO_7 versus Z_7, A_8, H_8/shared
   rail, polarity/boot state, all four advertised connectors and hub/PHY mapping,
   supported speeds/roles, source/sink isolation, current/inrush/fault/discharge
   bounds and matched fixtures. Use attributable existing facts or separately
   approved collection; photos/PCB markings are not reinstated as mandatory.
   P-POWER's `.80` rail and `.81` shared-provider work remains coordinated input,
   not an assumed new approval or reverse runtime dependency.
2. **Smallest candidate or explicit justified no-change:** after those facts,
   review independent `meson-g12b-ugoos-am6b-plus.dts`, AM6/W400 comparison,
   glue/PHY/core supply and role paths above. Prefer existing standard bindings.
   Do not change shared W400 for AM6 users as a substitute for qualifying AM6B+.
   Confirm exact source/patch/config and obtain implementation/build authority.
   A semantic AO correction alone does not qualify the entire supply graph.
3. **Focused tests first:** expected provider path/bank/offset/polarity and
   supply-consumer assertions, negative wrong-provider and absent-ancestor-status
   controls; exact supported role/power sequence and failure cleanup checks if
   driver behavior changes. Preserve unrelated candidate isolation. Any deeper
   proven role/lifetime/API gap gets an exact implementation/build child before
   coding, blocking `.25`; any new terminal validation leaf directly blocks `.7`.
4. **Approved build:** on verified case-sensitive full S tree, apply exact
   reviewed patch queue, validate affected USB/PHY/fixed-regulator bindings,
   target checked DTB and direct `dt-validate`, then pinned required compilation.
   Reuse B-STABLE/P-ID tooling and record actual commands/config/tool/artifact
   hashes; regenerate combined candidate effect inventory. Prior isolated-DTB
   success is not a USB-enabled candidate build.
5. **Runtime `.25`:** after existing `.24`, `ocs.5` and first-pilot `ocs.6`
   gates, freeze each supported combination and expectations before approval.
   Collect standard USB topology, device-level speed and roles; compare identical
   known-content transfers/hashes/error counts and sustained performance against
   pinned vendor conditions. Include every physical port, supported concurrency,
   negotiated fallback, supported role transitions, power and PM restoration.
   Power tests require evidenced instrument limits; stop on unknown identity,
   backfeed, unexpected VBUS, errors/corruption, resets, limit violation or preview
   drift. No ad hoc disconnect/rollback of reference boot media.

Existing `.24 -> ocs.5/.25` blocking relationship is retained (both wait on
`.24`). `.25` remains the P-USB terminal leaf required by `.7`. This checkpoint
adds/removes no dependency, narrows no acceptance, and does not claim whole-graph
revalidation. If offline inventory closure is desired, obtain explicit scope
refinement and create exact qualification/candidate/build blockers first; do not
repeat a blocker inventory as a safe no-change result.

## Checks and actual limits

From project root:

```sh
python3 -B .pi/runs/linux-ugoos-am6b-drd.24/P-USB/check-usb.py
```

**Expected and actual:** 29 pinned blobs and frozen inputs verify; compiled
inherited GPIO/supply/role graph matches the reported defect; candidate USB
ancestor/PHY isolation and absent supplies verify. Source assertions retain
probe ordering, userspace role control, `none` behavior and vendor role conflict.
This runs host `fdtget` 1.7.2 on retained bytes, not driver C or a new schema/build.

The first checker expected open-drain flag 2; source `gpio.h` and compiled cell
show 6 (`GPIO_SINGLE_ENDED | GPIO_LINE_OPEN_DRAIN`). Corrected checker only;
failed log retained. Exploratory AO phandle query returned `FDT_ERR_NOTFOUND`:
that unreferenced bank has no phandle in this compiled AM6 DTB. It does not mean
the AO controller is absent. Checks use actual main-provider phandle and symbolic
provider paths, not a fabricated AO number.

Private `README.md` records reproduction, checks and review evidence. Project
shell/Nix/diff checks cover documentation preservation only. **Not verified:**
physical wiring, electrical limits, complete supported port/role matrix, external
SuperSpeed, fresh USB-enabled schema/build or hardware parity. `.24` stays open.
