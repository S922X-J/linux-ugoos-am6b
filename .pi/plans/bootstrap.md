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

## Next major checkpoints (not approved implementation)

1. **Source and feature inventory.** Verify exact board/SoC identity, vendor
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
