# RTC clock and radio dependency audit

Date: 2026-10-15. Work: `linux-ugoos-am6b-ocs`.
Follow-up to [mainline audit](mainline-audit.md), using the same U/V/R revisions.
User authorized autonomous progress within existing read-only boundaries.
No probe, radio scan, firmware load, driver reload, clock-register read, RTC
read/set, service change or boot. No firmware/NVRAM contents were acquired.

## Conclusions

- Live SDIO IDs identify the BCM43752 device family, already matched by upstream
  `brcmfmac`. The baseline includes later firmware-vendor and block-size fixes.
  Do not start a vendor Wi-Fi driver port on this evidence.
- No live DT clock reference points to the RTC. Vendor Wi-Fi describes a
  separate PWM source. This narrows the clock dependency question but does not
  prove the RTC output is physically unconnected or unused outside Linux DT.
- Vendor reference RTC probe already disables CLKOUT. It also contains an
  optional invalid-time overwrite patch; running configuration enables that
  option. Do not import that behavior into the read-time-only pilot.

## RTC: what was actually checked

Passive SSH reads collected only `phandle`, `#clock-cells`, `clocks`,
`assigned-clocks`, and `assigned-clock-parents` properties beneath
`/sys/firmware/devicetree/base`. Host Python decoded big-endian 32-bit cells,
resolved each provider's declared argument count, and handled zero placeholder
phandles. Its endian self-check passed; every property decoded without an
unknown provider or truncated specifier. No raw value search was substituted
for phandle parsing.

- RTC node `/soc/cbus@ffd00000/i2c@1c000/hym8563@51`: phandle `0xc3`,
  `#clock-cells = <0>`.
- **57 clock-reference properties decoded; zero references to `0xc3`; zero
  unresolved properties.** This includes descriptions of disabled devices;
  it says nothing about consumers absent from DT or external wiring.
- Searching V's `drivers/` for literal `"xin32k"` found Rockchip clock tables,
  not an Amlogic consumer. AM6 DTS occurrences declare the output name.
  Dynamically constructed names and external modules are not excluded.
- Running `/proc/config.gz` reports `CONFIG_COMMON_CLK=y`,
  `CONFIG_RTC_DRV_HYM8563=y`, `CONFIG_RTC_DRV_HYM8563_SHW_PATCH=y`.

At V, `drivers/rtc/rtc-hym8563.c:hym8563_clkout_register_clk()` writes zero
into CLKOUT, as U does. Under `CONFIG_RTC_DRV_HYM8563_SHW_PATCH`, probe clears
the voltage-low flag and writes a fixed seven-byte calendar when it judges time
invalid. R's config matches the option name, but V is not proven to be the exact
running source. Neither the current register value nor a past execution of that
branch was measured. No clock debugfs summary was read: clock-provider callbacks
can access hardware, which is unnecessary for this metadata investigation.

## Radio identity and existing upstream support

R's `/sys/bus/sdio/devices/sdio:0001:1` and `:2` expose:

```text
vendor:  0x02d0
device:  0xaae8
modalias: sdio:c00v02D0dAAE8
driver:  bcmsdh_sdmmc
```

`wlan0` points to that vendor driver; `dhd` is loaded out of tree. No connection,
RF capability, throughput or Bluetooth identity test was performed. Bus ID is
not proof of the module maker, PCB marking, die revision or antenna layout.

At U, verify these files:

- `include/linux/mmc/sdio_ids.h`: `SDIO_DEVICE_ID_BROADCOM_43752 = 0xaae8`.
- `drivers/net/wireless/broadcom/brcm80211/brcmfmac/bcmsdh.c`: device table
  matches that ID with firmware vendor **WCC**, and F2 block size is 256 bytes.
- `drivers/net/wireless/broadcom/brcm80211/brcmfmac/sdio.c`: chip mapping uses
  `brcmfmac43752-sdio`, with binary/NVRAM/CLM request handling.
- `drivers/net/wireless/broadcom/brcm80211/brcmfmac/Kconfig`: SDIO support
  defaults on when dependencies allow and selects BCDC/FW_LOADER. Defconfig
  already requests `CONFIG_BRCMFMAC=m`; no config edit was justified here.

All three commits are ancestors of U:

| Commit | Purpose | Commit date |
| --- | --- | --- |
| `d2587c57ffd8dcad04171dfd203dcc4ff98e4782` | Initial 43752 SDIO IDs/initialization | 2021-08-21 |
| `74e2ef72bd4b25ce21c8f309d4f5b91b5df9ff5b` | Correct firmware vendor from CYW to WCC | 2025-09-03 |
| `29ab31f3f27157648f2f7e6d5e1fd9792fdf0614` | Use 256-byte F2 blocks | 2026-07-21 |

The last commit reports testing on a different board; its result is not an
AM6B+ performance claim. An eventual stable/LTS choice should check these fixes
rather than assuming version-independent support.

## Board dependencies still needing translation

