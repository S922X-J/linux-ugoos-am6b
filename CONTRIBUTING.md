# Contributing

## Workflow

Keep changes small, attributable, and suitable for Linux kernel review.
Preserve vendor provenance and license notices; do not assign a blanket
license to imported code. Follow the selected kernel tree's contribution
rules and use Signed-off-by only when you can truthfully certify its DCO.

For agent implementation work:

```sh
bd prime
bd ready
agnt work direct-start <id> --claim
# Implement and verify, then commit only task-owned files.
agnt work direct-closeout <id> --outcome success --reason "<evidence>"
```

Create a Bead before code edits. Read-only research/docs need no Bead unless
assigned to one. Keep design plans under `.pi/plans/`; Beads holds task state.
Use Pi's brainstorming/writing-plans skills for substantial design,
verification-before-completion before completion, and requesting-code-review
for non-trivial implementation.

After successful closeout, call `handoff_bead` for ready work. Stop at major
checkpoints. Keep README and relevant plans consistent with implemented scope.

Implementation approval covers task-owned local commits. Named local
branches/worktrees, guarded integration, and cleanup need explicit bounded
authorization. Stop on unrelated changes, ambiguous ownership, untracked
runtime data, conflicts, or divergence. Preview exact cleanup paths and recovery
SHAs before authorized removal. Push, remote changes, alternate merges,
deployment, and firmware writes need separate approval. Never force/reset/clean,
rewrite history, install hooks, or delete Beads.

## Test commands

For parent tooling:

```sh
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git diff --check
git diff --cached --check
```

For source/submodule changes, also run the assert-based source check and
connectivity gate in [docs/linux-sources.md](docs/linux-sources.md). Recheck
case-colliding paths before changing the sparse checkout's pinned revision.
Do not use ordinary submodule initialization on a case-insensitive volume.

These checks do not prove kernel compilation, bootability, or board features.
Document exact defconfig, toolchain, build commands, artifact checksums, and
hardware test matrix before claiming support. Build only on a case-sensitive
filesystem with a full working tree, not the sparse inspection checkout.

## Environment

See README for Nix/direnv setup. Keep `.envrc`, `.envrc.d/`, `flake.nix`,
and `flake.lock` tracked. Never commit private snippets, credentials, VM disks,
or build products. `.worktrees/` is ignored; create it locally when needed.
Do not auto-start a VM or download vendor trees on shell entry.

## Beads compatibility and persistence

Bootstrap profile: Beads 1.3.1, embedded Dolt, custom Pi integration; no hooks
or remote configured. No CI pin exists yet. Verify `bd version --json`,
`bd comments --help`, and `bd provenance --help` before changing this profile.

Dolt holds canonical state. `.beads/issues.jsonl` is portable interchange,
not a database-history backup or remote sync. Direct closeout explicitly
exports, verifies parity, and commits shared portable state.
Bootstrap settings: `export.auto=false`, `export.interval=60s`,
`export.git-add=false`, `audit.enabled=false`. Auto-export, if enabled later,
is throttled, not guaranteed after every mutation. Preserve any existing
audit history; never reconcile foreign dirty rows by deletion.

Health probes:

```sh
agnt doctor --json
bd doctor --json
bd list --limit 1 --json
bd doctor --check=conventions --json
```

Embedded full doctor currently reports `embedded_unsupported`; successful
queries/conventions do not prove full database health. Do not reinitialize
or migrate to suppress this warning. Generic agnt doctor may also mention
its own pytest/check-pi-config prerequisites; this project has neither suite.
