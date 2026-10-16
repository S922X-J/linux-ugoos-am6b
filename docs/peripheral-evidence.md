# AM6B+ peripheral and firmware evidence

Collected 2026-10-16 for `linux-ugoos-am6b-drd.2`. Scope: pinned source analysis
and passive metadata on the user-designated running board. **Not mainline
hardware acceptance or permission to probe.** No device writes beyond ordinary
SSH audit records, service changes, firmware loads, binary acquisition, calibration
export, VM startup or Dolby investigation.

## Inputs and confidence

[Current installation](delivered-software-22.md) is CoreELEC 22.0-Piers_rc1,
Linux 5.15.196. [Platform evidence](platform-evidence.md) supplies the exact
DTS inheritance and kernel/common_drivers recipe mapping:

| Label | Revision / source |
| --- | --- |
| C22, advertised build | CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` |
| K22, kernel | linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878` |
| D22, vendor board/glue/codec | common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| W22, [ap6xxx recipe][wifi-recipe] | ap6xxx-aml `f0130717e2cdfc0d339a10e5b430ef15ee6b0c29` |
| F22, [firmware recipe][fw-recipe] | brcmfmac_sdio-firmware-aml `6470abe10f2f1f2623914ee19dde5f22201b2231` |
| U, unchanged local `linux/` HEAD | upstream v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |

W22 recipe builds `bcmdhd.101.10.591.x`, SDIO and PCIe variants, with
`CONFIG_ANDROID_14=y` and `CONFIG_BCMDHD_DISABLE_WOWLAN=y`. Both radio recipes
leave `PKG_SHA256` empty. Exact Git revisions establish recipe correspondence,
not a reproduced binary build. C22 tree contains no package patches beneath
these two radio package directories. Other build transformations remain outside
this audit. Historical [4.9/ng evidence](rtc-radio-dependencies.md) is not silently
reused as current runtime evidence.

D22 paths below are relative to common_drivers. Its AM6B 4g DTS inherits AM6B
2g, AM6 2g, W400 Linux and CoreELEC G12B includes. U paths are relative to Linux.
Live DT paths are relative to `/sys/firmware/devicetree/base`; GPIO names describe
software, not measured wiring. Source pins and the shared feature matrix stay
unchanged. Only this report is a tracked deliverable.

## RTC: existing driver, conditional board integration

**Current binding.** `rtc0` names `rtc-hym8563 3-0051`; I²C `3-0051` binds
`rtc-hym8563` at `/soc/cbus@ffd00000/i2c@1c000/hym8563@51`.
The controller is enabled, `amlogic,meson-i2c`, register offset `0x1c000`,
extent `0x20`, 100 kHz. Pinctrl resolves to `i2c3_sda_a`/`i2c3_sck_a` with
`bias-pull-up`. U maps these to GPIOA_14/15 and the same CBUS controller identity;
its compatible is `amlogic,meson-axg-i2c`, and AM6/W400 leave it disabled.
Linux bus number 3 is not the portable identity.

Live RTC describes `haoyu,hym8563`, address `0x51`, `#clock-cells=0`,
`clock-frequency=32768`, output name `xin32k`, but **neither `phandle` nor
`linux,phandle` exists**. All 61 current `clocks`, `assigned-clocks` and
`assigned-clock-parents` properties decoded without unresolved/truncated
specifiers; none can reference this unnumbered node. This supersedes the
historical 57-property / phandle `0xc3` observation. It establishes no DT clock
consumer, not absence of an external wire or a non-DT consumer. No RTC time,
clock-register value, clock debugfs or battery state was read.

D22 `arch/arm64/boot/dts/amlogic/g12b_s922x_ugoos_am6_2g.dts` declares the
RTC; W400 enables I²C3 and its A-bank pinctrl. K22
`drivers/rtc/rtc-hym8563.c` retains initialization writes and disables CLKOUT
in `hym8563_clkout_register_clk()`. Its optional
`CONFIG_RTC_DRV_HYM8563_SHW_PATCH` clears voltage-low and writes a fixed calendar
when invalid. C22 device config enables that option; current `/proc/config.gz`
is absent, so this is **recipe config**, not a measured running option or proof
that the invalid-time branch executed.

**U mapping and effects.** Reuse `drivers/rtc/rtc-hym8563.c` and
`Documentation/devicetree/bindings/rtc/haoyu,hym8563.yaml`;
`CONFIG_RTC_DRV_HYM8563=m`, `CONFIG_I2C_MESON=y` are already in defconfig.
U probe writes CTL1/CTL2 (stop/test, alarm/timer enables and pending flags) and,
with COMMON_CLK, disables CLKOUT. It does not need the vendor invalid-time
calendar overwrite. Binding requires compatible/reg/#clock-cells; do not copy
the vendor RTC `clock-frequency` property or invent IRQ/wakeup declarations.

