# AM6B+ platform and board-description evidence

Collected 2026-10-16 for `linux-ugoos-am6b-drd.1`. Scope: source comparison and
passive metadata on the user-designated running unit. **Not mainline hardware
acceptance, an electrical survey, or permission to boot/probe.** No board writes
other than ordinary SSH audit records, service changes, register reads, firmware
loads, suspend/stress tests, VM startup or Dolby collection.

## Revisions and source correspondence

- **R22:** running Linux `5.15.196`; current identity and artifact hashes remain
  in [delivered software refresh](delivered-software-22.md). This audit replaces
  historical platform observations only where explicitly rechecked below.
- **C22:** advertised CoreELEC build
  `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`.
- **K22:** [kernel recipe][kernel] selects linux-amlogic
  `968a93c28223f72ff94e706eabb0277292bac878`, branch `5.15.196_20260306`.
- **D22:** [common_drivers recipe][common] selects
  `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`. Kernel `post_unpack()` copies this
  tree into `common_drivers/`; its DTS directory supplies delivered DTBs.
- **U:** unchanged local `linux/` HEAD, upstream v7.2
  `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`. Upstream paths below are at U.

[Device options][options] select `LINUX=amlogic-5.15`, AArch64, clang,
`Image.lzo`, Android boot-image wrapping and `kernel.img`. The
[device config][config] is a recipe input, **not a recovered running .config**.
The complete C22 Git tree and `scripts/unpack` identify one conventional
Amlogic-no kernel patch, `linux-04-xpadneo.patch`: HID Kconfig/Makefile and
`drivers/hid/hid-xpadneo.c`, not these board descriptions. No common_drivers
package patch is present in that tree. Other package transformations, BL30
inputs and builder execution are not reproduced here. Old C/V 4.9 pins and
old nine-patch inventory do not describe this installation.

D22 DTS paths below are relative to `arch/arm64/boot/dts/amlogic/`:

```text
g12b_s922x_ugoos_am6b_4g.dts
  -> g12b_s922x_ugoos_am6b_2g.dts
     -> g12b_s922x_ugoos_am6_2g.dts
        -> g12b_a311d_w400_linux.dts -> mesong12b.dtsi
        -> coreelec_g12b_common.dtsi
           -> coreelec_common.dtsi + coreelec_g12b_cache.dtsi
```

This is the [candidate source description][board] matching R22's model/DT ID,
not proof that its compiled bytes were selected. Additional W400 display and
partition includes were not expanded in this platform audit. Source/live secure
reservation differences below prevent claiming exact DT reproduction. New
vendor revisions are absent from local `linux/`; exact-hash upstream HTTP
sources were read without checking out or changing any pin/ref. Existing local
U sources were inspected with `git show`/`git grep`.

## Passive observations and comparisons

Live paths in this section are relative to `/sys/firmware/devicetree/base` unless
specified otherwise. Status `okay`, a compatible, or an OPP describes software;
it does not establish wiring, electrical limits, working firmware or performance.
Phandles are local to this DT, not portable identifiers.

### CPUs, memory and reservations

- R22 `/cpus/cpu@0,@1` describes Cortex-A53; `cpu@100` through `@103` describe
  Cortex-A73, all PSCI. `/sys/devices/system/cpu/online` is `0-5`.
  U `meson-g12b.dtsi` has the same MPIDR/topology split. Capacity hints differ:
  R22 778/1192, U 592/1024. Do not copy scheduler hints as benchmark results.
- R22 `/memory@00000000/reg` is base zero, size `0xed000000` (3792 MiB);
  `linux,usable-memory` says `0xf5000000` (3920 MiB). `/proc/meminfo` reports
  `MemTotal: 3873504 kB`. These different accounting layers are not a measured
  physical DRAM capacity. D22 AM6B 4g sets the latter usable-memory property;
  U `meson-g12b-w400.dtsi` has a literal 1 GiB memory node. Loader fixups and
  secure/firmware holes must be reconciled before a mainline boot proposal.
