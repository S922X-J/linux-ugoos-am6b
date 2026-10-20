# Linux for Ugoos AM6B+

Goal: bring board-specific vendor features to a modern Linux kernel, starting
with Ugoos AM6B+ and later related boards. Parent repository contains project
tooling and provenance; `linux/` pins unmodified stable Linux `v7.2.11` for
inspection and reproducible baseline builds. **No supported AM6B+ kernel or bootable image yet.**

## Kernel sources

Read [source pins, lineage and setup](docs/linux-sources.md) before initializing
`linux/`. Full upstream and relevant CoreELEC vendor-derived history are kept
under separate refs. Gitlinks alone do not reproduce those extra refs/remotes.
An explicit [patch series against pinned S](docs/linux-sources.md#downstream-patch-series)
adds an independently named AM6B+ source candidate and a narrow Meson PWM
clock-error correction without changing the gitlink. [PWM evidence](docs/work-packages/P-POWER.md#pwm-clock-error-software-checkpoint)
records native tests and exact-series incremental production validation, not rail
or DVFS qualification; [test material](tests/kernel/README.md) preserves the fixture.
[P-ID](docs/work-packages/P-ID.md) records matching DTB builds and schema checks;
RAM/loader and passive-cooling gates still prohibit boot.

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
Default shell supports x86_64/aarch64 Linux and Apple Silicon macOS; it remains
inspection-only. Linux-only `nix develop .#kernel` adds pinned build tools.
[Current stable build evidence](docs/work-packages/B-STABLE.md) describes the
approved case-sensitive ARM64 VM; [historical U evidence](docs/baseline-build.md)
retains the original v7.2 experiment. Bootloader and boot-approved board
configuration remain unselected; build tooling does not establish board support.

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
pinned upstream, vendor and CoreELEC package evidence; inventory alone does not
establish build or hardware support. [Approved milestone contract](.pi/plans/2026-10-15-porting-milestones-design-plan.md)
selected an unmodified v7.2 build first, targeted ports and a conditional RTC
pilot. The later [reviewed acceptance](docs/non-dolby-acceptance.md) requires
comprehensive supported non-Dolby parity and latest stable; Dolby is excluded.
Stable v7.2.11 Image, DTB and 1,655 modules now build twice from clean outputs
with matching hashes and recorded DT-schema checks; see
[build evidence](docs/work-packages/B-STABLE.md).
[Mainline-first audit](docs/mainline-audit.md) identifies existing upstream drivers,
board-integration gaps and a bounded current-upstream comparison. Read-only SSH
now supplies vendor-runtime identity and RTC bus/pin evidence; no mainline boot
has occurred. UART, measurements, backups and tested recovery remain unavailable
or unverified, so hardware preparation stays blocked.
[CoreELEC 22 / kernel 5.15.196 evidence](docs/delivered-software-22.md) includes
artifact hashes and selected firmware logs; older 4.9 evidence is historical.
Current [work packages](docs/non-dolby-work-packages.md) separate offline work
from gated runtime validation. [Comparative source/configuration triage](docs/comparative-source-triage.md)
consolidates partial-ticket progress, private implementation milestones and the
next bounded thermal correction proposal. Do not flash hardware from this checkout.

[Non-Dolby completion plan](.pi/plans/2026-10-15-non-dolby-completion-plan.md)
is encoded in roadmap epic `linux-ugoos-am6b-drd`: three read-only evidence
tracks, a consolidated gap/test matrix, human scope review, exact implementation
work packages and final acceptance. It reuses existing baseline/RTC tasks;
Dolby is handled separately. Planning completion is not hardware support.
