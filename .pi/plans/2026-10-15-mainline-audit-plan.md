# Mainline-first AM6B+ audit plan

**Issue:** linux-ugoos-am6b-ocs — feature inventory and first port epic
**Date:** 2026-10-15
**Branch:** main (documentation/research only, current direct session)
**Design:** 2026-10-15-porting-milestones-design-plan.md

## Goal and boundary

Identify what pinned upstream already implements before proposing vendor ports.
User requested this plan and execution after authorizing read-only board SSH.
Reuse the existing feature inventory and recorded SSH evidence; no new driver,
DTS, dependency, source pin, VM or hardware mutation. No UART/recovery equipment
is available. Hardware and pilot deployment gates stay closed.

## Tasks

1. Read existing inventory/provenance; inspect clean parent and source pins.
2. Inspect upstream AM6/W400 inheritance, subsystem drivers, bindings and
   defconfig. Compare relevant vendor nodes, prioritizing HYM8563, ES8388 and
   radio power. Use immutable Git objects; do not alter sparse checkout.
3. Trace representative upstream introduction commits and query advertised
   upstream HEAD without fetching/checking out. Separate pinned findings from
   latest-upstream claims; retain any freshness limitation explicitly.
4. Write `docs/mainline-audit.md`: classify existing support, missing board
   integration, driver gaps, firmware/userspace gaps and unverified features.
   Record exact source paths, history and live-evidence limits. Update README
   and inventory with links/current checkpoint, retaining historical evidence.
5. Verify cited source objects, local document links and diff hygiene; commit
   only these docs/plan. Append outcome to epic; do not close unfinished epic
   or claim recovery, boot or feature acceptance.

## Acceptance

- Mainline-first classification covers platform, Ethernet/storage/USB, GPU,
  media/display/audio, radio, RTC/input and thermal/wake.
- RTC assessment names upstream driver, binding, bus/pin dependency and probe
  side effects; does not confuse vendor I2C number with upstream bus identity.
- Report distinguishes source, prior baseline compilation, observed vendor
  runtime and untested mainline behavior.
- Latest-upstream comparison is evidenced or explicitly limited.
- No source/config/runtime changes; outstanding safety gates retained.

## Verification

```sh
test -f .pi/plans/2026-10-15-mainline-audit-plan.md
wc -l .pi/plans/2026-10-15-mainline-audit-plan.md
git -C linux rev-parse HEAD
git -C linux status --short
git diff --check
git diff --cached --check
```

Check every report source path with `git -C linux cat-file -e <pin>:<path>`;
check relative Markdown links with host Python (no new project tool required).
No new code or tests: verification targets the source-backed documentation.

## Execution handoff

Execute in this session per user request. Use verification-before-completion
before commit. Stop on unrelated dirty state, missing source provenance, or any
need for hardware effects. Keep uncertainty rather than fill gaps by inference.