- R22 secure pool `/reserved-memory/linux,secmon` has `no-map`, size/alignment
  4 MiB and allocation range `0x05000000 + 4 MiB`. D22 AM6 base requests
  **3 MiB**, not this observed 4 MiB. Cause unresolved: selected DT, later
  transformations or bootloader changes have not been distinguished.
- U `meson-g12-common.dtsi` reserves BL31 at `0x05000000 + 3 MiB`, BL32 at
  `0x05300000 + 32 MiB`, and a reusable default 256 MiB CMA pool. Do not copy
  vendor media pools or assume this U layout is safe for installed firmware.

Selected additional R22 reservations (descriptions, not allocation/use proof):

| Node under `/reserved-memory` | Observed properties |
| --- | --- |
| `linux,dmc_monitor` | Fixed `0 + 512 KiB` |
| `linux,defendkey` / `linux,iotrace` | Fixed `0x04e00000` / `0x04f00000`, each 1 MiB |
| `ramoops@0x07400000` | Fixed `0x07400000 + 1 MiB` |
| `linux,codec_mm_cma` | Reusable 432 MiB |
| `heap-fb` / `heap-gfx` | Reusable 272 / 88 MiB |
| `linux,ion-dev` / `linux,galcore` | Reusable 64 / 16 MiB |
| `linux,isp_cma` / `linux,vdin1_cma` | Reusable 84 / 20 MiB |
| `linux,meson-fb` | Reusable 8 MiB, allocation range `0x3e800000 + 8 MiB` |

D22 `mesong12b.dtsi`, W400 and CoreELEC includes describe these pool families.
This is selective, not a complete reserved-memory accounting: zero-sized pools,
consumer allocation policy and secure firmware requirements remain unresolved.
No reserved memory contents, security-key values or raw physical memory read.

**Next/check:** use existing upstream CPU/platform support (`CONFIG_ARCH_MESON`,
PSCI, CMA/reserved-memory), not a platform transplant. Before authorized boot,
reconcile chosen image/DT, loader memory fixups and secure ranges. Later collect
serial boot reservations and six-CPU enumeration; approve a bounded memory test
separately. Build success cannot settle usable RAM or corruption risk.

### Serial

R22 `serial0` aliases `/soc/aobus@ff800000/serial@3000`, enabled at physical
`0xff803000`; UART-A `/serial@ffd24000` is enabled, UART-B/C and AO-B disabled.
D22 `mesong12b.dtsi`/W400 supply these nodes; vendor compatibles include both
`amlogic,meson-uart` and the space-containing `amlogic, meson-uart`.

U AM6/W400 enable `uart_AO` with `uart_ao_a_pins`, console
`serial0:115200n8`; common DTS uses `amlogic,meson-g12a-uart` with GX/AO fallbacks.
`drivers/tty/serial/meson_uart.c`, `CONFIG_SERIAL_MESON=y` and
`CONFIG_SERIAL_MESON_CONSOLE=y` already cover the mechanism. UART-A's Bluetooth
use remains peripheral work (`drd.2`). Live AO node has no collected `pinctrl-0`;
bootloader pin setup cannot be inferred from enabled status.

**Next/check:** confirm connector pins/voltage and adapter isolation before any
attachment; later capture cold boot and console under hardware approval. No UART
measurement, console test or recovery-readiness claim here.

### Ethernet and PHY

R22 `/ethernet@ff3f0000`: `amlogic,meson-axg-dwmac`, `rgmii`, TX delay 2 ns,
`internal_phy=0`, registers `0xff3f0000/0x10000` and `0xff634540/8`.
Pinctrl resolves to `external_eth_pins` with MDIO/MDC and RGMII groups.
`phy-handle` resolves to `/mdio-multiplexer@ff64c000/mdio@0/ethernet-phy@0`.
Cached sysfs `eth0/phydev` points to MDIO `0.0:00`, whose `phy_id` is
`0x001cc916`; MAC driver symlink is `meson8b-dwmac`. Internal MDIO `0.1:08`
also exists (`0x01803301`), but is not the observed eth0 PHY association.
No MAC address, link negotiation query or MDIO transaction was requested.

