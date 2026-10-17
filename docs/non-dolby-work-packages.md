# Non-Dolby AM6B+ implementation and validation work packages

**Issue:** `linux-ugoos-am6b-drd.6`

**Date:** 2026-10-16 · **Branch:** `main` · **Scope:** documentation and Beads only

## Contract and authority

[Reviewed acceptance](non-dolby-acceptance.md) governs all 33 work keys in the
[matrix](non-dolby-completion-matrix.md). References: [platform evidence](platform-evidence.md),
[peripheral evidence](peripheral-evidence.md), [media evidence](media-gap-evidence.md),
[completion plan](../.pi/plans/2026-10-15-non-dolby-completion-plan.md),
[conditional RTC contract](../.pi/plans/2026-10-15-porting-milestones-design-plan.md),
[source provenance](linux-sources.md), [historical build](baseline-build.md), and
[contribution rules](../CONTRIBUTING.md). Historical proposals do not override
reviewed comprehensive non-Dolby parity or latest-stable policy.

**Task generation is not execution approval.** No source/config/pin changes,
firmware acquisition/load, board access, VM startup, build, deployment or publish
occurred here. No current hardware feature is accepted. Dolby remains excluded.
Existing upstream support gets explicit no-change build/validation, not a port.
Unknown support gets investigation, not implicit exclusion or speculative code.

This document supplies exact task IDs, files, smallest actions, tests and blocking
edges. Beads owns status; these tables are a creation-time dependency snapshot.
Future tasks recover their own Bead, direct prerequisites and cited artifacts,
not session transcripts. Source keys U/V/C/M/C22/K22/D22/W22/F22/M22/G22/GL22/LE
retain the matrix's immutable identities. Baseline refresh revalidates source
paths on its newly verified stable pin; historical U is not silently retargeted.

## Packet rules

### Offline packages

Each offline package freezes supported and unresolved capabilities, source/ABI
and firmware/userspace dependencies, rights, electrical facts, test fixtures and
exact implementation scope for its own row. Its proposed source files appear
below; paths without a parent-project prefix are Linux-tree paths at historical U,
not permission to edit the sparse checkout. Vendor paths/revisions are evidence,
read with `git show` or verified immutable source artifacts.

Before code/build, obtain applicable implementation/environment authority and
confirm exact paths on refreshed stable. Write focused failing tests or repeatable
checks first; reuse upstream code, then smallest evidence-backed config/DTS/fix.
Record an explicit no-change decision and build/test it when upstream suffices.
All changed bindings require relevant schema and target-DTB checks. Driver/API
changes require focused format/state/error/lifetime tests and pinned compilation.
Do not import entire vendor trees, private ABIs or public patch queues.

Capability inventories must resolve every supported variant and record conflicting
or unknown evidence. For M-LEGACY, M-NEW, M-ENC, M-DI, M-HEVC, M-DEPTH,
D-DYNAMIC, P-PM, or newly established gaps beyond a small proven correction:
**inventory/design precedes code**. Before closing the inventory package, create
exact per-codec/state/API implementation/build children with files, fixtures,
acceptance and attribution; add them as blockers of its runtime validation.
Every added terminal validation leaf must also directly block `drd.7`. Record IDs
in this document and the row evidence. This is required refinement after evidence,
not authority for a broad “implement all codecs” ticket. Missing facts or rights
keep work blocked; a blocker report cannot pass implementation or validation.
No speculative new-driver file is chosen before that review.

Offline work has **no recovery/boot/RTC runtime dependency**. Needed physical facts
may still be missing: use existing evidence or separately approved collection;
never infer wiring, safe voltages, calibration or rights from a DT/source constant.
No VM start/build authority is inherited from historical `ocs.3` execution.

### Runtime and effect gates

Every runtime package needs its offline outputs, stable baseline `ocs.5`, and
existing hardware/recovery gate `ocs.4` transitively. `ocs.6` remains first runtime
board-integration pilot; all new row runtime packages follow it. Media/platform
source tracks stay independent; radio-before-analog is priority, not an edge.

Before any effect, use `ticket_approval` binding exact Bead, source/artifact
manifest, resolved unit/media/peer/sink identity, every write/probe/load/service/
boot effect, verified backups and recovery, rollback, limits and stop conditions.
Freeze test content, duration, measurement method, expected results and safety
bounds **before approval/execution**, not after seeing failures. Unknown identity,
unavailable equipment/approval, rights gaps or preview drift means stop/blocked.
No generic approval, root-hub speed, module name, source/build success or receiver
icon proves hardware parity. ocs.4 readiness is not approval for arbitrary tests.

Keep baseline eMMC unmounted/unwritten. No internal writes/installers, persistent
bootloader changes, BL301 injection, overclock, destructive recovery or protection
bypass is implied. Existing vendor boot scripts containing `saveenv` are not a
nonpersistent bootstrap. Storage tests specify exact medium/range; physical
attachments, regulator/thermal loads and probe-time writes remain explicit effects.

Firmware packages bind exact payload/hash/ABI, attributable use/redistribution
terms and any board calibration before acquisition, copying, packaging or loading.
Recipe GPL labels do not license blobs. Do not rename/extract packed microcode or
copy another board's NVRAM as a compatibility shortcut. Keep credentials, unique
IDs and raw calibration private; public reports contain sanitized identities and
private evidence references only. Media fixtures/userspace also need lawful use.

### Acceptance and evidence

For every row, apply its exact clause in the reviewed contract plus common parity
rules: union of board-supported historical and current vendor evidence, exact
supported combinations, reference pixels/samples/precision, sustained advertised
rates without device-caused steady-state drops, no corruption, correct fields/
cadence, actual acceleration, and matched vendor/mainline conditions. llvmpipe is
only labeled reference/fallback. Do not invent cross-products, numeric floors or
post-hoc tolerances. Unexplained functional/performance regression blocks acceptance.
Unsupported requires attributable board-specific evidence; disputed exclusions or
relaxed parity return for explicit human scope revision. Missing implementation is
not evidence that vendor capability is unsupported.

Each key K produces **`docs/work-packages/K.md`**: capability inventory, source and
rights ledger, selected exact file list, dependency/follow-up IDs, patch/no-change
decision, commands, expected/actual results and limitations. This is a future output,
not an existing evidence claim. Raw logs/manifests/fixtures references live privately
at **`.pi/runs/<executing-bead-id>/K/`**; sanitized reports retain hashes, procedures
and stable provenance sufficient to reproduce permitted evidence. Offline and runtime
owners update the same report serially through their dependency; no shared-file race.

Runtime validation cannot close on “investigated”, “compiled”, “blocked” or “fixture
missing”. Every supported case passes or has explicit human scope revision. Scope
resolution alone may finish an inventory, but never the row's required validation.
Broader RTC behavior retains separate scope/effect review; `ocs.6` remains time-read
only. Any broader required work is added as a direct final-acceptance blocker.

### Source reachability, integration and shared files

Preserve atomic attributable kernel changes, authors/licenses and standard ABIs.
Record base SHA, ordered patch hashes/commits, config and toolchain. Before advancing
parent gitlink, require approved source/hosting decision and reproducible reachability
from configured source. No implicit remote creation/push; local-only commits cannot
be advertised as a reproducible gitlink. A retained patch series may document a
candidate without changing that gitlink, but is not an approved distribution choice.
B-STABLE owns source refresh and build-tool pin/caller/test updates.

| Shared boundary | Owners | Conflict rule |
| --- | --- | --- |
| AM6/AM6B DTS, W400 includes and bindings | P-ID, P-MEM, P-POWER, P-SD, P-USB, RTC, radio, audio, keys/LEDs | B-FACTS then P-ID establish safe base; separate attributable patches; never concurrently edit shared checkout. |
| Radio rails/LPO/pwrseq | B-RADIO, R-WIFI, R-BT, RTC facts | Common evidenced sequence; no shutdown of another active consumer. |
| AXG card, TDM_B, HDMI/optical clocks | B-AUDIO, A-ANALOG, A-HDMI, A-OPT, A-HBR | One card graph; A-HBR follows other audio offline packages; final concurrency tested together. |
| V4L2 tables/MMU/buffers/firmware | M-DECODE, M-DEPTH, M-HEVC, M-LEGACY, M-DI | Explicit ordered prerequisites below; newly selected conflicting changes get integration dependencies before mutation. |
| Meson encoder, DW-HDMI, G12 clocks | D-MODE, D-DEEP, D-STATIC, D-DYNAMIC, D-CEC, A-HBR | Do not equate logically parallel investigation with safe parallel edits. Serialize shared-path commits and review combined queue. |

