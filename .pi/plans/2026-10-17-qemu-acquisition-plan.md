# Pinned QEMU acquisition proposal

**Issue:** `linux-ugoos-am6b-drd.82`
**Design:** `.pi/plans/2026-10-17-thermal-native-qualification-design-plan.md`, Task A
**Date:** 2026-10-17
**Branch:** unchanged; no Git operation
**Status:** proposal only; acquisition/startup/execution not yet approved

**Goal:** obtain one known ARM64 emulator closure in the existing isolated build container, without building packages, altering project dependencies or booting a test kernel.

**Architecture:** copy the exact signed binary-cache closure into the existing guest Nix store; do not install a profile or realize a derivation. Verify signatures, all contents and executable identity, then run bounded version/capability help only and stop the environment. Later KUnit implementation/guest boot is a separate gate.

## 1. Exact package and evidence

Private evidence: `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/qemu-acquisition-proposal/`.

| Input | Selected identity |
| --- | --- |
| nixpkgs | `ca1659429c950a11a565b5764e37a1b704e17ec8`, unchanged `flake.lock` |
| Source NAR hash | `sha256-TuvwvSjJrpqyIYdjhQ7Wu+ADVfeOpO2Um21/V7TOubw=` |
| Cached source inspected | `/nix/store/243b3cqpjfmfffxfpyq6yjpp8ypc2x38-source` |
| Attribute / platform | `qemu_kvm` / `aarch64-linux`, config `{}`, overlays `[]` |
| Actual package name | `qemu-host-cpu-only-11.1.1` |
| Output | `/nix/store/c39v7dzyk55by6kjwxlvvf08gbdcdwdi-qemu-host-cpu-only-11.1.1` |
| Derivation identity, not realized | `/nix/store/n5481qc1jq4d987n4g8bghz8gmg82dcl-qemu-host-cpu-only-11.1.1.drv` |
| Root output NAR hash | `sha256-Sy7GiUboDxFwLBG5vzmeF3kr9QmG8qpOUvptwAXZjHg=` |
| Cache | `https://cache.nixos.org` only |
| Required signer | `cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=` |
| Frozen closure metadata | `hostOnly-closure.json`, SHA256 `638f4da4830ea472c4a8c4d1844d1e6f6958fe359e03009b027c929ceff3169f` |

Verified source NAR against the existing lock, then evaluated using `nix-instantiate --eval --strict --json`, with import-from-derivation disabled, empty substituters/builders, and explicit system/config/overlays. `--eval` hashes but does not serialize derivations by default; the three evaluated outputs/derivations are absent from the host store database. No package binary or source tarball was downloaded.

