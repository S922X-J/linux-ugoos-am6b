# B-MAINT — security maintenance and first-release audit

**Work:** `linux-ugoos-am6b-drd.13` · **Review:** 2026-10-16 UTC
**Owner:** Steve Hay · **Disposition:** wontfix — premature audit scheduling

Contract: [acceptance](../non-dolby-acceptance.md),
[packet rules](../non-dolby-work-packages.md),
[source provenance](../linux-sources.md), [B-STABLE](B-STABLE.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.13/B-MAINT/`.

## Superseding human decision

User directed: “this is a wontfix. we need to do the work before we do security
audits like this.” This supersedes the initial audit's scheduling and blocking
work below. Close `linux-ugoos-am6b-drd.13`,
`linux-ugoos-am6b-maint-20261023` and `linux-ugoos-am6b-maint-20261116` as
**wontfix — premature sequencing**, not as passed security audits. Their dates,
recurrence assignments and unresolved-audit blockers are cancelled.

Implement and assemble the candidate first. B-REG/final acceptance retain their
release-stage security requirements; establish the candidate audit and applicable
maintenance schedule then. No replacement pre-implementation audit task is created.
This decision neither declares the current baseline secure nor waives security
review before a supported release. Existing feature, rights and effect gates stay.

The remainder is the historical 2026-10-16 partial review. References to blocked
status, active due dates and successor obligations describe that superseded state,
not current work instructions. Retained evidence is not release clearance.

## Historical result and boundary

The pinned baseline is still latest stable at this review. Three high/critical
Linux CNA advisories have fixes in its source, with final-source guards checked.
All 1,658 retained B-STABLE artifact/config hashes were freshly verified.
**This does not establish a vulnerability-free or releasable AM6B+ stack.**

No supported release candidate is frozen: runtime firmware, boot firmware,
rootfs/userspace, service exposure and final board configuration remain unresolved.
Complete advisory coverage and build-dependency applicability are also incomplete.
Consequently, `drd.13` remains blocked; its first-audit acceptance is not met.
The gate “no known exploitable unmitigated vulnerability on release candidate”
is **not verified**, not vacuously passed because nothing has been released.

All 33 non-Dolby work keys remain required. Missing identities, rights, fixtures,
physical facts or security evidence block acceptance, never reduce parity scope.
No kernel/config/gitlink/toolchain edit, new kernel/schema build, firmware
acquisition/load, board access/probe, service change, VM start, exploit execution,
deployment or push occurred. Public advisory retrieval is not board access.
No unattended updater or monitoring service was installed.

## Latest-stable and EOL review

Fresh official [release JSON](https://www.kernel.org/releases.json) identifies
**7.2.11**, released **2026-10-15**, as `latest_stable`, with `iseol: false`.
The [homepage](https://www.kernel.org/) raw capture agrees; 7.3-rc7 is mainline,
not the selected stable release. Fresh stable Git advertisement matches:

| Item | Identity |
| --- | --- |
| Maintained branch at review | `linux-7.2.y` |
| Selected tag / commit S | `v7.2.11` / `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` |
| Annotated tag / tree | `8316c24ec1b77dba19ba072ca4fe251b36dc65d3` / `f485a526dbd9650749eb6c88b10d725cca615da2` |
| Ordered project patches | Empty; unmodified stable source |
| Historical U, unchanged | `8d3ae59288f1e7d58d76558a6ee96d533bc5019f` |

The official [release policy](https://www.kernel.org/category/releases.html)
describes ordinary stable maintenance until the next mainline release unless
selected for long-term maintenance. Its projected-EOL table lists longterm
branches, not a promised 7.2.y EOL date. **No exact 7.2.y EOL date is established
here.** `iseol: false` is a dated observation, not a guarantee until next month.
HTTPS advertisements/object identity were checked; PGP signer identity was not.

Owner must recheck release/EOL announcements and before each update or release,
not wait for the monthly review. Before EOL, migrate to maintained latest stable
with required qualification, or explicitly stop support. This project currently
declares no supported release. If migration cannot be qualified in time, keep
support stopped; never extend support by inference. LTS substitution requires
human decision. A newly selected baseline must verify latest stable anew and
retain immutable prior reproduction evidence.

## Component, rights and exposure inventory

This is an exact **known/unknown ledger**, not a completed supported-stack manifest.
Kernel version alone does not identify the shipped system or attack surface.

| Boundary | Known identity / evidence | Outstanding release evidence |
| --- | --- | --- |
| Kernel source and modules | S above; empty patch stack; B-STABLE Image plus 1,655 modules | Final board/config/patch selection and affected hardware qualification; source reachability before gitlink change |
| Baseline config | ARM64 defconfig SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` | Runtime module/autoload, privileges, namespaces, networking and device access; broad defconfig is not hardened product policy |
| Image / DTB | Image `1cd9d4fa25952974d32e3c3ee772796d7655cf8a2d84ab5ae7ff60c1580ab7ea`; AM6 DTB `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c` | DTB is not boot-approved; electrical/memory/loader facts stay with B-FACTS/P-ID and existing gates |
| Build manifest | `058b1c01c84346a1193c8ac72efdfe9c1f7d732c7e0afd2b6c412ac906c51c42`; all 1,658 hashes rechecked | Final candidate build/schema evidence cannot reuse incompatible baseline artifacts |
| Nix toolchain source | nixpkgs `ca1659429c950a11a565b5764e37a1b704e17ec8`; lock SHA-256 `acf1076de9982c906fcf1a8c6ba2820d24615bff6bad89c27508b0036acee51e` | Complete realized transitive build/bootstrap closure, package source patches/licenses and advisory dispositions |
| Build shell | `flake.nix` SHA-256 `32e451c025fb3cee0802f06e3a2b9ae8fc4685e0e1fc7242aecc00a9b709ebf9`; build script `a5c4cf9a80789ca257ca2449c9e016d33987fea4c6cd1a96b1adae68aff5b896` | Evaluation is not a new build or proof of all installed tools |
| Bootstrap/build host | Retained B-STABLE nixos/nix image digest `sha256:16aaa9cad8d32a669c4c515fde477c9da0a473ddd545bac024597f8704ae24ba`; dedicated VM/container stopped in that report | Guest kernel/Nix/runtime security inventory not audited here; no current VM observation or inherited startup permission |
| Radio payloads | R-WIFI/R-BT require exact BCM43752 `.bin`/board `.txt`/`.clm_blob` and controller-qualified HCD | Payload hashes, source/ABI, permitted use/redistribution, private calibration and matching userspace not selected for release |
| Media payloads | M-DECODE/M-HEVC/M-LEGACY/M-ENC/M-DI own per-codec/engine firmware contracts | Complete supported payload inventory, hashes, rights and advisory sources unresolved; filename/recipe is not license or ABI proof |
| Boot/secure firmware | No release-qualified U-Boot/BL2/BL30/BL31/BL32/BL33 or secure-monitor manifest in recovered baseline | Exact installed/release identity, supported updates, rights, security advisories and loader effects; no BL301 injection or replacement inferred |
| Runtime userspace | No rootfs/distribution or complete runtime package manifest selected by B-STABLE | libc/init/network services, BlueZ, Mesa/compositor, players/codec libraries, ALSA/IEC61937, libCEC and applicable dependencies need exact versions/source/patch/hash/license/config |
| Test fixtures | Repository guard fixtures, source/config snapshots, upstream schema/build artifacts | No security PoC executed; legal media and physical safety/clock/electrical fixtures remain with feature packages |

Retained build logs identify GCC **16.2.0**, binutils **2.46**, Make **4.4.1**,
Python **3.14.7**, dtschema **2026.9** and pylibfdt **1.8.1**. Fresh no-build
`aarch64-linux.kernel` evaluation resolves shell derivation
`/nix/store/0hm8va8gxkxyjsqa55x23hx9fx47xq7z-nix-shell.drv` and 31 direct input
store paths in private `toolchain-evaluation.json`. Additional evaluated input
versions include Bash 5.3p15, bc 1.08.2, bison 3.8.2, flex 2.6.4, Perl 5.42.3,
OpenSSL 3.5.8, elfutils 0.195, pkg-config 0.29.2, pahole 1.32, dtc 1.8.1,
yamllint 1.37.1, which 2.25, Git 2.55.0, coreutils 9.11, diffutils 3.12,
findutils 4.11.0, gawk 5.4.1, grep 3.12, sed 4.10, tar 1.35, xz 5.8.4,
zstd 1.5.7, cpio 2.15, rsync 3.5.0, kmod 31 and file 5.48. These are evaluated
inputs, not independent runtime observations or complete dependency closure.

Kernel per-file licenses and `GPL-2.0 WITH Linux-syscall-note` provenance remain
unchanged. Existing private build reuse conveys no blanket firmware/userspace
redistribution right. No payload copied or newly packaged. Credentials, unique
unit IDs and raw calibration remain private. Unknown inventory is not “none
required”; B-MAINT must collect final feature selections before completing audit.

## Advisory coverage and actual triage

The official [kernel CVE policy](https://docs.kernel.org/process/cve.html) makes
applicability the integrator's responsibility and recommends taking complete
stable releases rather than selecting CVE fixes alone. Assignment can follow
fixes; absence of a CVE or search hit is not absence of a security bug.

Evidence retrieved on 2026-10-16:

- Official release feed, full 7.2.11 changelog and branch/tag advertisement.
  The full changelog, not the initial 200,000-character excerpt, contains the
  critical checksum fix. Neither changelog is a complete vulnerability census.
- Three published **Linux CNA** records from the CVE Services API, listed below.
  Each supplied fix reference was checked against local source ancestry and
  surviving code. No CVSS score was inferred from a search snippet.
- Official CISA [KEV JSON](https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json),
  catalog `2026.10.15`, released `2026-10-15T17:00:11.2795Z`: **31** entries match
  `vendorProject=Linux`, `product=Kernel`, retained in `kev-linux.json`.
  **These 31 entries have not been individually triaged.** This filter is only
  a kernel prioritization list, not coverage of all components or advisories.
- Linux CVE announcement archive request returned a bot challenge. It supplies
  no advisory-coverage evidence. Individual CNA records succeeded through the
  official API; a complete timestamped CNA corpus remains outstanding.
- [Nixpkgs security tracker](https://tracker.security.nixos.org/) and
  [publisher advisories](https://github.com/NixOS/nixpkgs/security/advisories)
  were fetched. Landing pages do not establish package-level vulnerability
  clearance for the lock or full build closure. Firmware/userspace feeds cannot
  be selected confidently until component publishers and identities are known.

| Advisory and primary record | Applicability / evidence | Disposition at S |
| --- | --- | --- |
| [CVE-2026-99999](https://cveawg.mitre.org/api/cve/CVE-2026-99999), CNA CVSS 3.1 **9.3 Critical**, published 2026-10-15 | IPv4 checksum metadata validation; `CONFIG_INET=y`, `CONFIG_TUN=y`, `CONFIG_VIRTIO_NET=y`, `CONFIG_VETH=m`. Relevant code exists; do not dismiss as “board is not a VM.” Runtime TAP/guest/local-device exposure unresolved. CNA affected files include IPv4, bridge/netfilter and xfrm. | Stable fix `c3e33464746166264334641dc850a36eef7e6326` is ancestor of S. Helper and all five call sites retained. CNA marks 7.2.11 fixed. **Source-fixed**, not tested exploit resistance or assurance about forthcoming input-validation fixes. |
| [CVE-2026-23111](https://cveawg.mitre.org/api/cve/CVE-2026-23111), CNA **7.8 High** | nf_tables catchall-map activation UAF; `CONFIG_USER_NS=y`, but `CONFIG_NF_TABLES` unset in retained config. Do not transfer this exclusion to another config. | Fix `f41c5d151078c5348271ffaf8e7410d96f2d82f8` is ancestor; non-negated active-element skip persists in `net/netfilter/nf_tables_api.c`. **Source-fixed**, plus affected feature absent in this baseline config. |
| [CVE-2026-74580](https://cveawg.mitre.org/api/cve/CVE-2026-74580), CNA **8.8 High** | vhost vring metadata-cache invalidation; local vhost device/owner prerequisites described by CNA. `CONFIG_VHOST_NET` unset; that single flag does not prove every possible vhost consumer absent. | Fix `de845981da67a6b049080c87e605130b0c30adc5` is ancestor. Shared `vhost_vring_set_num_addr()` resets metadata after NUM/ADDR updates, before mutex unlock. **Source-fixed**; actual host/VM kernels are not audited by checking S. |

[Ubuntu's CVE-2026-99999 record](https://ubuntu.com/security/CVE-2026-99999)
labels its distribution priority **Medium** while displaying CVSS **9.3 Critical**.
This project retains the critical trigger, not the lower distribution priority.
Ubuntu package statuses do not classify this unmodified stable tree. The fix
explicitly says more complete input validation is forthcoming; follow-through
must recheck it. No mitigation such as disabling TAP, namespaces or modules was
applied, tested or assumed. None of the three checked source findings establishes
an unmitigated defect in S; the incomplete corpus prevents a general clean bill.

## Owned recurrence and blocking work

Audit start recorded at **2026-10-16T04:58:19Z**. This is a conservative deadline
anchor for discoveries in this review, not proof nobody knew earlier. Earlier
known awareness always controls. Owner **Steve Hay** is assigned on both Beads:

| Bead | Due UTC | Closure requirement |
| --- | --- | --- |
| `linux-ugoos-am6b-maint-20261023` | **2026-10-23T04:58:19Z** | Complete dated advisory coverage, all 31 KEV dispositions, build/component applicability and critical checksum follow-ons; bind evidence to candidate. No closure on unknowns or another blocker report. |
| `linux-ugoos-am6b-maint-20261116` | **2026-11-16T04:58:19Z** | Monthly stable/security/EOL review, outstanding issues and inventory changes; create next named, owned monthly successor before closing. |

The security follow-through directly blocks **`drd.13`, B-REG `drd.14`, and final
`drd.7`**. Original `drd.13 -> drd.14/drd.7` blocking relationships remain.
Neither successor waits for `drd.13` closure; urgent triage and monthly reviews
must run while first release is blocked. No new runtime leaf or removed gate.
`drd.13` still owns completion of the full release inventory and first audit;
this report and successor creation do not close it.

For each new applicable high/critical advisory, record earliest awareness time,
primary severity/affected range, exact component/config/exposure, fix or mitigation,
owner and due date **within seven days of awareness** in a new or existing named
Bead. Do not wait for November or reset clocks at handoff. Overdue/unknown triage
requires escalation and continued release block. Seven days is a triage deadline,
not a promise of a fix or authority to deploy. Source-fixed entries still need
reassessment when source/config/exposure changes.

Monthly successors retain scheduled cadence: next due no later than one calendar
month after the preceding scheduled due date. Late completion does not silently
slide cadence. Steve Hay remains owner unless replacement ownership is explicitly
accepted. No automated notifications, subscriptions or background checks are
claimed; owner must arrange awareness and perform the reviews.

## Update and release checks

Before an update, freeze exact source revision, ordered patches, config, full
build/bootstrap closure, firmware/boot firmware, runtime package/config manifest
and legal fixture hashes. Retain component provenance, rights and exposure.
Missing fields prevent release clearance. Prefer existing whole stable fixes;
no project code change is selected by this partial audit.

Any required update gets bounded implementation/build tasks **before coding**,
then pinned reproducible build/schema checks and affected hardware/shared-path
validation under matching approvals. New terminal validations directly block
`drd.7` and relevant B-REG acceptance. Changes to source, config, patches,
toolchain, payloads or userspace invalidate affected old audit/test evidence.
Source reachability, atomic attribution and standard ABIs remain required.

B-REG and `drd.7` must independently recheck current official stable/EOL/advisory
facts, matching complete inventory, open urgent blockers, scheduled review and
seven-day deadlines immediately before their acceptance decision. A closed audit
or future monthly due date is not clearance for a changed candidate or new known
risk. Supported release remains prohibited with known exploitable unmitigated
vulnerabilities; incomplete evidence also prevents this first audit passing.

## Reproduce checks and retained evidence

From project root, no VM or board required:

```sh
python3 .pi/runs/linux-ugoos-am6b-drd.13/B-MAINT/check-maint.py
python3 .pi/runs/linux-ugoos-am6b-drd.9/B-STABLE/verify-artifacts.py
bash tests/test-build-baseline.sh
bash -n scripts/build-baseline.sh
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
bd dep cycles
git diff --check
git diff --cached --check
```

`check-maint.py` asserts local pin/gitlink/config, saved official release state,
CNA identity/fix references, three fix ancestries, surviving source guards and
31-entry KEV extraction. It deliberately does **not** assert complete advisory
coverage or release readiness. `source-manifest.json` records checked Git blobs
and content SHA-256; `inputs.sha256` binds retained inputs. Reproduction requires
these private snapshots; refreshed live data starts a new dated review.

Private `commands.txt`, fetched text/JSON, `maintenance-check.txt`,
`archive-check.txt`, successor descriptions/creation records, `edges-check.txt`,
`review.json` and `final-checks.txt` retain procedure and verification. Source and
artifact checks pass; project baseline checks passed before report changes.
Final report/gate checks and independent review are recorded at handoff.

Inspection limits: initial readable kernel.org pages omitted tables, so raw
captures were used; initial changelog excerpt was incomplete, so full capture
replaced it for evidence. Local v7.2.10 tag was absent; no tag fetch was needed.
An inspection formatter assumed Nix objects but received store-path strings;
retained evaluation is labeled accordingly. First vhost assertion incorrectly
looked inside each switch arm; source inspection showed a shared post-switch
reset, and corrected focused check passed. Read-only `agnt doctor` found zero
failures, with existing embedded-Beads-health and generic missing-test-tool
warnings. No environment repair, downloaded exploit or test against live systems.