D22 `coreelec_g12b_common.dtsi` selects external PHY/RGMII/2 ns and max-speed
1000. R22 external PHY node lacks collected `reg`, reset/IRQ and max-speed
properties; source presence is not live-property proof. U W400 names RTL8211F,
external address 0, GPIOZ_15 active-low/open-drain reset (10 ms assertion,
80 ms deassertion) and GPIOZ_14 IRQ. U common DTS uses
`amlogic,meson-g12a-dwmac` and an additional timing-adjustment clock.

U `drivers/net/ethernet/stmicro/stmmac/dwmac-meson8b.c` and
`drivers/net/phy/realtek/realtek_main.c` cover this MAC family/PHY ID.
`CONFIG_STMMAC_ETH=m`, `CONFIG_REALTEK_PHY=y`; `CONFIG_DWMAC_MESON` defaults
from `ARCH_MESON` within STMMAC constraints.

**Next/check:** retain existing drivers; reconcile PHY reset/IRQ, clock and delay
bindings. Later approved link negotiation and bidirectional integrity/throughput
checks need an agreed peer/cable/threshold. No current link-speed or throughput
claim; DT max-speed is not measured performance.

### SD, eMMC and USB

| R22 controller | Passive facts | U comparison |
| --- | --- | --- |
| `/sd@ffe05000` | Enabled, 4-bit, 50 MHz maximum, C-bank groups, CD GPIOC_6 active-high; no SD card device in collected MMC list | `sd_emmc_b`, same register base and `amlogic,meson-axg-mmc`; W400 4-bit/50 MHz but CD **active-low**, fixed 3.3 V supplies |
| `/emmc@ffe07000` | Enabled, 8-bit, 200 MHz maximum, HS200 1.8 V flag; `mmc-pwrseq-emmc` BOOT_12 active-low; MMC device name `BJTD4R` | `sd_emmc_c`, same compatible/base; W400 8-bit/100 MHz and no HS200 declaration, explicit 3.3/1.8 V supplies |
| `/sdio@ffe03000` | Enabled, 4-bit, 200 MHz maximum, non-removable, keep-power-in-suspend; SDIO device present | `sd_emmc_a`, same compatible/base; W400 max 100 MHz, power sequencing/supplies; radio details belong to `drd.2` |
| `/dwc3@ff500000` | Enabled `snps,dwc3-meson`, host, super-speed maximum | U nested `snps,dwc3` under `amlogic,meson-g12a-usb-ctrl`; AM6 host override |
| `/dwc2_a@ff400000` | Enabled `amlogic,dwc2` | U `amlogic,meson-g12a-usb` / `snps,dwc2`, shared glue controls role |
| `/usb2phy@ffe09000`, `/usb3phy@ffe09080` | Enabled vendor `amlogic,amlogic-new-usb2-v2` / `amlogic,amlogic-new-usb3-v2`; GPIOA_8 / GPIOAO_7 VBUS control | U AM6/W400 use fixed regulators and separate G12A USB2 and USB3/PCIe PHY bindings; USB3 regulator has a GPIO-provider mismatch, below |

U W400's `usb_pwr_en` literally uses `<&gpio GPIOAO_7 GPIO_ACTIVE_HIGH>`,
not `&gpio_ao`. At U, `GPIOAO_7=7` and main-provider offset 7 is GPIOZ_7.
Thus this is not equivalent to R22's AO-provider cell or D22's `&gpio_ao`:
resolve the apparent upstream board-description defect before enabling USB power.
A matching symbolic token is insufficient without its provider.

D22 W400, `mesong12b.dtsi`, AM6 base and `coreelec_g12b_common.dtsi` supply
these declarations. Cached USB descriptors show hub `1a40:0101` and device
`0781:5567` at 480 Mbit/s; a 5000 Mbit/s root hub alone does **not** prove an
external SuperSpeed device/port works. Storage serials/CIDs/contents not read.

