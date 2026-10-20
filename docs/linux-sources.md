# Linux sources and lineage

Initial lineage: `linux-ugoos-am6b-6q7` (2026-10-14).
Stable refresh: `linux-ugoos-am6b-drd.9` (2026-10-16), approval `linux-ugoos-am6b-cpl`.

`linux/` pins unmodified official stable Linux. It is not a supported AM6B+
kernel or a boot-approved candidate. Parent repository owns tooling, research and
an explicitly selected [downstream patch series](#downstream-patch-series).
Kernel base and original license notices remain in the submodule; apply patches
only to a reviewed working/build copy. No downstream hosting repository or
porting branch is selected, and gitlink remains official S. Baseline evidence
belongs in [B-STABLE](work-packages/B-STABLE.md); patched candidate evidence in
[P-ID](work-packages/P-ID.md) and the [PWM checkpoint](work-packages/P-POWER.md#pwm-clock-error-software-checkpoint).

## Sources and immutable pins

| Role | Repository | Ref | Commit |
| --- | --- | --- | --- |
| Stable / current gitlink | `https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git` | `v7.2.11` | `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` |
| Historical U | `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git` | `v7.2` | `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |
| Vendor-derived comparison | `https://github.com/CoreELEC/linux-amlogic.git` | CoreELEC 21.2 recipe pin, on `amlogic-4.9-20` | `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f` |
| Build metadata (not a submodule) | `https://github.com/CoreELEC/CoreELEC.git` | `21.2-Omega` | `17216dc1e0f47843b8c3bd3d54222384b8daaf5b` |

At package start on 2026-10-16, the official [release feed](https://www.kernel.org/releases.json)
and [homepage](https://www.kernel.org/) identified **7.2.11**, released 2026-10-15,
as latest stable. Its annotated tag object is
`8316c24ec1b77dba19ba072ca4fe251b36dc65d3`; the stable remote advertises the
peeled commit above and `linux-7.2.y` at the same SHA. Torvalds' remote did not
advertise this tag. Approval cpl selects the official stable URL for `.gitmodules`
and a local `stable` remote; existing `upstream`/`vendor` refs remain intact.
HTTPS advertisement and fetched objects were checked, not PGP signer identity.
No automatic floating or downstream publishing is implied.

Historical finding: `v7.2` was the latest final release tag observed on the upstream remote;
`v7.3-rc7` was also available. The annotated `v7.2` tag object is
`237a1c39e8dfd3e1c6f1f023eea37a48ec04cc63`. HTTPS remote advertisement and
fetched objects were checked; PGP signer identity was **not** verified.
This pin is not a promise of current stable-series security fixes.

The observed vendor branch tip was
`50c8e8154c5aba3c7cd8438d04dd5fdd51733e41`. It descends from the release
comparison pin; it is not substituted for that pin. Only the relevant vendor
4.9 branch and its complete reachable history are fetched, not unrelated
CoreELEC 5.x branches. Upstream branches use `upstream/*`; vendor refs use
`vendor/*`. Vendor tags are not imported into upstream's tag namespace.
`vendor/coreelec-21.2` anchors the comparison pin independently of future
branch movement. No local kernel commits were created; the initial clone's
unused local `master` branch may exist, but HEAD stays detached at the gitlink.

### Board-to-source evidence

- [CoreELEC Ugoos wiki](https://wiki.coreelec.org/coreelec:ugoos) maps
  **Ugoos AM6B Plus, 4G** to `g12b_s922x_ugoos_am6b.dtb`, S922X,
  **Amlogic-ng**. This is a mutable documentation page, not hardware evidence.
- [Pinned Amlogic-ng options](https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/options)
  select `LINUX="amlogic-4.9"`, external drivers and firmware.
- [Pinned kernel recipe](https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/packages/linux/package.mk)
  gives the source SHA and branch above. Its archive SHA-256 is
  `8c2d871078fb5d1c53777e46b79ccf44ebaac868fbb28d3138696a7d9132c98c`
  (recipe value only; archive not downloaded or independently hashed).
- [Pinned DTB packaging](https://raw.githubusercontent.com/CoreELEC/CoreELEC/17216dc1e0f47843b8c3bd3d54222384b8daaf5b/projects/Amlogic-ce/devices/Amlogic-ng/bootloader/dtb.conf)
  combines the AM6B 2G/4G and revision-A variants into that DTB name.
- At the vendor pin, `arch/arm64/boot/dts/amlogic/g12b_s922x_ugoos_am6b_2g.dts`
  declares `model = "UGOOS AM6B"`, inherits the AM6 DTS and selects ES8388
  audio. Its `_4g.dts` sibling inherits it and changes memory/DT identification.
  Upstream has `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts`;
  existence alone does not prove AM6B+ feature parity.

CoreELEC is an authoritative publisher of **its downstream tree**, not proof
of a manufacturer-published Ugoos stock-firmware source release. That source
correspondence, exact board revision/SoC suffix, proprietary components, and
license completeness remain unverified. CoreELEC's recipe also applies patches
and adds configuration, modules and firmware outside this kernel repository;
the pin alone does not reproduce its shipped image.

## Downstream patch series

Decision `linux-ugoos-am6b-140` selects portable patches against official S rather
than an unreachable local kernel commit or a new remote. Ordered list:
[`patches/linux/series`](../patches/linux/series):

1. [`0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch`](../patches/linux/0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch),
   SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d`.
2. [`0002-pwm-meson-propagate-clock-errors.patch`](../patches/linux/0002-pwm-meson-propagate-clock-errors.patch),
   SHA-256 `3c9f2f7e777c1828a04728e0f287dcde01119bd73a262460e6c3b77cc81431a7`.

Base is exactly S `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; no automatic
application, floating base or change to `.gitmodules`/gitlink.

Patch 1 adds independent `meson-g12b-ugoos-am6b-plus.dts`, binding enum and DTB
target. It is byte-identical to the patch used for two matching checked builds;
AM6/W400 device trees remain unchanged. Patch 2 propagates Meson PWM clock-setting
errors before register writes, with native regression evidence and an exact-series
incremental production build under approval `linux-ugoos-am6b-0je`.
[Evidence](work-packages/P-POWER.md#pwm-clock-error-software-checkpoint) distinguishes
PWM module changes from the Image change caused by restoring pure S thermal code.
No private thermal/HDMI correction or test hook is in this series.
**Not boot-ready:** no established RAM/loader contract or passive cooling;
unverified peripherals/DVFS remain isolated. Build success does not qualify rails.

In an approved case-sensitive full S checkout and pinned Linux kernel shell,
with source/output/patch paths explicitly resolved and output initially absent:

```sh
# SRC: clean full S working copy; OUT: new output outside SRC.
# PROJECT: absolute path to this repository. Stop on any command failure.
set -e
while IFS= read -r entry; do
  PATCH="$PROJECT/patches/linux/$entry"
  git -C "$SRC" apply --check --whitespace=error-all "$PATCH"
  patch --batch --fuzz=0 --dry-run -d "$SRC" -p1 < "$PATCH"
  patch --batch --fuzz=0 -d "$SRC" -p1 < "$PATCH"
done < "$PROJECT/patches/linux/series"
make -C "$SRC" O="$OUT" ARCH=arm64 defconfig
# Build environment/reproducibility settings and authority must be supplied separately.
make -C "$SRC" O="$OUT" ARCH=arm64 -j8 Image modules \
  amlogic/meson-g12b-ugoos-am6b-plus.dtb amlogic/meson-g12b-ugoos-am6.dtb
make -C "$SRC" O="$OUT" ARCH=arm64 -j2 \
  DT_SCHEMA_FILES=arm/amlogic.yaml dt_binding_check
make -C "$SRC" O="$OUT" ARCH=arm64 -j2 CHECK_DTBS=1 \
  DT_SCHEMA_FILES=arm/amlogic.yaml amlogic/meson-g12b-ugoos-am6b-plus.dtb
python3 "$PROJECT/tests/test-am6b-dts.py" \
  "$OUT/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb" "$SRC"
dt-validate -m -s "$OUT/Documentation/devicetree/bindings/processed-schema.json" \
  "$OUT/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb"
```

Patch framing contains space-only context lines and a leading context space
before kernel tabs. `.gitattributes` exempts only patch artifacts from those two
format warnings. Approval `linux-ugoos-am6b-13r` added the indentation exemption;
a malformed added-source negative control still fails strict Git validation. The strict
`git apply --check` above still checks added source whitespace without applying
anything or changing an index/ref.

Stop on pin/hash mismatch, existing modifications, occupied output or patch
failure; do not force/reverse/reset to recover. Verify direct validation is
silent and inspect make diagnostics, not exit status alone. Repeat with a second
initially absent output against the same unchanged patched source; compare
artifact/config manifests. P-ID's actual two-output evidence and original AM6
regression hash cover the board-only patch, not two clean builds of the expanded
series. The PWM checkpoint supplies affected incremental validation only.
These commands do not authorize VM startup or board boot. `scripts/build-baseline.sh` deliberately
continues to require clean official S and original AM6 target; do not use it on
a patched source or silently change historical baseline semantics.

`tests/test-am6b-dts.py` without arguments checks the current `linux/` working
copy only after applying the patch; a fresh unpatched inspection checkout is
expected to fail its candidate-presence assertion. Compiled checks require the
explicit artifact and patched full source arguments shown above.

## Ancestry findings

`git merge-base --all v7.2 vendor/coreelec-21.2` returns exactly:

```text
69973b830859bc6529a7a0468ba0d80ee5117826  (upstream v4.9)
```

The vendor pin's Makefile identifies **4.9.269**. Its reachable history has
665,011 commits; historical `v7.2` has 1,465,160. Stable `v7.2.11` has
1,470,748 commits, descends from U and retains the same vendor merge base.
All three have the same four roots:

| Root | Commit subject |
| --- | --- |
| `1da177e4c3f41524e886b7f1b8a0c1fc7321cac2` | Linux-2.6.12-rc2 |
| `be0e5c097fc206b863ce9fe6b3cfd6974b0110f4` | Btrfs: Initial checkin, basic working tree code |
| `cd26f1bd6bf3c73cc5afe848677b430ab342a909` | greybus: Initial commit |
| `a101ad945113be3d7f283a181810d76897f0a0d6` | Share upstreaming patches |

These are retained merged histories, not evidence of a shallow clone or an
unrelated vendor snapshot. Shared ancestry makes Git comparisons possible;
it does not establish that every vendor change is individually attributable
or that rebasing is the right porting strategy. Pre-2005 Linux history,
unpublished vendor development, and any earlier squashed imports are not
reconstructed. No grafts, replace refs, synthetic parents or history rewrites.

## Reproduce the inspection checkout

**Case-insensitive filesystems cannot hold the full Linux tree.** At this pin,
13 pairs collide after case-folding. The collision set was rechecked on v7.2.11 and is unchanged. Human-approved
[`linux-inspection.sparse`](linux-inspection.sparse) omits both members of each
pair: 26 paths out of 94,874 tracked files, with all objects and history still present. This is an
**inspection-only working tree, not a build tree**. Recheck collisions before
changing revisions, including switching to vendor history. Read omitted or
vendor files with `git -C linux show <revision>:<path>` instead.

From a fresh parent checkout with no `linux/` clone, run the following in Bash
at the repository root. Do **not** use `clone --recurse-submodules` or ordinary
`submodule update --init` on a case-insensitive filesystem: those attempt a
full checkout before sparse patterns exist. No shallow or partial clone flags.
Budget roughly 6 GiB for this source setup, plus transient fetch space.

```bash
set -e
stable=https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git
upstream=https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git
vendor=https://github.com/CoreELEC/linux-amlogic.git
pin=a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea
comparison=5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f

test ! -e linux/.git
git clone --no-checkout --origin stable --single-branch --branch linux-7.2.y \
  --no-tags "$stable" linux
git -C linux fetch --no-tags stable refs/tags/v7.2.11:refs/tags/v7.2.11
test "$(git -C linux rev-parse 'v7.2.11^{commit}')" = "$pin"
git -C linux config core.sparseCheckout true
git -C linux config core.sparseCheckoutCone false
cp docs/linux-inspection.sparse linux/.git/info/sparse-checkout
git -C linux checkout --detach "$pin"
git submodule init linux
git submodule absorbgitdirs linux

git -C linux remote add -t master upstream "$upstream"
git -C linux config remote.upstream.tagOpt --no-tags
git -C linux fetch --no-tags upstream \
  refs/heads/master:refs/remotes/upstream/master refs/tags/v7.2:refs/tags/v7.2

git -C linux remote add -t amlogic-4.9-20 vendor "$vendor"
git -C linux config remote.vendor.tagOpt --no-tags
git -C linux fetch --no-tags vendor
git -C linux fetch --no-tags vendor \
  "$comparison:refs/remotes/vendor/coreelec-21.2"
git -C linux merge-base --is-ancestor "$comparison" vendor/amlogic-4.9-20
```

These are first-time setup commands, not an overwrite/repair script. Stop on
failure, existing checkout/configuration, changed tag or missing remote pin;
do not force, reset or discard local work. The gitlink and `.gitmodules`
reproduce only the upstream commit/URL, not these extra remotes, refs or sparse
settings. The example creates no local porting branches and does not push.

On a **verified case-sensitive** filesystem, a clean checkout can use
`git -C linux sparse-checkout disable` to materialize all files. Do not run it
on this host volume. Build environment startup needs its own bounded approval; B-STABLE records this run.

## Verification

From the parent root, run this Python 3 assert-based check after sparse setup,
**before applying downstream patches**. A patched working copy is intentionally
not clean; use the candidate checks above instead.
It verifies the pin, parent gitlink, independent refs, complete-history mode,
exact collision exclusions, sparse index flags and clean submodule. Python is
an optional host verification tool, not an added Nix dependency.

```bash
python3 - <<'PY'
import collections
import pathlib
import subprocess

def git(*args):
    return subprocess.check_output(['git', '-C', 'linux', *args]).decode().strip()

pin = 'a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea'
historical = '8d3ae59288f1e7d58d76558a6ee96d533bc5019f'
comparison = '5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f'
assert git('rev-parse', 'HEAD') == git('rev-parse', 'v7.2.11^{commit}') == pin
assert git('rev-parse', 'v7.2.11') == '8316c24ec1b77dba19ba072ca4fe251b36dc65d3'
assert git('rev-parse', 'v7.2^{commit}') == historical
entry = subprocess.check_output(['git', 'ls-files', '--stage', 'linux']).decode()
assert entry.split() == ['160000', pin, '0', 'linux'], entry
assert git('rev-parse', 'vendor/coreelec-21.2') == comparison
assert git('rev-parse', '--is-shallow-repository') == 'false'
assert git('config', '--get', 'remote.stable.url') == (
    'https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git')
assert subprocess.check_output([
    'git', 'config', '-f', '.gitmodules', '--get', 'submodule.linux.url'
]).decode().strip() == git('config', '--get', 'remote.stable.url')
assert git('config', '--get', 'remote.upstream.url') == (
    'https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git')
assert git('config', '--get', 'remote.vendor.url') == (
    'https://github.com/CoreELEC/linux-amlogic.git')
config = git('config', '--list').lower()
assert 'promisor=true' not in config and 'partialclone' not in config
assert not git('replace', '-l')
for name in ('info/grafts', 'objects/info/alternates', 'shallow'):
    assert not pathlib.Path(git('rev-parse', '--git-path', name)).exists(), name
assert git('merge-base', '--all', pin, comparison) == (
    '69973b830859bc6529a7a0468ba0d80ee5117826')
git('merge-base', '--is-ancestor', comparison, 'vendor/amlogic-4.9-20')
git('merge-base', '--is-ancestor', historical, pin)
git('merge-base', '--is-ancestor', historical, 'upstream/master')
git('merge-base', '--is-ancestor', pin, 'stable/linux-7.2.y')
paths = git('ls-tree', '-rz', '--name-only', pin).split('\0')
folded = collections.defaultdict(set)
for path in filter(None, paths):
    parts = path.split('/')
    for n in range(1, len(parts) + 1):
        prefix = '/'.join(parts[:n])
        folded[prefix.casefold()].add(prefix)
collisions = {p for group in folded.values() if len(group) > 1 for p in group}
patterns = pathlib.Path('docs/linux-inspection.sparse').read_text().splitlines()
assert patterns[0] == '/*' and all(p.startswith('!/') for p in patterns[1:])
excluded = {p[2:] for p in patterns[1:]}
assert len(excluded) == 26 and excluded == collisions
skipped = {p[2:] for p in git('ls-files', '-t', '-z').split('\0') if p.startswith('S ')}
assert skipped == excluded
assert all(not (pathlib.Path('linux') / p).exists() for p in excluded)
assert not git('status', '--porcelain=v1', '--untracked-files=all')
print('PASS: pinned sources, ancestry, full-history mode, 26 sparse exclusions, clean tree')
PY

git -C linux fsck --connectivity-only --no-dangling
git submodule status
git diff --check
git diff --cached --check
```

Initial `git fsck --full --no-dangling` completed with exit 0. It reported ten
historical upstream tag `missingTaggerEntry` warnings, retained unchanged;
no missing/corrupt objects were reported. Connectivity checks are a faster
repeat gate, not a replacement for the initial full object check.

Initial lineage work performed no kernel build. Historical U build evidence is
[baseline-build.md](baseline-build.md); refreshed build status is [B-STABLE](work-packages/B-STABLE.md).
Neither source inspection nor compilation proves bootability or feature parity.
No board access, source-archive checksum check or PGP identity verification is
claimed by this source refresh.
