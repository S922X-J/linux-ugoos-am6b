# AM6B+ non-Dolby acceptance contract

Human-reviewed 2026-10-16 for `linux-ugoos-am6b-drd.5`.
Inputs: [consolidated matrix](non-dolby-completion-matrix.md),
[completion plan](../.pi/plans/2026-10-15-non-dolby-completion-plan.md),
[media evidence](media-gap-evidence.md) and
[conditional RTC contract](../.pi/plans/2026-10-15-porting-milestones-design-plan.md).

**Requirements approved; no mainline hardware feature accepted.** This document
records explicit human decisions, not implementation, deployment permission or
proof of feasibility. User assurance about the advertised installation is not
validation of a new kernel. Source pins and historical reports remain unchanged.

## Decisions and precedence

The user first chose staged full-feature scope, then rejected proposed feature
cuts and approved **comprehensive non-Dolby vendor parity**:

- Reference the union of current CoreELEC 22 and historical pinned vendor
  evidence, restricted to AM6B+/S922X-supported behavior. Use the matrix's
  immutable source identities and distinguish historical V/C/M from current
  C22/K22/D22 and their component inputs. Generic multi-SoC code, installed
  files or loaded module names do not establish board capability.
- All established non-Dolby capabilities are required. Unknown capabilities
  require investigation; they are not automatically deferred, excluded or
  claimed supported. Missing facts, fixtures, rights or implementation can
  block required work but cannot waive it.
- Include Vulkan, vendor-supported 12-bit and interlaced HDMI output,
  independent audio output rates and other supported modes. Legacy codecs,
  encoding and capture are required where AM6B support is established.
- llvmpipe may remain available as a labeled fallback/reference. It cannot
  satisfy GPU hardware acceptance. Where vendor acceleration exists, a
  software replacement alone does not establish hardware parity.
- Use parity-based qualitative acceptance with explicit unresolved blockers,
  rather than the assistant's proposed restricted mode/rate lists.
- Target **latest stable now**, not an eventual LTS transition. Approve the
  maintenance rules below and offline-first package separation.

This decision supersedes the earlier provisional deferrals for legacy codecs,
newer software-codec targets, encoding and unconfirmed capture. It also
supersedes proposed exclusions of Vulkan, 12-bit output, interlaced HDMI
scanout, independent-rate concurrency, tone mapping, 4096-wide modes,
additional chroma/range/audio combinations and other vendor-supported behavior.
The proposed numeric media/audio lists were **not approved** and are neither
minimum guarantees nor upper bounds. Progressive deinterlaced output was never
proposed for deferral; it remains distinct from interlaced scanout.

**Required / deferred / excluded:** all established board-supported non-Dolby
behavior is required; no blanket non-Dolby feature deferral is approved. Dolby
video/audio formats, profiles, parsers, modules and acceptance are excluded.
Unsupported capabilities must be explicitly ruled out with attributable
board-specific evidence, not inferred from missing upstream code. HDCP/protected
content, FRL/VRR, software-only newer codecs and other uncertain capabilities
remain investigation questions under the same rule, not promises or silent
exclusions. Rights/security gates still apply; no protection bypass is authorized.
Any later deferral or reduction of established parity needs explicit human scope
revision. Broader RTC behavior retains the separate review boundary below.

## Common acceptance rule

Before each subsystem test, enumerate exact supported modes, profiles, levels,
rates, channel layouts, precision, API versions/extensions, state transitions
and concurrency combinations from the pinned reference evidence. Record positive
and negative findings and unresolved cases. A vendor source implementation is
evidence to investigate, not automatic proof of physical board support; an
unmeasured claim remains unresolved rather than discarded.

Required behavior must meet these human-approved criteria:

1. Correct reference pixels/samples and preserved advertised precision; no
   hidden depth reduction, core-only transport or software fallback counted as
   hardware success. Identify actual decode/render/DI/transport paths.
