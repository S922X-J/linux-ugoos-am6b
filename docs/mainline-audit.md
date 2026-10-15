# Mainline-first AM6B+ audit

Date: 2026-10-15. Work: `linux-ugoos-am6b-ocs`.
[Executed plan](../.pi/plans/2026-10-15-mainline-audit-plan.md).
This is source analysis plus passive vendor-runtime evidence, **not mainline
board support or permission to boot**. No kernel/config changes were made.

## Result

Much of the platform already exists upstream. Start with board integration,
not a vendor-driver transplant. HYM8563 RTC and ES8388 codec drivers already
exist and ARM64 defconfig requests both as modules. RTC remains the smallest
conditional pilot, but its probe changes registers and disables its clock output.
We must establish whether anything uses that output before deployment.

The earlier [feature inventory](feature-matrix.md) remains the detailed
media/package boundary reference. This audit refreshes its upstream-first
classification and adds actual board observations; it does not repeat its
entire licensing or external-module investigation.

## Evidence revisions and limits

- **U:** upstream v7.2, `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`;
  unchanged local `linux/` HEAD. All unqualified source paths below are relative
  to this kernel tree at U.
- **V:** vendor reference `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f`;
  inspected with `git show`/`git grep`, without checkout.
- **H:** upstream advertised HEAD `045958acaa75205b31578cb22c4345e28dd2e4bf`,
  obtained with `git -C linux ls-remote upstream HEAD refs/tags/v7.2 refs/tags/v7.2^{}`.
  Six files were fetched from the official Torvalds mirror at that exact hash;
  this is a bounded freshness check, not a whole-tree tip audit. No refs/pins
  were updated and H was not fetched into the local Git repository.
- **R:** authorized read-only SSH to the user's running unit, CoreELEC
  `21.3-Omega_nightly_20251102`, build
  `ae568d46f2c86d346294f4527cdde022acdcb7a0`, Linux 4.9.269. Live DT reports
  `UGOOS AM6B` / `g12b_AM6b_b4g`; CPU reports S922X rev b. R is **not** V:
  source correspondence to the installed nightly remains unproven.

Prior [baseline compilation](baseline-build.md) produced Image, AM6 DTB and
modules with matching final hashes. It did not test this unit. R's registered
RTC/codec and existing USB mounts are vendor-runtime facts only. No mainline
boot or feature tests, RTC reads, bus scans, driver reloads or hardware writes
were requested in this audit. SSH may generate normal system logs.

## What already exists

**Existing** means upstream implementation/description exists, not verified
AM6B+ behavior. **Board gap** means reuse an existing driver after resolving
wiring. Other classifications distinguish driver capability, firmware/userspace
and missing evidence. Every row remains hardware-unverified on mainline.