Separate evidence-only analysis may run in parallel. Local branch/worktree creation,
integration/merge and runtime deployment still need applicable bounded authority;
none is granted by this packet. B-REG freezes one combined candidate and reruns
shared-path regressions; incompatible per-feature stack passes cannot be summed into
full parity. Changes invalidating earlier evidence reopen/add blocking validations.

## Existing tasks retained

- **`linux-ugoos-am6b-ocs.4`**: hardware identity, serial electrical/capture,
  backups/recovery and nonpersistent boot procedure. Existing blocked state and
  acceptance retained; newer source evidence is referenced, not called readiness.
- **`linux-ugoos-am6b-ocs.5`**: approved stable baseline boot, P-ID/P-SERIAL
  terminal evidence and baseline CPU/memory/thermal observation. Existing ocs.3/.4
  edges retained; new stable and safe-board offline prerequisites added below.
  Ethernet smoke follows stable serial baseline; full Ethernet parity stays P-ETH.
- **`linux-ugoos-am6b-ocs.6`**: refined existing conditional HYM8563 implementation
  and runtime pilot; retains `ocs.5` edge. Minimal reviewed I2C3/RTC board node,
  binding/build, driver/OF association and plausible advancing `RTC_RD_TIME`.
  No set-time, alarm, wake, policy or battery guarantee. Probe writes CTL1/CTL2 and
  disables CLKOUT; invalid time needing writes, unknown external consumers, rights
  gaps or baseline regression stop work. R-RTC offline packet is facts/scope review,
  not duplicate implementation. Retain/rebuild baseline without RTC node on failure.

## Exact package map

O = offline inventory plus bounded candidate/build or explicit no-change validation.
V = terminal runtime acceptance. Common packet rules above are part of every task.
Existing IDs and the generated IDs below are canonical Beads, not proposals.

| Work key | Offline package | Terminal validation |
| --- | --- | --- |
| P-ID | `linux-ugoos-am6b-drd.15` | `linux-ugoos-am6b-ocs.5` |
| P-MEM | `linux-ugoos-am6b-drd.16` | `linux-ugoos-am6b-drd.17` |
| P-SERIAL | `linux-ugoos-am6b-ocs.4` | `linux-ugoos-am6b-ocs.5` |
| P-ETH | `linux-ugoos-am6b-drd.18` | `linux-ugoos-am6b-drd.19` |
| P-SD | `linux-ugoos-am6b-drd.20` | `linux-ugoos-am6b-drd.21` |
| P-EMMC | `linux-ugoos-am6b-drd.22` | `linux-ugoos-am6b-drd.23` |
| P-USB | `linux-ugoos-am6b-drd.24` | `linux-ugoos-am6b-drd.25` |
| P-POWER | `linux-ugoos-am6b-drd.26` | `linux-ugoos-am6b-drd.27` |
| P-THERM | `linux-ugoos-am6b-drd.28` | `linux-ugoos-am6b-drd.29` |
| P-IR | `linux-ugoos-am6b-drd.30` | `linux-ugoos-am6b-drd.31` |
| P-KEY | `linux-ugoos-am6b-drd.32` | `linux-ugoos-am6b-drd.33` |
| P-LED | `linux-ugoos-am6b-drd.34` | `linux-ugoos-am6b-drd.35` |
| P-PM | `linux-ugoos-am6b-drd.36` | `linux-ugoos-am6b-drd.37` |
| R-RTC | `linux-ugoos-am6b-drd.38` | `linux-ugoos-am6b-ocs.6` |
| R-WIFI | `linux-ugoos-am6b-drd.39` | `linux-ugoos-am6b-drd.40` |
| R-BT | `linux-ugoos-am6b-drd.41` | `linux-ugoos-am6b-drd.42` |
| A-ANALOG | `linux-ugoos-am6b-drd.43` | `linux-ugoos-am6b-drd.44` |
| M-GPU | `linux-ugoos-am6b-drd.45` | `linux-ugoos-am6b-drd.46` |
| M-DECODE | `linux-ugoos-am6b-drd.47` | `linux-ugoos-am6b-drd.48` |
| M-DEPTH | `linux-ugoos-am6b-drd.49` | `linux-ugoos-am6b-drd.50` |
| M-HEVC | `linux-ugoos-am6b-drd.51` | `linux-ugoos-am6b-drd.52` |
| M-LEGACY | `linux-ugoos-am6b-drd.53` | `linux-ugoos-am6b-drd.54` |
| M-NEW | `linux-ugoos-am6b-drd.55` | `linux-ugoos-am6b-drd.56` |
| M-ENC | `linux-ugoos-am6b-drd.57` | `linux-ugoos-am6b-drd.58` |
| M-DI | `linux-ugoos-am6b-drd.59` | `linux-ugoos-am6b-drd.60` |
| D-MODE | `linux-ugoos-am6b-drd.61` | `linux-ugoos-am6b-drd.62` |
| D-DEEP | `linux-ugoos-am6b-drd.63` | `linux-ugoos-am6b-drd.64` |
| D-STATIC | `linux-ugoos-am6b-drd.65` | `linux-ugoos-am6b-drd.66` |
| D-DYNAMIC | `linux-ugoos-am6b-drd.67` | `linux-ugoos-am6b-drd.68` |
| D-CEC | `linux-ugoos-am6b-drd.69` | `linux-ugoos-am6b-drd.70` |
| A-HDMI | `linux-ugoos-am6b-drd.71` | `linux-ugoos-am6b-drd.72` |
| A-OPT | `linux-ugoos-am6b-drd.73` | `linux-ugoos-am6b-drd.74` |
| A-HBR | `linux-ugoos-am6b-drd.75` | `linux-ugoos-am6b-drd.76` |

## Baseline and shared packages

### B-STABLE — Refresh latest-stable source and reproducible baseline

**Bead:** `linux-ugoos-am6b-drd.9` · **Phase:** offline

**Files/source boundaries:** `docs/linux-sources.md`; `docs/linux-inspection.sparse`; `.gitmodules`; `linux`; `scripts/build-baseline.sh`; `tests/test-build-baseline.sh`; `flake.nix`; `flake.lock`; `docs/baseline-build.md`.

**Smallest work:** At package start verify latest stable using official kernel release information and pin exact release/revision with dated evidence. U remains historical, never silently float. Recheck case collisions and complete-history/reachability from approved source; stable commits may not exist on configured Torvalds remote, so resolve source/hosting boundary before gitlink update. Preserve old U reproduction record and create docs/work-packages/B-STABLE.md. Reuse baseline script/toolchain after inspecting hardcoded pin/callers/tests; smallest explicit pin update, not generic build framework. Review any dependency/toolchain change. No VM startup inherited from old ocs.3 approval.

**Checks/acceptance:** Focused wrong-pin/output-safety regression tests first; bash tests/test-build-baseline.sh and bash -n scripts/build-baseline.sh. In separately approved verified case-sensitive full tree: two clean Image/modules/target-DTB builds with final prefix maps from start, equal manifests or explained/repaired differences; relevant dt_binding_check, checked DTB and direct dt-validate. Record config/toolchain/source/artifact hashes and warnings. No board boot; B-FACTS/P-ID review suitability before ocs.5.

### B-FACTS — Resolve safe baseline board and electrical facts

**Bead:** `linux-ugoos-am6b-drd.10` · **Phase:** offline

**Files/source boundaries:** `docs/platform-evidence.md`; `docs/peripheral-evidence.md`; `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts`; `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`.

**Smallest work:** Source/user-evidence safety packet for PCB/SoC/loader-selected DT, secure memory/fixups, rails/regulator transfer/boot OPPs, USB provider and SD polarity. Cross-reference P-ID/P-MEM/P-POWER/P-SD/P-USB and ocs.4 without duplicating recovery work. Resolve safe baseline descriptions and probe effects before boot; missing physical facts remain explicit blockers, not inferred from DT. User-supplied measurements may resolve facts; no measurements/probes or device access authorized here. No kernel edits in this facts packet.

**Checks/acceptance:** Every inherited baseline consumer has evidenced safe disposition or prevents boot candidate acceptance; secure reservations accounted without reading memory, correct symbolic GPIO providers, conservative regulator/timing bounds supported by evidence. Record exact source and evidence identities plus unresolved cases. Safe-baseline disposition does not waive later full parity.

