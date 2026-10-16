# AM6B+ non-Dolby gap and acceptance matrix

Consolidated 2026-10-16 for `linux-ugoos-am6b-drd.4` from the [platform][P],
[peripheral][R] and [media][M] evidence reports. This is **read-only planning
completion, not implementation or mainline hardware acceptance**. User vouches
for the advertised installation; that does not establish source-to-binary
reproduction or feature parity on upstream Linux.

Only this document changes. No new board access, probe, firmware acquisition or
load, service change, VM startup, kernel/config edit or source-pin change.
Dolby video/audio formats, modules, profiles, parsers and acceptance remain
outside this workstream. Shared display/audio plumbing is included only for
non-Dolby requirements. Nothing here authorizes runtime effects.

## Evidence contract and source precedence

Use the [completion plan][plan] and the following evidence, not old status text
as a current support claim. P/R/M retain exact source paths, primary URLs,
private evidence references and bounded negative findings.

| Evidence | Meaning and precedence |
| --- | --- |
| [Original inventory][inventory] | Coverage baseline: historical V/C/M, CoreELEC 21.2 / 4.9.269 recipe evidence. Its blanket “build: not tested” is historical. |
| [Mainline audit][audit] | U source reuse and historical running CoreELEC 21.3 / 4.9.269 observations. Its six-file comparison to H is not a new baseline or whole-tree freshness audit. |
| [Current installation][current] | R22: observed CoreELEC 22.0-Piers_rc1, Amlogic-no, Linux 5.15.196; [18 hashes][hashes] identify installed artifacts, not executed bytes. |
| [P: platform][P] | Current passive DT/sysfs associations and C22/K22/D22 platform mapping. |
| [R: peripherals][R] | Current RTC/radio/codec bindings, selected firmware paths, clock/power and rights gaps. |
| [M: media][M] | Current recipe/source mapping and reusable public patch candidates; no new media playback or CEC binding observations. |
| [B0: baseline build][B0] | Unmodified U Image, AM6 DTB and 1,654 modules; 1,657 final config/artifact hashes match after assembler-prefix correction in both output trees. Baseline schema checks only; no AM6B+ boot, new board integration, media queue build or hardware result. |

### Immutable source keys

These are recorded identities, not new selected dependencies. Repository names
and complete provenance are in P/R/M and the historical inventory.

| Key | Repository / revision |
| --- | --- |
| U | upstream Linux `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` (v7.2), unchanged project pin |
| V / C / M | Historical linux-amlogic `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f`; CoreELEC `17216dc1e0f47843b8c3bd3d54222384b8daaf5b`; media_modules-aml `7544d402a4e528767775c38b2499c691180f09c1` |
| C22 | CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` |
| K22 / D22 | linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878`; common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| W22 / F22 | ap6xxx-aml `f0130717e2cdfc0d339a10e5b430ef15ee6b0c29`; brcmfmac_sdio-firmware-aml `6470abe10f2f1f2623914ee19dde5f22201b2231` |
| M22 | media_modules-aml `c15aebb1ac93028d0aceadf8f35dda2204d33424` |
| G22 / GL22 | gpu-aml `8deb0c1665bfc20fb97e43650510edf3d86b0c00`; opengl-meson `2e7fc9325857953a3ced495b752d42e055bc9ddc` |
| LE | LibreELEC.tv patch snapshot `3ca0d49bee4088e59cc694aca8c6814fdca6192b` |

Current recipes leave several archive SHA256 fields empty. Git pins establish
recipe inputs, not reproduced binaries. D22 supplies the current board DTS;
it is not the historical V DTS. Current GPU is r44p0 with Wayland/dmaheap recipe
libraries, not historical r12p0/fbdev. C22 media has no selected package/project/
device patch files in the inspected complete tree; historical media 002/003
patches must not be carried forward. AMLGX patches below are a separate build
selection from delivered Amlogic-no.

Current observations supersede old observations only where rechecked. Examples:
R22 RTC has no phandle and no reference in 61 decoded clock properties, not the
historical 57-property/phandle finding; current Wi-Fi `_ag.bin` differs from
`_ag_apsta.bin`/`_ag_p2p.bin`. Neither update settles physical clock wiring,
firmware compatibility or calibration rights. Translate GPIO bank/pin symbols
with the correct provider: U and D22 main-bank numeric offsets differ. Vendor
Wi-Fi's 200 ms off interval is not a post-power-on delay; its double-PWM
repetition controls are not reproduced by copying a channel into U's pwm-clock.

## How to read the matrix

**Disposition:** E = existing upstream implementation; B = board-description
gap; D = driver capability gap in inspected U paths; F = firmware/userspace
gap; ? = unverified fact/capability. Combinations are deliberate. E means reuse
and validation, not supported hardware. D is bounded evidence, not a claim that
no implementation exists anywhere.

