# Historical U: unmodified ARM64 baseline build

This report preserves the original v7.2 (U/B0) experiment unchanged. It is not
current latest-stable evidence; see [B-STABLE](work-packages/B-STABLE.md).
The commands below describe the historical environment and require its script,
not today's `scripts/build-baseline.sh`, which deliberately rejects U. Recover
the original script from parent commit `50570285e733be029143474c0be9fb780044df08`:

```sh
# Choose an unused destination; retain the current script and all prior evidence.
(set -C; git show 50570285e733be029143474c0be9fb780044df08:scripts/build-baseline.sh \
  > /chosen/new/path/build-baseline-U.sh)
```

Use that file in the historical Docker copy step below. Use source U, not the
current gitlink, for historical bundle creation. VM startup and fresh output
paths still require applicable approval; these old commands grant none.

Work: `linux-ugoos-am6b-ocs.3`. Runtime approval: `linux-ugoos-am6b-55u`.
[Design and bounds](../.pi/plans/2026-10-15-baseline-build-design-plan.md).
This is build evidence, **not AM6B+ bootability or support evidence**.
No hardware access, source changes, proprietary loading or deployment.

## Environment

- Source: `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` (upstream v7.2).
  Complete reachable upstream history transferred with `git bundle`; vendor
  history remains preserved in the original inspection repository.
- Dedicated Colima 0.10.3 profile `am6b-build`, VZ/aarch64, 8 CPUs, 16 GiB RAM,
  20 GiB root and 60 GiB data disk. No host filesystem mounts, agent forwarding,
  bridged network, published container ports or default-context changes.
- Guest: Colima-core v0.10.4 `ubuntu-24.04-minimal-cloudimg-arm64-docker.raw.gz`;
  downloaded compressed image SHA-256:
  `1fc0354f4f99734ce3886628cc7af8b0437c1a1d391b126bd09cba0df35ee53f`.
  This is an observed hash, not independent signature verification.
- Bootstrap: official `nixos/nix` Linux/ARM64 manifest
  `sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba`,
  Nix 2.35.3. Container `am6b-baseline`, 8 CPUs/14 GiB memory and memory+swap
  limit; not privileged. Volumes `am6b-build-work` at `/workspace` and
  `am6b-build-nix` at `/nix`. No Docker socket mounted into container.
- Existing `flake.lock`: nixpkgs
  `ca1659429c950a11a565b5764e37a1b704e17ec8`; native aarch64-linux GCC 16.2.0,
  binutils 2.46, Make 4.4.1, Python 3.14.7. No unnecessary cross-architecture
  compiler. Host inspection shell unchanged; Linux-only `#kernel` added.
  Nix wrapper hardening disabled because kernel Kbuild supplies its own flags.

## Reproduction

VM creation/start requires approval on each new target. These commands describe
this approved instance, not permission to change an existing VM. Stop on name
collisions or bounds drift; do not overwrite, reset, prune or delete to recover.
Keep host free space above 40 GiB and host transfer/evidence below 10 GiB.

```sh
colima start am6b-build --arch aarch64 --vm-type vz --cpus 8 --memory 16 \
  --disk 60 --root-disk 20 --runtime docker --mount none --activate=false \
  --ssh-agent=false --ssh-config=false --vz-rosetta=false --binfmt=false \
  --kubernetes=false --network-address=false --network-mode shared \
  --port-forwarder none --template=false --downloader curl
```

Before creating runtime objects, verify profile resources, Linux/ARM64 image
architecture, empty named container/volume namespace, unchanged default Docker
context and no `virtiofs`/`9p` mounts in guest. Always use explicit context:

