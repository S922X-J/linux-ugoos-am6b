# Non-Dolby AM6B+ completion plan

**Issue:** `linux-ugoos-am6b-drd` — non-Dolby completion roadmap
**Related:** `linux-ugoos-am6b-ocs` — existing baseline and first-pilot epic
**Date:** 2026-10-15
**Branch:** main (planning/documentation only)
**Design:** [existing milestone contract](2026-10-15-porting-milestones-design-plan.md)

## Goal and authority

Turn delivered-system evidence into a complete non-Dolby gap/test matrix,
reviewed implementation scope, attributable work packages and eventual verified
feature acceptance. Reuse upstream support rather than porting vendor code by
default. Keep source, firmware, userspace and board integration separate.

User explicitly excludes Dolby, vouches for installation being as advertised,
and restricts board access to read-only collection. Current request authorizes
planning and Beads encoding. Recovery, UART and electrical measurements do not
block source analysis or passive inventory. Do not convert missing physical
measurements into invented facts; record their relevance to later execution.

No board writes, probes, service changes, firmware loads, raw disk dumps, VM
startup or deployment are authorized by this plan. No duplicate Dolby work;
retain historical artifacts and note interface dependencies only. Kernel edits,
new runtime effects and implementation milestones require their applicable
review/approval boundaries. No promise of full hardware parity from compilation.

## Existing evidence, reused

- [Feature inventory](../../docs/feature-matrix.md): original feature coverage
  and external-package boundaries; historical statements are not current status.
- [Mainline audit](../../docs/mainline-audit.md): U driver/board gap map and
  bounded newer-upstream comparison.
- [RTC/radio dependencies](../../docs/rtc-radio-dependencies.md): live pin/bus
  mapping, BCM43752 support and clock/probe uncertainties.
- [Delivered software](../../docs/delivered-software.md) and
  [26 hashes](../../docs/delivered-software.sha256): selected firmware logs,
  actual artifact identity and exact advertised CoreELEC inputs.
- [Baseline build](../../docs/baseline-build.md): compilation/reproduction only.

## Completion means two different things

**Read-only planning complete:** every non-Dolby feature category has evidence,
classification, smallest proposed action or explicit blocker, and an acceptance
method. No kernel/device effects needed. Unknowns are acceptable if explicit and
assigned; unanswered required scope choices prevent acceptance review closing.

**Reviewed feature milestone complete:** every required feature passes the
agreed evidence/test level, or user explicitly revises scope. A list of blockers,
compiled modules, or a successful vendor installation cannot satisfy required
mainline hardware tests. Deferred features remain visible, not silently complete.

## Encoded dependency graph

```text
drd.1 platform evidence ──┐
drd.2 peripheral evidence ├──> drd.4 matrix -> drd.5 human review
 drd.3 media evidence ────┘                         |
                                                  v
                                       drd.6 exact work packages
                                                  |
                                   generated implementation/test DAG
                                                  |
                                                  v
                                       drd.7 final acceptance

Existing: ocs.3 build + ocs.4 hardware preparation -> ocs.5 baseline boot
                                                    -> ocs.6 RTC pilot
                                                         -> drd.7
```

`drd.1/.2/.3` have **no blocking dependency on ocs.4/.5/.6**. The related epic
link is informational. New implementation/validation tasks are materialized only
after evidence and acceptance review, not guessed now. Before `drd.6` closes,
all required terminal validation tasks must block `drd.7`; this prevents an
empty planning graph from being mistaken for finished implementation.

## Task packets

Full descriptions/acceptance are in Beads. Outputs below are planned files,
not claims they already exist. Each task recovers its own Bead, parent, direct
prerequisites and cited artifacts only; no prior chat transcript required.

