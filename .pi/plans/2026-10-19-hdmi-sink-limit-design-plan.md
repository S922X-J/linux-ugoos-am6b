# HDMI 420-only sink-limit fixture and repair design

**Issues:** coordinating `linux-ugoos-am6b-drd.82`; diagnostic `.86`; feature `.61`  
**Date:** 2026-10-19  
**Branch:** not inspected; Git operations prohibited  
**Status:** fixture source and design only. No production implementation, kernel compilation or native execution in this delivery.

## Goal and boundary

Reject a 420-only mode whose minimum eight-bit TMDS rate exceeds a known positive sink ceiling, while preserving the valid420 control and existing non420 rejection. This is a narrow Meson software validation change, not HDMI parity or board qualification.

Use real EDID parsing, public connector probing and atomic check-only bridge negotiation. Retain synthetic devices/detection/DDC, private per-TU factories, zero hardware-effect callbacks, fresh objects per case, managed cleanup and locking. The fixture has one desired outcome per case; baseline/candidate classification exists only in the host log checker, never in kernel assertions.

Preparation package:
`.pi/runs/linux-ugoos-am6b-drd.82/operating-wave/13-hdmi-acceptance-design/`

## Grounded baseline

Pinned S: `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`.

`linux/drivers/gpu/drm/meson/meson_encoder_hdmi.c` SHA256:
`57583da94cafb6f61c032c62a50d26c3c574836ad26399b5ac168f55dd0c8c69`.

In `meson_encoder_hdmi_mode_valid` (lines119–188), the initial sink-clock check exempts both 420-only and 420-also modes. Later clock derivation halves 420-only clocks, but does not compare that rate against the sink ceiling. The function's `clock` variable already uses Hz; `mode->clock` and `display_info->max_tmds_clock` use kHz.

Job12 executed the real software path: synthetic VIC97,594000kHz,8bpc,420-only,165000kHz ceiling remained listed and passed atomic checking with420 formats. Computed TMDS was297000kHz. The300000kHz420 control passed;165000kHz non420 control was pruned and rejected. This is neither measured TMDS nor an observed real sink EDID.

Evidence: `.pi/runs/linux-ugoos-am6b-drd.82/operating-wave/12-hdmi-audit-boot-9c5/results.json`, SHA256
`c101634d0f27428d50004e56705dbd257f7b89fca01026058f917d512f73f2b7`.

Job12's required-safe test retained acceptance assertions and then asserted rejection. It diagnosed current behavior but cannot become wholly green after repair. Do not reuse it as the repair acceptance gate, or reinterpret its two failures as this new fixture's baseline.

## Delivered acceptance fixture

Full source under `13-hdmi-acceptance-design/fixture/`:

- `drivers/gpu/drm/meson/meson_encoder_hdmi_test.c`: revised acceptance suite.
- `drivers/gpu/drm/bridge/synopsys/dw-hdmi-test.c`: unchanged factory.
- `drivers/gpu/drm/bridge/display-connector-test.c`: unchanged factory.
- `drivers/gpu/drm/tests/drm_meson_hdmi_fixture.h`: unchanged shared context/effect guards.

`acceptance-fixture.patch` describes the single changed test file relative to job11's private fixture, **not** relative to pristine S. The full four-file bundle is a drop-in for the existing private test integration; it is not an independently loadable kernel module. Existing conditional includes and default-off `CONFIG_DRM_MESON_HDMI_FIXTURE_TEST` symbol are prerequisites, not installed by this delivery. Existing private kernel root is `/workspace/drd.82/native-kunit/linux`. The observed config is retained at `.pi/runs/linux-ugoos-am6b-drd.82/operating-wave/12-hdmi-audit-boot-9c5/guest-evidence/config` (SHA256 `aa207fd8c596ddbf395ded305dd26fa0c3a09a389842715657311f31be931043`); do not revive the earlier CEC_CORE=n request.