### B-RADIO — Resolve shared radio rail LPO and reset contract

**Bead:** `linux-ugoos-am6b-drd.11` · **Phase:** offline

**Files/source boundaries:** `docs/peripheral-evidence.md`; `drivers/mmc/core/pwrseq_simple.c`; `drivers/clk/clk-pwm.c`; `Documentation/devicetree/bindings/mmc/mmc-pwrseq-simple.yaml`; `Documentation/devicetree/bindings/clock/pwm-clock.yaml`.

**Smallest work:** Reconcile Wi-Fi GPIOAO_10 versus inherited GPIOX_6, reset versus supply-enable, shared Wi-Fi/BT rails/LPO, external RTC CLKOUT, power arbitration and wake pin directions. Vendor dual PWM periods/repetition and 200 ms off interval are not equivalent to pwm-clock channel copy/post-on delay. Establish exact standard consumer/sequencing plan; no speculative clock/power driver. R-WIFI/R-BT separately own payload rights and implementation.

**Checks/acceptance:** Evidence-backed rail/clock/pin/timing table and coexistence/start-stop sequence including effect audit; incompatible or unmeasured waveform/consumer facts keep integration blocked. Source-only check of mapping against each tree's GPIO provider. No radio startup, scan, HCI, rfkill or firmware load.

**B-RADIO refinement (2026-10-16):** [Source/consumer contract](work-packages/B-RADIO.md)
records unresolved AO_10 rail-versus-enable, shared LPO waveform/lifetime, reset/wake
and external RTC consumer facts. Follow-up `linux-ugoos-am6b-radio-contract`
(originally nested as `drd.11.1`) owns qualification then reviewed shared
candidate/build; no speculative driver or effect authority. It belongs to the
project epic and explicitly depends on P-ID `drd.15` and B-RADIO `drd.11`.
Both `drd.40` and `drd.42` directly depend on this follow-up; existing terminal
leaves still directly block `drd.7`. This avoids open-child closure blocking the
completed inventory without removing any runtime gate.
The creation-time snapshot below is unchanged; this paragraph records later edges.
Inventory closure unlocks investigation only; follow-up cannot close on unresolved facts.

### B-AUDIO — Resolve one shared audio card and clock topology

**Bead:** `linux-ugoos-am6b-drd.12` · **Phase:** offline

**Files/source boundaries:** `docs/peripheral-evidence.md`; `docs/media-gap-evidence.md`; `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts`; `sound/soc/meson/axg-card.c`; `Documentation/devicetree/bindings/sound/amlogic,axg-sound-card.yaml`; `Documentation/devicetree/bindings/sound/everest,es8328.yaml`.

**Smallest work:** Inventory ES8388 four real supplies/MCLK families, physical playback/capture/jack/mute, GPIOA_4 DIN1 uncertainty, HDMI/optical/internal-HBR routes and TDM_B lane/clock ownership. Produce one coordinated standard sound-card graph and supported independent-rate/concurrency matrix; radio priority is not dependency. No mixer/codec/GPIO operations and no dummy supplies or extra competing card.

**Checks/acceptance:** Source/binding-valid route/clock/pin/supply allocation with every supported rate/concurrency combination and evidence limit; define reproducible sample/channel/clock/AV-sync and safe gain/mute procedures before effects. If topology unknown, downstream integrations remain blocked. No acceptance from source-only graph.

**B-AUDIO refinement (2026-10-16):** [Shared-card contract](work-packages/B-AUDIO.md)
records unresolved ES8388 supplies/routes/rates, DIN1 capture, optical A_11 versus
inherited H_4/detect, external mute and shared clock ownership. Follow-up
`linux-ugoos-am6b-audio-contract` belongs to the project epic, explicitly depends
on this inventory `drd.12` and P-ID `drd.15`, and directly blocks all four audio
runtime leaves `drd.44/.72/.74/.76`. Those existing leaves still directly block
`drd.7`; no terminal leaf or radio-priority edge added. Inventory closure unlocks
investigation only. Follow-up requires resolved physical facts and reviewed
single-card candidate/build evidence, not another unresolved inventory. Existing
A-HBR retains its transport work; deeper clock/mute/jack gaps require exact
implementation/build tasks before coding. Creation-time snapshot below is unchanged.

### B-MAINT — Establish security maintenance and first release audit

**Bead:** `linux-ugoos-am6b-drd.13` · **Phase:** offline

**Files/source boundaries:** `docs/non-dolby-acceptance.md`; `docs/linux-sources.md`; `docs/work-packages/B-STABLE.md`.

**Smallest work:** Record maintained latest-stable branch, dated official advisory/EOL review, exact supported kernel/toolchain/firmware/userspace inventory and applicable vulnerability triage. Encode monthly update reviews and high/critical triage within seven days of awareness with owned dated successor Beads before closing this initial audit. Before EOL migrate to maintained latest stable or explicitly stop support; LTS substitution needs human decision. No unattended updater or deployment.

**Checks/acceptance:** First audit has attributable advisory/applicability/mitigation evidence and no known exploitable unmitigated vulnerability on release candidate. Set next review date/owner and recurrence handoff, preserving seven-day trigger independent of monthly schedule. Each update requires pinned build/schema and affected hardware/shared-path validation under applicable effect approval. B-REG and drd.7 recheck freshness, not assume audit stays valid forever.

**B-MAINT sequencing revision (2026-10-16):** User directed **wontfix**:
implementation must precede this release-stack audit. `drd.13` and premature
successors `linux-ugoos-am6b-maint-20261023` / `linux-ugoos-am6b-maint-20261116`
close as wontfix, not security passes; their due dates and recurrence are cancelled.
[Partial evidence and superseding decision](work-packages/B-MAINT.md) remain
historical. Assemble the candidate first; B-REG/final acceptance retain release-stage
security requirements and must establish the candidate audit/maintenance schedule
then. No replacement audit blocks implementation. Historical package instructions
above and dependency snapshot below do not override this sequencing decision.

### B-REG — Validate combined stack and cross-subsystem regressions

**Bead:** `linux-ugoos-am6b-drd.14` · **Phase:** runtime

**Files/source boundaries:** `docs/non-dolby-acceptance.md`; `docs/non-dolby-work-packages.md`; `docs/work-packages/B-MAINT.md`.

**Smallest work:** After every row's terminal validation, freeze exact combined kernel/patch/config/firmware/userspace stack and source reachability. Integrate only reviewed patch subsets under exact integration authority, then obtain matching runtime approvals and validate affected shared paths. This is regression of an integrated candidate, not permission to merge/deploy or substitute per-row passes on incompatible stacks. Re-open affected validations/create blocking leaves if final integration invalidates evidence.

**Checks/acceptance:** One reproducible combined artifact manifest; no known exploitable unmitigated vulnerabilities, current maintenance review; baseline boot/RTC regression, radio coexistence and PM restoration, supported independent-rate analog/HDMI/optical/HBR concurrency, GPU/decode/DI/deep-color/HDR precision and sustained playback, clock/modeset/AV-sync and power/thermal safety. Use frozen supported combinations/fixtures/procedures; any unexplained regression blocks drd.7. Source/build-only tests never replace hardware. Direct blocker of final acceptance.

## Per-feature packets

Each packet inherits its row criterion from the reviewed acceptance contract.

### P-ID — Board identity and minimal DTS

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.15`. **V:** `linux-ugoos-am6b-ocs.5`.

**Files/source boundaries:** `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts`; `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `Documentation/devicetree/bindings/arm/amlogic.yaml`.

**Smallest work:** Resolve PCB/image/selected DT/loader identity using B-FACTS. Choose exact AM6B DTS filename and compatible only after evidence; minimal independent board description, not vendor DTS copy. Coordinate board-qualified radio firmware lookup. Keep unsafe/unapproved consumers disabled in baseline, recording them as outstanding parity, not excluded scope.

**Checks/acceptance:** DT binding/target-DTB checks, source-to-artifact/loader manifest; baseline serial evidence must match actual selected DT and target. Reconcile inherited nodes and all boot-time probe effects before boot.