| Bead | Work and output | Acceptance | Depends on |
| --- | --- | --- | --- |
| `linux-ugoos-am6b-drd.1` | Complete CPU/RAM/reservations, serial, Ethernet, storage/USB, clocks/regulators/OPPs, thermal, input and PM evidence in `docs/platform-evidence.md` | Every category has delivered/upstream source mapping, passive metadata, differences, unknowns and proposed checks; no invented physical facts | None |
| `linux-ugoos-am6b-drd.2` | Complete RTC, Wi-Fi/BT and ES8388 clock/power/route/firmware mapping in `docs/peripheral-evidence.md` | Existing drivers reused; selected vs installed firmware distinguished; license/calibration and probe-side-effect gaps assigned; exact bindings cited | None |
| `linux-ugoos-am6b-drd.3` | Non-Dolby GPU, decode/encode/interlace, display/HDR/CEC and audio transport audit in `docs/media-gap-evidence.md` | Kernel, firmware, userspace and sink needs separated; reusable public patch queues checked; precise capability questions/tests proposed | None |
| `linux-ugoos-am6b-drd.4` | Consolidate `docs/non-dolby-completion-matrix.md` | Every original non-Dolby category plus newly discovered features mapped to evidence, classification, action/blocker, dependency and acceptance method | drd.1, .2, .3 |
| `linux-ugoos-am6b-drd.5` | Human acceptance review; `docs/non-dolby-acceptance.md` | Explicit required/deferred set, formats/thresholds, baseline maintenance policy and ordering decisions recorded; no self-approval | drd.4 |
| `linux-ugoos-am6b-drd.6` | Create exact implementation/validation Beads and `docs/non-dolby-work-packages.md` | Every approved row covered by bounded tasks with files/tests/effect gates; reuse existing RTC/boot tasks; all required validation leaves block final acceptance | drd.5 |
| `linux-ugoos-am6b-drd.7` | Audit `docs/non-dolby-acceptance-report.md` | Fresh evidence meets every required criterion or explicit human scope revision; no selected unverified behavior called complete | drd.6, ocs.6, generated validation leaves |

### Matrix coverage and proposed acceptance methods

These are test methods to refine, not approved performance targets or permission
to run hardware tests now:

- Platform/serial/memory: exact boot artifacts, observed RAM/CPU inventory,
  serial boot log and reservations; hardware boot approval later.
- Ethernet/storage/USB: device identity, enumeration/link, agreed transfer and
  integrity checks; no internal-storage write inferred.
- RTC: confirmed binding and repeated plausible advancing `RTC_RD_TIME`, no
  set-time/alarm/wake policy; probe writes explicitly covered later.
- Radio: correct chip/firmware/calibration and power sequencing, association,
  agreed throughput/regulatory behavior; BT controller/patch and pairing tests
  separate. No arbitrary numeric threshold selected during planning.
- Analog/HDMI/SPDIF audio: codec supplies/MCLK/routes; agreed playback/capture,
  jack, PCM and non-Dolby compressed transport formats with sink evidence.
- GPU/media/display: Mesa/API needs, reference decode/frame correctness,
  profile/depth/resolution/rate, interlace, HDR/chroma and CEC tests explicitly
  selected before implementation. Existing module names are not capability proof.
- Input/thermal/DVFS/PM: exact handset/keymap, GPIO polarity, calibration/limits
  and wake sources; stress/suspend tests remain separate approved effects.

Dolby-specific modules, parser/profile/FEL work and Dolby acceptance are external.
Shared display/audio dependencies may be documented without taking ownership of
that separate workstream.

## Implementation sequencing, not premature coding

RTC remains the previously approved conditional pilot in `ocs.6`; board identity,
power/pinctrl and clock-consumer facts come first. Radio and analog audio are
candidate later board-integration slices, not automatically new drivers. Split
GPU/video/display/audio transport and platform/input/PM changes where evidence
warrants. An upstream-supported feature needs validation, not a port ticket.

Review in `drd.5` explicitly decides whether offline candidate patches may move
ahead of hardware readiness; do not silently remove `ocs.6 -> ocs.5` dependency.
Offline build tasks should not acquire false recovery dependencies. Runtime tests
must carry exact effect/target approvals. Preserve source licensing, standard
ABIs, atomic commits and reproducible source reachability; no implicit push.

## Execution and verification

Next ready work: `drd.1`, `drd.2`, `drd.3`. Their output paths are disjoint;
shared matrix is edited only by `drd.4`. Do not run conflicting live-board work
in parallel. User request here is planning; this change does not execute audits.

For each audit, check source paths/commits and local links, label absent evidence
rather than guessing, and keep secrets/unique IDs/raw calibration private.
For later changes, include focused failing tests or repeatable checks before
nontrivial implementation, binding/schema validation, pinned builds and approved
hardware acceptance. Store exact commands/results with their work item.

Plan-encoding checks:

```sh
test -f .pi/plans/2026-10-15-non-dolby-completion-plan.md
bd dep cycles
bd ready
bd show linux-ugoos-am6b-drd
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git diff --check
git diff --cached --check
```

Verify all seven child packets have descriptions/acceptance and exact blocking
edges; assert three read-only tasks have none. Confirm no source pin/code/runtime
changes. Commit plan and README only; Beads retains canonical task state.

## Execution handoff

Plan saved at `.pi/plans/2026-10-15-non-dolby-completion-plan.md`.
Original first-pilot epic remains open under its existing contract. New roadmap
is independently tracked; neither is closed merely because this plan is encoded.
