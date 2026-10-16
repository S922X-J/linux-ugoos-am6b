# B-STABLE — latest-stable baseline

**Work:** `linux-ugoos-am6b-drd.9` · **Approval:** `linux-ugoos-am6b-cpl`
**Selection date:** 2026-10-16 · **Status:** offline builds/schema checks passed; no hardware acceptance

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md),
[approved execution plan](../../.pi/plans/2026-10-16-stable-baseline-design-plan.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/`.

## Scope, capabilities and unresolved safety

This package supplies an unmodified stable source baseline, ARM64 `defconfig`,
Image, all selected modules and `amlogic/meson-g12b-ugoos-am6.dtb`. No kernel
patch, driver/API change or intentional Kconfig delta is selected. Reuse upstream
implementation; compilation and schema validation are not hardware acceptance.
The broad defconfig is not a boot-approved board configuration or rootfs.

All 33 non-Dolby work keys remain required under the acceptance contract.
B-STABLE does not invent per-feature modes or declare vendor parity. Exact
board-specific capability/fixture/electrical inventories belong to the named
feature packets. Inherited USB GPIO-provider, SD polarity, memory/secure-loader,
regulator/OPP and thermal facts remain unresolved for boot; an unmodified DTB
passing schemas cannot settle them. `drd.10` (B-FACTS) and `drd.15` (P-ID), plus
the other recorded safe-board prerequisites, must review suitability before
`ocs.5`. No board access, probe, firmware load, service change or boot occurred.

## Immutable stack and source decision

| Input | Exact identity |
| --- | --- |
| Selected stable | v7.2.11, released 2026-10-15 |
| Commit | `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` |
| Annotated tag | `8316c24ec1b77dba19ba072ca4fe251b36dc65d3` |
| Tree | `f485a526dbd9650749eb6c88b10d725cca615da2` |
| Source | `https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git` |
| Ordered patch stack | Empty; unmodified upstream stable |
| Historical U | v7.2, `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |
| Toolchain input | Unchanged nixpkgs `ca1659429c950a11a565b5764e37a1b704e17ec8` in `flake.lock` |
| Bootstrap | Existing official nixos/nix Linux/ARM64 image `sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba` |
| Configuration | Upstream ARM64 defconfig; no intentional delta |
| Fixtures | Repository guard fixtures, upstream binding examples and target DTS; no media or firmware fixtures |

Official [release JSON](https://www.kernel.org/releases.json) and
[homepage](https://www.kernel.org/) both identified 7.2.11 as latest stable at
package start, with 7.3-rc7 separately marked mainline. HTTPS Git advertisement
and fetched objects agree on the tag/commit above. Torvalds' remote did not
advertise this stable tag; approval cpl therefore selects the official stable
URL for `.gitmodules`. Local `stable/linux-7.2.y` is retained alongside existing
`upstream`/`vendor` refs; no hosting repository or downstream branch was created.
The cgit HTML page returned an anti-bot challenge and is not source evidence.
PGP signer identity was not verified; no archive signature claim is made.

The stable commit descends from U, has 1,470,748 reachable commits and the same
four history roots and vendor v4.9 merge base documented in
[linux-sources.md](../linux-sources.md). Connectivity checks pass. All 26
case-collision exclusions are unchanged; the host remains sparse/inspection-only.
The guest full tree has 94,874 tracked files; all 73 proposed upstream paths in
the package map exist at this pin. AM6 DTS and W400 include are unchanged from U,
so previously identified board-safety gaps are not repaired by this refresh.
Historical U is never retargeted;
[its original build report](../baseline-build.md) retains reproduction details.

## Rights and effect ledger

- Kernel `COPYING`: `GPL-2.0 WITH Linux-syscall-note`; per-file licenses and
  upstream attribution remain intact. No imported vendor patch or new DCO claim.
- Existing Nix toolchain/bootstrap reused privately; no package/version/lock
  changes and no new redistribution made. Firmware/userspace licensing cannot
  be inferred from kernel licensing.
- No firmware acquired, renamed, packaged or loaded. No private calibration,
  credentials or unit identifiers required by this build.
- Existing dedicated Colima `am6b-build`: aarch64/VZ, 8 CPUs, 16 GiB RAM,
  60 GiB data plus 20 GiB root. Existing container `am6b-baseline`: 8 CPUs,
  14 GiB memory+swap, no privilege, host mounts, Docker socket or published ports.
  Only `am6b-build-work` and `am6b-build-nix` volumes reused.
- Default VM remains stopped; Docker context remains `desktop-linux`.
  No agent forwarding, SSH config changes, bridged network or deletion.
  New guest files are confined to `/workspace/drd.9`; old builds retained.
  Stop on target/resource drift, occupied new paths, insufficient guest space,
  host free below 40 GiB, evidence above 10 GiB or changes beyond approval.

## Files and focused checks

Changed: `.gitmodules`, `linux` gitlink, `scripts/build-baseline.sh`,
`tests/test-build-baseline.sh`, `docs/linux-sources.md`,
`docs/baseline-build.md`, `README.md` (current-summary correction), this report
and the execution plan.
`docs/linux-inspection.sparse`, `flake.nix` and `flake.lock` remain unchanged.
No public script interface change: still `SOURCE NEW_OUTPUT`.

Existing guard suite passed before edits. Added output-sentinel preservation,
symlink-parent nesting and explicit stable-pin regression. The updated test
failed before the one-line script pin change and passed afterward; log files
`guards-before.txt`, `guards-red.txt`, `guards-green.txt` preserve evidence.
Wrong-source rejection still happens before output creation. No new generic
build framework or unrelated safety refactor.

```sh
bash tests/test-build-baseline.sh
bash -n scripts/build-baseline.sh
```

## Build procedure and expectations

Approval cpl covers this run, not future VM starts. Verify the exact existing
VM/container/image/volume/resource identities first, without changing them.
Before checkout, distinct lower/upper case probes verified the guest volume.
Transfer a complete-history bundle containing only the selected release tag:

```sh
git -C linux bundle create /unused/path/linux.bundle refs/tags/v7.2.11
git -C linux bundle verify /unused/path/linux.bundle
# Copy bundle into approved guest namespace, then clone to a fresh directory.
git clone --branch v7.2.11 /workspace/drd.9/linux.bundle /workspace/drd.9/linux
```

Verify full checkout, clean source, expected SHA/file count, nonshallow mode and
connectivity. Copy unchanged `flake.nix`, `flake.lock`, current build script and
`tests/check-dtschema.py` into `/workspace/drd.9/project`. Run in the pinned shell:

```sh
nix --extra-experimental-features 'nix-command flakes' \
  develop path:/workspace/drd.9/project#kernel --command bash
python3 /workspace/drd.9/project/check-dtschema.py
bash /workspace/drd.9/project/build-baseline.sh /workspace/drd.9/linux /workspace/drd.9/build-1
bash /workspace/drd.9/project/build-baseline.sh /workspace/drd.9/linux /workspace/drd.9/build-2
cmp /workspace/drd.9/build-1/artifacts.sha256 /workspace/drd.9/build-2/artifacts.sha256
make -C /workspace/drd.9/linux O=/workspace/drd.9/schema-build ARCH=arm64 defconfig
make -C /workspace/drd.9/linux O=/workspace/drd.9/schema-build ARCH=arm64 -j2 \
  DT_SCHEMA_FILES=amlogic dt_binding_check
make -C /workspace/drd.9/linux O=/workspace/drd.9/schema-build ARCH=arm64 -j2 \
  CHECK_DTBS=1 amlogic/meson-g12b-ugoos-am6.dtb
dt-validate -m -u /workspace/drd.9/linux/Documentation/devicetree/bindings \
  -p /workspace/drd.9/schema-build/Documentation/devicetree/bindings/processed-schema.json \
  /workspace/drd.9/schema-build/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dtb
```

Expect two initially empty output trees, final C/assembler prefix maps from the
start, matching complete manifests, config unchanged by compilation, clean
source and binding/schema logs/stamps. Direct validation must be silent and the
checked DTB must match the build DTB; make exit alone is insufficient.
Reproducibility inputs: commit epoch `1792058408`, UTC/C locale, builder/am6b-build,
build version 1, source/output debug paths normalized to `/source` and `/build`.
Release tag is retained in this bundle, unlike the historical U HEAD-only bundle.
This compares clean builds under one toolchain, not independent supply chains.

## Actual build evidence and disposition

Both clean builds succeeded under the final unchanged shell and script, with
final C/assembler prefix maps from the start. No incremental repair was needed.
Release string is `7.2.11`: Image, target DTB and **1,655 modules**; all **1,658**
artifact/config hashes match. Each manifest was checked against its own output
tree. Both resolved configs remained unchanged by compilation; schema config
also matches. The final guest source remains clean.

Tool versions: GCC 16.2.0, binutils 2.46, Make 4.4.1, Python 3.14.7,
dtschema 2026.9 and pylibfdt 1.8.1. The existing metadata/native-module check
passes. Both build logs contain no `warning:` or `error:` diagnostics.
Amlogic binding checks ran schema, lint, style and examples; all three stamps
exist. Checked DTB matches build DTB. Direct `dt-validate` exited 0 with empty
output. Binding and target check logs show no schema warnings; make exit was
not treated as sufficient proof.

| Artifact/input | SHA-256 |
| --- | --- |
| Image | `1cd9d4fa25952974d32e3c3ee772796d7655cf8a2d84ab5ae7ff60c1580ab7ea` |
| Target DTB | `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c` |
| .config | `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |
| Complete matching manifest | `058b1c01c84346a1193c8ac72efdfe9c1f7d732c7e0afd2b6c412ac906c51c42` |
| Artifact archive | `1df3f8992a06e330852bbf9ea9a2e7844aae59ec5565037ed10562da2078cbb3` |
| Source bundle | `65ad8f854428f36bf80974eb7b6780b6bceff373712b1da9d20e867b5153718c` |
| flake.nix | `32e451c025fb3cee0802f06e3a2b9ae8fc4685e0e1fc7242aecc00a9b709ebf9` |
| flake.lock | `acf1076de9982c906fcf1a8c6ba2820d24615bff6bad89c27508b0036acee51e` |
| Build script | `a5c4cf9a80789ca257ca2449c9e016d33987fea4c6cd1a96b1adae68aff5b896` |

The DTB hash equals historical U's artifact; this is not renewed board-safety
proof. Config and module-count changes are outputs of stable's defconfig, not
a project configuration edit. Bundle/archive byte hashes are run evidence;
Git commit/tree identity remains authoritative across repacking.

Private `build-and-check.sh`, `driver.log`, `driver.exit`, `environment*.txt`,
`artifacts-{1,2}.sha256`, schema logs and `build-summary.txt` retain exact
commands/results. `baseline-artifacts.tar.gz` contains Image, DTB, all modules,
config, manifest and build-1 logs. Host streaming verification checked every
artifact/config hash without extracting; `verify-artifacts.py` and
`archive-check.txt` preserve the assertion procedure/result. Original outputs
remain under `/workspace/drd.9/{build-1,build-2,schema-build}`.

Source/tooling review returned no findings; private `source-review.json` and
`runtime:delegated-results/b408ab1f-4e1d-4da8-bab4-8e047ce3c5e3/child-0.json`
retain scope (that early review did not inspect then-pending build results).
Completed-evidence/README review also returned no findings: private
`evidence-review.json` and
`runtime:delegated-results/23cc08ac-20cf-4e93-a71d-3b8088154588/child-0.json`.
Both structured review outputs validate. Final project gates are captured in
private `final-checks.txt`: guard tests, script/envrc syntax, documented source
assertions/connectivity, archive verification, local links, Nix all-system
no-build evaluation, default-shell Git/rg smoke and staged/working diff checks.
No broad hardware or independent-toolchain reproduction claim is made.

Initial source-bundle operation exceeded a 120-second tool timeout. Its partial
`linux.bundle.lock` is retained, not used. A separate `linux-complete.bundle`
was created without that short timeout and verified before transfer. Early
inspection commands used incorrect Colima SSH profile syntax and a glob expanded
without root permissions; corrected read-only commands succeeded. `agnt doctor`
reported only documented Beads-health and generic missing-tool warnings.
No host-global configuration changed to repair these command errors.

After evidence capture or failure, stop only the dedicated container and VM:

```sh
docker --context colima-am6b-build stop am6b-baseline
colima stop am6b-build
```

Both dedicated container and VM were stopped after verified evidence capture;
all state retained. Default VM stayed stopped; Docker context stayed
`desktop-linux`. Final host evidence uses about 5.3 GiB (including the unused
partial bundle), host free space about 75 GiB, guest data free about 24 GiB.
No disk resize or cleanup occurred.

Retain disks, volumes, source, outputs and evidence. B-STABLE does not close
B-FACTS, P-ID, security audit B-MAINT (`drd.13`), boot `ocs.5` or any runtime
validation. No extra driver/API/build children are selected for this unmodified
baseline; newly discovered gaps must be split before implementation.
