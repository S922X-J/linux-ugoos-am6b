# AM6B+ feature inventory and provenance gaps

Bead: `linux-ugoos-am6b-ocs.1`. Inspected 2026-10-15. Review checkpoint,
**not a supported kernel, build result, or authorization to boot/flash**.

Later checkpoint: [mainline-first audit](mainline-audit.md) refreshes upstream
classification, compares selected files against advertised upstream HEAD, and
adds authorized vendor-runtime RTC/bus evidence. [Baseline build](baseline-build.md)
now establishes compilation only. Statements below about no build/board access
retain the original inventory's historical scope, not current project status.

## Conclusions

- Upstream already has much of the S922X/G12B platform and an **AM6** device
  tree. That is a starting point, not verified AM6B+ wiring or feature parity.
- CoreELEC's media stack is more than its kernel: external decoder modules,
  microcode, vendor userspace, graphics libraries and an external Dolby module
  matter. A kernel-only rebase cannot reproduce this stack.
- Recommend an unmodified upstream cross-build first, then a recovery-gated
  serial/initramfs boot. Prefer a small, measured board-description port over
  rebasing the whole 4.9 vendor tree. No implementation is selected here.
- User feature priorities remain **unconfirmed**: especially Dolby Vision
  profiles/FEL, HDR bit depth, lossless passthrough, Wi-Fi and wake behavior.
  Ranking below reflects feasibility/risk, not the user's value ranking.

## Evidence rules and revision keys