**P-ID refinement (2026-10-16):** [P-ID packet](work-packages/P-ID.md) delivers
independent `meson-g12b-ugoos-am6b-plus.dts`, portable patch, reproducible checked
DTBs and candidate effect/radio handoffs. Follow-on **`linux-ugoos-am6b-drd.77`
(P-LOADER)** owns unresolved stored-loader provenance/format and documented
handover qualification; it depends on `drd.15` and directly blocks `ocs.5`.
It cannot close on unresolved attribution or another blocker inventory. Existing
`ocs.4` recovery and `ocs.5` executed-loader/selected-image/DT/serial roles remain;
no reverse boot dependency on offline P-ID, new terminal leaf or parity waiver.
The creation-time dependency snapshot below remains historical.

### P-MEM — CPU and reservation accounting

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.16`. **V:** `linux-ugoos-am6b-drd.17`.

**Files/source boundaries:** `arch/arm64/boot/dts/amlogic/meson-g12b.dtsi`; `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`; `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`.

**Smallest work:** Resolve 0xed000000 memory versus 0xf5000000 usable-memory and MemTotal, 4 MiB live secmon versus 3 MiB source plus BL32, loader fixups and every reserved-memory consumer. Reuse CPU/PSCI/CMA; no copied vendor media pools, literal 1 GiB assumption or arbitrary RAM target.

**Checks/acceptance:** Reviewed non-overlap/accounting assertions and DT checks; six CPUs online, explained RAM/reservations in serial log, separately approved bounded non-destructive memory integrity test. Secure ranges never probed or dumped.

### P-SERIAL — Safe serial console

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-ocs.4`. **V:** `linux-ugoos-am6b-ocs.5`.

**Files/source boundaries:** `drivers/tty/serial/meson_uart.c`; `Documentation/devicetree/bindings/serial/amlogic,meson-uart.yaml`.

**Smallest work:** Reuse existing UART-AO console, not Bluetooth UART-A. ocs.4 owns verified connector voltage/pins, adapter isolation and settings; ocs.5 owns cold-boot serial capture and baseline console. No new driver or duplicate task.

**Checks/acceptance:** Verified attachment/capture procedure before effects; cold-boot log, console at evidenced settings and baseline shutdown/reboot only as approved.

### P-ETH — Ethernet and PHY parity

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.18`. **V:** `linux-ugoos-am6b-drd.19`.

**Files/source boundaries:** `drivers/net/ethernet/stmicro/stmmac/dwmac-meson8b.c`; `drivers/net/phy/realtek/realtek_main.c`; `Documentation/devicetree/bindings/net/amlogic,meson-dwmac.yaml`.

**Smallest work:** Reconcile RTL8211F ID 0x001cc916, reset/IRQ, RGMII delay and timing-adjustment clock. Existing drivers first; only evidence-backed binding/config correction if needed, no network driver transplant.

**Checks/acceptance:** Enumerate supported link modes; bidirectional transfer integrity, sustained performance and stability against pinned matched peer/cable. DT max-speed not proof; P-PM owns suspend restoration.

### P-SD — Removable SD detect and I/O

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.20`. **V:** `linux-ugoos-am6b-drd.21`.

**Files/source boundaries:** `drivers/mmc/host/meson-gx-mmc.c`; `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `Documentation/devicetree/bindings/mmc/amlogic,meson-gx-mmc.yaml`.

**Smallest work:** Resolve active-high live versus active-low U CD GPIOC_6, supplies and voltage-switching before minimal board correction. Reuse MMC; distinguish safe boot SD facts from later full timing/performance parity.

**Checks/acceptance:** Schema and polarity/provider assertions; card detection/insertion/removal and supported timing/I/O integrity on exact disposable removable medium. Bind every write range and recovery; no internal writes inferred.

**Source checkpoint (2026-10-17):** [P-SD](work-packages/P-SD.md) traces D22's
matching AXG driver inversion: vendor active-high and S active-low both mean
low-present for valid reads. No polarity flip is justified. Physical bias,
supplies/timing, disposable fixture and SD-enabled candidate/build remain open
in `drd.20`; no acceptance or dependency changes.

### P-EMMC — Internal eMMC read parity

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.22`. **V:** `linux-ugoos-am6b-drd.23`.

**Files/source boundaries:** `drivers/mmc/host/meson-gx-mmc.c`; `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `Documentation/devicetree/bindings/mmc/amlogic,meson-gx-mmc.yaml`.

**Smallest work:** Establish timing/tuning/reset/power and supported read modes; compare conservative 100 MHz U and vendor HS200/200 MHz without assuming safety. Keep baseline eMMC unmounted/unwritten. No installer or partition changes.

**Checks/acceptance:** Enumerate supported timing/capacity without public unique IDs; bounded read integrity/performance with private data handling. Any write test needs separate exact authority and must not be silently replaced by reads if required parity includes writes.

### P-USB — USB provider ports and roles

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.24`. **V:** `linux-ugoos-am6b-drd.25`.

**Files/source boundaries:** `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `drivers/usb/dwc3/dwc3-meson-g12a.c`; `drivers/usb/dwc2/`; `drivers/phy/amlogic/phy-meson-g12a-usb2.c`; `drivers/phy/amlogic/phy-meson-g12a-usb3-pcie.c`; `Documentation/devicetree/bindings/usb/amlogic,meson-g12a-usb-ctrl.yaml`.

**Smallest work:** Resolve usb_pwr_en main &gpio plus GPIOAO_7 mismatch (GPIOZ_7 in U) against actual AO wiring before enabling power. Minimal reviewed board correction only; enumerate every supported physical port/speed/power/role combination.

**Checks/acceptance:** Provider/bank/pin assertion and target DTB schema; exact-device negotiated speed, transfer integrity, port power/role tests. 5000 Mbit/s root hub alone cannot pass SuperSpeed. Power/backfeed limits required before connection.

**Source checkpoint (2026-10-17):** [P-USB](work-packages/P-USB.md) confirms
S's wrong main-bank GPIOZ_7, shared USB2 PHY supply and glue's probe-time VBUS /
manual-role effects. Retained P-ID candidate isolates controllers/PHYs and omits
board supplies; no USB-enabled implementation or safe no-change acceptance.
Continuation traces V/D22 matching drivers: A_8 declaration is unconsumed by
USB2 PHY drivers; AO_7 is requested independently of OTG IRQ enablement.
`controller-type=3` means vendor `USB_OTG`; D22 `otg=0` still permits the initial
role callback. History traces wrong provider to initial mainline AM6, not W400
extraction. Port/electrical qualification and candidate/build remain open in
`drd.24`; no acceptance or dependency changes.

### P-POWER — Regulators clocks and DVFS

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.26`. **V:** `linux-ugoos-am6b-drd.27`.

**Files/source boundaries:** `arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi`; `arch/arm64/boot/dts/amlogic/meson-g12b-s922x.dtsi`; `drivers/clk/meson/g12a.c`; `drivers/pwm/pwm-meson.c`; `drivers/regulator/pwm-regulator.c`; `drivers/cpufreq/cpufreq-dt.c`; `Documentation/devicetree/bindings/regulator/pwm-regulator.yaml`.

**Smallest work:** Reconcile 1500 ns table PWM versus 1250 ns inverse-duty U, regulator transfer function and A53/A73 safe supported OPPs. B-FACTS identifies unresolved boot-safety facts; it does not establish a safe voltage/frequency envelope. This work establishes full supported transitions. No selecting maxima from either tree or overclock authority.

**Checks/acceptance:** Unit-safe voltage/duty/frequency assertions and schema; instrumented rail/frequency transitions, stability and supported clocks within reviewed limits/stop conditions. P-THERM supplies calibration/cooling safety before load.

**Human-approved refinement (2026-10-17):** [P-POWER inventory](work-packages/P-POWER.md)
closes `drd.26` only as verified offline evidence/handoff. `linux-ugoos-am6b-drd.80`
owns unresolved rail/PWM/CPU-DVFS qualification and candidate/build, including all
retained OPP rows and the vendor A73 downward-voltage step. `linux-ugoos-am6b-drd.81`
owns surviving shared-clock/provider handover, assignments, MPLL initialization,
cleanup and shutdown qualification/build. Each depends on `drd.26` and directly
blocks `ocs.5`, `drd.27` and `drd.7`; no reverse runtime edge. Exact files,
fixtures, focused tests, build/schema and initial-state/electrical gates remain
in those Beads and the report. No kernel correction, safe no-change conclusion
or scope reduction is implied. Runtime `drd.27` and P-THERM requirements remain.