2. Sustained advertised playback rates without device-caused steady-state
   frame drops; stable audio without corruption; correct interlace, field
   order and cadence; correct simultaneous-output behavior.
3. Matched vendor/mainline content, peers, sinks and conditions for comparative
   checks. An unexplained functional or sustained-performance regression blocks
   acceptance. Unsupported cross-products of individually supported modes are
   not invented requirements; establish actual supported combinations.
4. Platform and storage integrity; safe power/thermal limits; supported radio
   bands, security and regulatory behavior; correct input mappings; each
   supported idle/suspend/off state and wake source. Obtain hardware limits from
   reviewed evidence, never guessed maxima or unmeasured DT values.
5. Exact stack and fixture identities, procedure, expected result and actual
   evidence for every test. Freeze test content, duration, measurement method,
   safety bounds and stop conditions before the applicable runtime approval.
   Do not choose tolerances after seeing failures. Unresolved expectations or
   missing reference evidence block acceptance of the affected case.

No fixed throughput floor, universal test duration, AV-sync tolerance, power
budget or arbitrary voltage/thermal threshold was approved here. The approved
qualitative parity rule governs; bounded procedures must make it reproducibly
testable. New concessions or relaxed parity require human review. Source/build
success, receiver icons and device enumeration alone cannot prove end-to-end
behavior. Firmware compatibility, attribution, permitted use/redistribution,
userspace and sink requirements remain part of each relevant feature.

## Complete work-key coverage

All 33 matrix rows remain in scope. “Investigate” means required scope-resolution
work; established supported behavior then requires implementation/validation.
No row below is accepted on hardware. The matrix retains detailed source gaps,
smallest-action candidates and electrical/firmware dependencies.