```sh
docker --context colima-am6b-build pull \
  nixos/nix@sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba
docker --context colima-am6b-build volume create am6b-build-work
docker --context colima-am6b-build volume create am6b-build-nix
docker --context colima-am6b-build run -d --name am6b-baseline \
  --hostname am6b-build --cpus 8 --memory 14g --memory-swap 14g \
  --security-opt no-new-privileges \
  --mount type=volume,src=am6b-build-work,dst=/workspace \
  --mount type=volume,src=am6b-build-nix,dst=/nix \
  nixos/nix@sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba \
  sleep infinity
mkdir -p .pi/build/ocs.3
git -C linux bundle create ../.pi/build/ocs.3/linux.bundle HEAD
git -C linux bundle verify ../.pi/build/ocs.3/linux.bundle
docker --context colima-am6b-build cp .pi/build/ocs.3/linux.bundle \
  am6b-baseline:/workspace/linux.bundle
docker --context colima-am6b-build exec am6b-baseline \
  git clone /workspace/linux.bundle /workspace/linux
```

Verify pinned HEAD, no sparse paths, all 94,856 tracked paths, clean status,
complete-history mode and connectivity. Test distinct `case-probe`/`CASE-PROBE`
contents on volume before checkout. Bundle SHA-256 in this run:
`0e97c4263ddb9218c661a06c4252e0025c6fd76707e2ec79c3f182332d553d88`.
The bundle byte hash need not survive repacking; pinned commit/tree must match.
Never disable sparse checkout on the macOS source volume.

```sh
docker --context colima-am6b-build exec am6b-baseline mkdir /workspace/project
for file in flake.nix flake.lock; do
  docker --context colima-am6b-build cp "$file" am6b-baseline:/workspace/project/
done
docker --context colima-am6b-build cp scripts/build-baseline.sh \
  am6b-baseline:/workspace/project/build-baseline.sh
# Run separately for build-1 and build-2, with a new output directory each time.
docker --context colima-am6b-build exec am6b-baseline \
  nix --extra-experimental-features 'nix-command flakes' \
  develop path:/workspace/project#kernel --command \
  bash /workspace/project/build-baseline.sh /workspace/linux /workspace/build-1
```

Script runs upstream ARM64 `defconfig` then
`make -j8 Image modules amlogic/meson-g12b-ugoos-am6.dtb` with `O=` outside
source. No intentional Kconfig delta. It retains resolved `.config`, asserts
config unchanged by compilation, and records versions/logs and SHA-256 of
Image, DTB, config and every `.ko`. Defconfig includes debug info and modules;
module signing and Rust are not selected. This broad config is not an optimized
board config or firmware/rootfs package.

Reproduction inputs: commit timestamp `1786915946`, UTC/C locale,
`KBUILD_BUILD_USER=builder`, `KBUILD_BUILD_HOST=am6b-build`,
`KBUILD_BUILD_VERSION=1`. C and assembler debug prefix maps normalize source/output paths.
Independent builds use the same source and pinned toolchain but separate output
directories; comparing manifests is stronger than a no-op incremental rebuild,
not proof of independent supply-chain reproduction.

```sh
# After both builds succeed:
docker --context colima-am6b-build exec am6b-baseline \
  nix --extra-experimental-features 'nix-command flakes' \
  develop path:/workspace/project#kernel --command \
  cmp /workspace/build-1/artifacts.sha256 /workspace/build-2/artifacts.sha256
bash tests/test-build-baseline.sh
bash -n scripts/build-baseline.sh
```

## DT-schema packaging repair and checks

Pinned `python3Packages.dtschema` 2026.09 initially failed Nix's
`pythonRuntimeDepsCheckHook` with `pylibfdt not installed`. The dtc 1.8.1
Meson package installed its native Python module but omitted distribution
metadata. `flake.nix` adds matching `pylibfdt` metadata to that existing package;
no source/version/lock change and no disabled validation hooks. The original
package fails `tests/check-dtschema.py` with `PackageNotFoundError`; repaired
shell passes. DT-schema's own dependency/import checks and 16 tests pass.

Compiler-only shell launched the two clean builds while this was diagnosed.
Schema-enabled copy lives at `/workspace/schema-project`; same compiler and
source pin. Separate `/workspace/schema-build` holds schema outputs. Commands
inside final Linux shell:

```sh
python3 tests/check-dtschema.py
make -C /workspace/linux O=/workspace/schema-build ARCH=arm64 defconfig
make -C /workspace/linux O=/workspace/schema-build ARCH=arm64 -j2 \
  DT_SCHEMA_FILES=amlogic dt_binding_check
make -C /workspace/linux O=/workspace/schema-build ARCH=arm64 -j2 \
  CHECK_DTBS=1 amlogic/meson-g12b-ugoos-am6.dtb
dt-validate -m -u /workspace/linux/Documentation/devicetree/bindings \
  -p /workspace/schema-build/Documentation/devicetree/bindings/processed-schema.json \
  /workspace/schema-build/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dtb
```

Amlogic binding checks (schema, YAML lint, style, examples) and target DTB check
completed. All three binding-check stamps exist. Direct `dt-validate` exited 0
with empty output; checked DTB SHA-256 equals build artifact. No schema warnings
observed in captured log. Kbuild can swallow checker errors, so make exit alone
was not used as proof. These are unmodified-baseline checks, not a port regression
comparison or validation of the actual AM6B+ unit.

## Evidence and status

Both full builds succeeded: Image, target DTB and **1,654 modules**;
release string `7.2.0-g8d3ae59288f1` (bundle retained HEAD, not release tags).
No `warning:` or `error:` diagnostics in either build or final recheck log.
Config unchanged from generated defconfig; no intentional config delta.

Initial manifests differed in Image and five assembly-heavy modules. DWARF in
`lib/crypto/arm64/sha3-ce-core.o` exposed the unnormalized output directory.
Added assembler `--debug-prefix-map` through `KAFLAGS`, then rebuilt affected
targets in **both** independent output trees under final schema-enabled shell.
All **1,657** final config/artifact hashes match byte-for-byte. This is two clean
initial builds followed by incremental assembler-flag correction in both trees,
not a claim of two fresh builds after the final flag fix. Final script applies
both maps from the start. Exact correction commands are retained in
`.pi/build/ocs.3/recheck.sh` with `recheck-driver.log`.

Final SHA-256s:

| Artifact | SHA-256 |
| --- | --- |
| Image | `1d882194624f3737d210ba7dfafc6e505ef94b0a1e5faecd1d808ec4d855184a` |
| meson-g12b-ugoos-am6.dtb | `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c` |
| .config | `6a1ac7e2235dca4be1e763ad89165a3334e4c82481d5e2ff00f75a1a059eb502` |
| Full final manifest | `3a7c7bd7820388f761d9c11dfb7b3ccba87e9ab9cdd0093b44c2252b396bf464` |
| Final artifact archive | `78723e1036b1cb59f78c5caea448bd38564158dff8cd9ea35cfbeecad98c504a` |

Raw private evidence: `.pi/build/ocs.3/` (ignored), about 3.5 GiB including full
source bundle. Final archive `baseline-artifacts-final.tar.gz` contains Image,
DTB, all modules, config, manifests and logs; all 1,657 contained artifact/config
hashes were independently verified while streaming archive without extraction.
`artifacts-final-1.sha256` and `artifacts-final-2.sha256` are matching final
manifests. Earlier `artifacts-1.sha256`, `artifacts-2.sha256` and
`baseline-artifacts.tar.gz` are retained **pre-fix evidence, not final outputs**.
VM-local final manifests use `artifacts-final.sha256`; fresh script runs use
`artifacts.sha256`. Output trees remain `/workspace/build-1` and
`/workspace/build-2`.

Guard tests cover usage, existing output, wrong source pin and nested output
(including symlink aliases). Peer review found nested-output issue; regression
failed before guard and passed after. Separate metadata review found no defects.
Scaffold checks and source invariants are included in closeout verification.

Startup initially failed at GitHub redirect resolution; curl downloader worked.
Docker host-side manifest lookup timed out; curl registry query resolved ARM64
manifest above, and dedicated guest daemon pulled pinned image successfully.
Read-only `agnt doctor --json` found only documented Beads-health and generic
missing-verification-tool warnings; no shell/global configuration was changed.

Rollback is stopping only dedicated container and VM, retaining all state:

```sh
docker --context colima-am6b-build stop am6b-baseline
colima stop am6b-build
```

Do not remove volumes, disks, cache, bundle or outputs without separate approval.
Original sparse inspection checkout, source pin, existing VMs and host default
Docker context remain unchanged. No boot/recovery/hardware verification.
