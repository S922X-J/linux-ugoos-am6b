# ARM64 baseline build design and plan

Issue: `linux-ugoos-am6b-ocs.3`. Approval: `linux-ugoos-am6b-55u`.
Date: 2026-10-15. Branch: `main`.
Design: [approved milestones](2026-10-15-porting-milestones-design-plan.md).

## Goal and boundary

Compile unmodified `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` on a
proven case-sensitive Linux filesystem. Build Image, modules and
`amlogic/meson-g12b-ugoos-am6.dtb` from ARM64 defconfig, retaining exact config,
logs, tool versions, checksums, repeat-build evidence and DT-schema findings.
No board access, port, boot or support claim.

Use native aarch64 Linux rather than an unnecessary cross-architecture compiler.
Existing flake.lock pins GCC 16.2.0, binutils 2.46 and dtschema 2026.09.
Keep host devShell unchanged; add Linux-only build shell. No lock update.
Existing sparse macOS inspection checkout and full history remain untouched.

## Approved runtime bounds

New Colima `am6b-build`, aarch64/vz, 8 CPUs, 16 GiB RAM, 60 GiB data disk,
20 GiB root disk. Profile `~/.colima/am6b-build`, Lima instance
`~/.colima/_lima/colima-am6b-build`. No host mounts, SSH-agent forwarding,
SSH config edit, active-context change, Rosetta, Kubernetes, bridged network,
privileged container or published ports. Existing Colima default and Lima dev
remain stopped. Explicit Docker context `colima-am6b-build` only.

Official Colima guest and official Nix bootstrap image only; record guest
identity and resolve image digest/architecture before executing container.
Container `am6b-baseline`; volumes `am6b-build-work`, `am6b-build-nix`.
Transfer pinned source via Git bundle, not sparse file copy. Build on VM-local
volume; retain full checkout and two independent output directories.
Network downloads limited to bootstrap/Nix input and package cache retrieval.
No credentials forwarded.

Stop on unexpected existing state, identity mismatch, changed source/config,
resource-bound drift, host free space below 40 GiB or host transfer/evidence
above 10 GiB. Stop dedicated VM/container after evidence or failure; retain
all disks/volumes/files. Deletion/pruning requires separate approval.

## Implementation sequence

1. Record this plan; ignore `.pi/build/` local transfer/evidence. Create approved
   VM with explicit flags, capture startup log, verify identity and resources.
2. Resolve official Nix bootstrap digest and ARM64 architecture. Create only
   named runtime objects; copy source bundle and pinned flake inputs. Verify
   case sensitivity, pin, full checkout and clean state before build.
3. Add `devShells.<linux>.kernel` in `flake.nix`. Keep build commands minimal;
   script validation tests precede implementation. Pin reproducibility inputs
   (timestamp/user/host/build version), record full resolved config. Build twice
   into independent directories, compare artifact manifests, run DT checks.
4. Add `docs/baseline-build.md` with exact commands, environment, results and
   blockers; link README and bootstrap checkpoint. Track concise evidence,
   retain raw logs/artifacts privately under `.pi/build/ocs.3`.
5. Review scope and verify shell tests, source pin/cleanliness, build/schema
   evidence and scaffold gates; commit task-owned files. Close only when
   acceptance satisfied, otherwise retain explicit blocker and recovery paths.

## Verification

```sh
test -f .pi/plans/2026-10-15-baseline-build-design-plan.md
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git -C linux status --short
git -C linux rev-parse HEAD
git diff --check
```

Build-specific commands and evidence will be recorded in `docs/baseline-build.md`.
Success requires actual build/rebuild evidence, not merely a running VM or shell.

## Execution evidence

See `docs/baseline-build.md`: full case-sensitive checkout, two successful builds,
assembler-path correction with matching 1,657 final hashes, package metadata
repair with all checks retained, and clean Amlogic binding/target DTB validation.
Final code: `flake.nix`, `scripts/build-baseline.sh`,
`tests/test-build-baseline.sh`, `tests/check-dtschema.py`; local artifacts ignored
by `.gitignore`. README/bootstrap links reflect build-only checkpoint. Original
source/lock remain unchanged. No fresh full rebuild after final assembler flag
fix is claimed; both independent output trees were incrementally corrected.
