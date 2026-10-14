# Linux for Ugoos AM6B+

Goal: bring board-specific vendor features to a modern Linux kernel, starting
with Ugoos AM6B+ and later related boards. This repository currently contains
project scaffolding, **not a kernel tree or bootable image**.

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
a kernel cross-build environment. Kernel source, compiler, Linux VM/image,
bootloader, and board configuration remain unselected.

Optional tracked shell snippets belong in `.envrc.d/`; private snippets belong
in ignored `.envrc.local.d/`. Both execute shell code: review before loading.
Beads and Pi tooling are host prerequisites, not Nix shell dependencies.

## Project workflow

- [AGENTS.md](AGENTS.md): original project intent and autonomy boundaries.
- [CONTRIBUTING.md](CONTRIBUTING.md): work tracking, verification, contribution rules.
- [.pi/plans/bootstrap.md](.pi/plans/bootstrap.md): scope and next checkpoints.
- Beads: canonical work state; bootstrap issue `linux-ugoos-am6b-8u1`.

Next checkpoint: establish source provenance, feature gaps, and recovery-safe
hardware test requirements before selecting a porting strategy or build VM.
Do not flash hardware from this scaffold.