All three EDID byte arrays, setup helpers and companion files remain byte-identical. Only desired assertions, conditional downstream traversal assertion, failure identifiers and suite registration change. No production function body changes.

Suite: `am6b_hdmi_acceptance`.

| Case | EDID vector | Desired public probe | Chain | Atomic |
|---|---:|---|---|---|
| `reject_y420_165` | 0 | VIC97 absent | MODE_BAD | -EINVAL |
| `accept_y420_300` | 1 | VIC97 present | MODE_OK | 0 |
| `reject_non420_165` | 2 | VIC97 absent | MODE_BAD | -EINVAL |

Every case verifies parsed HDMI identity,8bpc,ceiling,420 classification,no SCDC/no deep-color data,mode geometry and594000kHz clock. A parser-produced mode must exist before public probing. The atomic request uses that saved mode even when public probing prunes it; this prevents a pruning-only fix from hiding atomic acceptance.

Expected rejected paths need not traverse downstream validators. The valid control must traverse the actual chain and negotiate420 formats. Actual successful atomic results still get format/callback assertions—even on a failing baseline case. Actual rejected results must have no format/check callbacks. Forbidden commits/enable/mode-set/HPD effects remain failures. Exact -EINVAL avoids accepting unrelated allocation or lock errors as a desired rejection.

### Baseline and candidate protocol

The baseline prediction is one failed case (`reject_y420_165`), with exactly three failed checks:

- `HM-RETAIN vector=0`: mode still listed.
- `HM-CHAIN vector=0`: MODE_OK rather than MODE_BAD.
- `HM-ATOMIC vector=0`: atomic success rather than -EINVAL.

Other two cases must pass. This three-failure result has **not** been observed for the new fixture. Candidate must pass all three unchanged cases without skips, faults or failed assertions.

`check_log.py` uses the pinned KUnit parser, exact case identities, assertion markers and structured HF records. It rejects arbitrary RED, missing/duplicate rows, mismatched case association, unexpected errno, wrong formats, forbidden effects, skips and fault text. An expected-baseline classification exits0 while reporting KUnit `FAILURE`; it is not candidate acceptance.

The checker validates logs only. It does not prove Image identity, process exit, QMP behavior, source/config invariance or a genuine new boot. Those remain mandatory external runner gates. Its unit tests use explicitly synthetic logs.

## Options considered

**A — Add a narrow Meson420-only ceiling guard (recommended).**
Small shared-Meson change at the existing mode-valid boundary. Mandatory420 and the currently fixed8bpc path make the minimum rate unambiguous. Both public probing and atomic checking already reach this callback. Does not solve420-also or general format/depth selection.

**B — Filter all DW-HDMI negotiated formats by sink rate.**
Could address broader RGB/444/422/420 and depth combinations. Changes a shared provider across other SoCs, ordering/fallback and potentially mode-list policy. Requires a separate capability matrix and implementation scope; unnecessary for the first demonstrated gap.

**C — Migrate to generic HDMI bridge helpers.**
Broader long-term direction. Setting `DRM_BRIDGE_OP_HDMI` alone is invalid: required interfaces/callbacks and associated behavior must be implemented. Not a local fix.

## Recommended repair, not implemented

Keep the existing non420/420-also check unchanged. Immediately after it, before non-VIC/whitelist/clock validation, add a positive-ceiling check for420-only modes. Illustrative logic only:

```c
/* clock is in Hz; max_tmds_clock is in kHz. */
if (display_info->max_tmds_clock > 0 &&
    drm_mode_is_420_only(display_info, mode) &&
    clock > display_info->max_tmds_clock * 2000ULL)
	return MODE_BAD;
```

Compare pixel rate against twice the sink limit rather than truncating `mode->clock / 2`. This preserves strict greater-than rejection and exact equality, uses64-bit arithmetic, and avoids an odd-kHz rounding hole.165000kHz ceiling rejects594000kHz pixels;300000 accepts;297000 equality should accept. A zero/unspecified ceiling retains existing behavior—it is not a claim of unlimited physical capability.