**Smallest work / acceptance prerequisites.** Enable the mapped I²C3 pinctrl and
add RTC to a reviewed AM6B description, using the existing pilot gates. Resolve
pull-up/bias, backup supply and external CLKOUT consumers before approved probe.
Later acceptance: confirmed driver/OF association and repeated plausible,
advancing `RTC_RD_TIME`; no set-time/alarm/wake implied. Time-read-only userspace
does not make probe read-only. No external firmware file is requested by this
RTC driver; firmware rights are not its blocker.

## Wi-Fi: exact selection, existing BCM43752 support

**Current binding.** Both `mmc2:0001:1` and `:2` report vendor `0x02d0`, device
`0xaae8`, modalias `sdio:c00v02D0dAAE8`, bound to `bcmsdh_sdmmc`.
`/wifi` binds `aml_wifi`. SDIO controller `/sdio@ffe03000` is described as
4-bit, non-removable, 200 MHz maximum, with in-band IRQ and keep-power flags.
This identifies the device family, not module maker, antenna design or measured
bus/radio speed. Current installed module metadata remains in the refresh.

### Installed, selected and reported are different evidence levels

| Artifact | Current evidence and limit |
| --- | --- |
| `fw_bcm43752a2_ag.bin` | Existing dmesg reports `Final fw_path=/usr/lib/firmware/brcm/fw_bcm43752a2_ag.bin`; installed hash is in the current manifest |
| `nvram_ap6275s.txt` | Existing dmesg reports `Final nv_path=/usr/lib/firmware/brcm/nvram_ap6275s.txt`; previously hashed only, never exported/read as calibration content |
| `clm_bcm43752a2_ag.blob` | Newly rechecked dmesg reports `Final clm_path=/usr/lib/firmware/brcm/clm_bcm43752a2_ag.blob`; selected path, not proof the firmware accepted every regulatory record |
| `_ag_apsta.bin`, `_ag_p2p.bin` | Installed alternatives, equal to each other but **not** current `_ag.bin`; no evidence they were selected |
| Running Wi-Fi report | `Jan 18 2024 14:50:40 version 18.35.387.23.217 (ga18eaaff) FWID 01-e47f9a86`; reported by firmware, not memory readback |

In W22 `bcmdhd.101.10.591.x/`, `dhd_sdio.c` calls
`dhd_conf_set_path_params()` before download. `dhd_config.h` enables
`FW_PATH_AUTO_SELECT`; `dhd_config.c` maps BCM43752 revision 2 to
`bcm43752a2_ag` / `ap6275s`. `dhd_conf_set_fw_name_by_chip()` selects the
`fw_` name and mode suffix; `dhd_conf_set_nv_name_by_chip()` builds
`nvram_<module>.txt`; `dhd_conf_set_clm_name_by_chip()` builds `clm_<chip>.blob`.
The path routine reads configuration, applies chip/module and optional MAC-based
name overrides, adds directory prefixes, then prints the three `Final` messages.
Thus source explains the observed selection without reading calibration or
assuming every device with this SDIO ID must use AP6275S NVRAM. Runtime logs are
stronger selection evidence than the default mapping alone.

### Board power and clock translation

Current `/wifi` uses the newer hyphenated compatible `amlogic, aml-wifi` and
`*-gpios` properties, not historical `power_on_pin`/`interrupt_pin` names:

| Live property | D22 meaning and U gap |
| --- | --- |
| `power_on-gpios=<AO-provider 10 0>` | GPIOAO_10; U W400 pwrseq instead uses GPIOX_6 active-low reset |
| `interrupt-gpios=<main-provider 73 0>` | D22 GPIOX_7; U offset is 72. `irq_trigger_type="IRQF_TRIGGER_LOW"` is separate from GPIO active-high flag |
| `pinctrl-0` | PWM_E on GPIOX_16 |
| `pwm_config` | Two child outputs on vendor PWM EF channels 0/2: periods 30541/30500 ns, duty 15270/15250 ns, repetition counts 10/12 |

