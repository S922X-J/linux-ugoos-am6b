# Linux for Ugoos AM6B+

Goal: bring board-specific vendor features to a modern Linux kernel, starting
with Ugoos AM6B+ and later related boards. Parent repository contains project
tooling and provenance; `linux/` pins unmodified upstream Linux `v7.2` for
inspection. **No supported AM6B+ kernel or bootable image yet.**

## Kernel sources

Read [source pins, lineage and setup](docs/linux-sources.md) before initializing
`linux/`. Full upstream and relevant CoreELEC vendor-derived history are kept
under separate refs. Gitlinks alone do not reproduce those extra refs/remotes.

**On case-insensitive macOS volumes, do not clone recursively or run ordinary
`git submodule update --init`.** Linux has case-colliding filenames. Follow the
documented sparse inspection setup: 26 paths stay out of the working tree,
but all Git objects remain available. Building requires a case-sensitive
workspace and a separately selected build environment.

## Development environment

Install Nix with flakes enabled, direnv, and its nix-direnv integration.
Review `.envrc`, then run:

```sh
direnv allow
```

Or enter the shell without direnv:

```sh
nix develop
```

`flake.lock` pins the host inspection environment (Git and ripgrep).
The shell supports x86_64/aarch64 Linux and Apple Silicon macOS. It is **not**
a kernel cross-build environment. Source inspection pins are documented;
compiler, Linux VM/image, bootloader, and board configuration remain unselected.

Optional tracked shell snippets belong in `.envrc.d/`; private snippets belong
in ignored `.envrc.local.d/`. Both execute shell code: review before loading.
Beads and Pi tooling are host prerequisites, not Nix shell dependencies.

## Project workflow

- [AGENTS.md](AGENTS.md): original project intent and autonomy boundaries.
- [CONTRIBUTING.md](CONTRIBUTING.md): work tracking, verification, contribution rules.
- [.pi/plans/bootstrap.md](.pi/plans/bootstrap.md): scope and next checkpoints.
- Beads: canonical work state; bootstrap `linux-ugoos-am6b-8u1`, source setup
  `linux-ugoos-am6b-6q7`.

[AM6B+ feature inventory and provenance gaps](docs/feature-matrix.md) compares
pinned upstream, vendor and CoreELEC package evidence; no build or hardware
support is claimed. [Approved milestone contract](.pi/plans/2026-10-15-porting-milestones-design-plan.md)
selects an unmodified v7.2 build first, targeted ports and a conditional RTC
pilot; media/Dolby remain eventual goals pending feasibility. Next: prepare
case-sensitive build workspace (`linux-ugoos-am6b-ocs.3`). No board access yet;
hardware preparation remains blocked. Stock-source correspondence and safe
recovery remain unverified. Do not flash hardware from this checkout.