No new helper/API, timing register, clock-programming change, source EDID rewrite, DTS change, bridge ops bit or generic provider change is proposed. The callback is shared across Meson families: this is not a board-only effect. Existing whitelist, VCLK, DBLCLK and platform constraints still apply.

`meson_encoder_hdmi_probe` currently caps max_bpc at8. Revisit the design if depth support changes: the proposed guard is a minimum-rate feasibility check, not complete selected-format validation.

### Explicitly deferred, not declared unsupported

420-also/SCDC choices, deep-color/422 packing, RGB/444 fallback, fractional-clock policy, physical sinks/cables/analyzers, HDR/range/HDCP/audio, other SoC families and actual modeset effects remain feature gates. Meson uses SCDC to classify HDMI2 in this predicate, while DW-HDMI format enumeration also considers the YCbCr420 color-format bit; do not conflate their policies. The narrow change leaves their existing behavior intact and does not close `.61`.

## Additional gates before accepting a production candidate

The delivered three-case fixture is the minimum demonstrated regression set, not the complete compatibility matrix. Before candidate acceptance, add/freeze separately identifiable checks for:

- Positive ceiling below/equal/above297000kHz; direct predicate fixtures can supply296999/297000/297001. Legacy HDMI VSDB encoding has5MHz steps, so do not claim those exact values are encoded by these EDIDs. Parsed-EDID neighbors295000 and300000 can exercise public paths.
- Zero ceiling preserving prior behavior, without claiming a physical limit.
- A supported fractional/odd-kHz mode or a genuinely isolated comparison test. An unsupported fabricated clock can be rejected by VCLK and would not prove the ceiling guard.
- Unchanged non420 and420-also/SCDC behavior, supported VIC/non-VIC paths, DBLCLK negatives and representative Meson-family constraints.

These extra checks are requirements for the future repair scope, **not implemented or executed in this package**. Freeze their expectations before production edits, distinguish predicate-only from public-chain coverage, and do not turn previously required features into exclusions.

## Execution boundary and sequence

Current user request authorizes fixture/design preparation only; no live environment operation was consumed. Future implementation/build/boot needs a separate bounded task scope, using9c5 only if still valid and within its authoritative ledger. Before production coding, create a precisely scoped implementation/build child, obtain a valid task claim/session and attach its validation dependencies; `.86` remains a diagnostic task, not blanket production authority. Do not bypass linked-session guards. At delivery: VM4/8,SSH6/12; no budget was consumed here.

For a future approved run: verify original full inventory plus job10's twelve-entry overlay; copy only the new Meson test into the existing private tree after checking all companion identities. Freeze a new expected source delta. Preserve the four thermal entries and production HDMI bodies. Existing job11/job12 Image contains old tests and cannot establish the new fixture's RED: a new baseline Image is required.

Build and run the new baseline fixture with unchanged HDMI logic first. Require the exact three named failures and clean controls. Unexpected build/fault/result remains a stop, not permission to adjust expectations. Then separately authorized production work may add the reviewed guard. Build/run with the **identical acceptance fixture** and require all cases green, including added boundary/compatibility checks. Retain pinned BUG/KASAN/selected UBSAN, honest per-object instrumentation evidence, effect guards, source/config hashes, exact Image identities and mandatory shutdown/resource checks.

Do not reuse consumed supervisors from jobs10–12. Their roots, authority, stage expectations and counts are not reusable launch permission. No broad hardware acceptance, commit/push or issue closeout follows from synthetic KUnit success.

## Host verification commands

```bash
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.82/operating-wave/13-hdmi-acceptance-design/test_check_log.py
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.82/operating-wave/13-hdmi-acceptance-design/test_fixture_static.py
```

Both are host-only preparation checks. Native compilation, baseline RED, candidate GREEN and broader kernel/schema/board gates remain NOT VERIFIED. This document is a design artifact; ongoing work tracking remains in Beads.