D22 `drivers/wireless/wifi/wifi_dt.c` applies both PWM states and vendor
`pwm_set_times()` before enabling both. Its `set_power()` uses separate
`power_on_pin_level` and `power_on_pin_OD`, not GPIO flag inference. Neither
property exists live; zero-initialized defaults yield ordinary output high for
on, low for off. Open-drain branches would use input/high-impedance instead.
W22 `dhd_gpio.c:dhd_wlan_set_power()` on the Amlogic SDIO path calls
`extern_wifi_set_enable(0)`, waits 200 ms, then enables it; off disables it.
Do not translate that off interval into a post-power-on delay by name alone.
Vendor Wi-Fi/BT also expose shared power helpers with refcount-like bit state,
200 ms waits and SDIO reinitialization; exact rail sharing remains unmeasured.

U W400 uses `mmc-pwrseq-simple`, a `pwm-clock` at 32768 Hz (30518 ns), explicit
supplies and a lower SDIO maximum of 100 MHz. Standard bindings are
`mmc/mmc-pwrseq-simple.yaml`, `clock/pwm-clock.yaml` and
`net/wireless/brcm,bcm4329-fmac.yaml` under `Documentation/devicetree/bindings/`.
The latter accepts `"brcm,bcm43752-fmac", "brcm,bcm4329-fmac"`, SDIO function
`reg`, host-wake IRQ and optional LPO. `mmc-pwrseq-simple` asserts/deasserts reset,
enables an external clock and supports post-on/off delays; it does not reproduce
vendor double-PWM repetition controls. Do not copy channel 2 into an upstream
PWM specifier or assume a reset line and a supply-enable line are identical.

**Smallest work / acceptance prerequisites.** Reuse `brcmfmac`/BCDC/SDIO
(`CONFIG_BRCMFMAC=m`), not a dhd port. U `bcmsdh.c` matches BCM43752 with WCC
firmware vendor and 256-byte function-2 blocks; `sdio.c` maps firmware base
`brcmfmac43752-sdio` with `.bin`, `.txt`, `.clm_blob` requests. `of.c` and
`firmware.c` derive board-specific alternatives from `brcm,board-type` or root
compatible. Names are not drop-in equivalents to vendor names.

Before implementation: settle GPIOAO_10 role/polarity, rails, PWM waveform
requirements, timing and legal/compatible board calibration. Before approved
runtime acceptance: recovery/boot gates, selected firmware identity and error
logs, association, agreed band/security/throughput and regulatory tests. Define
country/antenna expectations and limits in `drd.5`; do not infer Wi-Fi 6 or
suspend/WoWLAN parity from the chip ID. Probe/startup toggles power, changes
clocks and loads firmware; none was exercised here on mainline.

## Bluetooth: userspace startup and reversed wake naming

Current `hci0` resides under `/sys/devices/platform/ffd24000.serial/tty/ttyS1/`;
TTY OF association resolves `/serial@ffd24000`. Its pinctrl names UART-A TX/RX/
RTS/CTS (U GPIOX_12/13/15/14). `/bt-dev` binds `aml_bt`, compatible
`amlogic, aml-bt`, with reset GPIOX_17 and `hostwake-gpios` GPIOX_19, both
active-high in DT. No `btwakeup-gpios` or clock/supply properties exist on that
live node. GPIOX offsets differ between U and D22; translate symbols/provider.

C22 [udev rule][bt-udev] requests `brcmfmac_sdio-firmware-aml.service` for the
observed Broadcom SDIO vendor (the special `0xa962` branch does not match).
The installed unit text matches the [C22 unit][bt-service]:

```text
ExecStartPre=/usr/sbin/rfkill unblock bluetooth
ExecStart=/usr/bin/hciattach -n -s 115200 /dev/ttyS1 bcm43xx 2000000
ExecStopPost=/usr/sbin/rfkill block bluetooth
```

Passive systemd state is active/running. Existing journal again reports
`Searching for patch: BCM4362A2.hcd` and
`Patch found: /etc/firmware/brcm/BCM4362A2.hcd`. C22's
`packages/network/bluez/patches/bluez-41-Print-patch-filename-in-hciattach_bcm43xx.patch`
places these messages after reading the controller local name and locating the
patch, **before** subsequent speed/download work. This supports a reported
BCM4362A2 name and selected patch, not verified patch execution or physical die
identity. No HCI command was sent by this audit.

The current manifest establishes selected alias byte equality with installed
`BCM43752A2.hcd` / `43752A2.hcd`. F22 tree contains `firmware/brcm/BCM4362A2.hcd`;
C22 recipe creates aliases from embedded chip-name strings. We inspected that
recipe, not payload contents. The separately packaged `brcm_patchram_plus`
template is not the active service path and must not be assumed to have run.

