# Latest-stable baseline design and plan

Issue: `linux-ugoos-am6b-drd.9`. Approval: `linux-ugoos-am6b-cpl`.
Date: 2026-10-16. Branch: `main`.
Design: `docs/non-dolby-work-packages.md`, B-STABLE and all Packet rules.

## Goal and source boundary

Pin official latest stable at package start: v7.2.11,
`a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; annotated tag
`8316c24ec1b77dba19ba072ca4fe251b36dc65d3`. Official release JSON and
Git advertisement captured under `.pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/`.
No kernel patches or intentional config delta. Historical U and its evidence
remain immutable. Change submodule distribution URL to official stable tree;
retain Torvalds/vendor remotes and history. No hosting creation or push.

## Serial implementation

1. Fetch exact stable tag and branch with full history; verify object identity,
   ancestry/connectivity and all case-folded path collisions before sparse
   checkout. Update `.gitmodules`, source setup/invariant documentation and
   gitlink only after reproducible remote reachability. Sparse patterns change
   only if needed.
2. Extend `tests/test-build-baseline.sh` first for explicit new pin and output
   preservation; observe failure before changing `scripts/build-baseline.sh`.
   Keep two-argument interface and existing safeguards. No generic framework.
3. Restart only existing Colima `am6b-build` under approved resource/isolation
   settings. Verify existing container `am6b-baseline`, image, volumes, resource
   limits, mounts, context and guest space before start/use. Stop on mismatch.
   Prove case sensitivity before full clone under new `/workspace/drd.9`.
4. Transfer complete source bundle and unchanged flake inputs. Build twice with
   final prefix maps from the outset into new `build-1` and `build-2`; compare
   complete artifact manifests. Run Amlogic binding checks, checked target DTB
   and direct dt-validate under pinned shell. Capture versions/config/hashes,
   all commands/logs/warnings and any failure, not merely exit codes.
5. Create `docs/work-packages/B-STABLE.md`; update `docs/linux-sources.md` and
   historical reproduction pointer in `docs/baseline-build.md`. Preserve old
   builds and report historical U distinctly. Independent review and final
   checks precede task-owned local commit and successful direct closeout.

## Environment and stop conditions

Approval cpl is authoritative: existing aarch64/VZ 8 CPU/16 GiB VM with 60 GiB
data/20 GiB root; container 8 CPU/14 GiB memory+swap, official pinned Nix image;
no host mounts, socket, privileges, forwarding, published ports or default
context changes. Reuse only named project volumes. New guest paths confined
to `/workspace/drd.9`; host evidence/transfer below 10 GiB and host free above
40 GiB. Stop on occupied new paths, insufficient guest space, identity/resource
mismatch, source drift or need for dependency/kernel/config changes. No deletion,
resize, cleanup, force/reset, board access, firmware, boot or deployment.
Stop dedicated container/VM after evidence or failure, retaining all state.

## Acceptance and verification

- Exact stable source, full history, reachability and sparse collision checks.
- `bash tests/test-build-baseline.sh`; `bash -n scripts/build-baseline.sh`.
- Two clean Image/modules/target-DTB builds with matching manifests; config
  unchanged by build; exact source/toolchain/config/artifact hashes.
- Relevant `dt_binding_check`, `CHECK_DTBS=1` target and direct `dt-validate`;
  inspect logs/stamps and compare schema DTB hash with build output.
- `bash -n .envrc`; `nix flake check --no-build --all-systems`;
  `nix develop --command bash -c 'git --version && rg --version'`;
  `git diff --check`; `git diff --cached --check`.
- Inspect staged/untracked boundaries and independent review; commit only owned
  paths. Successful closeout only after every acceptance item passes.

Missing build evidence leaves drd.9 open/blocked. Compilation is not board
suitability or hardware acceptance; B-FACTS/P-ID and runtime gates remain.

## Execution evidence

`docs/work-packages/B-STABLE.md` records two clean matching builds (1,658
hashes, 1,655 modules), schema/DTB/direct validation, verified artifact archive,
source/toolchain hashes, guard RED/GREEN evidence and independent reviews.
Existing VM/container stopped with all state retained. README summary corrected
to current stable/non-Dolby contract; historical U reproduction preserved.
No kernel/config/toolchain change, board access, cleanup or push.
