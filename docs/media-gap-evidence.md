# AM6B+ non-Dolby media and graphics gaps

Source audit, 2026-10-16, `linux-ugoos-am6b-drd.3`. **Planning evidence, not
mainline hardware acceptance.** No board access, playback, probing, firmware
loading/acquisition, VM startup or source-pin changes. Dolby formats,
implementation, profiles and modules are excluded. Shared display/audio plumbing
is described only where necessary for non-Dolby work.

## Result and evidence baseline

Reuse Panfrost/Mesa, Meson DRM/CEC/ASoC and existing V4L2 decode first. Separate
G12B HEVC integration, depth-preserving video, deinterlacing, encoding, deep-color
output and HDMI bitstream transport: none follows from a module name or a single
metadata property. Public patches reduce original work but do not establish
AM6B+ support. In particular, CoreELEC's inspected AMLGX HEVC patch adds **GX,
not G12B**, registrations.

[Feature inventory](feature-matrix.md) and [mainline audit](mainline-audit.md)
provide historical context. [Delivered software](delivered-software.md) links
the [current C22 refresh](delivered-software-22.md): CoreELEC 22.0-Piers_rc1,
Amlogic-no, Linux 5.15.196. User vouches for advertised installation. Current
loaded H.265/GPU module names and installed microcode hash are passive evidence
from that refresh, not playback results or reproduced source-to-binary identity.
Historical 4.9/ng recipes and patch lists are not current inputs.

