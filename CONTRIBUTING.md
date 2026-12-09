# Contributing

## Patch & Commit Hygiene

- Keep patches under `patches/linux/` (listed in `patches/linux/series`) small,
  atomic, and formatted cleanly for Linux kernel review.
- Preserve upstream and vendor provenance/license notices. Never assign a
  blanket license to imported vendor code.
- Keep the `linux/` submodule pinned to unmodified upstream stable (`v7.2.11`)
  so all board/driver changes remain cleanly reproducible as a patch series.

## macOS Case-Insensitivity Rule

**Do not** run ordinary `git submodule update --init` on a case-insensitive
macOS filesystem. Follow [docs/linux-sources.md](docs/linux-sources.md) to keep
the host `linux/` tree in sparse inspection mode, and run full kernel builds in
the case-sensitive ARM64 Colima VM (`am6b-build`).

## Verification

Host checks:

```sh
bash -n .envrc
nix flake check --no-build --all-systems
bash tests/test-build-baseline.sh
python3 tests/test-am6b-dts.py
python3 tests/test-pwm-patch.py
git diff --check
```

Kernel build & DT-schema checks run inside the ARM64 Colima VM (`am6b-build`)
against a full working tree of `linux/` with `patches/linux/series` applied.