### P-THERM — Thermal sensors and cooling

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.28`. **V:** `linux-ugoos-am6b-drd.29`.

**Files/source boundaries:** `drivers/thermal/amlogic_thermal.c`; `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`; `Documentation/devicetree/bindings/thermal/amlogic,thermal.yaml`.

**Smallest work:** Audit secure calibration access, unit-correct trips/governors/cooling maps and reviewed limits; retain existing driver. Literal vendor status okays does not prove absence. No raw calibration export or guessed headroom.

**Checks/acceptance:** Calibration/units/cooling-map review and schema; approved sensor plausibility then bounded sustained-load/throttle checks at fixed ambient with stop limits. Probe configures hardware; thermal acceptance cannot follow an unsafe stress run.

**Partial source checkpoint (2026-10-17):** [P-THERM](work-packages/P-THERM.md)
verifies the G12 syscon calibration path, source arithmetic and retained candidate
sensor/trip paths; no cooling maps or CPU OPP links, GPU disabled. Vendor validity,
sampling, clock/reset and hardware-reboot behavior differs from S; upstream
`step_wise` ignores hot trips, so the inherited hot map is not added throttling.
`drd.82` owns sensor/calibration/fail-safe qualification and build, `drd.83` owns
both CPU policies' qualified cooling with P-POWER `.80/.81`, and `drd.84` owns
GPU/core and DDR/SoC-zone cooling with M-GPU. All three directly block `.29` and
`.7`; `.82/.83` also block `.28`, `.27` and `ocs.5`; `.84` blocks `.46`.
Existing terminal validation gates remain. `.28` stays open: no implementation,
safe no-change, calibration, new build/schema or thermal acceptance claimed.

### P-IR — IR handset and rc-core events

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.30`. **V:** `linux-ugoos-am6b-drd.31`.

**Files/source boundaries:** `drivers/media/rc/meson-ir.c`; `drivers/media/rc/keymaps/`; `Documentation/devicetree/bindings/media/amlogic,meson6-ir.yaml`.

**Smallest work:** Identify actual supplied handset/protocol and owning receiver despite two overlapping vendor nodes. Select standard rc-core keymap; keep rc-khadas only if verified. No vendor remote ABI. Bluetooth remote remains R-BT.

**Checks/acceptance:** Exact key/protocol inventory, repeat/release behavior and standard input events; wake is tested under P-PM, not inferred from normal input.

### P-KEY — Power-key polarity and debounce

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.32`. **V:** `linux-ugoos-am6b-drd.33`.

**Files/source boundaries:** `drivers/input/keyboard/gpio_keys.c`; `drivers/input/keyboard/gpio_keys_polled.c`; `Documentation/devicetree/bindings/input/gpio-keys.yaml`.

**Smallest work:** Confirm GPIOAO_6 physical polarity, interrupt/polling semantics and debounce before minimal standard board node. Vendor code 116 and scan period are descriptions, not evidence of correct behavior.

**Checks/acceptance:** Binding/polarity/debounce checks; intended key press/release only, no spontaneous events or unwanted power actions. P-PM owns separate wake transitions.

### P-LED — Physical LED states and triggers

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.34`. **V:** `linux-ugoos-am6b-drd.35`.

**Files/source boundaries:** `drivers/leds/leds-gpio.c`; `Documentation/devicetree/bindings/leds/leds-gpio.yaml`.

**Smallest work:** Confirm GPIOC_7 and GPIOAO_11 physical color/location/polarity, defaults and supported triggers. Minimal standard nodes with correct symbolic provider, no speculative LED driver.

**Checks/acceptance:** DT binding/provider assertions; each physical LED state/default/trigger matched to supported behavior. Class labels alone not physical proof; writes require bounded approval.

### P-PM — Idle suspend off and wake

**Evidence:** `docs/platform-evidence.md`. **O:** `linux-ugoos-am6b-drd.36`. **V:** `linux-ugoos-am6b-drd.37`.

**Files/source boundaries:** `drivers/firmware/psci/`; `drivers/cpuidle/cpuidle-psci.c`; `Documentation/devicetree/bindings/arm/psci.yaml`; `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`.

**Smallest work:** Inventory each supported idle/suspend/off state, firmware contract, retained rails and wake source. Distinguish source strings from installed firmware behavior. Reuse PSCI/power domains; split any established gap into exact state/source implementation children before coding. No BL301 injection or loader replacement.

**Checks/acceptance:** Freeze state-by-source matrix, matched power/latency/reliability procedure and restoration checks; repeated entry/resume/wake for every supported case. Missing firmware rights or recovery keeps cases blocked; broader RTC wake needs separate scope review.

### R-RTC — Conditional HYM8563 pilot facts

**Evidence:** `docs/peripheral-evidence.md`. **O:** `linux-ugoos-am6b-drd.38`. **V:** `linux-ugoos-am6b-ocs.6`.

**Files/source boundaries:** `drivers/rtc/rtc-hym8563.c`; `Documentation/devicetree/bindings/rtc/haoyu,hym8563.yaml`.

**Smallest work:** Offline task resolves population, mapped I2C3 GPIOA_14/15 address 0x51, supplies/backup supply, pin bias and external/non-DT CLKOUT consumers; audit source-copy rights. It does not duplicate implementation in ocs.6. Inventory broader RTC behavior for separate scope/effect review; create blocking decision/follow-up if needed, never expand time-read pilot automatically.

**Checks/acceptance:** ocs.6 owns minimal board node, binding/build checks, confirmed driver/OF association and repeated plausible advancing RTC_RD_TIME with unchanged baseline. Probe writes CTL1/CTL2 and disables CLKOUT; stop if invalid time requires writes. No set-time/alarm/wake or battery guarantee.

### R-WIFI — BCM43752 SDIO Wi-Fi

**Evidence:** `docs/peripheral-evidence.md`. **O:** `linux-ugoos-am6b-drd.39`. **V:** `linux-ugoos-am6b-drd.40`.

**Files/source boundaries:** `drivers/net/wireless/broadcom/brcm80211/brcmfmac/bcmsdh.c`; `drivers/net/wireless/broadcom/brcm80211/brcmfmac/sdio.c`; `drivers/net/wireless/broadcom/brcm80211/brcmfmac/of.c`; `drivers/net/wireless/broadcom/brcm80211/brcmfmac/firmware.c`; `Documentation/devicetree/bindings/net/wireless/brcm,bcm4329-fmac.yaml`; `Documentation/devicetree/bindings/mmc/mmc-pwrseq-simple.yaml`.

**Smallest work:** Reuse brcmfmac WCC/BCDC/SDIO support for 02d0:aae8, not dhd. Bind compatible exact .bin/.txt/.clm_blob, board-qualified lookup, firmware ABI and attributable per-payload use/redistribution terms. Private per-unit calibration stays private; filename rename is not compatibility. B-RADIO resolves rails/reset/LPO.

**Checks/acceptance:** Inventory supported generation/bands/security/rates/regulatory country/antenna, rfkill/startup/coexistence/wake. Prove actual selected firmware and startup, association, sustained matched throughput/integrity, coexistence and cold-start/rfkill. P-PM executes state-specific wake; neither chip ID nor selected CLM path proves regulatory behavior.

### R-BT — Bluetooth UART patch and profiles

**Evidence:** `docs/peripheral-evidence.md`. **O:** `linux-ugoos-am6b-drd.41`. **V:** `linux-ugoos-am6b-drd.42`.

**Files/source boundaries:** `drivers/bluetooth/hci_bcm.c`; `drivers/bluetooth/btbcm.c`; `Documentation/devicetree/bindings/net/bluetooth/brcm,bluetooth.yaml`.

**Smallest work:** Reuse hci_bcm/btbcm; establish controller version/subversion/quirks and valid compatible before any narrow match/binding extension. Resolve shutdown/reset and GPIOX_19 output device-wakeup versus host IRQ, flow control/LPO. Bind HCD identity, attributable rights and BlueZ startup replacing conflicting hciattach only under later effect approval.

**Checks/acceptance:** Supported profiles/remote/baud/flow-control and power-state inventory; successful patch download, controller identity, cold init/rfkill/pairing and profile/coexistence behavior. Patch found log or alias equality is not successful download. State wake under P-PM; no scan/service restart in offline work.

### A-ANALOG — ES8388 analog routes and capture

**Evidence:** `docs/peripheral-evidence.md`. **O:** `linux-ugoos-am6b-drd.43`. **V:** `linux-ugoos-am6b-drd.44`.