Primary cache metadata: [selected root narinfo](https://cache.nixos.org/c39v7dzyk55by6kjwxlvvf08gbdcdwdi.narinfo). Its StorePath and Deriver match local evaluation. Recursive `nix path-info --store https://cache.nixos.org --json` supplied all references and sizes. `nix store verify --recursive --sigs-needed 1 --no-contents` with the explicit official key passed for the selected closure. This verifies metadata trust, **not package bytes, vulnerability freedom or executable behavior**.

## 2. Alternatives and selection

| Candidate | Paths | Whole-closure compressed bytes | Serialized NAR bytes | Disposition |
| --- | ---: | ---: | ---: | --- |
| `qemu_kvm` (selected) | 333 | 415,325,809 (396.09 MiB) | 1,616,386,392 (1.505 GiB) | Standard recipe, only `aarch64-softmmu` target, avoids test-specific 9p modification |
| `qemu_test` | 110 | 357,481,122 (340.92 MiB) | 1,566,953,672 (1.459 GiB) | Fewer GUI dependencies, but all guest targets and extra `force-uid0-on-9p.patch`; not selected |
| `qemu` | Not traversed | Not measured | Not measured | Standard all-target package; root cache metadata exists, unnecessary guest architectures |

`qemu_kvm` is an attribute name, not a promise or requirement to use KVM. Recipe selects `--target-list=aarch64-softmmu`; TCG must still appear in acquired binary's capability output. Future execution will explicitly select TCG; no `/dev/kvm`, HVF, nested virtualization or passthrough grant.

A custom minimal override could reduce dependencies, but changes derivation/cache identity and may require compilation. No custom override, source-build fallback, refresh to another revision or alternate package is authorized by this proposal.

## 3. Package payload and rights — explicit approval scope

The selected package is **not minimal/headless**. The closure includes GUI/media/graphics dependencies and a separate guest-agent output referenced from QEMU. Recipe defaults also enable installation of bundled QEMU ROM/firmware data. File-level payload inspection remains pending acquisition; do not claim all such data is absent.

Requested authority must explicitly include storage of these package files and dependencies. It does **not** permit guest-agent activation, GUI/server startup, mounting host paths, network interfaces, firmware/ROM loading, flashing, or acquisition of Amlogic/AM6B boot firmware. No emulated machine or guest kernel is started in this batch.

Recipe identifies QEMU as `GPL-2.0-or-later`; this is not a blanket license assertion for every dependency/ROM. Preserve upstream/package notices, retain provenance, do not redistribute or modify payloads. All 333 paths/signatures/references are frozen in the closure manifest; do not silently omit dependencies or relabel altered packages as the cached output.

## 4. Proposed bounded effects

**Target:** existing `am6b-build` VM and `am6b-baseline` container, not host package manager.
- VM: aarch64/VZ, 8 CPUs, 16 GiB, existing 60 GiB data disk.
- Container ID `6aa9fe51a4909a4ae8af78519d227efbbb30297f9b6cbccabd46b5d2bc1261f8`.
- Image `sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba`.
- Container: 8 CPUs/14 GiB memory+swap, nonprivileged/no-new-privileges, only `am6b-build-work` and `am6b-build-nix` volumes; no host/socket/device mounts or published ports.
- Start only after current stopped state/identity/isolation/resource checks. Use `--activate=false --save-config=false`. Preserve default VM and active Docker context.

**Permitted writes after approval:** missing frozen closure paths in guest `/nix/store`, corresponding Nix DB/cache/import temporary state in the existing Nix volume; new `/workspace/drd.82/qemu-acquisition/` for private cache/tmp/metadata/logs; host `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/qemu-acquisition/` evidence; .82 notes. Normal VM/container runtime metadata may change.

**Excluded:** profiles, services, host Nix store/package installation, project flake/lock changes, compiler invocation, source build/derivation realization, arbitrary dependencies, kernel/DT/test-fixture changes, guest/board boot, firmware loading, remote access to board, Git changes/commit/push, deletion/GC/automatic cleanup. No automatic GC root/profile creation; future runs must recheck retained paths.

### Resource and network bounds

- Metadata and NAR requests only to HTTPS `cache.nixos.org`; no external-origin redirect/fallback. Standard DNS/TLS connectivity is incidental, not a new service permission.
- Freeze/recheck all 333 path identities, references, NAR hashes, download hashes/sizes, compression and relative NAR URLs before copying. Stop if metadata drifts; cache recompression is not silently accepted.
- Compute missing guest paths read-only. Full closure is a conservative transfer bound; incremental bytes may be lower. Existing guest overlap is **not measured** by this proposal.
- One copy attempt, download attempts=1, at most 2 HTTP connections. No retry loop or source-build fallback.
- Proposed cap: 512 MiB compressed NAR payload for frozen missing paths (full snapshot 396.09 MiB); 2 GiB total declared NAR serialization (snapshot 1.505 GiB); 4 GiB added guest disk including staging/cache/metadata. NAR size is not filesystem allocated size.
- Fresh guest free >=12 GiB and host free >=40 GiB before import; halt on guest free <8 GiB, host free <40 GiB or growth bound. Last guest observation ~16.37 GiB is historical, not a fresh preflight.
- At most 30 minutes including startup/copy/verification/shutdown; host evidence <=50 MiB. Poll resource usage and enforce process deadline; reserve shutdown time. No VM/disk resizing or old-output cleanup to make space.
- At most three QEMU metadata invocations after verification/audit: `--version`, `-accel help`, `-machine help`; <=30 seconds each. No machine-start arguments.

Caps are proposed approval ceilings, not observed usage or proof available capacity suffices. Archive transport overhead/metadata is separate from compressed payload accounting; abort on repeated transfers or unexpected traffic rather than treating a declared-size sum as a byte-level traffic meter.

## 5. Acquisition and verification sequence

1. Record approval for this exact target/package/closure/effects. Validate plan and manifest hashes before any VM startup.
2. Start/verify existing environment; check old sources/builds remain untouched and guest/host capacity. Confirm new output directories absent; do not overwrite previous evidence.
3. Refresh signed remote metadata and compare the frozen fields above; inspect existing guest cache and calculate missing-path budget. No NAR payload requested before this gate passes.
4. Copy exact root closure only. Core command shape, executed **inside approved container**, not now:

```sh
nix --extra-experimental-features nix-command \
  --option require-sigs true \
  --option trusted-public-keys 'cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=' \
  --option builders '' --option max-jobs 0 \
  --option download-attempts 1 --option http-connections 2 \
  copy --from https://cache.nixos.org \
  /nix/store/c39v7dzyk55by6kjwxlvvf08gbdcdwdi-qemu-host-cpu-only-11.1.1
```

Use private XDG cache/TMP locations and overall supervisor deadline. `nix copy` imports closure contents, not profiles or service units; do not substitute `nix build`, `nix develop`, `nix run`, `nix-env` or a floating flake reference.

5. Verify local reference closure equals frozen set, local metadata NAR hashes match, signatures meet the official-key requirement, and all imported contents hash correctly. No `--no-check-sigs`, `--no-trust` or contents-skip on this post-import gate. If an existing path fails, stop; no repair/delete/replacement policy is implicit.
6. Locate `bin/qemu-system-aarch64`. Resolve/audit any GTK wrapper before executing it; capture wrapper and actual ELF hashes, AArch64 interpreter/dependency paths, and license/data inventory. Do not execute an unreviewed wrapper or external binary.
7. Bounded version/capability help: require version 11.1.1, TCG and `virt` capability. No guest-agent, GUI or guest launch. Help success does not qualify KUnit or thermal behavior.
8. Stop dedicated container and VM on success/failure; verify stopped state/default VM/context/profile invariance. Retain imported/partial data and logs; no cleanup or rollback deletion.

**Failure handling:** stop on target/source/cache drift, bad signature/hash, missing closure member, extra closure path, unavailable binary, insufficient space, timeout, unexpected network/build/device action or version/capability mismatch. Preserve partial evidence and request a new decision if repair/alternate acquisition is needed.

## 6. Current evidence and handoff

Planning actually performed: cached pinned source inspection/NAR verification, read-only package evaluation, public cache **metadata-only** queries and signature verification with `--no-contents`. Temporary metadata caches are confined to the proposal packet. No QEMU payload/source archive acquired; no emulator or VM started. Existing VMs remain stopped and context `desktop-linux`.

Packet files: `source-identity.json`, `package-evaluation.json`, `cache-queries.json`, `hostOnly-closure.json`, `headlessTest-closure.json`, `closure-summary.json`, `signature-command.json`, `logs/`, final manifest/results. First exploratory JSON evaluation coerced attributes named `outPath` into strings; renamed result fields for complete metadata without changing evaluation semantics or realizing packages.

**Next gate:** informed approval for the bounded cache-only acquisition, explicitly including stored ROM/guest-agent/library payload. Acquisition success does not approve native-test implementation or guest boot. `.82` remains open.