| Key | Source | Immutable revision |
| --- | --- | --- |
| U | `linux/`, upstream v7.2 | `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |
| V | `linux/`, CoreELEC 21.2 vendor kernel, 4.9.269 | `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f` |
| C | CoreELEC 21.2-Omega build metadata | `17216dc1e0f47843b8c3bd3d54222384b8daaf5b` |
| M | CoreELEC external media modules selected by C | `7544d402a4e528767775c38b2499c691180f09c1` |

See [source setup and lineage](linux-sources.md) for local Git access and the
v4.9 common ancestor. Paths below are repository-relative at the stated pin,
not assertions about today's branch tips. DTS filenames in the matrix are
under `arch/arm64/boot/dts/amlogic/` in U or V. Source inspection used
`git -C linux show <SHA>:<path>` and scoped `git grep`/`ls-tree`; no checkouts.

**H** = high confidence in the cited source/recipe fact; **M** = integration
inference requiring confirmation; **?** = unknown. These are not hardware
support ratings. Every row has **build: not tested; hardware: not tested**.
Recipe configuration is requested build input, not proof of a built artifact.
Negative findings are limited to the named implementation at the pinned revision.

**K** in dependency cells means inspectable kernel source, governed by Linux's
GPL-2.0 terms and individual file notices; it does not assign a blanket license
to firmware or every imported file. U AM6/W400 DTS files are GPL-2.0+ OR MIT;
U Meson vdec is GPL-2.0+, Meson HDMI encoder GPL-2.0-or-later, Panfrost GPL-2.0.
U MMC, RTC and ES8328 I²C drivers are GPL-2.0-only; Broadcom `brcmfmac/sdio.c`
is ISC and `drivers/bluetooth/btbcm.c` GPL-2.0-or-later. V Dolby integration, PM,
thermal and cpufreq files carry GPL-2.0-or-later notices. V AM6B DTS has no
per-file license header: preserve provenance and review licensing before copying.
This is a boundary inventory, not a complete license-compliance audit.

## Feature matrix

| Feature | Upstream at U | CoreELEC/vendor at V + C | Dependencies, gaps and confidence |
| --- | --- | --- | --- |
| Board identity | `meson-g12b-ugoos-am6.dts` identifies `ugoos,am6`, S922X/G12B; inherits W400 and S922X OPPs. No AM6B-specific identity in this board file. | `g12b_s922x_ugoos_am6b_2g.dts` inherits AM6, substitutes ES8388 for RT5651; 4G and revision-A variants exist. C [DTB packaging][c-dtb] bundles all four into `g12b_s922x_ugoos_am6b.dtb`. | K; actual PCB revision, SoC suffix and runtime-selected variant **?**. U W400 literal memory is 1 GiB; V 4G usable-memory is `0xF5000000`. Bootloader fixups/reservations unverified; do not copy memory maps. Source **H**, board match **?**. |
| Video decode: H.264, VP9, MPEG-1/2 | `drivers/staging/media/meson/vdec/vdec_platform.c`, `vdec_formats_g12a`: H.264/VP9 up to 3840×2160, NV12M; MPEG-1/2 up to 1920×1080, NV12M/YUV420M. Stateful V4L2 mem2mem in `vdec.c`; inherited G12 common DTS selects `amlogic,g12a-vdec`. | C [media recipe][c-media] selects H264/single+multi/MVC, VP9, MPEG12/MPEG2_MULTI and other modules from M. V provides private AMSTREAM ABI and vframe infrastructure, not the complete decoder implementation. | K + M source + microcode + userspace. U requests `meson/vdec/g12a_h264.bin`, `g12a_vp9.bin`, `gxl_mpeg12.bin`; blobs not verified here. U `vdec/TODO` warns of stateful compliance/userspace and MPEG dynamic-resolution limitations. Dimensions do not prove fps, profiles, 10-bit output or flawless playback. Source **H**, pipeline **?**. |
| Video decode: HEVC, legacy formats, AV1 | No HEVC, AV1, MPEG-4, VC-1, AVS/AVS2, RealVideo or MJPEG entries in U `vdec_formats_g12a`. `vdec_hevc.c` is an engine used by VP9, not evidence of a HEVC codec. | C requests H265, MPEG4, VC1, MJPEG, REAL, AVS, AVS2 and AV1 modules. M [decoder Makefile][m-make] wires codec directories; [HEVC source][m-hevc] contains firmware-backed implementation. Manufacturer [specifications][ugoos-product] advertise HEVC Main10/VP9 Profile 2 and legacy formats. | C installs M `firmware/` into `video/`; tree contains `video_ucode.bin` and `h264_enc.bin`. Recipe says GPL for package, not proof of microcode source/license completeness. AV1 enum/module is multi-SoC code, **not S922X AV1 evidence**; manufacturer list lacks AV1. Per-format profile/fps/interlace tests and firmware rights **?**. Source **H**, advertised limits unverified. |
| Dolby Vision | No Dolby-specific implementation found in U `drivers/gpu/drm/meson`; no equivalent complete pipeline established. | V `drivers/amlogic/media/enhancement/amdolby_vision/amdolby_vision.c` exports `register_dv_functions`, uses external parser/control callbacks. C config enables Dolby integration; [loader][c-dovi] loads `dovi.ko`/`dovi_vs10.ko` from local storage or Android vendor partition. | K glue is not the external Dolby implementation. Module source, exact binary/hash, license/redistribution rights, secure-firmware coupling and U ABI compatibility **?**. C MIT `libdovi` metadata library is **not** this kernel module. Profiles 5/7/8, MEL/FEL, TV-led/LLDV and licensed content path untested. Source **H**, port feasibility **low/unknown**. |
| HDR and HDMI display/CEC | U `drivers/gpu/drm/meson/meson_encoder_hdmi.c` attaches HDR output metadata but fixes `max_bpc` to 8–8. `meson_dw_hdmi.c` permits YCbCr 4:2:0 and DRM InfoFrames. W400 enables HDMI and CECB. | V `drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/hdmi_tx_main.c` has HDR/PQ/HLG, DV and HDR10+ packet callbacks; C enables vendor media/CEC configuration. | K + display userspace, EDID and receiver behavior. HDR metadata does not prove 10/12-bit scanout or correct HDR conversion. 4K60 modes, chroma, range, HDCP, HDR10+, CEC interoperability **?**. Manufacturer “HDMI 2.1 and 2.0” wording does not establish FRL/VRR support. Source **H**, end-to-end **?**. |
| HDMI audio and passthrough | U AM6 sound card routes eight-channel I²S HDMI and SPDIF through Meson ASoC; `sound/soc/meson/axg-spdifout.c` programs IEC958 status. | V `drivers/amlogic/media/vout/hdmitx/hdmi_tx_20/hdmi_tx_audio.c` handles DTS-HD, DTS-HD MA and MAT/MLP; `hw/hdmi_tx_hw.c` labels MAT HBR. `sound/soc/amlogic/auge/spdif.c` also handles HD codec types. | K + ALSA/Kodi/receiver. PCM topology and IEC958 alone do not prove TrueHD/Atmos or DTS-HD MA/DTS:X passthrough. Need bitstream transport, channel-map/rate and receiver tests, not merely sound output. Source **H**, parity **?**. |
| Analog audio | U `sound/soc/codecs/es8328-i2c.c` recognizes ES8388, but U AM6 card only describes HDMI/SPDIF routing. | V AM6B declares ES8388 at I²C3 `0x10`, jack GPIOH_4 and vendor volume defaults; replaces inherited RT5651. | K; candidate board port, not a new codec driver. U `Documentation/devicetree/bindings/sound/everest,es8328.yaml` requires clock/supply declarations and ES8388→ES8328 fallback; vendor properties cannot be pasted unchanged. Actual routing, rails, MCLK and jack wiring **?**. Delta **H**, integration **M**. |
| GPU | U `drivers/gpu/drm/panfrost/panfrost_gpu.c` recognizes G52; `panfrost_drv.c` matches G12A Mali/Bifrost. G12 common DTS describes GPU and OPPs. | C [gpu-aml recipe][c-gpu] builds external Bifrost r12p0 driver; [opengl-meson][c-gl] installs precompiled fbdev Mali EGL/GLES libraries, not Panfrost userspace. | U K plus separately selected Mesa/userspace; API versions/conformance not assessed. C kernel package says GPL, userspace recipe explicitly **nonfree**. No binary ABI bridge to Panfrost assumed. Source/recipe **H**, graphics performance/API parity **?**. |
| Ethernet | U W400 enables external RGMII PHY, annotated RTL8211F, max 1 Gbit/s, GPIO reset/IRQ and 2 ns TX delay. `drivers/net/ethernet/stmicro/stmmac/dwmac-meson8b.c` provides G12A glue. | V `coreelec_g12b.dtsi`/`coreelec_g12b_a.dtsi` select external PHY and calibration overrides; `drivers/net/ethernet/stmicro/stmmac/dwmac-meson.c`. | K, PHY and board timing. No separate firmware established as necessary by this inventory. PHY ID, link stability, throughput and suspend behavior **?**. Good baseline test, not evidence a driver port is needed. Source **H**. |
| Wi-Fi / Bluetooth | U W400 has Broadcom SDIO, power sequence GPIOX_6 and `keep-power-in-suspend`; AM6 UART-A has Broadcom BT, RTS/CTS and GPIOX_17 shutdown. Drivers: `drivers/net/wireless/broadcom/brcm80211/brcmfmac/`, `drivers/bluetooth/hci_bcm.c`. | V AM6 overrides Wi-Fi power to **GPIOAO_10**; base W400 also describes BT GPIOX_19 `gpio_hostwake`. C [distribution options][c-distro] select external ap6xxx; [firmware recipe][c-brcm] supplies Broadcom firmware/HCDs, with other vendors in device options. | K + external driver/firmware/NVRAM/calibration, BlueZ/userspace. Product advertises Wi-Fi 6 2×2/BT 5, not exact chip/module ID. GPIOX_6 versus GPIOAO_10 must be resolved, not blindly replaced. U `brcmfmac/of.c` derives board type from root compatible, so a new board identity can also change firmware lookup. Package GPL label does not settle blob rights. Radio identity, regulatory data, throughput and wake **?**. Source **H**, board mapping **?**. |
| Storage / USB | U W400: SD 4-bit/50 MHz, eMMC 8-bit/100 MHz; AM6 USB host mode with power supplies. `drivers/mmc/host/meson-gx-mmc.c`, `drivers/usb/dwc3/dwc3-meson-g12a.c`. | V W400 eMMC requests 200 MHz; `coreelec_common.dtsi` overrides `caps2` to HS200, not inherited HS400. AM6 powers USB2 via GPIOA_8, USB3 via GPIOAO_7 and selects default-host. | K + boot firmware and media. Advertised 32 GB eMMC, 1×USB3 + 3×USB2 from product page, not measured. Tuning, physical ports, role switching and sustained I/O **?**. Never infer safe eMMC writes from enumeration. Source **H**. |
| Thermal / DVFS | U `meson-g12b-s922x.dtsi` OPPs, W400 PWM regulators, G12 common thermal sensors and G12B cooling maps; `drivers/thermal/amlogic_thermal.c`, `drivers/cpufreq/cpufreq-dt.c`. | V `drivers/amlogic/thermal/meson_tsensor.c`, `drivers/amlogic/cpufreq/meson-cpufreq.c`; revision-A/non-A CoreELEC DTS paths carry different OPPs and memory reservations. | K + efuse calibration, regulator/clock and firmware behavior. Example: 1.8 GHz table0 requests 1.020 V non-A versus 0.981 V rev-A. Neither is authorization for this board. Thermal trips, cooling, voltage accuracy and safe sustained load **?**. Source **H**, calibrated limits **?**. |
| Suspend / wake | U G12 common DTS has PSCI and firmware reservations; W400 retains SDIO power. These are mechanisms, not a suspend/wake result. | V `drivers/amlogic/pm/gx_pm.c` exposes firmware-facing wake/suspend behavior. C [inject_bl301 recipe][c-bl301] is proprietary and depends on BL301 packages. | K + bootloader/BL30/BL301/BL31/possibly secure firmware. Exact installed firmware and behavior **?**. IR/BT/WLAN/CEC/RTC wake must each be tested separately. No BL301 injection or bootloader replacement recommended for first milestone. Source **H**, recovery/compatibility **?**. |
| IR, keys, LEDs, RTC | U AM6 uses `rc-khadas`, inherited IR receiver enabled; `drivers/media/rc/meson-ir.c`. No vendor AM6 GPIO LED/key/HYM8563 nodes in U AM6/W400. Existing `drivers/rtc/rtc-hym8563.c` is a reuse candidate. | V AM6 declares green LED GPIOC_7, key GPIOAO_6 and HYM8563 at I²C3 `0x51`; CoreELEC common DTS includes meson-ir and vendor remote paths. V `drivers/amlogic/input/remote/` supplies vendor interface. | K + correct remote keymap/userspace; wake depends on firmware. RTC node has no alarm interrupt/wakeup declaration. Product advertises BT remote; do not assume an IR handset or stock map. Population, polarity, RTC backup and wake **?**. Small board-description candidates, source **H**, mapping **M**. |

## CoreELEC package and ABI boundaries

C [Amlogic-ng options][c-options] select `amlogic-4.9`, ARM64 kernel,
`libamcodec` player and `opengl-meson`; the `arm` target can use 32-bit userspace
with that 64-bit kernel. C [kernel recipe][c-kernel] supplies V, configuration,
patch selection and DTB/image packaging. The [kernel config][c-config] enables
vendor media/Dolby/CEC; it is not an upstream defconfig.

| C recipe or artifact | Selected revision / declared license | Boundary |
| --- | --- | --- |
| [media_modules-aml][c-media] | M above; `GPL` | External decoder sources plus binary microcode; V alone is incomplete. C also has media-module patches, including `002-fix-building.patch` and `003-multi-decoders-limit-maximum-number-of-decoder.patch`. |
| [libamcodec][c-amcodec] | ng `8a779caba41b163fed9ebd0df82db36dd962a9a3`; `proprietary` | Prebuilt archive from CoreELEC sources; recipe copies headers/libraries, does not build them. V `include/linux/amlogic/media/utils/amstream.h` defines private ioctl interface, not V4L2 equivalence. |
| [Kodi][c-kodi] | `0452c5d37b47ab4470d5b3283498321a02d626c5`; `GPL` | CoreELEC fork and build integration, includes libamcodec/libdovi dependencies. Not interchangeable with arbitrary upstream player. |
| [libdovi][c-libdovi] | `3.3.1`; `MIT` | Dolby metadata tooling library; recipe has source-build and prebuilt-archive branches. Does not supply proprietary Dolby kernel processing. |
| [gpu-aml][c-gpu] | `be29f1f274e3798d3ab2d7c489e47f8de20e8cf3`; `GPL` | External Khadas-hosted ARM GPU kernel source, Bifrost r12p0 path. |
| [opengl-meson][c-gl] | `7bddce621a0c1e0cc12cfc8b707e93eb37fc0f82`; `nonfree` | Precompiled Mali fbdev libraries, including dvalin r12p0; API/ABI and redistribution review required. |
| [ap6xxx-aml][c-wifi] | `c952e40780e1278a5fe2105acf6d6f1622ea4a9b`; `GPL` | External WLAN source. Selected for distribution, not proof the user's board uses that module. |
| [brcmfmac_sdio-firmware-aml][c-brcm] | `cc05b0e463ce966d1ccf0230cffa50f7f4dd3376`; recipe `GPL` | Firmware/HCD installation; individual blob licenses, origin and calibration need separate inspection. |
| [dovi-loader.sh][c-dovi] | C; loader GPL-2.0-or-later | Loads separately supplied `dovi.ko` or `dovi_vs10.ko`; no exact module binary/source/license established. Loader license does not license loaded code. |
| [inject_bl301][c-bl301] | `cdaff43a6dc6b44381959bab27b687d6c922b1a0`; `proprietary` | Boot-firmware modification tool, **not run**. Availability does not prove safe recovery or licensing of its inputs. |

These are verified recipe values, **not independently verified archive hashes**
or a fully resolved build manifest. M HEVC source has a GPL-2.0-or-later header;
that does not establish microcode licensing. The C tree and selected recipe
contents were inspected, but all patch effects, transitive packages and installed
image contents were not audited or built. Preserve C as well as V when comparing
CoreELEC behavior. Do not load a 4.9 binary module into U or assume its source
can be ported without replacing private memory, synchronization and display APIs.

## Manufacturer and board provenance gaps

Bounded search: `site.ugoos.com AM6B Plus firmware source` and
`site.ugoos.com AM6 kernel source GPL`, followed by the official product page
and official 0.5.4 release article. Both pages returned content matching their
subjects. Search results alone were not used to establish source ancestry.

- [Ugoos product page][ugoos-product] advertises S922XJ, Mali-G52, 4 GB LPDDR4,
  32 GB eMMC, Wi-Fi 6 and Bluetooth 5.0. Its download section lists Android
  firmware, including a 0.5.4n2 entry. These are publisher claims, not identification
  of the user's unit, its PCB revision or its installed firmware.
- [Official 0.5.4 article][ugoos-firmware] describes codec, HDR, Dolby Vision,
  CEC and DTS-HD passthrough changes. It supplies firmware download links,
  not an immutable kernel-source-to-image correspondence in the inspected text.
- [CoreELEC Ugoos wiki][ce-wiki] maps AM6B Plus 4G to AM6B DTB/Amlogic-ng.
  C's pinned packaging corroborates that downstream mapping. Neither establishes
  the manufacturer kernel commit, stock bootloader origin, nor PCB identity.
- No manufacturer source release tied to a specific stock image was established
  within this search. **Not a claim that no release exists.** No firmware archive,
  DRM keys, boot image, board dump or proprietary module was downloaded/extracted;
  no manufacturer contact or license-completeness determination was made.

Before board-specific implementation, capture with an approved read-only method:
model/PCB/module markings, SoC revision, stock build fingerprint and kernel version,
selected DT identifiers/live DT, bootloader version, partition map and firmware
hashes. Keep unique identifiers/credentials private. Obtain matching published
source or record an explicit gap; compare DTS wiring rather than inventing a
stock→CoreELEC ancestry. Confirm serial voltage/pinout and recovery separately.

## Proposed milestone and port ranking — review required

### Smallest first milestone

1. **Build only, unmodified U.** Select/pin an ARM64 cross-toolchain and a
   full case-sensitive Linux workspace. Build `Image`, modules and existing
   `meson-g12b-ugoos-am6.dtb` from a recorded defconfig/config delta; record
   source/toolchain versions, command log and artifact SHA-256s. Run relevant
   DT schema checks. This tests build reproducibility, not AM6B+ suitability.
   Do not build in this sparse macOS inspection checkout. Environment selection
   and execution remain follow-up work.
2. **Recovery/identity gate before boot.** Verify board wiring and power/OPP
   assumptions; establish serial access, backups, removable media, bootloader
   behavior and a tested recovery route. If existing AM6 DT is unsafe or mismatched,
   stop and review a minimal board DT change rather than trying it unchanged.
3. **First authorized boot:** serial console to minimal initramfs, observed RAM,
   CPUs, clocks, plausible temperatures and removable-media read access. Keep
   eMMC unmounted/unwritten, no persistent bootloader changes, BL301 injection,
   overclocking or stress test. A removable-media boot alone is not proof of no
   persistent effects: review the actual boot script/loader first. Gate additional
   Ethernet/USB/HDMI smoke tests on that stable baseline; media parity is later.

### Candidate ports after baseline

| Rank | Candidate / smallest change | Feasibility and risk | Evidence needed to accept |
| --- | --- | --- | --- |
| 1 | Board-specific DTS with **one confirmed missing peripheral**, preferably HYM8563 RTC or LED/key; reuse U drivers. | High feasibility, low–medium risk after wiring confirmation; small attributable diff. RTC can begin without alarm/wake claims. | PCB/DTS corroboration, binding checks, build and serial logs, targeted RTC read or LED/key behavior; unchanged boot baseline. No speculative nodes. |
| 2 | Correct AM6B+ Wi-Fi power sequencing/module binding, only if measured mismatch. | Medium feasibility/risk; known GPIO discrepancy, unknown radio/firmware. Could be DTS/config/firmware provisioning, not driver port. | Chip ID, power/reset polarity and timing, legal firmware/NVRAM, SDIO enumeration, association/regulatory/throughput tests. |
| 3 | ES8388 analog audio board integration using U ES8328 codec. | Medium feasibility/risk; explicit AM6B vendor delta and reusable driver, but clock/supply/routes need work. | Board wiring, schema-compliant codec/sound-card routes, playback/capture/jack tests; HDMI/SPDIF regression checks. |
| 4 | V4L2 decode compliance/format gap, starting with reproducing existing H.264/VP9 behavior before HEVC work. | Medium–low feasibility, high complexity; external microcode/private ABI and staging limitations. | Legally sourced firmware, V4L2 compliance/results, reference streams/frame checks, userspace integration and performance traces. No wholesale AMSTREAM ABI import. |
| 5 | HDR/deep-color, lossless audio or Dolby Vision parity. | High risk; separate display/audio projects. Dolby feasibility unresolved due to binary/license/API boundaries. | User-selected exact formats/profiles, open implementation or explicit component rights, sink/receiver tests and end-to-end evidence. Not first port. |

Do not port working upstream drivers merely because vendor implementations differ.
Keep GPIO, codec and thermal changes separate. Shared v4.9 ancestry enables
attribution and targeted comparisons; it does not make a whole-tree rebase the
smallest solution. Keep V+C as a reference, preserve U interfaces and license
notices, and require fresh evidence per subsystem.

**Review outcome:** `linux-ugoos-am6b-ocs.2` selected staged full-feature goals,
unmodified v7.2 build first, targeted ports, component-specific proprietary
rights/compatibility review and a conditional RTC pilot. See the
[approved milestone contract](../.pi/plans/2026-10-15-porting-milestones-design-plan.md)
for user choices and gates; the unconfirmed priorities above describe the
inventory's original checkpoint. No board access yet. This inventory itself
authorizes no build environment, kernel edit or device write.

## Source verification and limits

Local source facts were checked at U/V, including DTS inheritance, format tables,
HDR bit-depth property, Dolby registration, GPIO discrepancy, HS200 override and
codec binding. Primary URLs below returned HTTP 200 with matching content during
this inspection; mutable manufacturer/wiki pages may change. C/M links pin exact
revisions. Recheck recipes and patch selection before an actual build.

No kernel compilation, boot, hardware test, proprietary-binary ABI test, signature
verification, source-archive checksum verification or full license audit occurred.

[ugoos-product]: https://ugoos.com/ugoos-am6b-plus-2021
[ugoos-firmware]: https://ugoos.com/stable-firmware-version-0-5-4-for-x2-x3-am6-families-available
[ce-wiki]: https://wiki.coreelec.org/coreelec:ugoos
[c-options]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/options
[c-distro]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/distributions/CoreELEC/options
[c-kernel]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux/package.mk
[c-config]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/linux/linux.aarch64.conf
[c-dtb]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/bootloader/dtb.conf
[c-media]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux-drivers/amlogic/media_modules-aml/package.mk
[m-make]: https://raw.githubusercontent.com/CoreELEC/media_modules-aml/7544d402a4e528767775c38b2499c691180f09c1/drivers/frame_provider/decoder/Makefile
[m-hevc]: https://raw.githubusercontent.com/CoreELEC/media_modules-aml/7544d402a4e528767775c38b2499c691180f09c1/drivers/frame_provider/decoder/h265/vh265.c
[c-amcodec]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/multimedia/libamcodec/package.mk
[c-kodi]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/mediacenter/kodi/package.mk
[c-libdovi]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/multimedia/libdovi/package.mk
[c-gpu]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux-drivers/gpu-aml/package.mk
[c-gl]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/packages/opengl-meson/package.mk
[c-wifi]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux-drivers/amlogic/ap6xxx-aml/package.mk
[c-brcm]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux-firmware/brcmfmac_sdio-firmware-aml/package.mk
[c-dovi]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux-drivers/amlogic/opentee_linuxdriver/scripts/dovi-loader.sh
[c-bl301]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/sysutils/inject_bl301/package.mk