**Files/source boundaries:** `sound/soc/codecs/es8328-i2c.c`; `sound/soc/codecs/es8328.c`; `Documentation/devicetree/bindings/sound/everest,es8328.yaml`; `sound/soc/meson/axg-card.c`.

**Smallest work:** Reuse ES8328 with ES8388 fallback and four real supplies DVDD/AVDD/PVDD/HPVDD, confirmed MCLK, routes/mute/jack. B-AUDIO owns common TDM_B allocation. Establish physical capture rather than inferring DIN1 from lane mask; require supported capture. No dummy supplies, vendor gains or second conflicting sound card.

**Checks/acceptance:** Schema/clock/rate-route checks then safe low-volume channel/sample-precision/rate playback, mute/pop/jack and supported capture. All supported independent-rate/concurrent analog/HDMI/optical combinations required; integration regression owns cross-output final proof.

### M-GPU — Hardware graphics APIs and sharing

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.45`. **V:** `linux-ugoos-am6b-drd.46`.

**Files/source boundaries:** `drivers/gpu/drm/panfrost/panfrost_gpu.c`; `drivers/gpu/drm/panfrost/panfrost_drv.c`; `arch/arm64/boot/dts/amlogic/meson-g12-common.dtsi`.

**Smallest work:** Reuse Panfrost and select exact compatible Mesa/compositor source revisions with component licenses. Inventory supported GLES/OpenGL/Vulkan versions/extensions and buffer paths; do not transfer latest Mesa docs to older build. No new GPU blob found in audited U paths, not a universal no-firmware claim.

**Checks/acceptance:** Hardware renderer/API/extension and selected conformance/reference rendering, EGL/GBM/DMA-BUF/modifiers/synchronization, sustained matched performance and thermal safety. llvmpipe only labeled reference/fallback, never hardware proof. D-MODE/B-REG own scanout/shared-path evidence.

### M-DECODE — H264 VP9 MPEG1 and MPEG2 decode

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.47`. **V:** `linux-ugoos-am6b-drd.48`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/vdec_platform.c`; `drivers/staging/media/meson/vdec/codec_h264.c`; `drivers/staging/media/meson/vdec/codec_vp9.c`; `drivers/staging/media/meson/vdec/codec_mpeg12.c`; `drivers/staging/media/meson/vdec/vdec.c`.

**Smallest work:** Validate existing stateful V4L2 first; per-codec compatible g12a_h264.bin/g12a_vp9.bin/gxl_mpeg12.bin with attributable rights/WHENCE mapping and pinned player. Inventory profiles/levels/rates and state cases. AMLGX disable-MPEG patch is evidence of defect, not accepted software substitution. Narrow proven fixes only.

**Checks/acceptance:** V4L2 compliance subset/format checks; reference frames, advertised sustained rates, no hidden CPU fallback, EOS/drain/seek/crop/source-change, malformed/missing references, cleanup/concurrency. Exact fixtures/precision/path required; M-DEPTH owns depth preservation, M-DI field/DI parity.

### M-DEPTH — Depth-preserving video buffers

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.49`. **V:** `linux-ugoos-am6b-drd.50`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/codec_hevc_common.h`; `drivers/staging/media/meson/vdec/codec_vp9.c`; `drivers/staging/media/meson/vdec/vdec_platform.c`; `drivers/staging/media/meson/vdec/vdec.c`.

**Smallest work:** Remove established 10-to-8-bit loss only through reviewed capture/MMU/buffer/format changes preserving standard V4L2 interfaces and firmware ABI. C22 0051 supplies leads, not P010 registration. Freeze buffer layout/lifetime and exact tests before implementation; split deeper API work into explicit children rather than inventing interface here.

**Checks/acceptance:** Negotiated capture format/layout/stride/size/error-path checks, reference precision including low-bit ramps, no hidden depth loss. Standalone reference-frame tests plus final DMA-BUF/render/HDMI end-to-end precision under B-REG; 10-bit bitstream input alone fails.

### M-HEVC — G12B HEVC Main and Main10

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.51`. **V:** `linux-ugoos-am6b-drd.52`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/vdec_platform.c`; `drivers/staging/media/meson/vdec/codec_hevc_common.h`; `drivers/staging/media/meson/vdec/vdec.c`.

**Smallest work:** Review G12B-specific MMU/firmware/ABI with M22 drivers/frame_provider/decoder/h265/vh265.c and C22 0051/0052/0066. GX-only gxl_hevc.bin registration and textual patch applicability do not establish G12B. Select exact standard V4L2 design/new codec file and bounded implementation children after rights and capability evidence; no AMSTREAM transplant.

**Checks/acceptance:** Main/Main10 inventory by profile/level/size/rate/precision, API/build/error/lifetime checks, exact G12B reference-stream pixels and throughput with identified acceleration. Per-payload license and ABI before acquisition/packaging/loading; M-DEPTH required for supported deep output.

### M-LEGACY — Legacy codec capability and parity

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.53`. **V:** `linux-ugoos-am6b-drd.54`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/vdec_platform.c`.

**Smallest work:** Resolve MVC, MPEG-4, VC-1, MJPEG, AVS, AVS2 and RealVideo separately against pinned V/C/M plus C22/M22 G12B decoder_cpu_ver_info policy and actual supported stack. Preserve RealVideo conflict. Inventory only until each supported variant gets exact source/firmware/API implementation/build children and test fixtures; create no speculative multi-codec driver.

**Checks/acceptance:** Each variant has attributable supported/unsupported/unresolved evidence, profile/rate/frame fixtures and acceleration/performance requirements. Supported hardware cannot be replaced by software without human scope revision. Every supported variant must pass reference correctness/state/performance checks; unresolved variants keep validation blocked.

### M-NEW — AV1 AVS3 and H266 supported paths

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.55`. **V:** `linux-ugoos-am6b-drd.56`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/vdec_platform.c`.

**Smallest work:** Investigate AV1/AVS3/H.266 individually, including supported software userspace paths. M22 multi-SoC module names and missing G12B bits are not complete board proof either way. Pin userspace/license/API and CPU/thermal budget; create exact per-codec build/config children only for established behavior, not imagined S922X hardware.

**Checks/acceptance:** Attributable per-codec support/exclusion and unresolved ledger; exact supported streams, reference pixels, labeled software/hardware path, sustained matched rates and thermal safety. No blanket deferral; unsupported requires board-specific evidence and disputed exclusions return to human.

### M-ENC — H264 HEVC JPEG encoder inventory

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.57`. **V:** `linux-ugoos-am6b-drd.58`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/`; `drivers/media/platform/amlogic/`.

**Smallest work:** Resolve actual H264/HEVC/JPEG hardware, config enablement, firmware ABI/rights and userspace from M22 drivers/frame_sink/encoder/h264/encoder.c, h265/vpu.c, jpeg/jpegenc.c. HEVC G12B source gate is not enablement. Inventory first; create per-supported-encoder exact standard API/source/build children before implementation. DRM VENC/GE2D not encode proof.

**Checks/acceptance:** Required supported format/depth/size/rate, quality, bitrate/rate-control/GOP/keyframe/latency and concurrency inventories. Independently decode produced output; EOS/error/lifetime and sustained throughput/quality comparisons. Unknown firmware or capabilities keep validation blocked, never implicitly dropped.

### M-DI — Interlaced fields and hardware DI

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.59`. **V:** `linux-ugoos-am6b-drd.60`.

**Files/source boundaries:** `drivers/staging/media/meson/vdec/codec_h264.c`; `drivers/staging/media/meson/vdec/codec_mpeg12.c`.

**Smallest work:** Separate PAFF/MBAFF/TB/BT field decode, progressive deinterlacing and interlaced scanout. Trace D22 drivers/media/deinterlace/deinterlace.c G12B method/firmware/userspace. Design exact standard-interface DI children after supported cadence/quality/precision and engine path resolved; generic m2m-deinterlace or bob/weave not automatic parity.

**Checks/acceptance:** Supported field/cadence inventory and reference patterns, field order/pairing, motion/cadence quality, precision, seek/discontinuity and AV sync. Identify actual acceleration; software/GPU substitution cannot waive established hardware parity. D-MODE owns interlaced HDMI separately.