| Work key | Required parity or unresolved scope to establish |
| --- | --- |
| P-ID | Exact AM6B board/image/DT/loader identity and provenance; reconcile board-specific bindings. |
| P-MEM | Six-CPU enumeration, explained usable/reserved RAM and secure/loader fixups; safe integrity checks. No copied vendor pools or arbitrary RAM target. |
| P-SERIAL | Working baseline console/boot evidence with verified electrical attachment and settings. |
| P-ETH | Supported link modes, bidirectional integrity and sustained performance/stability against matched peer/cable reference. |
| P-SD | Card detection, supplies/timing, insertion/removal, supported I/O and integrity; resolve polarity before integration. |
| P-EMMC | Supported enumeration/timing/read integrity and performance; write tests/installers require separate exact authority. |
| P-USB | Every supported physical port, speed, power and role combination; resolve GPIO-provider defect before enabling power. |
| P-POWER | Safe supported clocks/regulator/DVFS transitions within evidenced board limits; no inferred overclock authority. |
| P-THERM | Plausible calibrated sensors, cooling/throttle behavior and sustained-load safety under reviewed limits. |
| P-IR | Supported handset/protocol/keymap/repeat behavior through standard events; wake under P-PM. |
| P-KEY | Physical key polarity, debounce and events; unintended actions fail. Wake under P-PM. |
| P-LED | Every supported LED's physical identity, polarity, defaults and supported state/trigger behavior. |
| P-PM | Establish all supported idle/suspend/off states, wake sources and peripheral restoration; compare latency/power/reliability under matched conditions. |
| R-RTC | Preserve conditional time-read pilot unchanged; investigate broader supported behavior for separate scope/effect review. |
| R-WIFI | Supported bands/security/rates, Wi-Fi generation, regulatory behavior, startup/rfkill/coexistence and wake; exact compatible firmware/calibration and rights. |
| R-BT | Controller/patch identity and successful initialization, supported profiles/remote/baud/flow control, pairing/coexistence and supported power/wake states. |
| A-ANALOG | Supported playback precision/rates/routes, mute/pop/jack behavior and independent-rate concurrency; establish physical capture support, then require it where supported. |
| M-GPU | Hardware Panfrost/Mesa path, supported graphics APIs including Vulkan and exact extensions, EGL/GBM/DMA-BUF/synchronization and sustained rendering parity. Software reference is not hardware proof. |
| M-DECODE | Supported H.264, VP9 and MPEG-1/2 profiles/levels/rates, reference frames and state/error handling; establish acceleration rather than accepting hidden CPU fallback. |
| M-DEPTH | Preserve supported decode/capture/output precision end to end; accepting a 10-bit bitstream then emitting 8-bit does not pass depth preservation. |
| M-HEVC | Required G12B HEVC path, supported Main/Main10 and exact format/rate combinations, firmware rights/ABI, reference correctness and throughput. |
| M-LEGACY | Investigate each MVC/MPEG-4/VC-1/MJPEG/AVS/AVS2/RealVideo variant; require established board-supported behavior. Preserve conflicting evidence rather than assuming support or absence. |
| M-NEW | Investigate AV1/AVS3/H.266 behavior, including supported software paths; generic multi-SoC module names do not establish S922X hardware support. |
| M-ENC | Establish H.264/HEVC/JPEG hardware/config/firmware/userspace support; require supported quality, rate-control/GOP/latency/throughput and independently decoded correctness. Source presence alone is insufficient. |
| M-DI | Supported interlaced field decode and progressive DI output, quality/cadence/precision and actual acceleration path; do not substitute bob/weave/software for established hardware parity without review. |
| D-MODE | All supported CEA/DMT sizes/rational rates including interlaced scanout and 4096-wide modes where supported; chroma/range, hotplug and invalid-mode rejection. Establish EDID/override and protected-content/FRL/VRR capability rather than assuming it. |
| D-DEEP | Supported 10/12-bit mode × chroma × rate combinations with packet/PHY and pixel evidence; no all-combinations promise or property-only proof. |
| D-STATIC | HDR10/PQ and HLG, supported passthrough/tone mapping, correct transfer/color/precision and metadata updates/clearing across SDR/HDR transitions. |
| D-DYNAMIC | HDR10+ supported producer-to-packet-to-sink behavior, timing and clearing; static HDR patches do not establish dynamic HDR. |
| D-CEC | Supported addressing, keys, routing, active-source, standby/system audio and TV/AVR hotplug behavior; supported wake coordinated with P-PM. |
| A-HDMI | All supported PCM channel maps, valid sample precision/rates, clock stability and independent-rate/multi-output behavior; modeset regressions included. |
| A-OPT | Supported physical optical PCM and non-Dolby compressed-core formats/rates/concurrency; internal HDMI HBR does not establish optical lossless transport. |
| A-HBR | DTS-HD MA and separately DTS:X recognition, supported rates/layouts, no core/PCM fallback, integrity, clock/AV-sync/modeset and shared-output behavior. |

Firmware rights/calibration, shared rails/LPO, ES8388 supplies/routes/TDM_B,
secure reservations, USB provider, SD polarity, regulator/OPP safety and external
RTC CLKOUT consumers remain blockers where identified in the matrix. They are
not waived by parity scope. Keep credentials, unique identifiers and raw
calibration private; no payload may be acquired, repackaged, loaded or distributed
merely because a recipe names it.

## Latest-stable baseline and security policy

The user specified: **“right now target latest stable release.”** For each
baseline/update package, verify the latest stable release against official
release information when that package starts and pin its exact revision.
Do not silently float sources or assume existing U is current. This task did
not check the live release number and does not change any pin.

Existing U `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` remains historical
reproduction evidence and a comparison baseline, not the selected maintenance
policy. Carry forward attributable patches and assess compatibility on the new
pin; prior B0 builds do not validate it.

Approved maintenance contract:

- Review stable/security updates monthly; triage applicable high/critical
  vulnerabilities within seven days of awareness. Triage is not a claim that
  a fix exists or a seven-day deployment authorization.