**Evidence:** S = pinned source/recipe evidence (report named in each row);
L = existing current passive metadata only, with its limit stated; L:none = no
current live evidence for that behavior. **Every row has build level B0 only**:
prior unmodified compilation context, no row-specific implementation build or
feature acceptance. No row has mainline hardware acceptance. Installed files,
selected paths, reported firmware versions and executed payloads are different
claims. Source constants/DT values are not electrical measurements.

**Readiness:** V = validation-first candidate using existing upstream support;
I = integration candidate blocked on named facts/rights; Q = scope/feasibility
question before selecting an implementation. All are planning-ready, **none is
runtime-authorized or accepted**. Each final-column test is a proposed method;
unknown thresholds stay questions for `drd.5`.

**Common dependencies (apply to every row):**

- **Review:** `drd.5` selects required/deferred behavior, exact targets and
  software fallback policy; `drd.6` creates bounded implementation/test Beads.
  Keys below are proposed work-package references, not new tickets or approvals.
- **Build:** future changes require focused checks, relevant binding/schema/API
  validation and a pinned build. B0 does not validate modified DTS or queues.
- **Runtime gate:** existing `ocs.4` hardware/recovery preparation and `ocs.5`
  approved stable baseline, plus exact target/effect approval for each later
  probe/test. Resolve unsafe board descriptions before boot. `ocs.6` remains
  the existing conditional RTC pilot; do not remove its baseline dependency.
- **Rights:** payload attribution, compatible firmware/ABI, permitted use and
  redistribution, and private calibration handling precede packaging/loading.
  Source or recipe GPL labels are not payload licenses. Keep credentials, unique
  identifiers and raw calibration private.

Common gates do not make hardware readiness a prerequisite for finishing this
matrix or doing source-only analysis. Row-specific dependencies follow below.

## Platform and board matrix