**Important direction distinction:** D22
`drivers/wireless/bluetooth/bt_device.c:bt_device_init()` drives
`gpio_hostwake` **output high**, whereas `gpio_btwakeup` is an input.
`host_wake_bt()` also drives the former. Therefore vendor GPIOX_19 is a candidate
for upstream **device-wakeup**, not evidence for a host-wakeup IRQ. Physical
wiring/polarity still need confirmation. Default rfkill sequencing uses reset
low/high and `bt_device_on(..., 200, 200)`; compile-time and power-policy branches
also exist. D22 helpers may affect shared Wi-Fi power; service restart/unblock
is not a passive identity test.

**U mapping and limits.** Reuse `drivers/bluetooth/hci_bcm.c`, `btbcm.c` and
`Documentation/devicetree/bindings/net/bluetooth/brcm,bluetooth.yaml` with
`CONFIG_BT_HCIUART_BCM=y`. Existing AM6 UART node declares `brcm,bcm43438-bt`,
GPIOX_17 shutdown and shared `wifi32k`; that compatible is not proof of AM6B's
controller. Binding has no BCM4362/43752-specific compatible. Establish a valid
compatible/quirk mapping before adding one; a narrow match/binding extension may
be needed, not a new UART driver. U distinguishes `shutdown-gpios` (BT_REG_ON),
active-low `reset-gpios`, output `device-wakeup-gpios` and host-wakeup interrupt.
Do not map vendor reset by spelling alone.

U `btbcm.c` already maps UART subversion `0x1111` to `BCM4362A2`, tries
board-qualified then generic `brcm/<name>.hcd` and BCM fallback names, resets the
controller and downloads patchram. Current local-name log does not establish
that subversion. **Prerequisites/checks:** confirm controller version/quirks in a
later approved HCI test, supply/LPO/reset/wake mapping and HCD rights; then prove
patch download, UART flow-control/baud, pairing and agreed profiles/coexistence.
Cold initialization, rfkill and suspend/wake are distinct tests. No pairing,
radio scan or Bluetooth performance/low-power claim here.

## ES8388 analog audio: codec exists, board routes incomplete

Current I²C `3-0010` binds driver `ES8388` at
`/soc/cbus@ffd00000/i2c@1c000/es8388@10`; card0 `AMLAUGESOUND` binds
`asoc-aml-card` through `/auge_sound`. D22 AM6B 2g replaces AM6's RT5651 node
with `everest,es8388`, address `0x10`, and selects it on DAI link 1.
Live properties match: `def-vol=0x1d`, `def-dacvol=0x0a`,
`aux-det-gpio=<main-provider GPIOH_4 active-high>`.

Live link 1 describes I²S, CPU bit/frame master, two 32-bit slots, TX/RX masks
`<1 1>`, `mclk-fs=256`, `system-clock-frequency=12288000`, linked to vendor
TDMB. TDMB clock names include MCLK_B and MCLK_PAD0; pinctrl selects `mclk0_a`,
`tdm_b_sclk`, `tdm_b_fs`, `tdm_b_dout0` (U GPIOA_0/1/2/3).
Its input lane mask is `<0 1 0 0>` but selected pinctrl does **not** include
`tdm_b_din1` (GPIOA_4). This is no capture-path proof. `/auge_sound` also declares
`avout_mute-gpios=<AO-provider GPIOAO_2 active-high>`.

No codec clock/supply properties or physical jack routes are present in the
collected codec node. Software clock descriptions do not measure MCLK at the
package pin. GPIOH_4 is only an auxiliary-detect declaration; D22
`sound/soc/codecs/amlogic/es8388.c` does not consume `aux-det-gpio`, `def-vol`
or `def-dacvol`. Its probe instead looks for `es8388-ce-gpio` and `hp-det-gpio`,
performs I²C traffic, and component probe resets/programs many codec registers
with output-volume ramps. Do not port those initial gains as board calibration.
D22 `sound/soc/amlogic/auge/card.c` handles `avout_mute` and vendor card routing;
no physical connector mapping follows from its existence.

**U mapping.** Reuse `sound/soc/codecs/es8328-i2c.c`, `es8328.c`, Meson AXG/G12A
ASoC components and `amlogic,axg-sound-card`. Defconfig already requests
`CONFIG_SND_SOC_ES8328_I2C=m`. Binding
`Documentation/devicetree/bindings/sound/everest,es8328.yaml` requires ES8388's
fallback pair `"everest,es8388", "everest,es8328"`, `reg`, `clocks` and all four
`DVDD`, `AVDD`, `PVDD`, `HPVDD` supplies. Its clock description mentions
11.2896/22.5792 MHz; U driver also accepts 12.288/24.576 MHz in sysclk setup.
Review rate families and actual generated MCLK rather than treating the vendor
12.288 MHz constant as measured or universal.

