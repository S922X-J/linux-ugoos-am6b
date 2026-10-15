# Bootstrap scope and checkpoints

## Approved local bootstrap

Bead: `linux-ugoos-am6b-8u1`.

Preserve AGENTS.md unchanged. Initialize Git main and Beads without hooks;
add minimal host Nix/direnv environment, contribution guidance, marker, and
local worktree directory. Verify and commit locally. No remote, kernel
checkout, VM startup, firmware writes, release automation, or GitHub templates.

Boundary: this repository is a project scaffold. Host tooling is separate
from the future reproducible Linux cross-build environment. Choose that
environment from actual source/build requirements, not assumptions about
vendor Android forks.

Verification: CONTRIBUTING.md contains scaffold commands. Check loader
success/failure and snippet ordering with a stubbed `use flake`; also exercise
the real Nix shell. Preserve original AGENTS.md SHA-256:
`0eb96c4a214add9f1b4bfed60af2bc0bce58d6c04b153eb9d8f10f9164992d2e`.

## Approved source inspection follow-up

Bead: `linux-ugoos-am6b-6q7`. User approved `linux/` as a pinned submodule
with full available upstream and relevant vendor history. Scope: `.gitmodules`,
`linux` gitlink, `docs/linux-sources.md`, `docs/linux-inspection.sparse`, and
consistent README/contribution guidance. No kernel edits or build environment.

Source choice and reproducible commands live in `docs/linux-sources.md`:
upstream `v7.2`, CoreELEC 21.2's vendor-derived 4.9 comparison pin, distinct
remote-tracking refs, no fabricated ancestry. Human explicitly approved sparse
inspection on this case-insensitive host (26 colliding paths omitted, complete
Git history retained); a case-sensitive workspace is required before building.

Verification: immutable pins and source evidence; merge-base and roots;
non-shallow/non-partial object store; full fsck, then repeat connectivity gate;
exact sparse exclusions and clean submodule; documented fresh setup; parent
scaffold checks and diff checks. Commit task-owned changes and close out locally.
No push, fork creation, history rewrite, VM, firmware writes or cleanup.

## Approved milestone review

`linux-ugoos-am6b-ocs.2` records explicit user choices in the
[porting milestone contract](2026-10-15-porting-milestones-design-plan.md):
staged full-feature goal, unmodified v7.2 build first, targeted ports,
component-specific proprietary review and conditional RTC time-read pilot.
No board access yet; hardware preparation is blocked. Build preparation is
next, with environment/action approvals still required where applicable.
No VM startup, device writes or kernel port are authorized by this review.

## Baseline build execution

`linux-ugoos-am6b-55u` separately approved the bounded `am6b-build` Colima VM
for `ocs.3`. [Build plan](2026-10-15-baseline-build-design-plan.md) and
[build report](../../docs/baseline-build.md) record exact target, environment,
verification and blockers. Existing sparse checkout and VMs are preserved.
DT-schema packaging metadata was repaired without changing source pins or
disabling tests; binding and DTB checks ran. No board-support success is inferred.
No device or deployment authority was granted.

## Original major checkpoints (implementation gates still apply)

1. **Source and feature inventory.** Initial sources and common ancestry are
   recorded in `docs/linux-sources.md`; stock-vendor provenance remains open.
   Verify exact board/SoC identity, vendor
   source URLs and immutable revisions, licenses, kernel ancestry, mainline
   support, firmware dependencies, DTS, and bootloader provenance. Build a
   feature matrix with evidence and unknowns; do not promise full parity.
2. **Porting strategy and build baseline.** Compare ancestry-driven rebasing
   against targeted subsystem ports. Recommend the smallest viable baseline
   with rationale. Pin toolchain and Linux image/VM only after inspecting
   vendor build instructions; reproduce an unmodified baseline first.
3. **Hardware safety and first boot.** Establish serial access, boot media,
   partition layout, backups, and tested recovery route. Prefer removable
   media. Obtain explicit approval before device writes.
4. **Incremental feature ports.** One subsystem per reviewable change; keep
   source traceability, build evidence, regression tests, and board results.

Stop for human input at each major decision. Future work should create
specific Beads with acceptance criteria; this outline is not an active queue.