### D-MODE — HDMI modes chroma range and capability

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.61`. **V:** `linux-ugoos-am6b-drd.62`.

**Files/source boundaries:** `drivers/gpu/drm/meson/meson_venc.c`; `drivers/gpu/drm/meson/meson_encoder_hdmi.c`; `drivers/gpu/drm/meson/meson_dw_hdmi.c`.

**Smallest work:** Validate existing CEA/DMT paths; enumerate exact rational rates, sizes including supported 4096/interlace, chroma/range/EDID/override. Investigate protected-content/HDCP/FRL/VRR without unsupported promises or protection bypass; create separate rights/security decision and exact children where established. Do not reapply obsolete dimension-limit patch.

**Checks/acceptance:** Mode/bandwidth validation, sink/analyzer signal plus reference pixel/chroma/range evidence, hotplug/modeset/invalid-mode rejection. Interlaced scanout separate from DI; supported combinations only, no invented cross-product. Missing protected-content rights/fixtures block affected acceptance.

### D-DEEP — HDMI deep-color 10 and 12 bit

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.63`. **V:** `linux-ugoos-am6b-drd.64`.

**Files/source boundaries:** `drivers/gpu/drm/meson/meson_encoder_hdmi.c`; `drivers/gpu/drm/meson/meson_dw_hdmi.c`; `drivers/clk/meson/g12a.c`; `drivers/gpu/drm/bridge/synopsys/dw-hdmi.c`.

**Smallest work:** Review smallest applicable LE 0093-0104/0106-0111 subset and dependencies on refreshed stable; preserve author/license provenance. Fix full negotiated bus/clock/PHY path, not max_bpc property alone. Supported mode/chroma/rate/depth combinations govern; no all-4K-deep-RGB promise.

**Checks/acceptance:** Schema/build and format/bandwidth/clock rejection checks; 10/12-bit analyzer/packet and pixel-ramp precision, stable PHY/clock and modeset behavior. B-REG requires GPU/decode and HDMI audio clock regression on integrated stack.

### D-STATIC — Static HDR PQ HLG and tone mapping

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.65`. **V:** `linux-ugoos-am6b-drd.66`.

**Files/source boundaries:** `drivers/gpu/drm/meson/meson_encoder_hdmi.c`; `drivers/gpu/drm/meson/meson_dw_hdmi.c`; `drivers/gpu/drm/bridge/synopsys/dw-hdmi.c`.

**Smallest work:** Validate existing DRM metadata path; review LE 0112/0113 update-without-modeset only for established gap. Pin userspace producer/compositor and supported passthrough/tone-map ownership; include all established PQ/HDR10/HLG behavior with precision and colorspace, not sink icon.

**Checks/acceptance:** Packet metadata plus reference pixels/transfer/color/precision; update/clear across SDR/HDR and seek/modeset transitions, matched sink interpretation and tone-map cases. Static patch does not establish HDR10+.

### D-DYNAMIC — HDR10+ producer to sink

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.67`. **V:** `linux-ugoos-am6b-drd.68`.

**Files/source boundaries:** `drivers/gpu/drm/meson/meson_encoder_hdmi.c`; `drivers/gpu/drm/meson/meson_dw_hdmi.c`; `drivers/gpu/drm/bridge/synopsys/dw-hdmi.c`.

**Smallest work:** Trace D22 hdmitx_set_hdr10plus_pkt and fresh_tx_hdr10plus_pkt through extraction/userspace producer to sink, including rights. Select exact standard-compatible metadata/ABI/packet design and bounded implementation children before code; no assumed end-to-end reuse or static-HDR substitution.

**Checks/acceptance:** Exact supported metadata sequence/content, producer and packet timing, transitions/clearing and sink output interpretation with reference precision. Missing producer/fixtures/rights blocks acceptance; requirement is not optional.

### D-CEC — Linux CEC interoperability

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.69`. **V:** `linux-ugoos-am6b-drd.70`.

**Files/source boundaries:** `drivers/media/cec/platform/meson/ao-cec-g12a.c`; `drivers/gpu/drm/meson/meson_encoder_hdmi.c`.

**Smallest work:** Reuse Linux CEC and pinned libCEC/player. Enumerate supported address/key/routing/active-source/standby/system-audio behavior and TV/AVR topology. Review LE 0023/0029/0032/0041/0042 only for proven HPD/address/notifier gaps, not whole queue or vendor char ABI.

**Checks/acceptance:** Logical/physical addresses, messages/keys, route and active-source changes, system audio, standby and HPD/AVR reconfiguration. P-PM owns firmware-gated wake; receiver enumeration alone not interoperability.

### A-HDMI — HDMI PCM precision and clocks

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.71`. **V:** `linux-ugoos-am6b-drd.72`.

**Files/source boundaries:** `drivers/gpu/drm/bridge/synopsys/dw-hdmi-i2s-audio.c`; `sound/soc/meson/g12a-tohdmitx.c`; `sound/soc/meson/axg-card.c`.

**Smallest work:** Validate existing ALSA/I2S path with pinned userspace/sink. B-AUDIO selects shared card/clock topology. Inventory every supported channel map, valid sample precision/rate, independent-rate and multi-output mode; container width not valid bits.

**Checks/acceptance:** Channel identity, reference samples/precision, rates/clock drift/stability and no corruption/dropouts at matched conditions. Modesets and supported analog/optical/HBR concurrency require integrated B-REG evidence.