U component probe enables regulators and MCLK; bias/DAPM and stream operations
program registers. Dummy supplies are not a verified topology. Codec endpoint
names include LOUT1/2, ROUT1/2, LINPUT1/2, RINPUT1/2 and Mic Bias; none establishes
which connector pins are wired. Existing U AM6 uses TDM_B for HDMI and has no
ES8388 route. Analog work must coordinate clock/lane/machine-card changes with
`drd.3` so HDMI/SPDIF is not broken; do not append a conflicting independent card.

**Smallest work / prerequisites/checks.** Board integration and standard
ASoC controls/routes, not a new codec driver. Resolve real rails, MCLK source,
jack/output/input wiring, mute and detect polarity, pinctrl and shared TDM routing
before DTS/machine changes. Later approved acceptance: safe low initial volume,
agreed sample rates/formats, channel separation, playback, mute/pop behavior and
jack events; capture only if physically supported and required. No mixer writes,
playback/capture, GPIO reads or codec register dumps were performed. No external
codec firmware was identified; vendor driver-source GPL labels do not establish
analog calibration or safe gain limits.

## Firmware rights and compatibility gate

F22's complete recursive Git tree lists the named firmware/NVRAM/CLM/HCD files
but no LICENSE/COPYING/README-named files. Its Makefile copies the firmware tree;
it provides no per-payload grant. A shallow search for such legal filenames in
the installed `/usr/lib/firmware/brcm` likewise returned none. This is bounded
negative evidence, **not proof that no license exists elsewhere**.

C22 recipes say `PKG_LICENSE="GPL"`; installed dhd says `GPL and additional
rights`; W22 `dhd_sdio.c` carries GPLv2 with a Broadcom linking exception.
These source/module labels do not license the separate firmware payloads.
We did not acquire new binaries, inspect embedded binary strings, read raw NVRAM,
or export calibration. Current manifest hashes identify files, not rights.

| Payload | Unresolved requirement before packaging/loading on U |
| --- | --- |
| Wi-Fi `.bin` | Attributable redistribution/use terms for this revision; WCC driver/firmware ABI and feature compatibility |
| NVRAM `.txt` | Board/module/antenna correctness, per-unit fields/privacy and distribution rights; never substitute another board's calibration by filename |
| CLM `.blob` | Applicable license and matching firmware/regulatory data; selected filename is not regulatory compliance |
| Bluetooth `.hcd` | Per-payload terms and controller revision compatibility; alias/hash equality is not successful patch execution |

Carry these as explicit blockers into `drd.4`; `drd.6` must assign provenance,
compatibility and private calibration handling before any packaging work. No
firmware renaming/copying recommendation is approved here. Upstream driver reuse
is supported; complete feature parity and redistribution rights are not.

## Verification and handoff

Private evidence: `.pi/runs/drd.2-peripheral/evidence/` contains immutable source
text, complete API trees and passive `live*.txt`; `collect.py` retains the exact
allowlisted DT/cached-sysfs collector with a big-endian decoding self-check.
No full DT, serials/MACs, credentials or calibration are retained in this report.
Connection target is stored locally in ignored `.host-target`, not committed.

Eighteen fetched C22/D22/W22/F22 source files matched Git blob hashes from complete
(`truncated=false`) trees, permitting only the fetch helper's terminal newline.
K22 RTC source returned HTTP 200 and was inspected separately. U source/binding
paths and unchanged pin were checked from Git. Initial guessed Bluetooth binding
path was absent; Git-tree discovery supplied `net/bluetooth/brcm,bluetooth.yaml`.
Unavailable running `/proc/config.gz` is recorded above, not replaced with a
claim about running config. No source-to-binary attestation was attempted.

All four categories have source/live associations, translation gaps, probe
side effects and candidate acceptance checks. `drd.4` consolidates them;
`drd.5` selects required behavior/thresholds; `drd.6` assigns bounded work.
Electrical, recovery and runtime-effect approvals remain prerequisites for later
hardware work, not prerequisites for this completed evidence collection.
Documentation/source/link/privacy/diff checks verify this report. No new kernel
build, binding validation or hardware acceptance is claimed for a documentation
change.

[wifi-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-drivers/amlogic/ap6xxx-aml/package.mk
[fw-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-firmware/brcmfmac_sdio-firmware-aml/package.mk
[bt-udev]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-firmware/brcmfmac_sdio-firmware-aml/udev.d/80-brcmfmac_sdio.rules
[bt-service]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-firmware/brcmfmac_sdio-firmware-aml/system.d/brcmfmac_sdio-firmware-aml.service