U drivers: `drivers/mmc/host/meson-gx-mmc.c`,
`drivers/usb/dwc3/dwc3-meson-g12a.c`, `drivers/usb/dwc2/`,
`drivers/phy/amlogic/phy-meson-g12a-usb2.c` and
`drivers/phy/amlogic/phy-meson-g12a-usb3-pcie.c`. Defconfig requests
`CONFIG_MMC_MESON_GX=y`, `CONFIG_USB_DWC2=y`, `CONFIG_USB_DWC3=y`,
`CONFIG_USB_XHCI_HCD=y`; G12A glue/PHY defaults apply under dependencies.

**Next/check:** resolve SD polarity, voltage switching and eMMC speed/power
before changes. Driver reuse is supported, high-speed parity is not. Later
approve removable-media enumeration/integrity and each physical USB port's
speed/role/power tests. Internal eMMC writes, repartitioning and installers
require separate explicit authorization; existing enumeration grants none.

### Clocks, regulators and OPPs

R22 `/soc/hiubus@ff63c000/system-controller@0/clock-controller` is
`amlogic,g12b-clkc`; crystal description is 24 MHz. CPU phandles map A53 to
`/pwmao_d-regulator` (AO-CD channel 1, `pwm_ao_d_e`) and A73 to
`/pwmab_a-regulator` (AB channel 0, `pwm_a_e2`). Both describe 1500 ns PWM,
680000–1040000 microvolts and explicit voltage/duty tables. D22 W400/CoreELEC
files provide this structure. These are public DT constants, not measured rails.

R22 OPP tables span 500–1800 MHz (A53) and 500–2208 MHz (A73); top entries
are 1020000 and 1030000 microvolts. Cached cpufreq policies report
`arm-big-little`, CPUs `0 1` / `2 3 4 5`, min/max 500000/1800000 and
500000/2208000 kHz. Frequency endpoints do not establish successful transitions.

U W400 supplies A53 from `vddcpu_b`/AO-D and A73 from `vddcpu_a`/PWM-A,
but uses 1250 ns, continuous inverse duty range, 721000–1022000 microvolts.
U `meson-g12b-s922x.dtsi` tops out at **1992 MHz A53 / 1908 MHz A73**,
1001000 / 1022000 microvolts. Blindly selecting the larger frequency from
either tree is unsafe. Board revision, regulator transfer function and firmware
policy remain unresolved. R22 fixed rails include 12 V, 5 V, 3.3 V, 1.8 V and
1.2 V descriptions; U W400 additionally contains a VCC3V3 control FIXME and
explicit switched USB/5 V topology. Names do not prove board supply topology.

U reuse paths: `drivers/clk/meson/g12a.c`, `drivers/pwm/pwm-meson.c`,
`drivers/regulator/pwm-regulator.c`, `drivers/cpufreq/cpufreq-dt.c` and
`cpufreq-dt-platdev.c`. Defconfig requests `CONFIG_CPUFREQ_DT=y`,
`CONFIG_REGULATOR_PWM=y`, `CONFIG_REGULATOR_FIXED_VOLTAGE=y`,
`CONFIG_PWM_MESON=m`; G12 clock defaults follow `ARCH_MESON`.
C22 config instead requests vendor `CONFIG_AMLOGIC_MESON_CPUFREQ`,
`CONFIG_AMLOGIC_PWM_REGULATOR`, `CONFIG_AMLOGIC_PWM_MESON` and
`CONFIG_AMLOGIC_COMMON_CLK_G12A`.

**Next/check:** reconcile regulator identity, PWM conversion and safe OPP envelope
before DTS proposals. Later validate voltage/frequency transitions and stability
with agreed instrumentation, limits and stop conditions. No measured power,
voltage, frequency, efficiency or overclock entitlement here.

### Thermal