- Block supported release with known exploitable unmitigated vulnerabilities.
- Before the chosen branch reaches EOL, migrate to maintained latest stable or
  explicitly stop support. An LTS substitution requires a new decision.
- Pin source, toolchain, patches, firmware and userspace; retain provenance and
  configuration. Updates require build/schema checks plus affected hardware and
  shared-path regression tests. Obtain the applicable runtime approvals first.

`drd.6` must materialize baseline refresh and maintenance obligations alongside
feature packages; no background updater, unattended board action or deployment
is authorized by this policy.

**Subsequent human sequencing decision (2026-10-16):** “this is a wontfix. we
need to do the work before we do security audits like this.” Close premature
B-MAINT `drd.13` and its October 23 / November 16 audit successors as wontfix,
not passed audits. Implement and assemble the candidate first; establish its
security audit and maintenance schedule at release-candidate stage. These audits
must not be prerequisites to implementation. Release-stage security requirements
above remain; neither upstream latest-stable status nor wontfix closure is security
clearance.

## Ordering and effect boundaries

1. Resolve safe board/memory/power facts first, including USB GPIO-provider and
   SD polarity issues. Retain existing hardware/recovery and baseline-boot gates.
2. Keep `ocs.6` as the first runtime board-integration pilot, dependent on
   stable baseline `ocs.5`; do not replace it or remove that dependency.
3. Prioritize radio next, then analog. Shared rail/clock/route investigations
   may proceed independently; priority is not a false serial dependency.
4. Run separate media and platform/input/PM tracks. Later explicitly bounded
   source-only candidate implementation/build packages may precede hardware
   readiness; runtime acceptance remains gated. This is sequencing policy,
   not permission to implement/build or start a VM in this documentation task.

The RTC pilot remains minimal board DTS using the existing HYM8563 driver and
standard `RTC_RD_TIME`: confirmed association, repeated plausible advancing
reads, binding/build evidence and unchanged baseline boot. Confirm population,
bus/address, supplies, pin bias and external/non-DT CLKOUT consumers first.
Probe initializes control registers and disables CLKOUT; it is not physically
read-only. No set-time, alarm, wake, system-clock policy or backup-battery guarantee
is added to the pilot. Stop on invalid time needing writes, wiring/rights gaps,
unexpected probe effects or baseline regression. Broader supported RTC behavior
needs separate later scope/effect review, not automatic pilot expansion.

This task grants **no board writes/probes, service changes, firmware loads,
VM startup, deployment or publishing**. No internal-storage writes, persistent
bootloader changes, BL301 injection, overclocking or protection bypass are
inferred. Firmware rights, recovery and exact target/effect approvals remain
mandatory. Missing equipment or unavailable human approval leaves affected work
blocked, never self-approved.

## Handoff and completion distinction

`drd.5` closes on this explicit human requirements decision and its verified
record, not on resolved hardware capability or completed feature tests.
`linux-ugoos-am6b-drd.6` must:

- Map every row above to bounded capability-inventory, rights/safety,
  implementation/build and validation work as needed; reuse existing boot/RTC
  tasks. Existing upstream support gets validation, not duplicate drivers.
- Preserve unresolved cases with attributable evidence and resolution criteria.
  A missing implementation is not evidence of an unsupported vendor capability.
  A disputed exclusion or changed requirement returns for human review.
- Select exact tested mode inventories, stack/fixture identities and reproducible
  procedures before execution. Required inventories, prerequisites and terminal
  validation leaves must prevent premature `drd.7` closure.
- Make every required terminal validation leaf block `linux-ugoos-am6b-drd.7`.
  Report required cases as passed, blocked or explicitly scope-revised; never
  count investigated, compiled or deferred behavior as feature acceptance.

Historical plans/reports remain evidence snapshots. This contract is the
reviewed scope/maintenance decision for subsequent packages; no prior source or
hardware result has been upgraded by wording. Exact public-source reuse and
license notices, standard Linux interfaces and atomic attributable changes
remain required.