| Work key / feature | Disposition; source/live/build evidence | Unresolved facts | Smallest action and dependencies | Proposed acceptance method; readiness |
| --- | --- | --- | --- | --- |
| P-ID — board identity | E+B+?; S:[P][P], U AM6 vs D22 AM6B 4g; L:R22 `UGOOS AM6B`, `g12b_AM6b_b4g`; B0 | PCB/revision, exact selected DT and loader changes; boot/live DT hashes differ | Establish reviewed AM6B identity/description, not a platform transplant. Coordinate P-MEM/P-POWER and R-WIFI because root compatible changes firmware lookup | Record exact image/DT/config/loader provenance and board match; schema-check final identity. **I** |
| P-MEM — CPUs, RAM, reservations | E+?; S:[P][P], U CPU/PSCI/CMA; L:six online CPUs, memory and reserved-pool DT, MemTotal; B0 | R22 memory `0xed000000`, usable `0xf5000000`, MemTotal are different accounting layers. R22 secmon 4 MiB vs D22/U 3 MiB; U also reserves BL32. Full consumer/fixup map unresolved | Reconcile secure ranges and loader fixups before P-ID boot proposal; retain existing CPU/platform code. Coordinate M-DECODE/M-GPU memory consumers; do not copy vendor pools or U's literal 1 GiB blindly | Serial boot six-CPU enumeration and explained usable/reserved RAM; separately approved bounded memory integrity test. No arbitrary RAM/performance target. **I** |
| P-SERIAL — UART-AO console | E+?; S:[P][P], U Meson UART/console; L:enabled AO node/alias, no collected live pinctrl; B0 | Connector voltage/pins, adapter isolation, bootloader pin setup | Validate existing console; attachment/electrical facts belong to hardware preparation. UART-A Bluetooth is R-BT, not this console | Approved cold-boot serial log and console at agreed settings; no attachment inferred from enabled DT. **V** |
| P-ETH — Ethernet/PHY | E+?; S:[P][P], U stmmac/Realtek; L:eth0 PHY `0x001cc916` and driver association, RGMII/2 ns description; B0 | Reset/IRQ, timing-adjustment clock, board delay and actual link/throughput | Reconcile U PHY binding with current board; validate existing drivers before proposing changes. Depends on P-ID/P-POWER and agreed peer/cable | Link negotiation, bidirectional integrity/throughput and stability at agreed duration/threshold; suspend regression only with P-PM. DT max-speed is not result. **V** |
| P-SD — removable SD | E+B+?; S:[P][P], U Meson MMC; L:4-bit/50 MHz controller, no card in collected MMC list; B0 | Live CD active-high vs U active-low; voltage-switching/supply topology | Resolve CD polarity/supplies before board DT change; retain MMC driver. P-ID/P-POWER and approved disposable/removable medium | Card insertion/removal, enumeration and agreed integrity/rate tests; explicitly bound any writes. **I** |
| P-EMMC — internal storage | E+?; S:[P][P], U MMC; L:MMC device, 8-bit/200 MHz/HS200 description vs U 100 MHz; B0 | Actual timing/tuning, power/reset, capacity and safe high-speed envelope | Validate conservative existing path; justify any HS200/clock/DT change from P-POWER/P-ID evidence, not vendor maximum | Approved enumeration/read integrity and agreed sustained-I/O test; internal writes, repartitioning/installers need separate explicit authority. **V** |
| P-USB — USB ports/power/role | E+B+?; S:[P][P], U DWC2/DWC3/G12A PHY; L:host DT, 480 Mbit/s devices, 5000 Mbit/s root hub only; B0 | U `usb_pwr_en` uses main `&gpio` with `GPIOAO_7`, resolving to GPIOZ_7, unlike D22/R22 AO provider. Physical port/speed/role/power unverified | Resolve provider defect before enabling USB power; review smallest board correction with P-ID/P-POWER. No USB-driver transplant | Each selected physical port: enumeration, negotiated device speed, integrity, power and role behavior; root-hub speed does not pass SuperSpeed. **I** |
| P-POWER — clocks, regulators, DVFS | E+B+?; S:[P][P], U clock/PWM/regulator/cpufreq; L:rail/OPP tables and policy limits, not measured transitions; B0 | R22 1500 ns/table PWM vs U 1250 ns/inverse duty; differing A53/A73 limits and board regulator transfer function | Establish safe regulator/OPP envelope before DTS changes or boot/stress; reuse drivers. Feeds all powered peripherals and P-THERM; never take maximum from either tree | Instrumented voltage/frequency transitions and stability within agreed limits/stop conditions; no overclock or arbitrary performance target. **I** |
| P-THERM — thermal/cooling | E+?; S:[P][P], U thermal driver; L:SoC/DDR zones/governors/cooling devices despite `okays` DT status; B0 | Calibration access, trips/governors and cooling map; no temperatures/calibration/headroom measured | Audit calibration mechanism and unit-safe limits with P-POWER before stress. Do not infer runtime absence from typo or port vendor calibration | Approved sensor plausibility, cooling/throttle behavior and bounded sustained-load checks with agreed ambient/limits; probe itself configures hardware. **V** |
| P-IR — IR receiver/keymap | E+F+?; S:[P][P], U meson-ir/`rc-khadas`; L:two enabled overlapping vendor IR nodes, no rc-class entries; B0 | Actual owning driver, supplied handset/protocol/map; BT remote is not IR evidence | Identify handset and select standard rc-core keymap/userspace; avoid vendor remote ABI. P-PM owns wake, R-BT owns Bluetooth remote | Agreed handset keys, repeats and keymap through standard events; wake separately tested. **V** |
| P-KEY — power key | B+?; S:[P][P], U gpio-keys drivers; L:GPIOAO_6 active-high/code 116 vendor description; B0 | Physical polarity, interrupt vs polling semantics and debounce | Translate confirmed key to standard binding, not vendor numeric cells; P-ID and P-PM coordination | Physical key events/debounce and no unintended action; idle/suspend/off wake separate. **I** |
| P-LED — green/system LEDs | B+?; S:[P][P], U leds-gpio; L:GPIOC_7 and GPIOAO_11 nodes/class associations, active-high/default-on; B0 | Physical color/location/polarity and desired default/trigger behavior | Add only confirmed board nodes using correct provider/symbolic pins; P-ID/P-POWER | Approved each-LED state/default/trigger test; class name is not physical observation. **I** |
| P-PM — idle, suspend, wake | E+F+?; S:[P][P], U PSCI/power domains; L:PSCI/BL30-manager/wake-map descriptions, not behavior; B0 | Installed firmware, retained rails, selected wake sources and idle vs suspend vs off semantics | Select required state/source matrix; trace firmware contract before changes. Depends on P-POWER and relevant R-WIFI/R-BT/R-RTC/P-IR/P-KEY/D-CEC packages. No BL301 injection or bootloader replacement | Separately approved repeated entry/resume/wake and peripheral-state checks for each chosen state/source; define latency/power goals. **Q** |

## Peripheral and firmware matrix