### A-OPT — Optical PCM and non-Dolby core

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.73`. **V:** `linux-ugoos-am6b-drd.74`.

**Files/source boundaries:** `sound/soc/meson/axg-spdifout.c`; `sound/soc/meson/axg-card.c`.

**Smallest work:** Resolve physical optical output, supported stereo PCM precision/rates and non-Dolby compressed-core formats; pin ALSA/IEC61937 packer and fixture rights. Reuse existing route first, independent of internal HDMI HBR. Shared topology from B-AUDIO.

**Checks/acceptance:** Optical receiver lock plus reference sample/integrity/format/rate evidence and supported simultaneous outputs. No DTS-HD lossless/optical-HBR inference, no Dolby tests. Missing suitable receiver/fixtures remains blocker.

### A-HBR — HDMI DTS-HD MA and DTS X

**Evidence:** `docs/media-gap-evidence.md`. **O:** `linux-ugoos-am6b-drd.75`. **V:** `linux-ugoos-am6b-drd.76`.

**Files/source boundaries:** `sound/soc/meson/g12a-tohdmitx.c`; `sound/soc/meson/axg-spdifout.c`; `sound/soc/meson/axg-card.c`; `drivers/gpu/drm/bridge/synopsys/dw-hdmi-i2s-audio.c`; `drivers/gpu/drm/bridge/synopsys/dw-hdmi.c`.

**Smallest work:** Review LE 0141-0143,0147-0151,0129/0140/0152/0153/0155/0157 dependencies against stable. Smallest G12/AXG/internal-SPDIF HBR/status/clock/final-link subset, not GX AIU bundle. B-AUDIO coordinates ES8388/TDM_B; pin IEC61937 packer/non-audio controls, receiver and legal content.

**Checks/acceptance:** All supported rates/layouts; DTS-HD MA transport integrity without core/PCM fallback, separately DTS:X recognition, clock/AV-sync/dropout/modeset and supported shared-output behavior. Receiver icon alone not integrity. No optical lossless or Dolby implication.

## Blocking dependency snapshot

Every new task also depends on `linux-ugoos-am6b-drd.6`; generation does not launch it.
Below, left task is blocked by every listed right task. Parent-child links are not
substitutes for these blocking edges. No existing blocking edge is removed.

| Task | Direct blockers (apart from drd.6) |
| --- | --- |
| `linux-ugoos-am6b-drd.9` | None |
| `linux-ugoos-am6b-drd.10` | None |
| `linux-ugoos-am6b-drd.11` | `linux-ugoos-am6b-drd.10` |
| `linux-ugoos-am6b-drd.12` | `linux-ugoos-am6b-drd.10` |
| `linux-ugoos-am6b-drd.13` | `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.14` | `linux-ugoos-am6b-drd.13`, `linux-ugoos-am6b-drd.17`, `linux-ugoos-am6b-drd.19`, `linux-ugoos-am6b-drd.21`, `linux-ugoos-am6b-drd.23`, `linux-ugoos-am6b-drd.25`, `linux-ugoos-am6b-drd.27`, `linux-ugoos-am6b-drd.29`, `linux-ugoos-am6b-drd.31`, `linux-ugoos-am6b-drd.33`, `linux-ugoos-am6b-drd.35`, `linux-ugoos-am6b-drd.37`, `linux-ugoos-am6b-drd.40`, `linux-ugoos-am6b-drd.42`, `linux-ugoos-am6b-drd.44`, `linux-ugoos-am6b-drd.46`, `linux-ugoos-am6b-drd.48`, `linux-ugoos-am6b-drd.50`, `linux-ugoos-am6b-drd.52`, `linux-ugoos-am6b-drd.54`, `linux-ugoos-am6b-drd.56`, `linux-ugoos-am6b-drd.58`, `linux-ugoos-am6b-drd.60`, `linux-ugoos-am6b-drd.62`, `linux-ugoos-am6b-drd.64`, `linux-ugoos-am6b-drd.66`, `linux-ugoos-am6b-drd.68`, `linux-ugoos-am6b-drd.70`, `linux-ugoos-am6b-drd.72`, `linux-ugoos-am6b-drd.74`, `linux-ugoos-am6b-drd.76`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.15` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.16` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.17` | `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.18` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.19` | `linux-ugoos-am6b-drd.18`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.20` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.21` | `linux-ugoos-am6b-drd.20`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.22` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.23` | `linux-ugoos-am6b-drd.22`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.24` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.25` | `linux-ugoos-am6b-drd.24`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.26` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.27` | `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.28`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.28` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.29` | `linux-ugoos-am6b-drd.28`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.30` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.31` | `linux-ugoos-am6b-drd.30`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.32` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.33` | `linux-ugoos-am6b-drd.32`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.34` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.35` | `linux-ugoos-am6b-drd.34`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.36` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.37` | `linux-ugoos-am6b-drd.27`, `linux-ugoos-am6b-drd.29`, `linux-ugoos-am6b-drd.31`, `linux-ugoos-am6b-drd.33`, `linux-ugoos-am6b-drd.36`, `linux-ugoos-am6b-drd.38`, `linux-ugoos-am6b-drd.40`, `linux-ugoos-am6b-drd.42`, `linux-ugoos-am6b-drd.70`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.38` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.39` | `linux-ugoos-am6b-drd.11`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.40` | `linux-ugoos-am6b-drd.39`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.41` | `linux-ugoos-am6b-drd.11`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.42` | `linux-ugoos-am6b-drd.41`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.43` | `linux-ugoos-am6b-drd.12`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.44` | `linux-ugoos-am6b-drd.43`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.45` | `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.46` | `linux-ugoos-am6b-drd.45`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.47` | `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.48` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.49` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.50` | `linux-ugoos-am6b-drd.49`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.51` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-drd.49`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.52` | `linux-ugoos-am6b-drd.51`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.53` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.54` | `linux-ugoos-am6b-drd.53`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.55` | `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.28`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.56` | `linux-ugoos-am6b-drd.55`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.57` | `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.58` | `linux-ugoos-am6b-drd.57`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.59` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.60` | `linux-ugoos-am6b-drd.59`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.61` | `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.62` | `linux-ugoos-am6b-drd.61`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.63` | `linux-ugoos-am6b-drd.61`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.64` | `linux-ugoos-am6b-drd.63`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.65` | `linux-ugoos-am6b-drd.63`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.66` | `linux-ugoos-am6b-drd.65`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.67` | `linux-ugoos-am6b-drd.47`, `linux-ugoos-am6b-drd.65`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.68` | `linux-ugoos-am6b-drd.67`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.69` | `linux-ugoos-am6b-drd.61`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.70` | `linux-ugoos-am6b-drd.69`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.71` | `linux-ugoos-am6b-drd.12`, `linux-ugoos-am6b-drd.61`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.72` | `linux-ugoos-am6b-drd.71`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.73` | `linux-ugoos-am6b-drd.12`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.74` | `linux-ugoos-am6b-drd.73`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-drd.75` | `linux-ugoos-am6b-drd.43`, `linux-ugoos-am6b-drd.61`, `linux-ugoos-am6b-drd.71`, `linux-ugoos-am6b-drd.73`, `linux-ugoos-am6b-drd.9` |
| `linux-ugoos-am6b-drd.76` | `linux-ugoos-am6b-drd.75`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |
| `linux-ugoos-am6b-ocs.5` | `linux-ugoos-am6b-drd.10`, `linux-ugoos-am6b-drd.15`, `linux-ugoos-am6b-drd.16`, `linux-ugoos-am6b-drd.20`, `linux-ugoos-am6b-drd.24`, `linux-ugoos-am6b-drd.26`, `linux-ugoos-am6b-drd.28`, `linux-ugoos-am6b-drd.9`, `linux-ugoos-am6b-ocs.3`, `linux-ugoos-am6b-ocs.4` |
| `linux-ugoos-am6b-ocs.6` | `linux-ugoos-am6b-drd.38`, `linux-ugoos-am6b-ocs.5` |
| `linux-ugoos-am6b-drd.7` | `linux-ugoos-am6b-drd.13`, `linux-ugoos-am6b-drd.14`, `linux-ugoos-am6b-drd.17`, `linux-ugoos-am6b-drd.19`, `linux-ugoos-am6b-drd.21`, `linux-ugoos-am6b-drd.23`, `linux-ugoos-am6b-drd.25`, `linux-ugoos-am6b-drd.27`, `linux-ugoos-am6b-drd.29`, `linux-ugoos-am6b-drd.31`, `linux-ugoos-am6b-drd.33`, `linux-ugoos-am6b-drd.35`, `linux-ugoos-am6b-drd.37`, `linux-ugoos-am6b-drd.40`, `linux-ugoos-am6b-drd.42`, `linux-ugoos-am6b-drd.44`, `linux-ugoos-am6b-drd.46`, `linux-ugoos-am6b-drd.48`, `linux-ugoos-am6b-drd.50`, `linux-ugoos-am6b-drd.52`, `linux-ugoos-am6b-drd.54`, `linux-ugoos-am6b-drd.56`, `linux-ugoos-am6b-drd.58`, `linux-ugoos-am6b-drd.60`, `linux-ugoos-am6b-drd.62`, `linux-ugoos-am6b-drd.64`, `linux-ugoos-am6b-drd.66`, `linux-ugoos-am6b-drd.68`, `linux-ugoos-am6b-drd.70`, `linux-ugoos-am6b-drd.72`, `linux-ugoos-am6b-drd.74`, `linux-ugoos-am6b-drd.76`, `linux-ugoos-am6b-ocs.5`, `linux-ugoos-am6b-ocs.6` |

## Final acceptance and maintenance

`linux-ugoos-am6b-drd.7` directly depends on every unique row terminal,
B-REG, B-MAINT and this decomposition task. B-REG additionally depends on all
row terminals; redundancy deliberately makes final acceptance gating explicit.
It audits `docs/non-dolby-acceptance-report.md`, not a new hardware run. Every
required case has fresh proof at its agreed level or explicit human scope revision.
Missing equipment, rights, implementation or measurements cannot close that audit.

B-MAINT was originally scheduled as a finite first audit plus owned dated
recurrence. The superseding human decision above cancels that premature work;
re-establish audit and recurrence at release-candidate stage, after implementation.
Wontfix closure is not a passed audit and does not waive release maintenance.
Monthly reviews, seven-day high/critical triage, no release with known exploitable
unmitigated vulnerabilities, and migration before EOL or explicit support stop
remain release/support obligations. B-REG/drd.7 verify current
release facts and freshness; newly required updates add exact build/schema/hardware
validation blockers before acceptance. No background updater or automatic deploy.

## Verification and handoff

Creation-time checks: exact 33-key coverage against approved contract; all new
packets have files, acceptance and tests; Linux source paths exist at unchanged U;
all intended blocking edges persisted; no cycles or transitive hardware gates on
new offline packages; ocs.5 -> ocs.4/.3 and ocs.6 -> ocs.5 retained; all 34 unique
terminal/audit blockers directly gate drd.7; local links, privacy and task-only diff.
Evidence: `.pi/runs/drd.6-packages/` retains packet/ID/edge manifests and verification.

Project checks (no kernel build or VM startup):

```sh
bd dep cycles
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git diff --check
git diff --cached --check
```

This decomposition closes only after independent review, task-owned commit and
successful direct closeout. Next work is selected from ready **offline** packages;
readiness is not permission to build, start a VM or touch the board. Recommended
skills: writing-plans for newly resolved deeper gaps, test-driven-development for
behavior changes, verification-before-completion before claims. Original first-pilot
and comprehensive parity milestones remain distinct and unaccepted.