| Area | Mainline evidence at U | Classification and next action |
| --- | --- | --- |
| CPU, serial, platform | `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts` includes `meson-g12b-w400.dtsi`, which includes `meson-g12b.dtsi` and `meson-g12b-s922x.dtsi`; UART-AO enabled | **Existing + board uncertainty.** Compare AM6B power/OPPs, reservations and loader fixups; do not import vendor platform wholesale. W400 literal memory is 1 GiB versus R's roughly 4 GiB configuration; loader behavior remains unresolved. |
| Ethernet | W400 external RGMII PHY, reset/IRQ and TX delay; `drivers/net/ethernet/stmicro/stmmac/dwmac-meson8b.c` matches G12A | **Existing.** Confirm actual PHY/timing and later test link; no demonstrated new MAC-driver need. |
| SD/eMMC and USB | W400 enables SD/eMMC; AM6 USB host/power; `drivers/mmc/host/meson-gx-mmc.c`, `drivers/usb/dwc3/dwc3-meson-g12a.c` | **Existing + board uncertainty.** R runs from removable USB, not evidence of upstream boot or safe internal-storage writes. |
| GPU | `drivers/gpu/drm/panfrost/panfrost_gpu.c` includes G52; `panfrost_drv.c` matches G12A Mali; common DTS describes GPU | **Existing + userspace gap.** Use compatible Mesa, not vendor fbdev Mali binary ABI. Performance/API parity untested. |
| HDMI/CEC | W400 enables HDMI/CECB; `drivers/gpu/drm/meson/meson_encoder_hdmi.c` attaches HDR metadata but constrains max_bpc to 8–8 | **Existing display + capability gap.** Metadata support is not a deep-color/HDR parity claim. |
| Video decode | `drivers/staging/media/meson/vdec/vdec_platform.c`, `vdec_formats_g12a`, lists VP9/H.264 (3840×2160), MPEG-1/2 (1920×1080), and firmware paths | **Existing partial driver + firmware/userspace gap.** No HEVC entry in this table; HEVC-named engine serves VP9. No complete decode parity inferred; inspect firmware rights and V4L2 pipeline before porting. |
| Dolby and HD audio parity | AM6 ASoC HDMI/SPDIF routes exist; earlier inventory traces vendor Dolby callbacks/external modules and private media ABI | **Unresolved pipeline/rights gap.** No complete upstream equivalent established. Do not equate eight PCM channels with all lossless bitstream formats. Dolby was not re-audited tree-wide here. |
| Analog audio | `sound/soc/codecs/es8328-i2c.c` matches ES8388; `Documentation/devicetree/bindings/sound/everest,es8328.yaml`; no ES8388 route in AM6/W400 | **Board gap.** R registers `es8388` at `3-0010`; requires supplies, MCLK, routes and jack evidence, not a new codec driver. |
| Wi-Fi/BT | W400 SDIO Broadcom node, AM6 UART Broadcom BT; `drivers/net/wireless/broadcom/brcm80211/brcmfmac/of.c`, `drivers/bluetooth/hci_bcm.c` | **Existing driver families + board/firmware uncertainty.** Upstream reset GPIOX_6 differs from V's Wi-Fi power GPIOAO_10. Exact radio ID, firmware/calibration and sequencing remain unresolved; do not assume those two properties are interchangeable. |
| RTC | `drivers/rtc/rtc-hym8563.c`, `Documentation/devicetree/bindings/rtc/haoyu,hym8563.yaml`; absent from AM6/W400 | **Board gap with probe side effects.** Detailed analysis below. No vendor RTC-driver port needed on current evidence. |
| IR/LED/key | AM6 inherits enabled IR and selects `rc-khadas`; `drivers/media/rc/meson-ir.c`; V declares LED/key nodes absent from AM6/W400 | **Existing IR; board/keymap gaps.** No automatic substitution for approved RTC pilot; handset, GPIO polarity and wake remain unverified. |
| Thermal/DVFS/suspend | S922X OPPs, W400 PWM regulators and common thermal/PSCI descriptions; `drivers/thermal/amlogic_thermal.c`, `drivers/cpufreq/cpufreq-dt.c` | **Existing mechanisms + safety/firmware uncertainty.** Vendor OPPs and wake firmware differ. No stress/suspend tests or BL301 injection. |

`arch/arm64/configs/defconfig` requests `CONFIG_I2C_MESON=y`,
`CONFIG_RTC_DRV_HYM8563=m`, `CONFIG_SND_SOC_ES8328_I2C=m`,
`CONFIG_DRM_PANFROST=m`, `CONFIG_VIDEO_MESON_VDEC=m`,
`CONFIG_BRCMFMAC=m`, and `CONFIG_BT_HCIUART_BCM=y`.
These are configuration inputs, not evidence that a node binds or a feature works.

## RTC: source-to-board mapping

### Upstream implementation already landed

Local path introduction history (`git log --diff-filter=A --format=... -- PATH`):

| Component | Introduction commit | Commit date |
| --- | --- | --- |
| AM6 DTS | `2cd2310fca4cd3b42ef07f7424b7a5aa7ba86b68` | 2019-10-07 |
| HYM8563 driver | `dcaf038493525604e3d1648d5761a852e8db2bf9` | 2014-01-23 |
| ES8328 codec/I²C support | `567e4f98922ce5542f8c2aa469a0c6ddf182b6ea` | 2014-08-16 |

Dates are commit dates, not asserted release dates. These establish existing
upstream work, not that it was copied from this particular vendor branch.

### Controller and pins

R has `rtc0` named `hym8563` and I²C `3-0051` bound to `rtc-hym8563`.
Its OF node is `/soc/cbus@ffd00000/i2c@1c000/hym8563@51`.
Passive property reads found:

- Controller compatible `amlogic,meson-g12b-i2c`, status `okay`.
- `reg` cells `<0 0x1c000 0 0x20>` and frequency 100000 Hz.
- `pinctrl-0` phandle `0x24`, matching
  `/pinctrl@ff634480/i2c3_pins2`, groups `i2c3_sda_a` / `i2c3_sck_a`.
  Alternative H-bank group has phandle `0x36`, not selected.

At U, `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi` has `i2c3`
with the same register offset/extent under the CBUS mapping, but compatible
`amlogic,meson-axg-i2c` and default status `disabled`. AM6/W400 do not enable it.
`drivers/pinctrl/meson/pinctrl-meson-g12a.c` maps A-bank groups to GPIOA_14
(SDA) and GPIOA_15 (SCK). Thus controller/register identity and pin groups,
not just the Linux bus number 3, support the candidate upstream mapping.
Upstream runtime bus numbering need not remain 3.