Live DT `/wifi` has compatible `amlogic, aml_wifi`, status `okay`:

| Property | Observed resolution | Meaning/limit |
| --- | --- | --- |
| `power_on_pin` | `<0x1e 10 0>`; provider AO GPIO bank | GPIOAO_10, matching V AM6 override; not U W400's GPIOX_6 reset |
| `interrupt_pin` | `<0x1d 73 0>`; provider peripheral GPIO bank | V GPIOX_7; U GPIOX_7 number is **72**, so never copy numeric cells across bindings |
| `pinctrl-0` | `0x5c` → `/pinctrl@ff634480/pwm_e`, group/function `pwm_e` | U pinctrl maps PWM_E to GPIOX_16 |
| `pwm_config` | `0x5d` → `/wifi_pwm_conf` | Vendor two-channel PWM configuration, not a standard clock-phandle property |
| Child PWM specs | Provider `0x5e` → `/soc/cbus@ffd00000/pwm@19000`; channels 0/2, periods 30541/30500 ns, duty 15270/15250 ns, times 10/12 | V driver configures both outputs; do not mechanically convert vendor channel 2 to an upstream PWM specifier |

Source mapping: V `include/dt-bindings/gpio/meson-g12a-gpio.h` versus U file
of the same name; U `drivers/pinctrl/meson/pinctrl-meson-g12a.c`.
V `drivers/amlogic/wifi/wifi_dt.c` obtains PWM configuration from `pwm_config`,
applies duty/period and vendor `pwm_set_times`, then enables both channels.
Its power path uses separate `power_on_pin_level`/open-drain semantics.
Those controls and timing need tracing before mapping to upstream `mmc-pwrseq`;
a flag/name resemblance is not sufficient. U W400 instead describes a standard
32768-Hz `pwm-clock` source. No waveform or electrical supply was measured.

## Firmware and Bluetooth boundary

Only installed filenames were listed under `/usr/lib/firmware/brcm`:
`fw_bcm43752a2_ag.bin`, its `_p2p` and `_apsta` variants,
`clm_bcm43752a2_ag.blob`, `BCM43752A2.hcd`, `43752A2.hcd`, and other 43756
files. These corroborate available packages, **not which file is loaded**.
The `dhd` firmware/NVRAM parameters both name the directory, not a selected file.
No binary compatibility, license, calibration or hash claim follows from names.

U `drivers/net/wireless/broadcom/brcm80211/brcmfmac/of.c` derives board type
from `brcm,board-type` or root compatible; `firmware.c` uses board-specific
alternate filenames. A future AM6B compatible can therefore change firmware
lookup. Do not rename/copy vendor firmware to satisfy the loader without a
separate rights, compatibility and board-calibration review. Bluetooth module
presence (`hci_uart`, `btbcm`) and installed HCD names do not establish the
controller's identity, wiring or selected patch file.

## Installed-build recipe correspondence

Following R's reported `BUILD_ID`, the official [Amlogic-ng options][r-options]
select `LINUX="amlogic-4.9"`. The [kernel recipe][r-kernel] at that build commit
selects **K = `0241805fd0dc6ef5d0ab17d5dcd58e1eb75a0d13`**, with recipe archive
SHA-256 `839e8dd2d11a507ed2c22b8732d1db506cdeb01c03cca1cc361def0fe7bf7d3c`.
Both complete text files returned HTTP 200. K already exists in local vendor
history; no source fetch or checkout was needed.

A scoped `git diff V K` is empty for RTC driver, vendor Wi-Fi glue, GPIO binding,
all AM6/AM6B DTS variants, `mesong12b.dtsi`, W400 base and the CoreELEC common/
G12-common/G12B includes inspected here. This strengthens relevance of those V
source observations to R's declared build. It is **recipe correspondence**, not
a verified binary-to-source match: package patches, build overrides, external
modules and the actual installed image have not been reconstructed or attested.
The archive hash is a recipe value; no source archive was downloaded or hashed.
In particular, the recipe names `PKG_PATCH_DIRS="$LINUX"`; do not omit patch
selection when attempting exact reproduction.

## Next safe boundary

[Delivered-software inventory](delivered-software.md) now records selected
firmware logs, exact installed hashes, major external recipes and source-derived
kernel/media patch selection. User vouches for the advertised installation and
limits current work to read-only collection; recovery is not a prerequisite for
that work. Earlier unknown-selection statements above retain their audit scope.
Further source work can review radio power/timing translation and firmware
provenance. No missing RTC or BCM43752 driver has
been demonstrated. A provisional DTS design remains possible; actual pilot
implementation/deployment still follows the approved milestone gates.

Hardware blockers remain: physical PCB/power/pull-ups, UART voltage/pinout,
verified backups/recovery and a reviewed nonpersistent boot path. No generic
instruction to work autonomously grants writes, firmware acquisition/loading,
VM startup or a boot attempt.

[r-options]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/devices/Amlogic-ng/options
[r-kernel]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux/package.mk