R22 sensor nodes `/p_tsensor@ff634594` and `/d_tsensor@ff800228` both advertise
`amlogic, r1p1-tsensor`. D22 `mesong12b.dtsi` specifies actual sensor registers
at `0xff634800` and `0xff634c00`: node names are not register evidence.
R22 SoC/DDR zone trips are 60000/75000 m°C passive, 85000 hot, 110000 critical;
first three hysteresis values 5000 m°C, critical 1000. Polling is 1000 ms,
passive 100 ms. Parent status is literally `okays`; nevertheless cached sysfs
contains `soc_thermal`/`power_allocator` and `ddr_thermal`/`step_wise`, plus
CPU and GPU cooling devices. Do not interpret the typo alone as runtime absence.

U common DTS uses `amlogic,g12a-cpu-thermal` / `amlogic,g12a-ddr-thermal`,
the same sensor register locations, AO secure calibration access and zero sensor
argument cells (vendor uses one). CPU trips are 85/95/110 °C, DDR 85/110 °C,
with 2 °C hysteresis. `drivers/thermal/amlogic_thermal.c` already exists;
`CONFIG_AMLOGIC_THERMAL` defaults with `ARCH_MESON`, `CONFIG_CPU_THERMAL=y`.
Probe configures hardware; it is not a passive experiment.

**Next/check:** audit calibration access, governor/cooling mapping and unit-safe
limits before approved thermal tests. No temperature/efuse/calibration values
were read; no measured thermal headroom, throttling or cooling performance claim.

### IR, keys, LEDs and suspend/wake

- R22 `/meson-remote` (`amlogic, meson-ir`) and `/meson-ir`
  (`amlogic,meson6-ir`) are both `okay`, share IRQ 196 and register descriptions
  at `0xff808040`/`0xff808000`, and select `remote_ao_input`. No rc-class entries
  were returned. Enabled nodes do not establish which driver owns the hardware.
  D22 CoreELEC includes define these alternatives. U AM6 inherits enabled IR
  (`amlogic,meson-gxbb-ir`) and chooses `rc-khadas`; supplied handset/keymap
  compatibility remains unknown. Reuse `drivers/media/rc/meson-ir.c`,
  `CONFIG_IR_MESON=m`; do not transplant vendor remote ABI by default.
- R22 `/gpio_keypad`: `amlogic, gpio_keypad`, one `power` key, code 116,
  GPIOAO_6 active-high, scan period 20, detect_mode 0. D22 AM6/CoreELEC files
  specify these values. U AM6/W400 omit this node; `gpio-keys` or
  `gpio-keys-polled` and existing `drivers/input/keyboard/gpio_keys*.c` are
  candidates, not a settled interrupt/polling/polarity translation.
  `CONFIG_KEYBOARD_GPIO=y`, `CONFIG_KEYBOARD_GPIO_POLLED=m`; C22 uses
  `CONFIG_AMLOGIC_GPIO_KEY=m`.
- R22 `/gpioleds` has green LED GPIOC_7 and sys LED GPIOAO_11, both active-high,
  `default-on`. Cached LED class names and `leds-gpio` driver/OF links agree.
  D22 AM6 base adds green; W400 adds sys LED. U lacks these board nodes but
  has `drivers/leds/leds-gpio.c`, `CONFIG_LEDS_GPIO=y`. LED labels are not a
  verified physical color/location or polarity observation.
- R22 `/psci` advertises `arm,psci-0.2`, SMC; idle descriptions use
  `0x00010000` / `0x01010000`. `/bl30_manager` is
  `coreelec,bl30_manager`, `okay`; `/ir_wakeup_key` describes eleven mappings.
  Neither proves installed firmware implements any given wake route. U uses
  `arm,psci-1.0`, SMC, `drivers/firmware/psci/`,
  `drivers/cpuidle/cpuidle-psci.c`, `CONFIG_ARM_PSCI_CPUIDLE=y`, and common
  Meson power-domain support. PSCI version strings do not establish equivalent
  suspend firmware or BL30 behavior. SDIO keep-power is only a description.

**GPIO translation warning:** D22 header assigns BOOT_12=38, GPIOC_6=48,
GPIOC_7=49, GPIOA_8=58; U assigns 37, 47, 48, 57. AO values above match.
Use symbolic bank/pin names with each tree's provider, never copy numeric cells.