V's `arch/arm64/boot/dts/amlogic/g12b_s922x_ugoos_am6b_2g.dts` inherits
`g12b_s922x_ugoos_am6_2g.dts`, which declares RTC at `0x51`. Through
`coreelec_g12b.dtsi`, the `g12b_a311d_w400.dts` base enables I²C3 at 100 kHz
with `i2c3_master_pins2`. `mesong12b.dtsi` defines that group with pull-ups;
U's A-bank groups use `bias-disable`. **Electrical pull-ups and drive-strength
translation still need review; matching group names does not settle them.**

### Minimal future board description, not a patch yet

Candidate work is enabling the mapped controller with confirmed pinctrl and
adding `rtc@51` using the existing driver. The upstream binding requires
`compatible`, `reg`, and `#clock-cells = <0>`; interrupt and wakeup declarations
are optional. Do not blindly copy vendor `clock-frequency = <32768>` into the
RTC node or import vendor GPIO numbers, clock consumers or alarm policy.
Select exact AM6B board identity/file only after remaining board checks.

**Probe is not read-only.** At U:

- `hym8563_init_device()` writes CTL1, clears stop, disables alarm/timer
  interrupts and clears pending flags in CTL2.
- With `CONFIG_COMMON_CLK`, `hym8563_clkout_register_clk()` writes zero to
  CLKOUT before registering the clock provider. That disables clock output.
- R/V describe an output named `xin32k`. Its actual consumers, power topology,
  external pull-ups and backup-battery behavior have not been established.

Consequently, even a time-read-only userspace test cannot authorize the probe.
Do not disable CLKOUT on the board experimentally to discover its consumers.
Keep this as a board-integration candidate until recovery and clock dependencies
are resolved. No RTC patch, set-time operation or driver binding change here.

## Freshness check against advertised upstream HEAD

Search located the official Torvalds source mirror. `agnt web-fetch --raw
--max-chars 200000` returned HTTP 200 for the six H files below. Comparison
normalizes terminal newlines added by the fetch helper, nothing else.

| H file | Difference from U |
| --- | --- |
| [AM6 DTS][h-am6] | None |
| [W400 DTS include][h-w400] | None |
| [G12 common DTS include][h-common] | None |
| [Decoder format table][h-vdec] | None |
| [HYM8563 driver][h-rtc] | `struct clk_init_data init` becomes zero-initialized `init = {}`; probe side effects remain |
| [HDMI encoder][h-hdmi] | DRM bridge hook changes from `atomic_reset` to `atomic_create_state`; max_bpc still 8–8 |

Initial default-length fetches truncated three files; those comparisons were
rejected and repeated with the explicit larger limit, confirming complete file
endings before accepting the differences. No truncated response is treated as
upstream deletion. H is not a new selected baseline. Other files/new board
files, subsystem changes, patch queues and stable backports were not exhaustively
searched; this report does not claim that no relevant work exists elsewhere.

## Next work and gates

[RTC/radio follow-up](rtc-radio-dependencies.md) now identifies BCM43752 SDIO
support already present in U, traces vendor PWM/GPIO metadata, and finds no RTC
references in 57 decoded live DT clock properties. That narrows uncertainty;
it does not establish physical wiring or authorize probe/boot.

1. Trace exact installed-build source correspondence, radio power/timing and
   firmware provenance; retain unresolved external RTC clock consumers. No driver
   port is justified for the existing RTC/codec or observed Wi-Fi ID on this evidence.
2. Prepare a separate, evidence-backed board DTS proposal after clock/power and
   pin bias questions are resolved. The current milestone contract still gates
   pilot implementation on a stable baseline; changing that order needs review.
3. Before any boot/probe, establish UART voltage/pinout, backups, validated
   recovery, actual loader behavior and a nonpersistent boot path. User currently
   has no UART/recovery/measurement setup. Existing `aml_autoscript` contains
   `defenv`/`saveenv`; removable media alone does not make it safe.

Verification for this documentation: pinned source paths/history, six complete
H source comparisons, live I²C phandle/group reads, relative links and Git diff
checks. No new build was needed; previous build evidence is explicitly separate.
Epic and hardware gate remain open; this bounded audit does not complete them.

[h-am6]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts
[h-w400]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi
[h-common]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi
[h-vdec]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/drivers/staging/media/meson/vdec/vdec_platform.c
[h-rtc]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/drivers/rtc/rtc-hym8563.c
[h-hdmi]: https://raw.githubusercontent.com/torvalds/linux/045958acaa75205b31578cb22c4345e28dd2e4bf/drivers/gpu/drm/meson/meson_encoder_hdmi.c