| Work key / feature | Disposition; source/live/build evidence | Unresolved facts | Smallest action and dependencies | Proposed acceptance method; readiness |
| --- | --- | --- | --- | --- |
| R-RTC — HYM8563 | B+?; S:[R][R], U existing driver/binding; L:RTC/I²C association at mapped A14/A15 controller, no DT clock consumer among 61 properties; B0 | Pull-ups/bias, backup supply, external/non-DT CLKOUT consumers; no time/battery measurement | Reuse `ocs.6`: reviewed I²C3 pinctrl and RTC node after facts resolved, not a new driver. P-ID/P-POWER and existing pilot gates. Probe writes CTL1/CTL2 and disables CLKOUT; do not copy vendor invalid-time overwrite or invent IRQ/wake | Confirm driver/OF association and repeated plausible advancing `RTC_RD_TIME`. No set-time, alarm or wake requirement implied. **I** |
| R-WIFI — BCM43752 SDIO | E+B+F+?; S:[R][R], U brcmfmac supports observed ID; L:`02d0:aae8`, vendor binding, selected firmware/NVRAM/CLM paths and reported version; B0 | GPIOAO_10 role/polarity vs U GPIOX_6 reset; shared rails, dual-PWM waveform/timing, WCC ABI, board calibration/rights, antenna/country | Reuse brcmfmac/BCDC/SDIO; resolve board sequencing and legal U `.bin/.txt/.clm_blob` mapping, not a dhd port or rename-only fix. P-ID affects board-qualified names; P-POWER/R-BT share power/LPO | Approved startup evidence for exact selected firmware, association, agreed bands/security/rates/regulatory behavior; throughput threshold and Wi-Fi 6 requirement remain questions. Cold start/coexistence/WoWLAN separate. **I** |
| R-BT — Bluetooth UART | E+B+F+?; S:[R][R], U hci_bcm/btbcm; L:UART-A hci0, active hciattach service, BCM4362A2 patch-found log/alias equality; B0 | Controller subversion/quirks, valid compatible, LPO/rails/reset, HCD rights; found log precedes download. Vendor GPIOX_19 `hostwake` is output, candidate U device-wakeup, not host IRQ | Reuse UART driver; consider narrow binding/match extension only if verified. Confirm shutdown/reset/wake semantics; P-POWER/R-WIFI shared sequence, rights gate and BlueZ integration | Approved controller identification and successful patch download, flow control/baud, pairing and chosen profiles/coexistence; cold init/rfkill/suspend separate. **I** |
| A-ANALOG — ES8388 playback/capture/jack | B+?; S:[R][R], U ES8328 driver; L:I²C codec/card associations, TDMB/mute description; B0 | Four real supplies, MCLK/rate families, physical routes, GPIOH_4 detect consumption/polarity, GPIOAO_2 mute; input lane described but DIN1 pin absent | Schema-compliant ES8388/fallback, supplies/clock and one coordinated AXG sound card; no new codec driver/dummy-supply assumption. P-ID/P-POWER/R-RTC share board/I²C facts; A-HDMI/A-OPT/A-HBR share TDM_B/clocks | Safe low-volume playback, channel separation, agreed rates/formats, mute/pop/jack tests; capture only if wired and required. HDMI/optical/concurrency regression required. **I** |

Firmware rights/compatibility are explicit blockers in R-WIFI, R-BT and the
media rows below, not optional cleanup. F22's inspected tree lacks per-payload
license grants under the searched filenames; that is not proof none exists
elsewhere. `drd.6` must assign attributable firmware terms and private calibration
handling within those packages before packaging/loading. No raw NVRAM copying,
substitution by filename or automatic distribution is proposed. RTC and ES8388
have no identified external firmware-file requirement; their probe effects and
electrical gaps still apply.

## Media, graphics, display and transport matrix