**Next/check:** confirm physical handset/buttons/LEDs and translate to standard
bindings. Later test key events/debounce, LED states and selected wake sources
under explicit effects approval; waking from idle, suspend and power-off are
separate acceptance cases. No suspend, wake, BL301 injection, LED writes, key
press request or firmware inspection/execution was performed. Firmware wake
source and retained-rail topology remain blockers, not new-driver requirements.

## Binding and acceptance handoff

Relevant U bindings under `Documentation/devicetree/bindings/`:

- `serial/amlogic,meson-uart.yaml`
- `net/amlogic,meson-dwmac.yaml`
- `mmc/amlogic,meson-gx-mmc.yaml`
- `usb/amlogic,meson-g12a-usb-ctrl.yaml`
- `regulator/pwm-regulator.yaml`
- `thermal/amlogic,thermal.yaml`
- `media/amlogic,meson6-ir.yaml`
- `input/gpio-keys.yaml`, `leds/leds-gpio.yaml`, `arm/psci.yaml`

Each section supplies candidate acceptance checks, not approved thresholds or
permission to execute them. `drd.4` should carry forward memory/secure-reservation,
SD polarity, USB3 GPIO provider, PHY reset/timing, regulator/OPP and firmware-wake
unknowns explicitly.
`drd.5` selects required behavior/thresholds; `drd.6` assigns bounded source and
hardware work. Peripheral clock/radio/codec work remains `drd.2`; reservation
consumer/media capability analysis remains `drd.3`. Existing hardware/recovery
gates are unchanged. No shared feature matrix or kernel/config changed here.

## Collection and verification limits

Collection used read-only SSH with Python reading **selected** DT properties and
cached sysfs metadata: CPU online/policy limits, MemTotal, MDIO PHY IDs and
association symlinks, MMC type/name, USB IDs/speeds, thermal type/policy and LED
OF/driver links. Numeric DT properties were decoded as big-endian cells and
compared by controller register identity and symbolic GPIO names, not Linux bus
numbers. Initial heuristic string decoding misclassified zero/printable binary
cells; affected memory/OPP properties were reread with explicit numeric types.
Exploratory phandle scanning was not treated as a complete consumer graph.

No full DT, bootargs, device serials, MACs, storage IDs, credentials, calibration,
register contents or security-key data are included. Node `reg` properties are
addresses described in DT, **not hardware reads**. No electrical facts are
inferred from this metadata. Source constants are not measured calibration.

C22 and D22 recursive trees returned `truncated=false`. Retrieved D22 DTS files,
GPIO header, C22 config, unpack script and complete HID patch were checked
against Git blob hashes (allowing only fetch helper's extra terminal newline).
An initially truncated tree response and patch response were rejected and
refetched completely. Initial guessed common_drivers recipe path returned 404;
tree discovery supplied the correct path. `agnt doctor --json` after collection
tool failures reported no hard failures, but Beads health unverified and generic
verification prerequisites absent; no environment repair was attempted.

U paths/config declarations and binding existence were checked from the pinned
Git tree. Private collection evidence is retained at
`.pi/runs/drd.1-platform/evidence/`: `live-detail.txt` supersedes heuristic numeric
decoding; `live-associations.txt` records driver/class associations and PM nodes.
Independent source review caught the U USB3 GPIO-provider mismatch; exact pinned
source/header inspection confirmed it. Documentation links, category coverage,
privacy and whitespace checks are required before commit. No new kernel build/schema run is warranted for this
report; [prior compilation evidence](baseline-build.md) remains separate from
runtime acceptance. This completes bounded evidence planning, not hardware parity.

[kernel]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux/package.mk
[common]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-drivers/amlogic/common_drivers/package.mk
[options]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/options
[config]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/linux/linux.aarch64.conf
[board]: https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/arch/arm64/boot/dts/amlogic/g12b_s922x_ugoos_am6b_4g.dts