| Key | Repository / immutable revision |
| --- | --- |
| U | local `linux/`, upstream v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |
| C22 | CoreELEC/CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` |
| K22 | CoreELEC/linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878` |
| D22 | CoreELEC/common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` |
| M22 | CoreELEC/media_modules-aml `c15aebb1ac93028d0aceadf8f35dda2204d33424` |
| G22 | CoreELEC/gpu-aml `8deb0c1665bfc20fb97e43650510edf3d86b0c00` |
| GL22 | CoreELEC/opengl-meson `2e7fc9325857953a3ced495b752d42e055bc9ddc` |
| LE | LibreELEC/LibreELEC.tv public patch snapshot `3ca0d49bee4088e59cc694aca8c6814fdca6192b` |

C22 [kernel][kernel-recipe] and [common_drivers][common-recipe] recipes establish
K22/D22; [media][media-recipe], [GPU][gpu-recipe] and [graphics][gl-recipe]
recipes establish the other pins. These recipes leave archive SHA256 empty.
Git identity is known; archive/binary reproduction is not claimed. C22 Kodi
recipe selects CoreELEC/xbmc `4665ec22a4095ede758672c5d199802ce7efe916`;
libamcodec selects prebuilt aarch64 archive
`d28bf07facc8727de52ba1f70c1362f9e19adc25`, labeled proprietary. Those are
userspace input identities, not an audit of decoder/metadata/IEC61937 behavior.

Paths below are relative to their named repository/revision. U source was read
with `git show U:path` / `git grep U`, without checkout. Negative findings are
bounded to inspected paths/configuration, not all possible public work.

## Layer contract

Every acceptance cell needs all relevant layers; none substitutes for another.

| Area | Hardware / board evidence | Kernel implementation | Firmware requirement | Userspace requirement | Receiver / output requirement |
| --- | --- | --- | --- | --- | --- |
| GPU | Advertised Mali-G52; U G52 model and G12A-family match | Panfrost render driver; Meson DRM display is separate | No external GPU firmware request found in U Panfrost paths; do not generalize to other Mali generations | Selected Mesa build/API, EGL/GBM/compositor, buffer sharing | Display path needed for visible rendering; render tests alone prove no HDMI behavior |
| Decode | Manufacturer format claims and M22 G12B policy mask, not measured limits | U partial stateful V4L2; M22 private vendor pipeline | Per-codec compatible microcode and rights; installed package is not selection proof | V4L2 player/decoder, capture formats, synchronization, fallback control | Reference-frame comparison first; HDMI precision/rate separately |
| Encode | M22 G12B HEVC gate; no measured AM6B encoder capability | Vendor encoder sources; no equivalent established in inspected U Meson media paths | Encoder firmware/control ABI and rights unresolved | Encoder API, format/rate-control/GOP policy | Independent reference decoder/file checks, not necessarily HDMI |
| Interlace / DI | Vendor G12B DI branches; no quality/cadence measurement | Field flags, DI engine and interlaced scanout are separate | Decoder microcode; additional selected DI firmware requirement not established | Field handling, deinterlace method/cadence, timestamps | Progressive DI output and interlaced HDMI each need distinct checks |
| HDMI / HDR | TMDS-oriented G12B path; actual mode/precision unmeasured | U modes/static metadata, 8-bit boundary; D22 richer packet/PHY controls | No new display blob identified by this audit; secure/protected-content behavior not established | Colorspace, transfer function, metadata producer, composition/tone mapping | EDID, bandwidth, exact chroma/depth/range, HDR interpretation |
| CEC | U CECB topology; current binding not freshly collected | Linux CEC adapter exists; vendor recipe uses different interface | Always-on/boot firmware matters for wake; not audited here | libCEC/player policy and selected versions | TV/AVR addressing, routing, key/standby interoperability |
| HDMI / SPDIF PCM | Existing U AM6 routes; AM6B shared codec wiring still needs integration | I2S HDMI and stereo SPDIF; channel/rate controls | No separate audio-transport blob identified; firmware wake/PM not implied | ALSA device, channel map, sample precision/rate | ELD/EDID, channel identity and lock; optical limits separate |
| Non-Dolby bitstream | Vendor HBR mechanisms, not measured lossless output | U missing parts of internal SPDIF-to-HDMI/HBR route; LE candidates | No separate HBR blob identified; compressed-video microcode is not audio transport proof | IEC61937 packing, ALSA non-audio status, no core/PCM fallback | DTS-HD MA lock/integrity; DTS:X recognition separate; no optical HBR inference |

## GPU and Mesa: existing stack, version-specific acceptance

U `drivers/gpu/drm/panfrost/panfrost_gpu.c` lists `GPU_MODEL(g52, 0x7002)`;
`panfrost_drv.c` matches `amlogic,meson-g12a-mali`. G12 common DTS supplies GPU
resources/OPPs. Reuse this driver rather than importing the vendor Mali ABI.
C22 GPU recipe builds Bifrost r44p0; this agrees with current reported
`mali_kbase` r44p0-01eac0, not proof of exact loaded bytes.

C22 opengl-meson installs precompiled **Wayland/dmaheap** libraries, not the
historical r12p0 fbdev stack. Its [selection script][gl-selection] maps `g12b`
to `libMali.gondul.g12b.so`; package source path is
`lib/arm64/gondul/r44p0/wayland/libMali_dmaheap.so`. This is source selection
logic, not a fresh observation of the live symlink. Recipe says `nonfree`;
API/redistribution rights need component-specific review if retained. Those
libraries are not interchangeable with Panfrost's DRM userspace ABI.

C22's separate [Mesa recipe][mesa-recipe] names **26.2.3** and archive SHA256
`1628058a8d2c0615975de5a15ab7bbb9638c50000b5bed9456ff423ea034a81f`, matching
[official release notes][mesa-release]. This is an available reuse input, not
installed Mesa on Amlogic-no or a newly selected project dependency. Versioned
Panfrost documentation was read from a [public mirror][mesa-version] at
`31e9a6b2e95e30d84bf3177d1f497d063e59b6b2` (mirror's peeled 26.2.3 tag).
It lists G52 OpenGL ES 3.1 / OpenGL 3.1 and Vulkan 1.0, describes G52 GLES
conformance, and does not claim G52 Vulkan conformance. Official GitLab raw
access returned a bot-challenge page, not source; mirror/tag provenance is
explicit and was not independently signature-verified.

The [official latest documentation][mesa-latest], fetched this date, instead
lists Bifrost Vulkan 1.3 and warns experimental PanVK may refuse to load by
default. Do **not** transfer latest-doc capabilities to 26.2.3 or this board.
Mesa-wide release API maxima likewise do not describe every driver. Panfrost
is 3D-only; Mesa kmsro/display buffer integration and Meson scanout still matter.
No renderer/API query, conformance or performance test ran here.

**Smallest work:** choose a Mesa version and required GLES/OpenGL/Vulkan APIs
in acceptance review; retain upstream driver. Later verify hardware renderer
(no llvmpipe fallback), required extensions, reference rendering/conformance
subset, EGL/GBM and DMA-BUF import/modifiers/synchronization with actual player
and compositor. Define performance/thermal bounds rather than borrowing vendor
API labels or unapproved benchmark clock changes.

## Decode: current vendor policy versus U exposure

The [manufacturer page][product] advertises HEVC MP-10@L5.1 and VP9 Profile 2
up to 4Kx2K60, H.264 HP@L5.1 up to 4Kx2K30, MVC 1080p60 and legacy formats.
These are product claims, not accepted profile/rate targets or measured results.

M22 `drivers/common/chips/decoder_cpu_ver_info.c` G12B and rev-B entries select
`FMT_VDEC_ALL | FMT_HEVC_VP9_AVS2`, 4K resolution classes and `IDC_5_1`.
The header expands that mask to MPEG2/MPEG4/H264/MJPEG/VC1/MVC/AVS plus
HEVC/VP9/AVS2, **not AV1, AVS3 or H266**. Current recipe broadly builds/loads
multi-SoC modules; loaded AV1/H266/AVS3 names establish none of those codecs
on S922X. RealVideo advertising is not corroborated by this mask/current
explicit recipe list; preserve discrepancy. Software policy is not a datasheet.

| Codec family | U evidence / gap | Minimal direction |
| --- | --- | --- |
| H.264 | `vdec_formats_g12a` exposes 3840×2160, NV12M; no profile/fps guarantee | Validate existing stateful driver before adding features; MVC is a separate requirement |
| VP9 | Same table maximum/NV12M; `codec_vp9.c` detects 10-bit input; `codec_hevc_common.h` explicitly downsamples 10-bit decode to 8-bit NV12 | Distinguish Profile 2 input handling from depth-preserving capture; correctness and HDR pipeline remain unproved |
| MPEG-1/2 | Table exposes 1920×1080, NV12M/YUV420M; TODO warns about dynamic resolution/stateful compliance | Test existing path; public queue disables registration rather than proving success |
| HEVC | No G12A format-table entry; HEVC-named engine serves VP9 | G12B-specific codec/firmware/MMU integration needed; GX patch is only a lead |
| MPEG-4, VC-1, MJPEG, AVS/AVS2, RealVideo | No entries in inspected U G12A table | Decide required variants, then separate driver/firmware/userspace work or explicitly accepted software fallback |
| AV1/H266/AVS3 | No U entries or M22 G12B policy bits | Do not propose S922X hardware parity from generic modules; any software requirement is separate |

G12B inherits `amlogic,g12a-vdec` in U
`arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`. U table is
`drivers/staging/media/meson/vdec/vdec_platform.c`; its dimensions are API
ceilings, not sustained rates. M22 `drivers/frame_provider/decoder/h265/vh265.c`
is a real firmware-backed implementation with MMU, bit-depth and G12A-or-later
branches. Vendor AMSTREAM/vframe/private memory APIs are not equivalent to
V4L2; a wholesale transplant is not the minimum port.

### CoreELEC AMLGX patch applicability

C22 `projects/Amlogic/devices/AMLGX/patches/linux/` is a **different build
selection** from delivered Amlogic-ce/Amlogic-no. Complete C22 tree plus
`scripts/unpack` inspection found no current media_modules-aml package/project/
device patch files; do not carry historical media 002/003 patches forward.
This does not reconstruct every build-time transformation.

| Exact C22 patch filename | Evidence and reuse limit |
| --- | --- |
| `amlogic-0051-FROMLIST-v2-media-meson-vdec-implement-10bit-bitstre.patch` | Buffer/MMU/bit-depth and VP9 changes; shared G12A code makes it relevant. No new P010/10-bit capture format registration. [Source][ce-0051] |
| `amlogic-0052-FROMLIST-v2-media-meson-vdec-add-HEVC-decode-codec.patch` | Adds `codec_hevc.c/.h`, parser/glue and registrations for GXBB/GXL/GXLX/GXM only; requests `meson/vdec/gxl_hevc.bin`, NV12M. No G12A/G12B/SM1 registration. [Source][ce-0052] |
| `amlogic-0066-WIP-media-meson-vdec-multiple-fixes-for-HEVC-codec.patch` | POC/reference recovery, CRA/live-stream synchronization and other codec fixes; no G12B registration. [Source][ce-0066] |
| `amlogic-0010-LOCAL-media-meson-vdec-disable-MPEG1-MPEG2-hardware-.patch` | Removes MPEG registrations, including G12A, citing broken decode/software fallback. Later source-change/resume patches do not restore entries |
| `amlogic-0059-WIP-media-meson-vdec-reintroduce-wiggle-room.patch` through 0064 | Parser/buffer lifetime/flags and MPEG source-change/resume work; review dependencies, not feature-name counting |
| `amlogic-0065-WIP-media-meson-vdec-support-capture-pixel-formats-i.patch` | ENUM_FRAMESIZES accepts capture formats for userspace fallback; first matching codec determines range, so mixed codec ceilings deserve review |

Individual non-mutating `patch --dry-run --batch -p1` checks for 0051, 0052,
0065 and 0012 against private exact-U file copies passed. **Textual applicability
only:** no ordered queue application, build or runtime result. 0052 depends on
helpers introduced by 0051. Never add a GXL table entry to G12B merely because
hunks apply. Preserve patch authors/notices and review API, memory lifetime and
error paths before any implementation.

A further [SM1 codec project][sm1] at
`eb7a44464af1c7793f793698e309abe4e6ad82da` describes HEVC and V4L2 encoder
work tested on S905X3/SM1, not G12B, and discloses AI-generated work. Only its
README was inspected: code/protocol/test-harness lead, **not an accepted port,
benchmark or AM6B capability**. No helper/install script was run.

### Firmware selection and rights

M22 `drivers/common/firmware/firmware_cfg.h` enables packed `video_ucode.bin`;
standalone `h264_enc.bin` entry is commented out. `firmware_drv.c` requests
under `video`, filters CPU/format records and distinguishes TEE/local paths.
HEVC initialization chooses HEVC/HEVC_MMU/HEVC_MMU_SWAP with fallback according
to state. C22 recipe installs generic/NO_TEE package into
`video/NO_TEE/video_ucode.bin` and selected other-SoC directories. Its
Amlogic-no TEE_SOC list has no G12B/S922X. Current refresh hashes installed
`video/video_ucode.bin`, but runtime alias setup, TEE state and selected codec
record remain unresolved. A filename/hash alone cannot prove executed microcode.

U instead requests `meson/vdec/g12a_h264.bin`, `g12a_vp9.bin` and
`gxl_mpeg12.bin`; the AMLGX HEVC patch requests `gxl_hevc.bin`. No packed vendor
archive may be presumed ABI-compatible by renaming it. Complete M22 tree scan
found no top-level/firmware LICENSE/COPYING/README grant (an unrelated DVB CI
license exists). Recipe GPL and C-file notices do not license separate payloads.
The official [Amlogic decoder firmware license][fw-license] permits conditional
use/redistribution for Amlogic-chip devices; it is **not established attribution
for arbitrary M22 packed or extracted encoder payloads**. Exact WHENCE/payload
mapping, compatibility and rights remain blockers before packaging/loading.
No binary was acquired, extracted or redistributed.

## Encode and interlace: separate gaps

M22 `drivers/frame_sink/encoder/{h264/encoder.c,h265/vpu.c,jpeg/jpegenc.c}`
contains encoder implementations. Makefiles gate them with
`CONFIG_AMLOGIC_MEDIA_VENC_H264/H265/JPEG`; these options are absent from
inspected C22 no config and explicit media recipe make arguments. Sources do
not establish encoder enablement; final resolved build config was not recovered.
HEVC `vpu_init()` explicitly allows G12B; `vpu_write()` accepts firmware data
from userspace. Controller/IP availability, firmware ABI/rights and userspace
are separate prerequisites. No equivalent compressed-video encoder was established
in U's inspected Meson media/staging paths. GE2D scaling/BitBLT and DRM VENC
**display timing** are not H.264/H.265 encoding.

U `codec_h264.c` and `codec_mpeg12.c` emit interlaced TB/BT field flags. This
is not hardware deinterlacing. C22 config requests
`CONFIG_AMLOGIC_MEDIA_DEINTERLACE=y`; D22
`drivers/media/deinterlace/deinterlace.c` has G12B branches and vframe
receiver/provider integration. No current runtime DI path or quality measured.
No equivalent Meson DI implementation established in inspected U media paths;
generic DMAengine `m2m-deinterlace.c` does not prove support for this IP.
Field decode, weave/bob/software/GPU DI, motion-adaptive hardware DI, cadence
recovery and interlaced HDMI output require separate acceptance decisions.

## HDMI modes, chroma, depth and HDR

U `drivers/gpu/drm/meson/meson_venc.c` already has 3840×2160 CEA timings
including 50/60 Hz and interlaced 480i/576i/1080i. Non-CEA bounds already reach
3840×2160; clocks/sink validation still constrain actual modes. Do not propose
an old dimension-limit patch as wholly absent. `meson_encoder_hdmi.c` negotiates
only 8-bit YUV bus formats and attaches `max_bpc` **8–8**. `meson_dw_hdmi.c`
permits 4:2:0 and handles scrambling/PHY. Generic DW-HDMI deep-color/RGB code
does not override the Meson encoder's negotiated precision.

D22 `drivers/media/vout/hdmitx20/hdmi_tx_main.c` matches G12B;
`hw/hdmi_tx_hw.c` and `hw/hw_g12a.c` implement chroma/24-, 30-, 36-bit
packetizer/PHY paths. `hdmitx_common/hdmitx_check_valid.c` checks sink support
and bandwidth. These are source mechanisms, not measured output. Shared HDMI21,
FRL/DSC code or product HDMI-version wording is not S922X FRL/VRR proof.

**Static HDR:** U attaches HDR output metadata and generic DW-HDMI packs DRM
InfoFrames; metadata changes force a modeset. D22 `hdmitx_set_drm_pkt()` has
PQ/ST2084, HLG and BT.2020 packet policy. Neither proves pixel precision,
correct transfer/color conversion, tone mapping or sink interpretation.

**HDR10+:** D22 `hdmitx_set_hdr10plus_pkt()` builds HDR10+ VSIF and handles
packet transitions, connected through `fresh_tx_hdr10plus_pkt`. Metadata
extraction, per-frame delivery and sink interpretation remain untraced.
Scoped search for `hdr10plus|hdr10_plus|st2094` in U Meson DRM/Synopsys bridge
paths found no implementation. LE static DRM InfoFrame update patches below
are **not HDR10+/ST2094-40 support**. No end-to-end reusable HDR10+ pipeline
was established in this bounded audit.

### Reusable LibreELEC display/audio/CEC work

All numbers below refer to unique `amlogic-NNNN-*` patch filenames under
LE `projects/Amlogic/patches/linux/` at the exact snapshot above. Key linked
patches anchor dependency groups; private `display/patch-inventory.md` records
all 56 fetched filenames/URLs. Patch-header From IDs preserve author provenance
but are not assertions of upstream commits/acceptance.

| Candidate group | Scope and applicability |
| --- | --- |
| 0093–0104, 0106–0111 deep color | Colorspace/format ordering, TMDS, G12A PLL/clock/PHY/VPU precision, DDC and CSC fixes. [0104][le-0104] changes more than max_bpc. Dependencies require review/rebase against U; not a one-property fix |
| 0102/0104 limits | Clock entries include 10/12-bit rates and 594 MHz 420; 0104 rejects non-CEA deep color, defaults `deep_422=false`, validates clocks/sink. Do not promise every mode×chroma×depth combination, particularly 4K50/60 RGB/444 deep color |
| 0112/0113 static HDR | DRM InfoFrame callbacks and flush-time update without modeset; no HDR10+ producer/transport |
| 0023/0029/0032, 0041/0042 CEC | HPD debounce, EDID/physical-address update/invalidation and Meson connector integration; broader 0014–0049 dependencies not fully inspected |
| 0141–0143 HDMI input/HBR | DW-HDMI SPDIF input, HBR carrier and prepare-time programming. [0142][le-0142] is a mechanism candidate, not receiver-tested support |
| 0147–0151 G12/AXG | Glue source/format propagation, non-PCM IEC status, eight-channel internal carrier/MCLK/status; do not confuse internal carrier with optical capability |
| 0129, 0140, 0152/0153, 0155/0157 | Controls, audio-clock ownership, indexed HDMI codec DAIs and final compressed link. [0157][le-0157] explicitly changes AM6. Coordinate ES8388/TDM_B card integration |

GX AIU-specific audio patches and SM1/GX-only clock/board extensions are not
automatically dependencies for G12B AXG. U API drift and queue order matter.
No LE patch application/dry-run, build, complete license/safety review or
hardware test occurred. Some patch headers declare AI assistance; source identity
is retained, not treated as correctness evidence. Review the smallest relevant
subset; do not import the entire project queue.

## CEC and audio transport

**CEC reuse.** U W400 enables `cecb_AO` with HDMI association;
`drivers/media/cec/platform/meson/ao-cec-g12a.c` registers Linux CEC adapter and
notifier handling. D22 `drivers/media/cec/hdmi_ao_cec.c` supplies vendor char/
ioctl interface; `std_ao_cec.c` supplies a different standard adapter. C22 config
leaves `CONFIG_AMLOGIC_LINUX_STD_CEC` unset while enabling vendor CEC/AO_CEC.
Finding standard source is not evidence that delivered recipe selects it.
Current actual CEC binding was not freshly collected. Reuse Linux CEC/userspace,
validate addressing/routing/HPD; wake depends separately on always-on firmware.

**PCM topology.** U `meson-g12b-ugoos-am6.dts` supplies eight-channel HDMI I2S
and SPDIF routes, but final transmitter link uses only `TOHDMITX_I2S_OUT`.
`drivers/gpu/drm/bridge/synopsys/dw-hdmi-i2s-audio.c` supports up to eight I2S
channels; its format switch lacks HDMI_SPDIF. `sound/soc/meson/axg-spdifout.c`
advertises 1–2 channels and 32/44.1/48/88.2/96/176.4/192 kHz; these are driver
constraints, not optical connector/sink acceptance. `g12a-tohdmitx.c` limits
SPDIF legs to two channels. A 32-bit sample container is not 32 valid HDMI bits.

**Non-Dolby bitstream.** D22 `sound/soc/amlogic/auge/spdif.c` prepare path sets
codec-specific IEC status/validity and notifies HDMI. `hdmitx_common/hdmitx_audio.c`
propagates type; HDMI20 hardware sets DTS-HD MA eight-channel allocation/HBR bits
and ACR clock behavior. This is substantive transport code, not bit-perfect
output proof. U I2S channel count and generic HBR symbols elsewhere do not prove
this route. LE offers missing SPDIF/HBR/status/channel/clock/final-link work.

Internal SPDIF-to-HDMI HBR is **not optical TOSLINK HBR**. Keep optical stereo
PCM/ordinary compressed-core requirements separate. DTS-HD MA acceptance must
reject PCM decoding or DTS-core fallback; DTS:X extension carriage/receiver
recognition is a further requirement, not implied by MA lock. Dolby audio tests
remain outside this report.

[Peripheral evidence](peripheral-evidence.md) establishes unresolved ES8388
supplies/MCLK/pins/routes and shared TDM_B. Any HDMI machine-card/clock change
must preserve analog integration and optical output; do not graft a conflicting
second card. HDMI mode/depth changes also affect audio clocking and synchronization.

## Acceptance questions and proposed tests

These are questions for `drd.5` and methods for later effect-approved tests,
**not arbitrary thresholds or authorization to execute them**. `drd.4` must keep
unknowns visible; `drd.6` assigns bounded implementation and verification work.

| Area | Required decision | Later evidence / test |
| --- | --- | --- |
| GPU | Mesa version; GLES/OpenGL/Vulkan versions/extensions; compositor/API needs; acceptable performance/thermal bounds | Renderer identity/no software fallback; chosen conformance/render tests; DMA-BUF import/modifiers/sync and actual player/compositor |
| Decode | Exact codecs, profiles/levels, dimensions, rational frame rates, chroma/depth, progressive/interlaced, software fallback policy; MVC separately | Firmware selection/hash; negotiated V4L2 formats; reference frames with explicit downsampling rule; CPU fallback/drops; EOS/drain, crop/seek/source change, malformed/missing references, resource cleanup/concurrency |
| HEVC / 10-bit | Main/Main10 and depth-preserving capture required? Which G12B firmware/ABI can legally be used? | Reviewed G12B implementation, build/API checks, reference frame precision and end-to-end depth; GX dry-run cannot satisfy this |
| Encode | H264/HEVC/JPEG needed? Exact profile/depth/size/rate, quality, bitrate/GOP/latency goals? | Establish hardware/config/firmware/API first; independent decode, rate control, force-keyframe, EOS/error handling, quality and sustained throughput |
| Interlace / DI | Which MPEG2/H264 PAFF/MBAFF and TB/BT/cadence cases? Bob/weave/software acceptable, or motion-adaptive hardware required? | 50/59.94-field and mixed progressive/interlaced reference patterns as selected; field order, pairing, cadence, seeks/discontinuities and AV sync; record actual DI path |
| HDMI | 3840 or 4096 widths? 23.976/24/25/29.97/30/50/59.94/60? CEA/DMT/interlaced? RGB/444/422/420, range and 8/10/12 bpc? Allowed EDID overrides? | Mode/sink bandwidth validation; independent sink/analyzer format evidence; ramps/chroma patterns, hotplug/modeset/rejection behavior; HDMI interlace separate from DI |
| HDR | HDR10/PQ, HLG and/or HDR10+? Passthrough vs tone mapping ownership? Which SDR/HDR transitions? | Metadata producer/ABI/packets, precision/color/transfer correctness, clear/update transitions and sink interpretation; HDR icon alone insufficient |
| PCM | HDMI 2/6/8 channel maps, sample precision/rate families; optical stereo limits; shared analog concurrency? | Selected ALSA device/ELD; channel identity, rate/clock stability, silence/dropouts and modeset/analog regression checks |
| Bitstream | DTS-HD MA required at which rates/layouts? DTS:X recognition separately? Which userspace packer/controls? | Receiver HBR/format lock, no PCM/core fallback, integrity/dropouts and AV sync with video/modesets; optical tested separately |
| CEC | Keys, active source, standby, AVR/system-audio routing? Wake from idle/suspend/off? | Logical/physical address and message tests, HPD/AVR route changes; separately gated firmware/wake tests |

Before runtime work, retain boot/recovery/effect approvals and firmware rights
checks. Source-only review/build tasks need no invented recovery prerequisite.
Hardware acceptance requires exact tested stack, sink, content and results, not
successful compilation or vendor installation assurance alone.

## Verification and handoff

Private evidence is under `.pi/runs/drd.3-media/{decode,display,gpu}/`:
complete API trees, fetched source/patch text, blob checks, dry-run outputs and
peer findings. Decode investigator verified 41 C22/M22/D22 Git blobs; display
investigator verified 77 C22/D22/LE blobs; controller verified four GPU/Mesa
recipe/script blobs and cross-checked decisive U, codec-table, patch-registration,
HDMI-depth and audio-topology facts. Fetch-helper terminal newline is the only
permitted blob normalization. Mesa mirror provenance is separately qualified.
Primary links were fetched for content, not accepted from search snippets.

Bounded failures: empty/noisy searches were replaced by primary Git-tree
inspection; guessed absent source paths were corrected through tree discovery.
Truncated responses and bot challenges were not accepted as source. Decoder
investigator ran read-only `agnt doctor --json` after repeated retrieval/check
failures; inconclusive nested `git apply --check` was superseded by isolated
non-mutating patch dry-runs. No runtime repair or home configuration changes.

Only this report is a tracked deliverable; shared matrix and source pins remain
unchanged. No fresh board metadata was needed beyond referenced current refresh.
Full patch-stack applicability, complete transitive userspace/source audit,
firmware attribution and all hardware correctness/performance remain unverified.
Planning may complete with these explicit gaps; feature acceptance may not.

[kernel-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux/package.mk
[common-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-drivers/amlogic/common_drivers/package.mk
[media-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-drivers/amlogic/media_modules-aml/package.mk
[gpu-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/linux-drivers/gpu-aml/package.mk
[gl-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/opengl-meson/package.mk
[gl-selection]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/opengl-meson/scripts/libmali-overlay-setup
[mesa-recipe]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/packages/graphics/mesa/package.mk
[mesa-release]: https://docs.mesa3d.org/relnotes/26.2.3.html
[mesa-version]: https://raw.githubusercontent.com/chaotic-cx/mesa-mirror/31e9a6b2e95e30d84bf3177d1f497d063e59b6b2/docs/drivers/panfrost.rst
[mesa-latest]: https://docs.mesa3d.org/drivers/panfrost.html
[product]: https://ugoos.com/ugoos-am6b-plus-2021
[ce-0051]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic/devices/AMLGX/patches/linux/amlogic-0051-FROMLIST-v2-media-meson-vdec-implement-10bit-bitstre.patch
[ce-0052]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic/devices/AMLGX/patches/linux/amlogic-0052-FROMLIST-v2-media-meson-vdec-add-HEVC-decode-codec.patch
[ce-0066]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic/devices/AMLGX/patches/linux/amlogic-0066-WIP-media-meson-vdec-multiple-fixes-for-HEVC-codec.patch
[sm1]: https://raw.githubusercontent.com/ray38080289/meson-sm1-codecs/eb7a44464af1c7793f793698e309abe4e6ad82da/README.md
[fw-license]: https://gitlab.com/kernel-firmware/linux-firmware/-/raw/main/LICENSES/LICENSE.amlogic_vdec
[le-0104]: https://raw.githubusercontent.com/LibreELEC/LibreELEC.tv/3ca0d49bee4088e59cc694aca8c6814fdca6192b/projects/Amlogic/patches/linux/amlogic-0104-drm-meson-encoder_hdmi-add-deep-color-output.patch
[le-0142]: https://raw.githubusercontent.com/LibreELEC/LibreELEC.tv/3ca0d49bee4088e59cc694aca8c6814fdca6192b/projects/Amlogic/patches/linux/amlogic-0142-drm-bridge-dw-hdmi-support-HBR-on-the-SPDIF-audio-in.patch
[le-0157]: https://raw.githubusercontent.com/LibreELEC/LibreELEC.tv/3ca0d49bee4088e59cc694aca8c6814fdca6192b/projects/Amlogic/patches/linux/amlogic-0157-arm64-dts-meson-g12-carry-HDMI-audio-from-the-SPDIF-.patch