Each media test must name hardware/board, kernel, firmware where applicable,
userspace and receiver/output requirements from [M's layer contract][M]. A
render node, codec module, metadata property or receiver icon cannot stand in
for the full pipeline. Reference frame/file tests need no HDMI sink; display and
transport acceptance do.

| Work key / feature | Disposition; source/live/build evidence | Unresolved facts | Smallest action and dependencies | Proposed acceptance method; readiness |
| --- | --- | --- | --- | --- |
| M-GPU — Mali-G52/Panfrost/Mesa | E+F+?; S:[M][M], U G52 support; L:current vendor r44p0 report/module, not Panfrost; B0 | Required Mesa/API/extensions/compositor, buffer sharing and performance; no installed mainline Mesa result | Select compatible Mesa and validate Panfrost, not vendor binary ABI. P-POWER/P-MEM, D-MODE for scanout, player/compositor DMA-BUF integration | Hardware renderer/no llvmpipe, selected rendering/conformance subset, EGL/GBM/modifiers/synchronization and agreed performance/thermal bounds. **V** |
| M-DECODE — H.264, VP9, MPEG-1/2 | E+F+?; S:[M][M], U stateful formats and compliance limits; L:none for playback; B0 | Profiles/levels/rational fps/depth, dynamic resolution and firmware selection/rights; API dimensions are not rates. AMLGX disables MPEG entries citing broken decode | Validate existing V4L2 path first; legal per-codec microcode and selected player with explicit fallback policy. P-MEM/M-GPU/D-MODE as used; M-DEPTH/M-DI for precision/interlace | Negotiated formats/reference frames; drops/CPU fallback, EOS/drain/seek/crop/source-change, malformed/missing references, cleanup/concurrency. Exact streams and thresholds selected in review. **V** |
| M-DEPTH — depth-preserving decode | D+F+?; S:[M][M], U VP9 10-bit input downsamples to 8-bit NV12; L:none; B0 | Required depth-preserving capture, formats/modifiers, firmware and end-to-end precision | Review smallest compatible buffer/MMU/capture changes; C22 0051 is a lead, not P010 registration. M-DECODE/M-HEVC, M-GPU and D-DEEP for visible deep output | Reference precision with explicit permitted downsampling rule; negotiated capture depth and end-to-end ramps when required. 10-bit bitstream acceptance alone fails depth-preservation. **I** |
| M-HEVC — G12B HEVC | D+F+?; S:[M][M], absent U format entry, real M22 implementation; L:loaded vendor H.265 name/installed microcode only; B0 | G12B firmware/MMU/ABI and rights; Main/Main10/level/rate requirements | Review G12B-specific V4L2 integration; AMLGX 0052 registers GX only. Depends on M-DECODE framework/firmware, M-DEPTH if required and P-MEM; do not transplant AMSTREAM | Reviewed G12B path, build/API/error checks, exact reference streams and precision/throughput. Textual patch applicability is insufficient. **I** |
| M-LEGACY — MVC, MPEG-4, VC-1, MJPEG, AVS/AVS2, RealVideo | D+F+?; S:[M][M], no legacy entries in inspected U table; MVC distinct from H.264; L:none; B0 | Required variants and software fallback; RealVideo advertisement not corroborated by current mask/explicit recipe list | Choose required codecs first; per-codec source/firmware/API feasibility or explicitly accepted software fallback. M-DECODE/P-MEM and legal payloads, not generic module lists | Exact profile/rate/frame checks and fallback/performance evidence for each selected codec; MVC gets separate streams/criteria. **Q** |
| M-NEW — AV1, AVS3, H.266 | ?+F; S:[M][M], neither U entries nor M22 G12B policy bits; L:generic loaded module names only; B0 | No established S922X hardware capability; whether software decode is required | Do not create hardware parity ports from multi-SoC modules. Review explicit software requirement, CPU/thermal budget and userspace feasibility via M-DECODE/P-POWER/P-THERM | Selected software stream correctness and agreed sustained performance, labeled software; no hardware support claim. **Q** |
| M-ENC — H.264/HEVC/JPEG encoding | D+F+?; S:[M][M], vendor sources/G12B HEVC gate; config enablement not established; L:none; B0 | Hardware/config/firmware/API, exact profile/depth/size/rate, quality/bitrate/GOP/latency goals | Establish whether encoding is required and delivered/usable before choosing driver work. P-MEM/P-POWER and attributable encoder firmware/userspace; display VENC/GE2D are not encode evidence | Independent output decode, rate control/keyframe/EOS/error checks, quality and sustained throughput at reviewed targets. **Q** |
| M-DI — interlaced decode/deinterlacing | E+D+F+?; S:[M][M], U field flags, vendor G12B DI; no equivalent U Meson DI established; L:none; B0 | PAFF/MBAFF/TB/BT/cadence cases; acceptable bob/weave/software/GPU vs motion-adaptive hardware | Separate field decode from DI method and interlaced scanout; select method before porting. M-DECODE/M-GPU, D-MODE and AV-sync requirements | Selected 50/59.94-field and mixed-pattern references, field pairing/order/cadence, seeks/discontinuities and AV sync; record actual DI path. **Q** |
| D-MODE — HDMI modes/chroma/range | E+?; S:[M][M], U CEA 4K50/60/interlaced timings and 420; L:none for signal; B0 | Exact mode/rational rate, CEA/DMT, RGB/444/422/420/range, bandwidth/EDID and permitted overrides; no FRL/VRR/HDCP proof | Validate existing modes first; no duplicate old dimension-limit patch. P-POWER/M-GPU and chosen sink; deep color D-DEEP, protected-content requirements need separate feasibility/rights review if requested | Independent sink/analyzer evidence, chroma/range patterns, hotplug/modeset/invalid-mode rejection; HDMI interlace separate from DI. **V** |
| D-DEEP — HDMI 10/12 bpc | D+?; S:[M][M], U max_bpc 8–8/8-bit bus; LE queue; L:none; B0 | Supported mode×chroma×depth/bandwidth combinations, U API drift and queue dependencies | Review smallest LE 0093–0104/0106–0111 subset, not a max_bpc-only edit. D-MODE/M-GPU/M-DEPTH as needed and A-HDMI clock regressions | Sink/analyzer depth and ramps/chroma, clock/PHY stability and rejection tests. No promise of all 4K50/60 RGB/444 deep-color modes. **I** |
| D-STATIC — HDR10/PQ, HLG/static metadata | E+D+F+?; S:[M][M], U metadata/DRM InfoFrame with modeset; LE 0112/0113 update candidates; L:none; B0 | Pixel precision/transfer/color correctness, tone-map vs passthrough owner and SDR/HDR transitions | Validate existing metadata path; review update-without-modeset only if required. D-MODE/D-DEEP/M-DEPTH and selected userspace producer/compositor/sink | Correct packets plus pixel/transfer/color evidence, update/clear transitions and sink interpretation; HDR icon alone fails. **I** |
| D-DYNAMIC — HDR10+ | D+F+?; S:[M][M], D22 VSIF callback, no scoped U implementation; L:none; B0 | Metadata extraction/per-frame producer/ABI/transport, rights and sink support; no reusable end-to-end pipeline established | Decide requirement, then trace standard-compatible producer-to-packet design; do not label static HDR patches HDR10+. D-STATIC/D-DEEP/M-DECODE and userspace/sink | Selected dynamic metadata sequence, packet timing/transition clearing and output interpretation with precision evidence. **Q** |
| D-CEC — CEC interoperability | E+F+?; S:[M][M], U CECB/Linux CEC; C22 selects vendor interface; L:none for current binding/behavior; B0 | Required keys/routing/standby/system audio, libCEC/player versions, TV/AVR topology | Validate Linux CEC first; review LE HPD/address/notifier fixes only for established gaps, not wholesale queue. D-MODE; P-PM for wake | Logical/physical addresses, messages, active source/key/standby and HPD/AVR route changes; firmware-gated idle/suspend/off wake separate. **V** |
| A-HDMI — HDMI PCM | E+F+?; S:[M][M], U up-to-eight-channel I2S path; L:none for output; B0 | Required 2/6/8 maps, sample precision/rate families, ELD/sink and shared analog behavior | Validate existing ALSA/I2S route; coordinate one card with A-ANALOG/A-HBR and D-MODE/D-DEEP clocks. Container width is not valid sample bits | Channel identity, sample/rate/clock stability, silence/dropouts and modeset/analog concurrency regressions at agreed formats. **V** |
| A-OPT — optical SPDIF PCM/core transport | E+F+?; S:[M][M], U stereo SPDIF constraints; L:none for connector/output; B0 | Physical optical path/sink limits, exact stereo rates/precision and non-Dolby compressed-core requirements | Validate separately from internal HDMI SPDIF/HBR. A-ANALOG/A-HDMI shared card/clocks and chosen ALSA/IEC61937 userspace/sink | Optical PCM channel/rate/lock/integrity and selected compressed-core checks; no optical HBR/lossless inference. **V** |
| A-HBR — HDMI DTS-HD MA / DTS:X | D+F+?; S:[M][M], D22 transport mechanisms, U missing route parts, LE candidates; L:none; B0 | Required rates/layouts, DTS:X recognition separately, packer/non-audio controls, sink and queue applicability | Review LE G12/AXG/internal-SPDIF HBR/status/clock/final-link subset, not GX AIU wholesale. A-HDMI/A-OPT/A-ANALOG and D-MODE; userspace IEC61937 and receiver required | Receiver HBR/MA lock/integrity, no PCM or DTS-core fallback, dropouts/AV sync/modesets; DTS:X extension recognition tested separately if required. **I** |

### Reuse limits that must survive work-package creation

- **Mesa:** M distinguishes versioned 26.2.3 G52 documentation from latest
  documentation; neither is a measured board result or selected dependency.
  Choose versions/APIs explicitly. Do not transfer latest Vulkan claims to an
  older release or treat vendor nonfree libraries as Panfrost userspace.
- **Decode patches:** C22 AMLGX 0051/0052/0065/0012 passed isolated non-mutating
  U-file hunk dry-runs only. No ordered queue build/runtime result. 0052 needs
  0051 helpers and adds GX, not G12B; 0051 does not add depth-preserving capture.
  0066 fixes do not add G12B registration. The SM1 project is a README-only lead,
  not reviewed G12B code or accepted hardware evidence.
- **Display/CEC/audio patches:** LE deep-color 0093–0104 and 0106–0111;
  static-HDR 0112/0113; CEC 0023/0029/0032/0041/0042; HBR 0141–0143,
  G12/AXG 0147–0151 and controls/clock/link 0129/0140/0152/0153/0155/0157
  are candidate groups. None was applied, built or hardware-tested in M.
  Dependencies/API drift and author/license notices require review. 0157 changes
  AM6; coordinate ES8388 TDM_B routing rather than append a conflicting card.
- **Media firmware:** installed packed `video_ucode.bin` is not proven executed
  microcode. U requests separate `meson/vdec/g12a_h264.bin`, `g12a_vp9.bin`,
  `gxl_mpeg12.bin`; GX HEVC patch requests `gxl_hevc.bin`. Do not rename/extract
  vendor payloads into assumed compatibility. The cited Amlogic decoder license
  is not established attribution for arbitrary M22 packed/encoder payloads.
  Runtime alias/TEE/record selection, exact payload rights and ABI remain open.
- **Current userspace:** C22 Kodi/libamcodec input pins are recorded in M;
  the proprietary prebuilt libamcodec/private AMSTREAM stack is not a V4L2
  implementation. Select and test actual mainline player/packer/compositor
  versions. No transitive userspace audit or binary reproduction is implied.

## Coverage reconciliation

Every original non-Dolby row maps below; split rows keep distinct acceptance
boundaries rather than hiding them behind one “supported” label. Dolby Vision
is the sole excluded original row; Dolby audio portions of historical transport
rows are also excluded explicitly, not counted as accepted or deferred here.

| Original feature-matrix row | Work-package keys |
| --- | --- |
| Board identity | P-ID, P-MEM, P-SERIAL, P-POWER |
| Video decode: H.264, VP9, MPEG-1/2 | M-DECODE, M-DEPTH, M-DI |
| Video decode: HEVC, legacy formats, AV1 | M-HEVC, M-LEGACY, M-NEW, M-DEPTH |
| HDR and HDMI display/CEC | D-MODE, D-DEEP, D-STATIC, D-DYNAMIC, D-CEC |
| HDMI audio and passthrough | A-HDMI, A-OPT, A-HBR |
| Analog audio | A-ANALOG |
| GPU | M-GPU |
| Ethernet | P-ETH |
| Wi-Fi / Bluetooth | R-WIFI, R-BT |
| Storage / USB | P-SD, P-EMMC, P-USB |
| Thermal / DVFS | P-POWER, P-THERM |
| Suspend / wake | P-PM |
| IR, keys, LEDs, RTC | P-IR, P-KEY, P-LED, R-RTC |

Additional detail discovered in current reports remains visible: second/system
LED (P-LED), CPU/secure-memory/serial evidence (P-MEM/P-SERIAL), radio CLM and
Bluetooth service/patch selection (R-WIFI/R-BT), analog mute/capture-pin gap
(A-ANALOG), vendor encoder sources with **unconfirmed enablement** (M-ENC),
DI/field handling (M-DI), MVC (M-LEGACY), loaded AVS3/H.266 names with **no G12B
capability proof** (M-NEW), static versus dynamic HDR and internal HBR versus
optical transport. These are coverage additions, not newly claimed delivered
working features. Firmware/userspace/receiver prerequisites stay attached to
all affected rows; no hidden kernel-only parity assumption.

## Proposed order and work boundaries

This is a proposal for `drd.5`, not user-approved feature ranking or permission
to code. Existing upstream support gets validation work, not duplicate ports.

1. **Resolve safe baseline facts first:** P-ID/P-MEM/P-POWER, USB provider and SD
   polarity, then existing hardware preparation/boot gates. P-SERIAL/P-ETH and
   conservative storage/USB validation reuse existing drivers. Offline source
   analysis has no recovery dependency; reviewed candidate builds need their
   own build authority, not an invented hardware prerequisite.
2. **RTC first board-integration pilot:** reuse `ocs.6`, not a duplicate ticket.
   Resolve external CLKOUT/bias/backup-supply uncertainties before probe. The
   absence of DT consumers is insufficient permission to disable CLKOUT.
3. **Radio next, split Wi-Fi and Bluetooth:** share rail/LPO investigation but
   separate firmware, controller and acceptance tasks. BCM43752 brcmfmac support
   already exists; Bluetooth may need a narrow compatible/quirk extension.
   Firmware rights/calibration can block runtime work independently of DTS.
4. **Analog audio after shared clock/route facts:** reuse ES8328; coordinate
   machine-card/TDM_B changes with HDMI/optical/HBR. This does not require all
   radio tests to pass: radio-before-audio is a proposed priority, not a false
   technical dependency. Safe codec wiring can be investigated independently.
5. **Separate media track:** validate Panfrost, existing V4L2 codecs, HDMI modes,
   CEC and PCM first. G12B HEVC, depth-preserving capture, DI/encode, deep color,
   HDR10+ and HBR are distinct gap/feasibility packages. Reuse only applicable
   patch subsets; no whole vendor-tree rebase or import of the whole LE queue.
6. **Separate platform/input/PM track:** LED/key/keymap work does not replace the
   selected RTC pilot. Thermal/DVFS and state-specific wake acceptance retain
   safety/firmware gates and exact limits. No high-frequency/thermal parity
   assumption from vendor tables.

`drd.5` must decide whether offline candidate patches may proceed before hardware
readiness; this document does not change `ocs.6 -> ocs.5`. Each package can later
split into source/rights, implementation/build and approved hardware validation
Beads. `drd.6` must map every approved row to those tasks and make **every required
terminal validation leaf block `drd.7`**. Unverified/deferred rows remain visible;
an empty task graph or completed planning epic is not feature acceptance.

## Required acceptance-review decisions

Carry these to `linux-ugoos-am6b-drd.5`; no human answer is invented here.

| Decision | Questions to resolve |
| --- | --- |
| Required set and order | Which rows/behaviors are required versus explicitly deferred? Confirm RTC/radio/audio proposal and independent media/platform tracks. May offline patches precede hardware readiness without changing runtime gates? |
| Baseline maintenance | Keep U fixed through first milestone, or when/how rebase? What source/toolchain/patch pin and regression evidence must survive each update? H and public queue snapshots are not automatic replacements. |
| Platform/storage/network | Required RAM accounting, link/I/O rates, duration/integrity criteria, physical USB ports/roles and permitted storage writes? What voltage/thermal limits, instrumentation and stop conditions? |
| Radio | Bands, security, country/antenna/regulatory requirements, throughput, Wi-Fi 6 requirement, Bluetooth profiles/remote, coexistence and cold-start/wake states? Which attributable firmware/calibration may be used/distributed? |
| Analog/PCM | Wired outputs/inputs/jack/mute, safe volume, capture requirement, rates/precision/channel maps, optical core formats and analog/HDMI concurrency? |
| GPU/decode/encode/DI | Mesa/API/extensions; codecs/profiles/levels/dimensions/rational fps/chroma/depth; MVC and software fallback; depth-preserving output; encoder quality/rate/GOP/latency; field/cadence/DI method; sustained performance/thermal budgets? |
| Display/HDR/CEC | Exact mode×rate×chroma×range×depth and sink; EDID policy; HDR10/PQ/HLG/HDR10+ and tone-map/passthrough ownership; CEC behavior and wake states? HDCP/protected content or FRL/VRR cannot be inferred from HDMI branding. |
| Non-Dolby lossless transport | DTS-HD MA rates/layouts and no-fallback criteria; DTS:X recognition separately; exact packer/receiver, integrity/dropout and AV-sync limits? No Dolby or optical-HBR scope by implication. |
| Input/PM | Handset/map, button/LED behavior, idle/suspend/off states, wake sources and latency/power/reliability criteria? RTC pilot remains time-read-only userspace, not alarm/wake approval. |

For every required test, record exact source/build/config/firmware/userspace
identities, approved effects, target and sink/peer/content where relevant,
command/procedure, expected result and actual evidence. Build success cannot
waive runtime acceptance. A blocker or missing measurement may finish planning;
it cannot finish a required feature milestone without explicit scope revision.

## Verification and handoff boundary

This consolidation is checked against the 13 original non-Dolby categories and
all P/R/M areas, including newly surfaced features and uncertainties. Verification
covers work-key uniqueness/references, evidence/disposition/action/test/readiness
fields, relative links, exact source-key correspondence, privacy, unchanged U
and task-only diff. Independent review checks source-report fidelity and lost
acceptance constraints. Environment checks evaluate the flake without building
or starting a VM; no fresh kernel/schema or hardware result is claimed.

The next deliverable is `docs/non-dolby-acceptance.md` under `drd.5`, followed by
`docs/non-dolby-work-packages.md` under `drd.6`. This report provides their input,
not self-approval of requirements, firmware rights, performance thresholds or
runtime effects. Historical reports remain unchanged and citable.

[P]: platform-evidence.md
[R]: peripheral-evidence.md
[M]: media-gap-evidence.md
[B0]: baseline-build.md
[inventory]: feature-matrix.md
[audit]: mainline-audit.md
[current]: delivered-software-22.md
[hashes]: delivered-software-22.sha256
[plan]: ../.pi/plans/2026-10-15-non-dolby-completion-plan.md
