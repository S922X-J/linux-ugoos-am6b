# Linux sources and lineage

Bead: `linux-ugoos-am6b-6q7`. Sources checked 2026-10-14.

`linux/` pins an unmodified upstream release for inspection, not a supported
AM6B+ kernel or a final porting/build baseline. Parent repository owns tooling
and research; kernel code and its original license notices remain in the
submodule. No downstream hosting repository or porting branch is selected.

## Sources and immutable pins

| Role | Repository | Ref | Commit |
| --- | --- | --- | --- |
| Upstream / gitlink | `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git` | `v7.2` | `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |
| Vendor-derived comparison | `https://github.com/CoreELEC/linux-amlogic.git` | CoreELEC 21.2 recipe pin, on `amlogic-4.9-20` | `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f` |
| Build metadata (not a submodule) | `https://github.com/CoreELEC/CoreELEC.git` | `21.2-Omega` | `17216dc1e0f47843b8c3bd3d54222384b8daaf5b` |

`v7.2` was the latest final release tag observed on the upstream remote;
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

## Ancestry findings

`git merge-base --all v7.2 vendor/coreelec-21.2` returns exactly:

```text
69973b830859bc6529a7a0468ba0d80ee5117826  (upstream v4.9)
```

The vendor pin's Makefile identifies **4.9.269**. Its reachable history has
665,011 commits; upstream `v7.2` has 1,465,160. Both have the same four roots:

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
13 pairs collide after case-folding. Human-approved
[`linux-inspection.sparse`](linux-inspection.sparse) omits both members of each
pair: 26 paths, with all objects and history still present. This is an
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
upstream=https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git
vendor=https://github.com/CoreELEC/linux-amlogic.git
pin=8d3ae59288f1e7d58d76558a6ee96d533bc5019f
comparison=5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f

test ! -e linux/.git
git clone --no-checkout --origin upstream --branch v7.2 "$upstream" linux
test "$(git -C linux rev-parse 'v7.2^{commit}')" = "$pin"
git -C linux config core.sparseCheckout true
git -C linux config core.sparseCheckoutCone false
cp docs/linux-inspection.sparse linux/.git/info/sparse-checkout
git -C linux checkout --detach "$pin"
git submodule init linux
git submodule absorbgitdirs linux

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
on this host volume. Build environment selection remains separate work.

## Verification

From the parent root, run this Python 3 assert-based check after sparse setup.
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

pin = '8d3ae59288f1e7d58d76558a6ee96d533bc5019f'
comparison = '5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f'
assert git('rev-parse', 'HEAD') == git('rev-parse', 'v7.2^{commit}') == pin
entry = subprocess.check_output(['git', 'ls-files', '--stage', 'linux']).decode()
assert entry.split() == ['160000', pin, '0', 'linux'], entry
assert git('rev-parse', 'vendor/coreelec-21.2') == comparison
assert git('rev-parse', '--is-shallow-repository') == 'false'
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
git('merge-base', '--is-ancestor', pin, 'upstream/master')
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

No kernel build, boot, device writes, feature-parity tests, source-archive
checksum check or PGP signature verification was performed.
