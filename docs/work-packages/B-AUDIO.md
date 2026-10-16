# B-AUDIO — one shared card and clock contract

**Work:** `linux-ugoos-am6b-drd.12` · **Date:** 2026-10-16
**Disposition:** offline inventory complete; **integration remains blocked**.
No physical route, supported-rate inventory, precision or concurrency accepted.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Evidence:
[peripherals](../peripheral-evidence.md), [media](../media-gap-evidence.md),
[B-FACTS](B-FACTS.md), [retained stable builds](B-STABLE.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.12/B-AUDIO/`.

## Scope and decision

Reuse ES8328/ES8388, AXG/G12A ASoC, ALSA and existing clock/regulator frameworks.
Keep **one** `amlogic,axg-sound-card`; do not append an analog card competing for
HDMI's TDM_B. Reserve TDM_B for the external codec and a separate internal TDM_C
path for HDMI PCM, subject to the qualification gate below. Optical SPDIF_A and
internal HDMI SPDIF_B remain distinct. This is a source-grounded allocation
proposal, **not a schema-validated candidate DTS or resolved physical graph**.

No kernel, binding, config, gitlink or production-test changes. Tracked changes:
this report and the package-map refinement. Private scripts/manifests check
source facts, not hardware. Downstream consumers: P-ID, A-ANALOG, A-HDMI, A-OPT,
A-HBR, P-PM and B-REG. Their implementation and validation obligations remain.

Recovered only `bd show linux-ugoos-am6b-drd.11`, `bd show
linux-ugoos-am6b-drd.12` and referenced artifacts. No prior transcript, other
Bead detail recovery, network collection, board access/probe/write, mixer/GPIO/
codec-register operations, playback/capture, firmware acquisition/load, service
change, VM startup or deployment. Historical permissions do not transfer.

## Identity, rights and fixture ledger

| Input | Identity / evidence limit |
| --- | --- |
| S, selected stable | v7.2.11 `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`, tree `f485a526dbd9650749eb6c88b10d725cca615da2`, empty patch stack; no refresh here |
| U, historical | v7.2 `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`; per-file equality recorded, not silently retargeted |
| D22 | CoreELEC/common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`; board includes, codec and card sources |
| C22 / K22 reference | CoreELEC `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` / linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878`; retained observation is 22.0-Piers_rc1 / Linux 5.15.196, not source-to-binary attestation |
| LE patch leads | LibreELEC.tv `3ca0d49bee4088e59cc694aca8c6814fdca6192b`; 14 cited audio/clock patches blob-verified, not applied or fully reviewed |
| Userspace reference | C22 Kodi `4665ec22a4095ede758672c5d199802ce7efe916`; libamcodec archive `d28bf07facc8727de52ba1f70c1362f9e19adc25`, recipe labeled proprietary. Neither proves IEC61937 behavior or grants reuse rights |
| S config | ARM64 defconfig SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`; `CONFIG_SND_SOC_ES8328_I2C=m` |
| S DTB | `amlogic/meson-g12b-ugoos-am6.dtb`, SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c`; B-FACTS still rejects boot suitability |
| Fixtures | No qualified PCB schematic, rail/pin measurement, calibrated audio/clock analyzer, matched sink/ELD, physical jack/load specification, lawful compressed fixtures or pinned candidate ALSA/player/packer supplied |

`source-manifest.json` records 23 S files, seven D22 blobs and 14 LE patch blobs;
cached complete Git trees validate vendor/patch bodies, allowing only the fetch
helper's extra terminal newline. `inputs.sha256` pins source artifacts, retained
observations, reports, config and DTB. Observations are not fresh measurements.

Preserve per-file authors/licenses: S ES8328 GPL-2.0-only, AXG card/interface
GPL-2.0 OR MIT, DTS GPL-2.0+ OR MIT, inspected sound bindings GPL-2.0-only OR
BSD-2-Clause. No vendor code imported or blanket relicensing. Patch headers and
Assisted-by notices remain provenance, not quality proof. Full patch dependency,
license and applicability review belongs to A-HBR. No external codec/transport
firmware request established in inspected paths; that is not a whole-stack
no-firmware claim. Pin ALSA/player/IEC61937 source and component terms, lawful
PCM/AV/compressed content and sink capabilities before packaging/testing.
Recipe GPL labels do not license binaries. Dolby stays excluded; DTS-HD MA and
DTS:X fixture rights and distinct acceptance remain required. Keep unit IDs,
credentials and raw calibration private.

## Physical and binding ledger

| Resource | Positive / conflicting evidence | Required resolution |
| --- | --- | --- |
| Codec / bus | D22 AM6B replaces RT5651 with ES8388 at I2C3 address `0x10`; retained `3-0010` binds vendor ES8388. S has no codec node | P-ID selects actual board DTS; reuse `"everest,es8388", "everest,es8328"`, `reg`, one clock, four supplies and `#sound-dai-cells=0` for card reference. I2C3 pins A_14/15 shared with RTC; no probe authority |
| DVDD | S binding: digital core, 1.8–3.6 V | Actual regulator, voltage, sequencing and power retention unknown |
| AVDD | S binding: analog, 3.3 V | Same; binding description is not a measured rail |
| PVDD | S binding: digital I/O, 1.8–3.6 V | Same, plus SoC/codec signal-level compatibility |
| HPVDD | S binding: analog output, 3.3 V | Same, plus load/gain/pop envelope. Four supply references may share an evidenced physical regulator; do not invent four rails or dummy supplies |
| MCLK | D22 TDMB names MCLK_B and MCLK_PAD0; A_0 `mclk0_a`. S pad0 mux can select MST_B | Verify physical package pin, parent, actual family/rate, enable lifetime and safe sequencing; logical MCLK request is not pin measurement |
| BCLK / LRCLK / DAC data | D22/live select A_1/A_2/A_3, CPU master, I2S, two 32-bit slots | Source-corresponding S `tdm_b_sclk`, `tdm_b_fs`, `tdm_b_dout0`; wire/level/phase still unmeasured |
| ADC data | D22/live RX lane mask `[0,1,0,0]`; source defines DIN1 A_4 but selected pinctrl omits it | Physical capture unresolved, not excluded. S A_4 can also be DOUT1: never drive a confirmed ADC output. Need actual connector/input/Mic Bias topology, DIN1, TDMin and TODDR path |
| Optical | S AM6 selects `spdif_out_h` = H_4. D22 AM6 overrides W400 AO_10 with `spdif_out_a11` = A_11; retained live selection matches A_11 | Do not copy inherited W400 AO_10 or S H_4. Confirm AM6B wiring before `spdif_out_a11_pins`; source/live association is not optical signal proof |
| Detect | D22/live `aux-det-gpio` main H_4 (D22 offset21; S offset20), active-high declaration | Vendor ES8388 does not consume this property; it looks for different GPIO names. No functioning jack detection established. H_4 cannot simultaneously be optical output and input detect |
| Mute | D22/live `avout_mute-gpios` AO_2 active-high declaration, consumed by vendor card | Actual polarity, external switch/amplifier function, initial state and pop suppression unknown. Codec DAC mute is not equivalent to external AV mute |
| Connector routes | S exposes LOUT1/2, ROUT1/2, LINPUT1/2, RINPUT1/2 and Mic Bias; no physical mapping collected | Resolve headphone/line-output/input/mic wiring, coupling, loads and safe gain. No invented DAPM route or copied `def-vol=29` / `def-dacvol=10` calibration |

A_11 is also S `mclk1_a`: internal HDMI TDM_C must not acquire that pad when
optical owns it. Internal TDM lanes do not require exporting all HDMI data pins.
Do not mux B DOUT1 onto A_4 merely because HDMI previously used four internal
B lanes. Here A_4/A_11/H_4/AO_2 mean `GPIOA_4`/`GPIOA_11`/`GPIOH_4`/`GPIOAO_2`.
GPIO provider plus symbol, not bare offset, determines identity.

S binding rejects vendor codec `aux-det-gpio`, `def-vol`, `def-dacvol`; AXG link
schema does not offer vendor `system-clock-frequency` or arbitrary mute GPIO
properties. Driver parsing support alone does not establish schema permission.
Use existing standard components only after external hardware function is known;
otherwise split a focused binding/API implementation gate before coding. No new
machine driver or guessed amplifier compatible selected here.

## Clock and rate contract

`axg-card.c` calls `meson_card_i2s_set_sysclk()`: nonzero `mclk-fs` multiplies
stream rate, calls every codec's `set_sysclk`, then CPU DAI. ES8328 accepts zero
(disables constraints) or rounded 11.2896/22.5792/12.288/24.576 MHz. Its rounding
to the nearest 100 Hz is software behavior, **not an approved hardware tolerance**.
The binding prose mentions only the first family; the source accepts both.

| Case | Source constraint and limit |
| --- | --- |
| Fixed `mclk-fs=256` with ES8328 | Across the checked standard candidate rates, only **44.1/48/88.2/96** kHz produces accepted nonzero sysclk values. 8/11.025/12/16/22.05/24/32/64/176.4/192 kHz fails that call. This is not a supported-board rate list or permission to drop lower/higher vendor rates |
| Codec clock-provider mode | 12.288/24.576 MHz table: 8000,12000,16000,24000,32000,48000,96000 Hz. 11.2896/22.5792 MHz table: 8018,11025,22050,44100,88200 Hz. These constrain only provider mode and must intersect DAI/ALSA constraints; 8018/table presence is not exposed-board support |
| CPU-provider / codec-consumer mode | Vendor describes this mode; S codec bypasses those rate tables, uses ratio0 and clears MCLKDIV2 in `hw_params`. Therefore table/div2 reasoning cannot validate the proposed consumer-mode path. `set_sysclk` still rejects other nonzero clocks |
| Advertised codec DAI | Stereo playback/capture, S16_LE/S18_3LE/S20_3LE/S24_LE/S32_LE; rate mask includes 192 kHz. Mask alone does not override sysclk failures or prove 32 valid analog bits. CPU/codec/FE format intersection also matters |
| TDM_B | Shared interface rate across pad playback, capture and loopback; ES8328 also sets symmetric rate. With two 32-bit I2S slots, BCLK=64×Fs, not eight slots for eight HDMI channels. Four lanes each carry two slots |
| Optical SPDIF_A | Driver advertises 1–2 channels, 32/44.1/48/88.2/96/176.4/192 kHz, MCLK=128×Fs. These are source limits, not accepted optical rates, precision or compressed formats |
| HDMI PCM | TDM/TOHDMITX I2S up to eight channels; glue bounds 8–192 kHz, with actual source/codec/ELD intersection. Container width is not valid sample precision |
| Internal HBR | S SPDIF encoder/glue remain two-channel and final HDMI link is I2S only; eight-channel HBR carrier is not established by existing PCM support. A-HBR owns rate/layout/status/packer qualification |

One constant multiplier does not resolve all ES8388 rate families. Do not omit
`mclk-fs` merely to evade validation, assume fixed 12.288 MHz covers every rate,
or switch clock-master direction without wiring evidence. The follow-up must
resolve the exact supported tuples and codec clock semantics; create a focused
ES8328/AXG clock-policy implementation/build task if existing interfaces cannot
represent them. No codec change justified solely by the source mask.

S assigns MPLL2=294912000, MPLL0=270950400, MPLL1=393216000 Hz at card level.
`meson-g12.dtsi` supplies separate MST_B/MST_C and SPDIF_A/B clocks, but all can
select common parents. `axg-audio.c` propagates divider/gate rate requests while
its master mux lacks `CLK_SET_RATE_PARENT`. LE 0153 changes parent retuning;
0152 separates video decoder clock ownership from audio PLL. Neither is an
independent-rate guarantee. Preserve active peer clocks and display/decode when
selecting parents/retuning; verify requested versus actual MCLK/BCLK/LRCLK and
HDMI ACR over start/stop/modesets. Do not apply those patches outside review.

## Conditional single-card allocation

Use existing AXG backend/frontend structure, not a second card or vendor ABI.
The names below are S components; physical endpoints stay unresolved.

| Role | Coordinated candidate allocation | Gate |
| --- | --- | --- |
| Analog playback | FRDDR_A → TDMOUT_B → TDM_B lane0, TX mask `<1 1>` → ES8388 → evidenced L/R outputs | Real supplies/routes; MST_B → MCLK pad0 → A_0, BCLK/LRCLK A_1/2, DAC data A_3. Correct per-rate clock policy first |
| Analog capture | Evidenced inputs → ES8388 → TDM_B RX lane1 → one reviewed TDMin → TODDR_A | DIN1 A_4 and actual input wiring first; configure RX mask-1, formatter aux device, capture FE and exact DAPM routes. Loopback is not physical capture |
| HDMI PCM | FRDDR_B → TDMOUT_C → TDM_C four internal lanes → `TOHDMITX_I2S_IN_C` → `TOHDMITX_I2S_OUT` → HDMI | S components exist; D22/live uses separate internal C path. Verify formatter/clock selection and preserve optical A_11: no external C pinmux required by this internal proposal |
| Optical | FRDDR_C → SPDIFOUT_A → SPDIF DIT → confirmed A_11 optical circuit | Confirm emitter/pin/receiver; no HBR on optical. Binding-valid pin candidate exists, not physical approval |
| HDMI HBR alternative | Reuse HDMI FE allocation FRDDR_B → SPDIFOUT_B → `TOHDMITX_SPDIF_IN_B` → SPDIF_OUT → reviewed HDMI SPDIF codec DAI | A-HBR supplies missing status/channel/carrier/HDMI plumbing and exact schema/API review; PCM/HBR are alternative modes of one HDMI output, not two simultaneous HDMI sinks |

S currently routes FRDDR A/B/C to TDMOUT_B and SPDIFOUT_A. It declares SPDIF_B
backend/node but **no FRDDR-to-SPDIFOUT_B routes**, and no final SPDIF_OUT-to-HDMI
link. Enabling a node is not a complete path. Future card must add appropriate
FE routes for TDMOUT_C and SPDIF_B, not merely switch the final HDMI phandle.
LE 0157's AM6 hunk adds a final compressed link; it does not alone repair the
missing FE routes or add analog/capture/supplies. Retain patch dependency review.

Three FRDDRs allow a candidate three-stream allocation for analog + optical +
one HDMI mode; this is a resource budget, not demonstrated concurrency. A single
FRDDR mirrored to several sinks shares content/rate; it does not create independent
streams. Preserve supported mirroring as a distinct tested mode. Multi-codec
links and separate TDM lanes still share clock/frame constraints. No assumption
of independent analog playback/capture or simultaneous PCM/HBR on one HDMI link.

### Concurrency coverage and evidence limits

All rows below are **blocked pending supported-tuple evidence and qualification**.
No complete measured vendor rate/concurrency list is available. Preserve historical
and current supported behavior; do not replace it with the candidate arithmetic
list above or an invented cross-product. Record exact per-case Fs, valid bits,
container, channels/map, stream source, sink and clock parent before execution.

| Required cases to resolve/test | Allocation / expected invariant |
| --- | --- |
| Analog playback only; capture only; supported duplex | B owns one rate; matched playback/capture rate where shared. Capture requires physical path, not loopback |
| HDMI PCM only; optical PCM/core only; HDMI MA and DTS:X separately | Correct actual route/precision/format; no core/PCM fallback counted as lossless HBR |
| Analog + HDMI PCM; analog + optical; HDMI PCM + optical | Distinct FEs/clock domains for evidenced independent-rate pairs, both same-family and mixed-family where supported; second stream cannot retune first |
| Analog + HDMI PCM + optical | Three-stream resource allocation; compare all outputs concurrently, not separate passes |
| HDMI HBR + analog; HBR + optical; all three | B internal SPDIF separate from A optical; carrier/non-audio state cannot leak into analog/optical; each established independent-rate tuple retained |
| Physical capture alongside each supported output combination | Separate TODDR/formatter, shared B-rate constraints, no A_4 contention; unknown combinations investigated, not claimed |
| Same-source mirroring and independent-content outputs | Distinct cases: no hidden resampling/mixing accepted as bit-exact independent output; document transformations required by reference |
| Cold/open order; add/stop/restart peer; rate-family changes | Exercise both start orders and each stop order for supported sets; no peer mute/dropout/PLL drift or reference leak |
| Hotplug/modeset/seek/pause; supported PM; errors | Frozen video/HDMI ACR relationship, mute sequencing, restoration and AV-sync; invalid params, missing clock/supply, probe defer and failed setup cannot leave unsafe output or break peers |

## Effects and reproducible runtime procedure (not executed)

ASoC registration is not electrically read-only. ES8328 component probe enables
four supplies and MCLK; bias/DAPM and format/stream/mute operations write codec
registers. Resume enables clock then regulators and syncs regcache; initial probe
orders supplies before clock. Audit both against real device/board requirements.
TOHDMITX probe writes static clock-control bits; card assigned clocks, pinctrl,
DMA/reset/formatter activation and automatic ALSA state restore can act before
intentional playback. Disable unapproved consumers under P-ID's full effect audit;
absence of a userspace play command is not isolation. No default vendor gain copied.

Before a separate approval, freeze one test manifest per supported tuple:

1. Exact unit/PCB, stack/source/patch/config/toolchain, selected DT, ALSA device
   and controls, player/packer version, sink/ELD/receiver/analyzer identity,
   lawful fixture hashes, instrument calibration and attachment/load scheme.
   Include vendor and candidate under matched conditions; raw unit IDs private.
2. Resolve numerical rail/load/output/input limits, initial gain, mute polarity,
   ramp sequence, duration, repeat count, clock/drift/AV-sync tolerances and stop
   conditions **before** testing. None supplied here: execution remains blocked.
   No listening through headphones to discover safe level; use qualified load/
   attenuator/analyzer, with downstream amplification isolated as approved.
3. Establish external mute and safe initial codec controls in reviewed order;
   test silence first, then bounded low-level per-channel IDs, deterministic
   sample sequences/low-bit ramps and reference waveform capture. Digital PCM
   comparisons can be sample-exact; analog transfer/noise needs calibrated,
   predeclared reference limits, not impossible literal bit equality.
4. Measure actual pin clocks or approved analyzer signal, channel identity,
   valid precision, sample count/corruption/dropouts, clock drift and transitions.
   For capture use known bounded input/reference, channel routing and gain;
   explicitly distinguish physical input from internal loopback. Test mute/pop,
   jack events and restart/suspend safety without exceeding frozen limits.
5. For optical/core and HDMI HBR capture transport/IEC status and integrity with
   pinned packer and legal content. Reject MA core/PCM fallback; separately prove
   DTS:X recognition/extension carriage. Receiver icon alone cannot pass integrity.
6. Run concurrent tuples and both orderings, including stopped/failed peer cases.
   Use synchronized flash/audio markers and calibrated timestamps to compare
   AV-sync offset/drift across selected video modes, hotplug, seek and modesets.
   Freeze latency compensation/measurement uncertainty before comparison.
7. Stop on unknown target/effect drift, unsafe gain/rail/clock/temperature, pop,
   peer disruption, unexpected load/write or recovery failure. Restore only
   reviewed state; no ad hoc GPIO pokes, internal-storage writes or firmware
   changes. Recovery, boot and first RTC pilot gates remain prerequisites for
   runtime, not this offline inventory.

## Follow-up and verification

Created **`linux-ugoos-am6b-audio-contract`** under the project epic, explicitly
blocked by this inventory and P-ID `drd.15`. It directly blocks **all four** audio
runtime leaves `drd.44/.72/.74/.76`; each remains a direct blocker of `drd.7`.
No new terminal leaf, removed edge, radio-priority dependency or open child under
this inventory. Offline feature investigation may proceed, but physical topology
and the shared candidate cannot be accepted until this gate passes.

Follow-up cannot close on another unresolved inventory: require resolved facts,
exact supported tuples, reviewed single-card design, focused checks and pinned
build/schema/target-DTB evidence, including an explicit no-change build if valid.
P-ID selects actual board filename/compatible first. Exact source-review files
are in `source-manifest.json`: board/W400/G12/common DTS, pinctrl/GPIO and clock
headers/providers, ES8328 I2C/core, AXG card/utils/interface/formatters/FIFOs/SPDIF,
TOHDMITX, DW-HDMI I2S and both sound bindings. No speculative new driver filename.
Feature owners retain their exact source boundaries from the package map.
Deeper codec-clock, external mute/jack or clock-provider gaps require focused
implementation/build children **before coding**, linked to affected validations;
any new terminal validation directly blocks `drd.7`. A-HBR already owns its
separate transport implementation; do not duplicate it in shared topology work.

Local checks from project root:

```sh
python3 .pi/runs/linux-ugoos-am6b-drd.12/B-AUDIO/check-audio.py
python3 .pi/runs/linux-ugoos-am6b-drd.12/B-AUDIO/check-edges.py
python3 .pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/verify-artifacts.py
```

Expected: exact source/blob/config/DTB identities, source-clock arithmetic and
pin contradictions, retained dependency gates and local links. Source assertions
passed before report creation; report check failed with `B-AUDIO packet missing`.
This is documentation/source regression evidence, not production TDD or hardware
simulation. `mclk256.json` enumerates checked rates and labels hardware unvalidated.
Final logs: `audio-check.txt`, `edges-check.txt`, `archive-check.txt`,
`final-checks.txt`; private review output records independent boundary review.

**No new kernel build**, schema execution or electrical/audio test here. Fresh
archive verification covers all 1,658 retained baseline artifact/config hashes;
B-STABLE's two matching builds and schema results cover only unchanged S, not
ES8388 integration, corrected optical pin or a working HBR graph. Source-only
inventory closure clears none of boot, audio parity, shared-clock or release
acceptance. Missing facts/fixtures/rights stay blockers, not scope reductions.
