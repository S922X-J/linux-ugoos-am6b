# P-ID — board identity and minimal DTS

**Work:** `linux-ugoos-am6b-drd.15` · **Date:** 2026-10-16
**Offline deliverables complete; final review/preservation governs closeout.**
Independent source candidate implemented; reproducible DTB/schema checks passed.
Selected `meson-g12b-ugoos-am6b-plus.dts` / `ugoos,am6b-plus` for the user-identified
product, not a measured PCB revision. No boot-ready candidate or hardware
acceptance. Unresolved stored-loader qualification now belongs to `drd.77`;
terminal P-ID runtime acceptance belongs to `ocs.5`, not this offline package.
Beads records closeout status. Recovery/boot work is not a reverse dependency
of `drd.15`.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Direct prerequisites:
`drd.6`, [B-STABLE / drd.9](B-STABLE.md), [B-FACTS / drd.10](B-FACTS.md).
Evidence: [platform](../platform-evidence.md),
[peripherals](../peripheral-evidence.md),
[installation](../delivered-software-22.md),
[installed hashes](../delivered-software-22.sha256),
[historical source keys](../non-dolby-completion-matrix.md).
Private checks/manifests: `.pi/runs/linux-ugoos-am6b-drd.15/P-ID/`.
No unrelated Beads or prior transcripts recovered.

## Outcome and boundary

Reuse standard Linux drivers and bindings. Existing AM6 DTS is comparison/build
input, **not an accepted AM6B description**. Changing root compatible alone would
leave unsafe inherited consumers active and change radio firmware lookup without
resolving board facts. Changing only `model` would not repair those consumers or
change the root-compatible-derived lookup. Copying vendor DTS would import incompatible bindings and
unverified electrical assumptions. Neither is a defensible minimal patch.

Outputs now include this report, the historical
[passive proposal](../../.pi/plans/2026-10-16-p-id-passive-collection-plan.md),
[independent DTS design](../../.pi/plans/2026-10-16-p-id-dts-design-plan.md),
three scoped Linux source changes represented by
[`patches/linux/series`](../../patches/linux/series), source/reproduction docs and
`tests/test-am6b-dts.py`.
Shared AM6/W400 includes, drivers, config, baseline build script, source pin and
firmware remain unchanged. User subsequently requested all five steps through
implementation, approved validation and verified disposition. Read-only machine
permission does not authorize boot or build-VM startup. No interface probe,
electrical measurement, firmware download/install/load, board service change,
reboot, boot, deployment or publishing occurred. Later explicit flash-inspection
permission initially covered in-memory bootloader-region inspection without raw
export. Later approvals `0fv`/`cnj` authorized one private, hash-bound 4 MiB host
capture and offline analysis; no raw firmware is published. Approval `0n4`
authorized one isolated build-VM
startup for the exact patch; validation passed and dedicated VM/container are
stopped again.

## Identity and source-to-artifact ledger

| Layer | Exact evidence | Limit / missing link |
| --- | --- | --- |
| Intended fixture | User-designated AM6B+; prior R22 observation reports `UGOOS AM6B`, compatible `amlogic, g12b` (space preserved), DT ID `g12b_AM6b_b4g` | No PCB revision/markings, board-population correspondence or physical RAM/SoC identification recovered; software strings are not physical proof |
| Installed reference | CoreELEC 22.0-Piers_rc1; Linux 5.15.196 / aarch64; advertised C22 `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` | Identity freshly matched below; Amlogic-no device classification remains prior evidence; no running config recovered |
| Reference source | K22 `968a93c28223f72ff94e706eabb0277292bac878`; D22 `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` | Recipe/source correspondence, not reproduced installed binaries |
| Installed image | `/flash/kernel.img`, SHA-256 `e22e42506a92fcae1a185f1a26bcb58b3f3b33812f7630777c0e6387b358c7ec` | Stored-file identity, not proof loader selected these bytes |
| Installed rootfs | `/flash/SYSTEM`, SHA-256 `6cc8c66a516361a87f6244c850337844acb55895b4d8fe932b72ea8681419e94` | No selected mainline rootfs or startup/module policy |
| Installed DT | `/flash/dtb.img`, SHA-256 `abf2a8d01439d71e5147537cba36286f7ebd259ffe818a5c95374fd57cce19c4` | Gzip AML v2 bundle, four AM6b entries; unique `g12b_AM6b_b4g` entry matches live identity; raw bytes not exported |
| Matching stored entry | Offset 229376 in decompressed bundle; slot 75776 bytes, FDT totalsize 74533; SHA-256 `4a3e643d1c911af25299f9cf85ecc3d1a15c946730832b2500b008dbb0f27533` | Identity and semantic correspondence, not a trace of loader's selection operation |
| Observed live FDT | `/sys/firmware/fdt`, SHA-256 `ab0b6116ea385f5f5a866f89e698b71d38f4a522aca371b3e9621563008856bb` | Decoded differences now bounded below; no raw FDT retained because it may contain unit identifiers |
| Loader / secure firmware | Cached hint says `U-Boot`, not a version; installed scripts and eight saved definitions match C22. P-MEM's local `AM6_0.5.4n.7z` bootloader payload matches all three stored copies; P-LOADER reverified full chain below | Internal format/stages remain unclassified; package match is not publisher authentication, executed-loader identity or qualified secure/nonpersistent handover |
| Selected stable S | v7.2.11, `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; tree `f485a526dbd9650749eb6c88b10d725cca615da2`; empty patch stack | B-STABLE selected latest stable at its package start; this packet does not refresh source |
| S config / toolchain | ARM64 defconfig SHA-256 `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`; GCC 16.2.0, binutils 2.46, dtschema 2026.9; exact pinned Nix inputs in B-STABLE | Not a boot-approved AM6B config/rootfs |
| S Image | SHA-256 `1cd9d4fa25952974d32e3c3ee772796d7655cf8a2d84ab5ae7ff60c1580ab7ea` from B-STABLE | Reused build record; not booted or rehashed here |
| S DTB | `amlogic/meson-g12b-ugoos-am6.dtb`, SHA-256 `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c` | Retained bytes freshly hash-checked here; root is `Ugoos AM6` / `ugoos,am6`, `amlogic,s922x`, `amlogic,g12b`; rejected for boot |
| S build manifest | SHA-256 `058b1c01c84346a1193c8ac72efdfe9c1f7d732c7e0afd2b6c412ac906c51c42`; B-STABLE reports two matching builds and 1,658 config/artifact entries | Prior build/schema results, not fresh P-ID candidate build or independent supply-chain reproduction |

Neither identical model strings nor unequal DT hashes establish where a loader
obtained its DT. Source, installed, selected and post-fixup identities must remain
separate. Keep unique unit IDs, bootargs containing secrets, MACs, calibration
and raw DT private; sanitized reports should retain provenance and hashes only.

## Authorized read-only observation — 2026-10-16

User explicitly permits looking at the machine whenever needed **provided it is
read-only**. Target is project-root `.host-target`; asking user to supply its
location again was unnecessary. Existing SSH key and trusted host key worked
with root account, strict host verification, batch authentication and forwarding
disabled. Private `connection.json` binds endpoint/account/key metadata; no
addresses or credentials belong in this report. Approval records `o3f`, `jm2`
and `t7r` bound the successive read scopes to that explicit permission; none
permits boot, probes or configuration/storage writes.

Five bounded SSH sessions, no automatic retries:

1. Identity preflight stopped before artifact reads: checker wrongly compared
   full release label to `VERSION_ID`. Build/kernel/architecture/root DT and
   read-only `/flash` already matched. Failure was retained, not called drift.
2. Version-fields-only read established `VERSION=22.0-Piers_rc1` and
   `VERSION_ID=22.0`. Corrected comparison; no target/install change found.
3. Rechecked identity and read-only mount, then hashed installed kernel and both
   DTs. All three hashes equal the ledger above: kernel 24,379,392 bytes, stored
   DT 76,552 bytes, live FDT 77,952 bytes. This pass read 24,535,961 bytes total.
   `/flash/SYSTEM` was stat-only (388,239,360 bytes), not rehashed.
4. Read existing `aml_autoscript` **as data only**, under a separate bounded
   read scope, and inspected allowlisted cached bootloader hints. No boot script
   or bootloader command was executed. Full cmdline/script/DT bytes were never
   returned or retained locally.
5. A narrower version-format check confirmed the `androidboot.bootloader` hint
   has six characters and one component; it matches neither initial nor broader
   dotted-numeric version formats. Its opaque value was not exported. Presence
   of this hint does not identify executed loader code; do not keep broadening
   parsers until an arbitrary value appears to be a version.

Fresh negative findings: `/flash/boot.ini`, `uEnv.ini`, `uEnv.txt`,
`extlinux/extlinux.conf`, the `extlinux` directory and `s905_autoscript` absent.
Chosen `u-boot,version` and `bootloader-version` properties absent. These are
bounded path checks, not proof no boot configuration/version exists elsewhere.

`/flash/aml_autoscript` is a 1,382-byte uncompressed legacy script container,
SHA-256 `8d3f0bbf30a073d4d1b03aa1581065ab1cd62829df9b5a90ce537536ee9146b6`.
Header/data CRC and single-script length checks passed. Static token scan finds
`saveenv`, `setenv`, `defenv`, `reboot`, `store`, `fatload`, `autoscr`, `source`,
`run`, `bootcmd`; it does not find literal `kernel.img` or `dtb.img`. Tokens may
occur in comments or stored command strings: this does not prove past execution,
control flow, actual storage writes or selected image/DT. It **cannot establish
a nonpersistent bootstrap**; source/control-flow and loader-environment evidence
remain necessary. Neither execute it nor substitute `fw_printenv`/raw storage
access under this metadata pass.

Ordinary SSH audit records, process/CPU work and read/cache activity are effects;
this was not zero-impact. No intended device/configuration writes, interface
probes, firmware loads, service changes or reboot. Software strings/hashes still
do not resolve PCB population, wiring, secure requirements or physical safety.

## Step 1 continuation: script and selected-entry correspondence

Further bounded read-only sessions used approvals `qwc`, `8ad`, `8dn` under the
same explicit user permission. No collected script was executed. Pinned C22
`aml_autoscript.src`, `Generic_cfgload.src`, packaging recipes and DT bundle
configuration were fetched as public source; nine blobs match the retained C22
tree after removing the fetch display's single added newline. Source manifest:
`loader-source/source-checks.json`. Verified primary inputs:
[aml_autoscript](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/bootloader/scripts/aml_autoscript.src),
[cfgload](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/bootloader/scripts/Generic_cfgload.src),
[script recipe](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/tools/u-boot-script/package.mk),
[DT bundle recipe](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/bootloader/dtb.conf).

- Installed `aml_autoscript` payload: 1310 bytes, SHA-256
  `b164ab89de4d5a6717131202a219f93ae11bc0cc6d2703f6311bbca47ed9031c`.
- Installed `cfgload` payload: 2154 bytes, SHA-256
  `48297b1fbd12a37e2882a21a5f15189475937fdb7368883a1252cbe82c434b85`.
- Installed `cfgload_env`: 2245 bytes, SHA-256
  `1c9b93bd9f9a407ddd646ea562461957adf789a1b39e005984c2ff8bdb3042d7`;
  exact pinned recipe transformation of `Generic_cfgload.src`.

Matched `aml_autoscript` resets/sets environment, defines SD/USB/eMMC paths,
**runs `saveenv`**, and runs boot paths. Initial substring token `reboot` was a
false positive within `storeboot`; no standalone reboot command appears in the
matched source. Matched cfgload imports configuration, constructs bootargs,
loads `kernel.img` and `dtb.img`, then calls `bootm`. Environment/configuration
and executed loader may still affect selection. This is not an approved
nonpersistent bootstrap.

Direct dtc failed on stored DT with incorrect magic: it is not a raw FDT.
Header investigation established gzip-compressed AML v2, four entries and
305152 decompressed bytes. Initial single-entry guard rejected this safely;
expanded fixtures verify unique matching entry, bounded offsets/lengths,
duplicate/overlap rejection and decompression limits. Entries are
`g12b_AM6b_a2g`, `a4g`, `b2g`, `b4g` (common prefix understood). Pinned C22
`dtb.conf` lists the corresponding revision-A and other 2g/4g source targets;
these tags do not establish physical PCB markings.

In-memory decoding of matching b4g entry and live FDT succeeds. Sorted DTS
comparison finds only these semantic changes:

| Property/structure | Stored b4g entry | Live FDT |
| --- | --- | --- |
| Root model / both DT IDs | `UGOOS AM6B`, `g12b_AM6b_b4g`, `g12b_s922x_ugoos_am6b_4g` | Identical |
| `/memory@00000000/reg` | Absent | `<0 0 0 0xed000000>` |
| `linux,usable-memory` | `<0 0 0 0xf5000000>` | Identical |
| `linux,secmon` size / alloc-ranges | 3 MiB at `0x05000000` | 4 MiB at same base |
| `/chosen` | Bootargs, kaslr-seed | Bootargs changed, initrd start/end added; seed unchanged in this comparison |
| FDT reserve map | Empty | `0x1ffea000 + 0x13000`, `0x7f0ef000 + 0x710b3a` |

Addresses describe reservations; no addressed memory was read. Reserve purposes
are not inferred from address alone. This reconciles container versus FDT and
observed fixups, **not which binary performed them**, full RAM accounting or
required reservations for a replacement kernel. Do not enlarge upstream BL31
alone: live 4 MiB secmon overlaps the adjacent upstream BL32 description.

Private evidence: `step1-loader-private.json`, `stored-dt-container-header.json`,
`stored-live-dt-final.json`, collector and RED/GREEN wrapper/redaction fixtures.
Original failed comparison files and diagnostics remain retained. dtc emitted
105 stored / 104 live diagnostic lines; decoding success is not schema success.

## Read-only flash inspection and equipment limits

User explicitly authorized flash/eMMC inspection and states **no serial UART or
spare test board is available**. **PCB photographs and physical markings
collection are outside this work plan, not closure prerequisites.** Reliable
facts relevant to enabled features are still required; this does not waive RAM,
power, thermal, observation or recovery requirements in their owning packages.

Approval `c6c` covered four SSH sessions: two metadata passes, then two bounded
inspection passes. Results:

- CoreELEC `/flash` and `/storage` are on USB (`sda1` read-only, `sda2` read-write).
  They are not the eMMC bootloader partition.
- `/dev/bootloader` is block `179:1`, an unmounted logical partition of
  `mmcblk0`'s user area: offset 0, exactly 4 MiB. This mapping was checked through
  sysfs and device identity before raw reads. It is not `mmcblk0boot0`/`boot1`.
- Each inspection read that same 4 MiB region twice: **16 MiB aggregate raw
  reads**, no whole-device dump. All returned-byte hashes matched; hashes remain
  private. Buffered repeat reads are not independent physical-media checks.
- No plaintext U-Boot version or initially checked `@AML`, TF-A FIP, BL2/BL31
  markers found. Follow-up found no supported duplicate-`AMLC` control block.
  **Contents remain unclassified:** absent signatures do not prove encryption,
  corruption, secure-boot state or which storage copy executed.

Pinned [D22 partition code](https://raw.githubusercontent.com/CoreELEC/common_drivers/4dbe1c27ae176fde4c1cbef7506618fd7f62b976/drivers/mmc/host/mmc_partitions.c)
explains named partitions and byte-to-sector mapping. Pinned K22 MMC/block read
paths were reviewed before access. Opens used `O_RDONLY|O_NOFOLLOW`; no writes,
ioctls, partition-switch utilities, mounts or unlocks. Hardware boot areas,
RPMB, other partitions and secure memory were untouched. Normal SSH, cache/I/O
and possible kernel recovery effects remain; read-only is not zero-impact.

Pinned [C22 Generic configuration](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/bootloader/subdevice_config.sh)
selects cfgload, not a `DEVICE_UBOOT` binary. Separate `ceemmc` and `inject_bl301`
recipes reference proprietary tools; neither was acquired or run. These sources
do not establish the installed or executed vendor loader. Public
[gxlimg format source](https://raw.githubusercontent.com/repk/gxlimg/8c570878f2e479da5a4e861c8dde126f4b68bf67/amlcblk.c)
grounded the second header check, not a successful decoding claim. No decryption,
key/IV export, firmware extraction or execution occurred.

Private evidence: `flash-inspection/README.md`, layout/result JSON, frozen
collectors, source manifests and synthetic fixtures. All four `c6c` sessions are
consumed. Exact binary attribution/format analysis remains open in `drd.77`;
do not guess a version or substitute an unverified loader. Existing `ocs.4` serial/recovery gate
is unmet with available equipment. Any equivalent observation/recovery approach
needs explicit acceptance; SSH into existing CoreELEC is not pre-kernel recovery.

## Deeper offline bootloader and boot-chain investigation

User expects internal Ugoos firmware to be unmodified and custom software to live
on USB. Treat this as reference-system history, not a verified factory-binary
match or proof the boot environment was never saved. User does not know stock
firmware version; no Android reboot is requested to obtain it.

### Private capture and binary findings

Approval `0fv` permitted an exact private 4 MiB capture. First attempt failed
before login: adding `IdentitiesOnly=yes` excluded the agent fallback used by
previous successful sessions. Explicit key was loaded but rejected by target;
no firmware was read. Approval `cnj` allowed one corrected attempt with existing
agent fallback, unchanged trusted host key and no forwarding. It succeeded.
The actually accepted public-key fingerprint is recorded privately; earlier
`connection.json` names a requested key, not proof that key authenticated.

Capture rechecked OS/DT/mount/device/extent, read only `/dev/bootloader` offset 0,
verified the previously observed hash **before export** and on host, and retained
4 MiB under private `bootloader-re/` (directory `0700`, payload `0600`). Both
attempts are retained. No further device access occurred in this analysis.

- First nonzero byte: `0x200`; active bytes end at `0x167770`, followed by zero
  padding. An internal zero run starts at `0x87600`, length 368.
- Most full active 64 KiB blocks have entropy about 7.997 bits/byte. Repeated
  aligned blocks and roughly 2 KiB repeated spans provide structural leads.
- No checked ELF, gzip/XZ/LZ4, FDT, standard FIP, `AMLC`/`@AML` markers or selected
  ASCII/UTF-16 bootloader names matched. No version or valid decoder identified.
- These observations **do not prove encryption, secure-boot enforcement or
  corruption**. Generic GXL decoding is not automatically applicable to G12B.
  No speculative key trials, protected-key retrieval, decryption or arbitrary
  ciphertext disassembly was performed. REA is unavailable; results are from
  ordinary local tools/stdlib, not REA analysis or decompilation.

Private records: `bootloader-re/capture-manifest.json`, `layout.json`,
`structure-details.json`, frozen capture/receiver code and tests. Payload and
arbitrary strings stay private; no firmware upload or redistribution. Public
format peer review is retained at
`runtime:delegated-results/e42ba419-22d5-4eb9-9ea2-8375e469fb32/child-0.json`.

### Two distinct boot-selection stages

The [U-Boot G12/SM1 boot-flow documentation](https://docs.u-boot.org/en/v2023.01/board/amlogic/boot-flow.html)
describes boot-strap-dependent ROM ordering. The documented normal production
setting (`POC=1/1/1`) is **NAND/eMMC → SD → USB Device**. This unit's straps are
not measured. Within eMMC, the documented ROM search tries the user area, then
hardware boot0/boot1, looking for an image at sector 1 (`0x200`). Captured data's
start is consistent with that placement, not proof of a valid or executed image.

**ROM USB Device boot is not USB-thumb-drive boot.** It exposes a device-side
recovery/download protocol to a host computer. The
[primary pyamlboot implementation](https://github.com/superna9999/pyamlboot)
explicitly distinguishes the G12A/G12B/SM1 protocol and includes S922X. This is
public protocol evidence, not tested recovery or permission to enter that mode.
No recovery wiring, pin manipulation, storage erasure or RAM-loaded code is
proposed or performed here.

The [S922X/W400 U-Boot documentation](https://docs.u-boot.org/en/v2026.04/board/amlogic/w400.html)
packages BL2/board DDR configuration, DDR training firmware, BL30/BL301, BL31 and
U-Boot as **BL33**. It also documents LZ4 compression for BL33 and vendor binary
packaging tools; tool names and `.enc` suffixes alone do not classify our capture.
W400 is a reference design, not permission to use its firmware on this board.
[TF-A's stage descriptions](https://trustedfirmware-a.readthedocs.io/en/latest/design/firmware-design.html)
explain BL31 as EL3 runtime software, optional BL32 as a secure payload, and BL33
as non-trusted firmware. These describe roles, not this unit's installed versions.

After those early stages, U-Boot can independently choose where to load Linux.
Our **installed, source-matched**
[CoreELEC bootstrap](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/devices/Amlogic-no/bootloader/scripts/aml_autoscript.src)
sets ordinary `bootcmd` flow to:

```text
SD cfgload → USB-storage cfgload → eMMC cfgload → vendor storeboot fallback
```

This is attempted control-flow order; successful boot transfers control rather
than returning to try every device. `bootfromnand=1` is an exception: clear the
flag, save environment and bypass those external/CoreELEC paths for `storeboot`.
The meaning of vendor `storeboot` is not established from this script alone.
Script MMC numbering is a U-Boot convention, not Linux `mmcblkN` numbering.

The bootstrap itself runs `defenv`/`setenv` and `saveenv`, then attempts SD, USB
and eMMC. Matched `cfgload` reads `resolution.ini`/`config.ini`, loads `kernel.img`
and `dtb.img` from the selected device and invokes `bootm`. Thus stock internal
bootloader code and a USB-resident OS are compatible with the evidence, even if
setup changed persistent boot environment. Saved `bootcmd` is now evidenced
below; imported configuration effects and actual executed path remain unproven.
Neither script presence nor current Linux USB mounts proves that path executed.

### Checksum-validated saved environment

User explicitly authorized read-only collection; approval `47v` covered two
sessions, both consumed. First established `/dev/env` as unmounted block `179:4`,
a logical eMMC user-area partition. Live `/etc/fw_env.config` is byte-identical
to [pinned C22 configuration](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/tools/u-boot-tools/config/fw_env.config):
64 KiB at offset zero in `/dev/env`, plus an absent `/dev/nand_env` alternative.
No `/dev/bootenv` exists. The remainder of the 8 MiB partition was not read.

`fw_printenv` was **not executed**: its
[pinned configuration-discovery patch](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/tools/u-boot-tools/patches/u-boot-tools-0002-allow-multiple-entries.patch)
opens candidates with `O_RDWR`. Instead a tested collector made one exact
65,536-byte `pread` through `O_RDONLY|O_NOFOLLOW`, with identity, configuration,
partition extent and mount guards before/after. Matching tool-source layout is
one four-byte little-endian CRC32 followed by 65,532 data bytes. CRC passed and
105 entries parsed; no compiled defaults substituted, no redundant-copy search,
no raw environment export and no command/script execution.

| Saved variable | Observed value/result |
| --- | --- |
| `bootcmd` | Exact match to pinned bootstrap: ordinary SD → USB → eMMC → `storeboot` sequence, with `bootfromnand=1` bypass branch |
| `bootfromnand` | `0`: bypass flag not set in this saved copy |
| `bootfromsd`, `bootfromusb`, `bootfromemmc` | All exact pinned-template matches |
| `cfgloadsd`, `cfgloadusb`, `cfgloademmc`, `cfgload_env` | All exact pinned-template matches |
| `ce_on_emmc` | `no` |
| `bootdelay` | `1` second |
| `upgrade_step` | `2` |
| `reboot_mode` | Saved text `cold_boot`; not independently observed reboot history |
| `preboot`, `storeboot`, `storeargs` | Present; unknown literal values withheld, only public-token lexical hints retained |

This confirms **saved normal boot policy prioritizes USB over eMMC, after SD**.
It does not identify who/when saved it or prove a bootloader-binary modification.
`preboot`, imported scripts/configuration and RAM-time changes can alter behavior;
this is not a trace of the last boot. One accessible configured copy is not proof
that no other copy exists or that the opaque loader uses no other location.
CRC is integrity evidence, not authenticity or execution attestation.

Private records: `saved-environment/README.md`, `metadata.json`,
`saved-environment.json`, source/read manifests, tests and frozen collectors.
Whole-environment checksum/fingerprint stays private. Export permits only exact
public-template values, constrained scalars and explicitly allowlisted reference
names/tokens. Two pre-read privacy findings were fixed and regression-tested:
arbitrary lexical names and per-withheld-value hashes are not exported. Final
pre-read review `runtime:delegated-results/b0188109-05d3-4997-9ba6-30f063837a9c/child-0.json`
found no blockers. No writes, reboot, firmware execution or further board access.

### Offline disposition and explicit follow-on ownership

`drd.15` delivers the independent DTS/binding/Makefile patch, two matching checked
DTBs, source/artifact/loader-evidence ledger, complete candidate static inventory
and radio naming handoff. Stored binary investigation ends here with the explicit
finding **unclassified**, not an invented version or a claim of exhausted research.

**`linux-ugoos-am6b-drd.77` — P-LOADER offline evidence** owns hash-bound
stored-loader identity, static control-flow analysis and passive metadata.
User approved separating console-dependent qualification into **`drd.79`**;
that ticket depends on existing `ocs.4` readiness and blocks `ocs.5`, `drd.17`
and final `drd.7` acceptance. No memory/handover safety requirement is waived.
Exact source/build ancestry, every stage/version and complete packaging
reconstruction remain outside mandatory scope. The two final non-UART checks
now have bounded results: saved-control/import classification and diagnosis of
the cached-pointer/mapping interface limit, recorded below. `drd.77` is ready
for permitted offline closeout; closure means evidence delivered, not boot
qualification.
It starts from retained private capture/manifests,
`bootloader-re/README.md`, `saved-environment/README.md`, script-source checks and
stored/live DT comparison; capture grants are consumed. No new acquisition or
execution authority transfers. Any required scope relaxation needs human decision.

This is bounded refinement of unresolved loader work, not removal of the P-ID
row requirement. No new terminal validation leaf is added: existing `ocs.5`
retains the final-acceptance edge to `drd.7`. P-LOADER does not duplicate serial,
recovery or actual executed-copy validation. P-MEM still owns reservation
accounting; P-POWER/P-THERM own clock/voltage/cooling facts. Their Beads now carry
exact surviving clock-provider and missing-throttling findings from this packet.
No reverse dependency makes offline P-ID wait for its downstream qualification.

The candidate-specific static inventory and radio naming handoff below are
recorded; unresolved effects remain owned downstream requirements, not inventory
omissions. Build checks and portable patch need not be repeated merely because
runtime evidence is pending.

Saved configured environment is now evidenced. RAM-time environment/loader
handover and actual selected image/DT behavior still need evidence at their
proper boundary. `ocs.4` owns observation/recovery
readiness; `ocs.5` owns terminal P-ID/P-SERIAL boot evidence. P-MEM, P-POWER,
P-THERM and other safe-board packages gate that boot independently. Those are
not reverse dependencies requiring hardware boot before offline `drd.15` can
close. No full row/hardware acceptance is claimed, and no requirement is waived.

## P-LOADER continuation: matched bytes and handover requirements

**Current owners:** `drd.77` for offline/passive evidence; `drd.79` for
console-dependent installed-loader qualification. Both remain open. User has
no UART path; no console-experiment preparation or execution is planned.
The scope split supersedes older statements below that make all runtime
qualification a closure condition of `drd.77`. P-MEM's own acceptance remains
unchanged; no reverse recovery dependency is added to offline work.

Private evidence: `.pi/runs/linux-ugoos-am6b-drd.77/P-LOADER/README.md`,
`FLOW-METADATA.md`, `offline-checks/README.md` and `scope-split/`.
This continuation supersedes the earlier missing-reference finding, not the
unclassified internal-stage finding. P-MEM's existing report was left untouched.

Fresh execution of P-MEM's unchanged `reference-package/check-references.py`
verified all four archive/image/container/selected-item chains. The entire
1,471,856-byte `0.5.4n` bootloader item equals all three captured copies at
byte 512; tails are zero. Other three candidates do not match. Offset-zero and
changed-byte controls reject. The package name is not a whole-installed-release
or publisher-signature claim. No raw payload or unit fingerprint is published.

### Saved routing is not a nonpersistent handover procedure

Pinned C22 scripts and retained saved-environment evidence establish these
additional static limits; none requires executing the scripts:

- Bootstrap `aml_autoscript` calls `defenv` and unconditional `saveenv`.
  Subsequent saved `bootcmd` differs: normal SD → USB → eMMC → `storeboot`,
  with a saving bypass branch when `bootfromnand=1`. Saved value was zero.
- SD/USB paths sequence `source`, `autoscr`, then `cfgload_env` without explicit
  success guards between them. That fallback is inside the successful initial
  `cfgload` load branch, not a fallback for missing `cfgload`. The eMMC loop
  has neither that environment fallback nor an explicit break after returning
  script execution.
- `Generic_cfgload.src:14–15` imports `resolution.ini` and `config.ini` without
  a variable allowlist. Subject to loader import semantics, values can affect
  later device/address choices and boot arguments. Installed file contents or
  absence are not established by this packet. Existing bootargs are appended,
  not replaced with a clean mainline command line.
- Kernel/DT loads and `bootm` calls at `:33–40` lack explicit load-failure
  guards. DT is loaded separately, with no explicit DT argument to `bootm`.
  Returned attempts can leave changed variables/buffers for subsequent commands.
  Filename `kernel.img` does not identify a supported mainline image format.
- Withheld `preboot`, `storeboot` and `storeargs` values remain unknown.
  Allowlisted lexical hints are not a complete call graph or proof of writes.
  Neither ordinary routing nor absence of a literal write in cfgload establishes
  whole-path nonpersistence.

### Kernel-side requirements, not installed-firmware guarantees

Twenty retained source identities were freshly verified: S's boot ABI and
PSCI/Meson sources against P-ID's built-source manifest, C22 fetch bodies against
Git blob/SHA-256 records, and D22 secmon against its pinned manifest.

| Boundary | Source-backed requirement / unresolved correspondence |
| --- | --- |
| ARM64 entry | S `Documentation/arch/arm64/booting.rst` requires initialized usable RAM, reserved firmware-owned memory, valid Image placement/size/decompression, aligned DTB, correct initrd placement, DMA quiescence, registers, exception level, cache/MMU, timer and coherency state. Loader `bootm` implementation/build and exact selected image must establish compliance; scripts alone cannot |
| PSCI | S `drivers/firmware/psci/psci.c` probes `PSCI_VERSION`; both 0.2/1.0 DT paths reach negotiation. `arch/arm64/kernel/psci.c` supplies MPIDR and physical secondary entry to CPU_ON. Firmware service and secondary holding memory must remain protected. DT compatible strings and unsupported migration queries cannot establish negotiated version or BL32 absence |
| Meson shared buffers | S `drivers/firmware/meson/meson_sm.c` queries bases through `0x82000020`/`0x82000021`, then maps 4 KiB each with `ioremap_cache()`. No size negotiation, reserved-memory lookup or reservation creation occurs there. Valid accessible bases, compatible cache policy and protected backing throughout service use require firmware evidence; addresses are not established here |
| Vendor comparison | D22 `drivers/secmon/secmon.c` defaults to 24 KiB input/4 KiB output, with optional size-query function supplied by DT. Separate 3 MiB `reserve_mem_size` is not shared-buffer size. Locally commented `USE_CMA` controls allocation/MMU-clear code; it does not identify Android package compiler flags or installed firmware behavior |
| DT transformation | Stored CoreELEC 3 MiB/no-map → live 4 MiB/no-map remains observed, not causally explained. Matched package's 4 MiB/reusable declaration corroborates dimensions, not writer, lifetime or mapping policy. Neither source trace supplies the loader fixup implementation |

P-MEM `drd.16` and owner qualification `drd.78` receive these requirements, not
new physical ranges. Preserve candidate BL31/BL32 descriptions pending evidence:
combined containment of observed secmon is insufficient; enlarging BL31 alone
creates overlap, and removing BL32 or copying `reusable` is unjustified.
`ocs.4` owns recovery/procedure readiness; `ocs.5` owns actual selected-copy,
image/DT and post-fixup evidence. No dependency or acceptance requirement changed.

Next evidence needed: applicable monitor/shared-buffer and DT-fixup contract
for the matched loader, plus privacy-safe imported configuration and relevant
control definitions for the nonpersistent path. Exact source/build reconstruction
is no longer mandatory under the approved scope revision. Retained redactions
cannot reconstruct withheld values.
At that first checkpoint no new collection or acquisition had occurred. The
subsequent authorized read-only continuation follows; neither pass establishes
a completed no-change qualification.

### Read-only continuation: candidate fixup mechanism and observed ABI

User explicitly reaffirmed static-analysis and read-only boot-configuration
permission. Approval record `s8j` binds one scoped SSH collection to that
instruction; it succeeded in 0.495 seconds with 17,751 sanitized bytes and no
stderr. Collector ran from stdin without installing a device file. No device
configuration writes or boot-script/bootloader-command execution; no register or
secure-content reads. Ordinary SSH audit/cache/read-I/O effects remain. Private evidence:
`P-LOADER/config-read/{execution.json,collection.json,reconciliation.json}`.

| Fresh reference observation | Meaning / limit |
| --- | --- |
| Cached PSCI 1.0, SMCCC 1.1; migration query unsupported | Reported reference boot ABI, not negotiated mainline result, stage version or BL32-absence proof |
| Root and reserved-memory each use two address/two size cells | Resolves previously missing live cell-width metadata for this collection; older snapshots remain historical |
| Live secmon pool 4 MiB at `0x05000000`; consumer `reserve_mem_size` 3 MiB | Distinguishes rounded pool description from consumer field; neither establishes required firmware ownership |
| Consumer `clear_range = <0x05100000 0x01e00000>` | 30 MiB declaration, not an observed clear operation or a secure-buffer size |
| Consumer SMC IDs `0x82000020`, `0x82000021`, size-query `0x8200002a` | DT-described interface. No physical buffer bases/sizes matched the fixed cached-log parser; no direct SMC or memory read attempted |
| Saved environment whole-copy hash unchanged; address values recovered numerically | Preserves prior eight script matches. Saved `loadaddr=0x01080000`, DT address `0x01000000`, `fdt_high=0x20000000` are not approved candidate load addresses |
| Both imported config files exist | Resolution file has three recognized assignment names; config has `keymap` plus one unclassified active assignment. Values remain withheld by strict filter; complete import/control-flow interpretation remains open |

Public-source work now identifies a **concrete comparative fixup implementation**,
not merely arithmetic similarity. Nine source blobs from Hardkernel's G12B
U-Boot branch were verified at `7d5876d36f4120034f1902b12d6799b147bec884` by
Git blob ID and SHA-256; exact manifest in `P-LOADER/research/`.

- Amlogic-attributed [`common/cmd_rsvmem.c`](https://raw.githubusercontent.com/hardkernel/u-boot/7d5876d36f4120034f1902b12d6799b147bec884/common/cmd_rsvmem.c)
  reads firmware-populated reservation registers in its own boot-time execution,
  then rounds the `shared-dma-pool` size/allocation window up to 4 MiB while
  preserving `no-map`/`reusable` flags. It writes the unrounded size into
  `/secmon/reserve_mem_size`. This can produce the observed 3 MiB consumer /
  4 MiB pool distinction. Contiguous BL31/BL32 handling can merge sizes and
  alter `clear_range`; observed dimensions alone cannot identify those stages.
- With `CONFIG_CMD_RSVMEM`, [`common/bootm.c`](https://raw.githubusercontent.com/hardkernel/u-boot/7d5876d36f4120034f1902b12d6799b147bec884/common/bootm.c)
  calls `rsvmem check` for non-standalone images and returns its failure.
  **Conditional candidate incompatibility:** the current mainline DT lacks
  `/reserved-memory/linux,secmon` and `/secmon`, which this implementation
  expects. If the installed path enforces this code, the existing DT fails
  that fixup. Renaming nodes or copying vendor reservations is not an approved
  workaround; installed implementation/build applicability must be established.
- The inspected memory fixup writes `reg` without replacing `linux,usable-memory`.
  W400 source includes a 128 MiB top-hide constant, but additional bank clamping
  and a later Hardkernel-specific override prevent claiming an exact reconstruction
  of this unit's `0xed000000` value. G12B shared-buffer callers corroborate SMC
  base-query IDs, not firmware buffer capacity or lifetime.
- The [vendor AM6B Plus page](https://ugoos.com/ugoos-am6b-plus-2021) explicitly
  lists 0.5.4n, dated September 25, 2024, with added DDR-chip support. It supplies
  release attribution, not authentication of the local archive or a loader build
  manifest. The inspected Hardkernel commit is later and is **not established
  as Ugoos source**.

Collector RED/GREEN tests, inherited-helper identity checks and independent safety
review passed after fixing output-size accounting, PATH lookup, config/DT parent
symlink handling and timeout cleanup. Full relevant source/collection checks pass;
no build/schema/boot result is implied. P-MEM receives these observed fields and
conditional compatibility findings; its existing edits remain untouched. Continue
loader-specific compatibility and configuration classification within the authorized
read-only scope. Under the subsequent approved scope revision, internal stage
identity is not a closure prerequisite. Required secure-memory protections/lifetimes
and candidate DT-path behavior remain unresolved; irreversible changes are not
the next prerequisite.

### Control-flow and reservation-metadata follow-up

User authorized further read-only checks, not a RAM-DT or boot experiment.
Two one-shot collections (`czx`, `9bh`) succeeded without device configuration
writes or stored-command execution. Environment/config fingerprints remain
unchanged. Private evidence: `P-LOADER/FLOW-METADATA.md` and `flow-read/`.

- Secmon driver is bound to the expected device. Consumer/pool status properties
  are absent, `secmon/no-memory` is absent, and the pool retains `no-map` without
  `reusable`. Expanded cached-message matching found input-base candidate
  `0x050fe000`, output-base candidate `0x050ff000`, and 3 MiB `reserve_mem_size`.
  The earlier prefix-restricted parser missed these source-message suffixes.
  Cached records are not authenticated caller or complete firmware-footprint proof.
- Both bases, and hypothetical mainline 4 KiB mappings at them, fit inside the
  observed 4 MiB pool and inherited 35 MiB union. **Buffer capacities remain
  unknown.** A separately bounded join against `/proc/vmallocinfo` returned
  `mapping_missing_or_ambiguous`; no extent was derived and no retry occurred.
  Adjacent bases do not establish one-page capacities or lifetime guarantees.
- Eight C22 saved definitions still match exactly. Six more definitions match
  verified public W400 defaults, including `factory_reset_poweroff_protect`
  and `upgrade_check`. These establish command-text correspondence, not installed
  implementation ancestry. Failed-wipe flags can select recovery; upgrade step3
  selects `update`. Saved step2 does not prove the value after earlier commands.
- Expanded `preboot`/`storeboot` outlines identify recovery/update reachability.
  A returning vendor boot attempt can continue through `storeargs` into `update`;
  removable recovery can execute `aml_autoscript`. Some custom tokens and
  transitive definitions remain withheld/uncollected. Lexical outlines lose
  quoting information and are not a complete execution graph.
- Resolution/keymap values are partly classified; one config assignment remains
  outside inspected source vocabulary. Imports and implicit loader effects are
  still not fully qualified. No evidence supports treating the existing normal,
  bootstrap or recovery chain as a nonpersistent test wrapper.

A separate DT copy changed only in RAM normally leaves the stored copy intact,
which a normal boot reloads. That is **not a guaranteed recovery procedure**:
wrong addresses or fixups can hang firmware, SSH may be unavailable, and persistent
writes would survive reboot. Any later experiment needs verified-safe placement,
early observation, power-cycle/known-good-media recovery and explicit stop-on-failure
rather than default-script fallthrough. No RAM-DT load, fixup, boot or reboot was
performed. Full firmware exclusions, buffer contract and candidate DT-path behavior
remain open; P-MEM is unchanged.

### Final passive checks and offline handoff

Private evidence: `P-LOADER/passive-final/README.md`, collection/execution records,
source checks and frozen input manifest. No boot, command-script execution,
security-setting change, register/SMC or secure-content read occurred.

- Saved environment and both INI file hashes remain unchanged. Literal-reference
  inspection covers 27 present saved definitions. `usb_burning` (`update 1000`)
  and `sdc_burning` (`sdc_burn ${sdcburncfg}`) now exactly match public W400
  defaults. This raises comparative saved-default matches from six to eight;
  the original eight C22 matches also persist. This is text correspondence,
  not proof of installed built-in implementations or executed branches.
- One custom literal `run` target is present; its name/value remain private and
  it has no further recognized literal `run` references. The current unknown
  INI assignment is single-quoted data, does not replace an inspected control
  definition and is not referenced by inspected Generic/saved script text.
  Neither observation proves arbitrary command effects absent. Lexical outlines
  preserve quote tokens now but remain incomplete hush semantics; runtime
  expansion, built-ins and hidden effects belong to `drd.79` qualification.
- `ceboot` is absent from the saved copy but `/flash/cfgload_env` is present and
  exactly matches the 2,245-byte text generated by pinned C22's
  [script recipe](https://raw.githubusercontent.com/CoreELEC/CoreELEC/75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af/projects/Amlogic-ce/packages/tools/u-boot-script/package.mk)
  from `Generic_cfgload.src`. That resolves the fallback-file correspondence,
  not actual import/boot execution or files on other media. Local reproduction
  showed the initial parser rejects that continuation syntax; the failed remote
  attempt did not identify its error location. Both records are retained.
  A separately approved exact-template comparison succeeded without parsing or
  exporting unknown script text.
- Mapping diagnosis found two `secmon_probe` caller records with reported areas
  of 8,192 and 28,672 bytes. Their displayed address differences do not equal
  those sizes; no cached pointer matched a displayed start or contained range.
  All 2,289 records parsed numerically; none had zeroed ranges or whitespace
  mismatches. Thus the old failed join does **not** establish missing mappings.
  Observed `kptr_restrict=0` is not raw-pointer permission:
  [pinned K22 `%pK` formatting](https://raw.githubusercontent.com/CoreELEC/linux-amlogic/968a93c28223f72ff94e706eabb0277292bac878/lib/vsprintf.c)
  hashes pointers by default. This explains the unusable address join under
  inspected source; pointer policy was not changed. Subtracting K22's guard page
  conditionally yields 4 KiB and 24 KiB mapped extents, consistent with D22
  defaults, but neither assigns records to input/output bases nor establishes
  firmware capacities, ownership or lifetime.

These bounded results satisfy the two remaining passive questions; they do not
claim all conceivable passive research exhausted. Runtime memory/buffer contract,
installed DT-path compatibility and nonpersistent failure/return behavior remain
with blocked `drd.79`; `ocs.4` owns readiness and `ocs.5` actual mainline evidence.
Inherited reservations and P-MEM acceptance remain unchanged. No console-dependent
experiment preparation resumes without access and approval.

## Source findings and naming decision

Fresh inspection uses S, not the matrix's historical U. The six-file AM6 include
chain remains byte-identical to U `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`:
AM6 → W400 → G12B / S922X → G12 → G12-common. B-FACTS retains the full flattened
565-node inventory and 141 compatible/reservation/GPIO entries, including
status inherited from ancestors. Those historical inventories remain unchanged.
The candidate-specific traversal below now covers the separately built AM6B+
DTB; neither traversal proves actual probe order or physical safety.

D22 retained source captures are verified against blob IDs in the complete
retained D22 tree, accepting only exact bytes or the fetch helper's one extra
terminal newline:

| D22 file under `arch/arm64/boot/dts/amlogic/` | Blob | Identity contribution |
| --- | --- | --- |
| `g12b_s922x_ugoos_am6_2g.dts` | `7e62ef2071c27b35a7e03948e8dd0292786ac3dc` | AM6 model, 2 GiB usable-memory description; RTC, radio power, USB and other board overrides |
| `g12b_s922x_ugoos_am6b_2g.dts` | `10e5de17cec86908c13a344ac0fc454ae127ed59` | Inherits AM6; changes model to `UGOOS AM6B`, replaces RT5651 with ES8388, advertises HDMI product `AM6B+` |
| `g12b_s922x_ugoos_am6b_4g.dts` | `a882f83f4870fc3ea82420cb6108e2a40af617a4` | Inherits AM6B 2g; changes two DT IDs and usable-memory to `0xf5000000`; no separate PCB declaration |

Thus even the **2g** source advertises `AM6B+`: product text is insufficient to
choose physical RAM/population. The 4g source is a candidate correspondence for
R22, not proof of selected compiled bytes or a hardware bill of materials.

At S, `Documentation/devicetree/bindings/arm/amlogic.yaml` lists `ugoos,am6`
with `amlogic,s922x`, `amlogic,g12b`; it contains no `ugoos,am6b` identity.
Original DTS Makefile selects `meson-g12b-ugoos-am6.dtb`. New independent
`meson-g12b-ugoos-am6b-plus.dts` identifies the user-designated AM6B+ product,
supported by matched AM6B software lineage and advertised product text—not
physical revision or RAM proof. Its compatible is `ugoos,am6b-plus`, followed by
`amlogic,s922x`, `amlogic,g12b`; no unproven `ugoos,am6` fallback. Binding enum
and Makefile entry accompany it; existing AM6 users remain unchanged.

### Root identity also changes radio lookup

Verified S paths:

- `drivers/net/wireless/broadcom/brcm80211/brcmfmac/of.c` reads explicit
  `brcm,board-type`, otherwise the **first** root compatible; `/` becomes `-`.
  `sdio.c` carries it into `fwreq->board_types[0]` and maps BCM43752 to
  `brcmfmac43752-sdio`. `firmware.c` inserts board type before extension, tries
  board-specific names, then generic fallback. For current AM6 identity, a
  board-qualified example is `brcm/brcmfmac43752-sdio.ugoos,am6.txt`.
- `drivers/bluetooth/btbcm.c:btbcm_get_board_name()` independently reads the
  first root compatible and replaces `/`. For UART, **if** controller subversion
  resolves to `BCM4362A2`, lookup order is
  `brcm/BCM4362A2.ugoos,am6.hcd`, `brcm/BCM4362A2.hcd`,
  `brcm/BCM.ugoos,am6.hcd`, `brcm/BCM.hcd`. Existing reported local name does
  not prove subversion `0x1111`; no HCI command is authorized here.

For new first compatible, future board-qualified Wi-Fi example becomes
`brcm/brcmfmac43752-sdio.ugoos,am6b-plus.txt`; conditional Bluetooth examples
become `brcm/BCM4362A2.ugoos,am6b-plus.hcd` and
`brcm/BCM.ugoos,am6b-plus.hcd`. Generic fallback order remains unchanged. Both
radios stay disabled; packet records this contract change for dependent owners.

These are source-derived names, **not selected payloads or valid calibration**.
A new first compatible affects both radios; Wi-Fi's board-type override does
not override Bluetooth naming. Coordinate R-WIFI `drd.39`, R-BT `drd.41` and
shared `linux-ugoos-am6b-radio-contract` before freezing root identity. Generic
fallback does not establish compatibility. No payload rename/copy, calibration
substitution or new override is proposed. Payload ABI, use/redistribution terms
and board-specific calibration remain unresolved with radio owners.

## Baseline effect disposition: still blocked for boot

[B-FACTS's complete inherited-consumer ledger](B-FACTS.md#complete-inherited-consumer-disposition)
is retained without narrowing parity. P-ID owns the final combined disposition,
not merely root naming. No consumer is newly declared safe here.

| Groups that must be reconciled before boot | Exact unresolved boundary / owner |
| --- | --- |
| CPUs, memory, BL31/BL32/CMA, secure monitor/efuse | Loader fixups, RAM and secure reservations; P-MEM `drd.16`. No secure-memory reads or guessed RAM size |
| Fixed/PWM regulators, clocks, initial OPPs, thermal | GPIOH_8 and AO cell-15 conflicts; 1250/1500 ns transfer and voltage differences; P-POWER `drd.26`, P-THERM `drd.28`. No guessed safe voltage or harmless-provider exemption; candidate removes DVFS/passive cooling pending verified restoration |
| SD, eMMC and independent pwrseq | SD detect active-high/low conflict (`drd.20`); eMMC reset/enumeration possible while unmounted (`drd.22`). Disabling controller alone does not suppress pwrseq GPIO acquisition |
| USB controller/PHYs and independent supplies | Main-provider `GPIOAO_7` resolves to GPIOZ_7; P-USB `drd.24` plus power owner must justify correction or isolation, including VCC_5V/shared consumers |
| SDIO/UART-A, radio pwrseq/LPO | GPIOAO_10 versus inherited GPIOX_6, shared rail/waveform/reset/wake and rights unresolved; B-RADIO and radio-contract. Missing firmware is not electrical isolation |
| Audio, GPU/VDEC, display/CEC/CVBS, Ethernet/MDIO/PHY, IR | Probe may affect clocks, DMA, pins, resets or external signals; existing specialist owners supply facts. Full non-Dolby parity remains required, including investigation of inherited CVBS connector |
| UART-AO, watchdog/VRTC, core clock/reset/pinctrl/IRQ/power providers | `ocs.4` owns safe serial attachment/recovery; P-PM `drd.36` and P-ID must reconcile running firmware state and initialization effects |
| Disabled I²C/RTC/codec and other disabled nodes | Preserve isolation pending review, but disabled DT status is not measured electrical quiescence or proof firmware disabled hardware |

Final audit must cover non-DT paths too: built-in/module selection, autoload,
rootfs startup, cpufreq, regulator late cleanup and secure/SoC-info calls. Baseline
eMMC remains unmounted/unwritten, but that alone cannot satisfy this audit.
`ocs.6` remains the first runtime integration pilot after `ocs.5`; no arbitrary
RTC enablement, loader replacement, BL301 injection or persistent boot changes.

## Candidate-specific static effect inventory — 2026-10-16

Fresh host-only traversal of retained candidate DTB `221fe654…b5bc` and config
`c9e63778…a340` covers **502 nodes; 119 compatible/reservation/GPIO entries**:
**42 DT-available, 77 unavailable through own/ancestor status**. Each entry has
an explicit group/owner in private `static-effects/disposition.tsv`; full property
values, including non-compatible descendants, remain in `nodes.json`.
`available` means DT status only, not a bound driver or approved effect.
No board access, VM startup, rebuild, schema rerun or kernel/config edit occurred.

`static-effects/source-manifest.json` verifies 38 inspected/referenced source
files against the retained build's full source manifest. `config-selection.json`
records 43 exact config selections. `y` below means built-in, `m` means module;
module availability is not a no-probe policy. Source paths below are under S's
Linux tree with the already-built three-file patch, not the vendor runtime tree.

### Surviving initialization and use paths

| Candidate nodes/group | Config and static effect / owner |
| --- | --- |
| Root, aliases/chosen, buses and HHI/AO syscons | OF population and syscon mapping remain. Root identity also affects radio lookup. Metadata/pinctrl child nodes are descriptions, not independent probes. P-ID integrates final loader/DT/rootfs manifest; `ocs.5` verifies selected bytes |
| Six CPUs, two cache descriptions, `/psci` | `ARM_PSCI_FW=y`, `ARM_PSCI_CPUIDLE=y`; PSCI SMC discovery/secondary CPU bring-up and later power operations remain. No CPU OPP/supply or `cpu-idle-states` property; no claim all idle/firmware effects disappear. `drivers/firmware/psci/psci.c`, `arch/arm64/kernel/psci.c`; P-MEM `drd.16`, P-PM `drd.36` |
| `/reserved-memory/*` | No RAM node; loader memory contract still required. Inherited no-map BL31 3 MiB at `0x05000000`, BL32 32 MiB at `0x05300000`; reusable default CMA 256 MiB, 4 MiB alignment. `CMA=y`, `DMA_CMA=y`; DT pool is distinct from config's 32 MiB fallback. `drivers/of/{fdt,of_reserved_mem}.c`, `kernel/dma/contiguous.c`; P-MEM owns fixups/non-overlap/accounting |
| `/opp-table-gpu` and seven children | Table remains available as data, but only GPU's DT OPP reference is under disabled GPU; no CPU OPP reference. It does not itself authorize/set a voltage or prove safe inherited firmware clocks. P-POWER `drd.26`, M-GPU `drd.45` |
| `/secure-monitor`, AO-secure syscon | `MESON_SM=y`: probe issues shared-buffer address SMCs and maps two 4 KiB buffers; registered `serial` sysfs read can issue chip-ID SMC. `MESON_GX_SOCINFO=y` separately finds AO-secure and reads SoC revision through syscon, despite disabled efuse. `drivers/firmware/meson/meson_sm.c`, `drivers/soc/amlogic/meson-gx-socinfo.c`; P-MEM/P-PM own handover/privacy, `ocs.5` owns rootfs read policy |
| CPU/DDR thermal sensors and zones/trips | `AMLOGIC_THERMAL=y`: **G12 uses AO-secure syscon trim reads** at offsets `0x128`/`0xf0`, not T7's SMC calibration branch. Probe enables sensor clock and config bits; thermal core polls/registers interfaces. Both cooling maps absent; passive cooling unavailable, critical trips retained but not validated safety limits. `drivers/thermal/amlogic_thermal.c`; P-THERM `drd.28` with P-POWER |
| Main/AO clock providers, 24 MHz fixed clock | `COMMON_CLK_G12A=y`, `COMMON_CLK_MESON_AO_CLKC=y`; clock registration, MPLL initialization writes, critical enables/notifiers and late unused-clock cleanup remain. G12B does **not** use G12A's top-level `g12a_init_regs`, but shared per-clock initialization still writes. `drivers/clk/meson/{g12a,g12a-aoclk,meson-clkc-utils,clk-mpll}.c`, `drivers/clk/clk.c`; P-POWER |
| HHI power-domain provider | `MESON_EE_PM_DOMAINS=y`. **Still available with VPU disabled:** six assigned clock entries request VPU/VAPB parent selection and nonzero rates 666666666/250000000 Hz. `drivers/base/platform.c` applies `of_clk_set_defaults()` before driver probe. Provider may enable VPU clocks when firmware left domain on; shutdown may power domains off. `drivers/clk/clk-conf.c`, `drivers/pmdomain/amlogic/meson-ee-pwrc.c`; P-POWER/P-PM/D-MODE `drd.61` must resolve this surviving effect before boot |
| Both pinctrl/GPIO providers and bank children | `PINCTRL_MESON_G12A=y`, `GPIO_CDEV=y`; mapping/registration and consumer mux/bias/direction operations remain, plus userspace GPIO surface. No GPIO hog exists in candidate. Only available `pinctrl-0` consumer is UART-AO, TX/RX GPIOAO_0/1. Unselected pin groups do not mean all pins are driven. `drivers/pinctrl/meson/pinctrl-meson*.c`; P-POWER and `ocs.4` |
| Main reset provider, GIC, GPIO interrupt mux, architected timer | `RESET_MESON=y`, `ARM_GIC=y`, `MESON_IRQ_GPIO=y`, `ARM_ARCH_TIMER=y`; controller registration, IRQ/timer initialization and consumer reset/IRQ operations remain. No blanket inert-provider exemption. `drivers/reset/amlogic/reset-meson*.c`, `drivers/irqchip/{irq-gic,irq-meson-gpio}.c`, `drivers/clocksource/arm_arch_timer.c`; P-MEM/P-POWER/P-PM |
| UART-AO `serial@3000` | `SERIAL_MESON=y`, console `y`; pinmux, clock enables, port reset, console/register writes and transmission are effects even without attached adapter. `drivers/tty/serial/meson_uart.c`; attachment/recovery `ocs.4`, selected console/boot evidence `ocs.5` |

The power-provider assignments are source facts, **not measured frequencies or
newly approved settings**. Do not disable a shared provider or add ignore-unused
boot arguments as an unreviewed workaround. P-POWER must select the smallest
justified change/no-change and build it; changed combined artifacts invalidate
this exact inventory and require a fresh traversal.

### Isolated or absent groups retain full parity owners

| Candidate disposition | Required follow-up owners |
| --- | --- |
| SDIO `mmc@ffe03000` and UART-A `serial@24000` disabled; no Wi-Fi/BT child, board supply, pwrseq or `wifi32k` node | `radio-contract`, R-WIFI `drd.39`, R-BT `drd.41`. `MMC_MESON_GX=y`, `PWRSEQ_SIMPLE=y`, `COMMON_CLK_PWM=y`, `PWM_MESON=m`, `BRCMFMAC=m`, `BT_HCIUART=m` remain compiled |
| SD/eMMC controllers disabled; no independent pwrseq/regulator nodes | P-SD `drd.20`, P-EMMC `drd.22`, P-POWER. No enumeration through these unchanged DT nodes; not a claim firmware stopped controllers |
| USB glue and descendant DWC2/DWC3 unavailable; both USB2 PHYs and USB3/PCIe PHY independently disabled; no USB board supplies | P-USB `drd.24`, P-POWER; ancestor-status assertion covers DWC3's absent own status |
| MAC/MDIO and independently disabled MDIO mux; internal PHY unavailable through mux | P-ETH `drd.18`; no external board PHY/reset node imported |
| Audio controllers/interfaces, audio clocks/reset arbiter and analog codec disabled; no board card, ES8388 or SPDIF DIT | `audio-contract`, `drd.43/.71/.73/.75`; no dummy supplies or erased audio parity |
| VPU/HDMI/CEC/simplefb, DSI/MIPI PHYs disabled; board HDMI/CVBS connectors absent | D-MODE `drd.61`, D-CEC `drd.69`; inherited CVBS capability question remains. Power-domain clock effects above survive |
| GPU, VDEC, canvas, DDR PMU, NPU disabled | M-GPU `drd.45`, M-DECODE `drd.47`, P-MEM, D-MODE; no accelerator/firmware acceptance or unsupported-feature inference |
| PWM pairs/clock measurement, efuse/RNG, watchdog/VRTC disabled | P-POWER, P-MEM, P-PM. Disabled watchdog driver does not stop a firmware watchdog; disabled efuse does not suppress secure-monitor/SoC-info paths |
| IR, I²C, other UARTs, SPI, PCIe, SARADC disabled; RTC/key/LED board nodes absent | P-IR `drd.30`, R-RTC `drd.38`, A-ANALOG `drd.43`, P-KEY `drd.32`, P-LED `drd.34`; P-ID/P-POWER/P-PM retain unused-controller disposition |

### Non-DT and final runtime policy handoff

- `CPUFREQ_DT=y`/schedutil does not alone establish transitions: S's
  `cpufreq-dt-platdev.c` has no matching root allowlist entry and CPU0 lacks
  OPP-v2, so this automatic creation path returns `-ENODEV`. Clock-provider
  initialization still exists; this is not a guarantee against every other path.
- Clock late cleanup remains active unless final command line changes it;
  `CLK_IGNORE_UNUSED` on some gates is not a global freeze. Regulator late
  cleanup remains compiled and can affect registered regulators; candidate has
  no fixed/PWM board regulators to register through those DT descriptions.
- `MODULES`, firmware loader, OF overlays, GPIO character devices, `/dev/mem`,
  suspend and hibernation are enabled in retained defconfig. Selected rootfs,
  initramfs, command line, autoload/udev, services, access policy and any loader
  fixups are **not frozen**. `ocs.5` must bind/review these with P-ID's artifact
  packet and specialist owners before effect approval. No permission to use
  these interfaces, load firmware, apply overlays or change services follows.
- `ocs.4` observation/recovery remains unmet; no UART/spare unit and no accepted
  alternative. That blocks boot, not this offline inventory. No PCB-photo
  prerequisite is reintroduced. No new implementation gap or terminal leaf is
  created by recording existing provider effects; existing owners remain.

Fresh checks: host `fdtget` traversal/status assertions, all-entry ownership and
source/config checks, and existing `tests/test-am6b-dts.py` **compiled-property
checks against retained DTB** pass. This reruns property assertions, not dtc,
DT schema, full kernel compilation or hardware tests. Private reproduction and
limits: `static-effects/README.md`.

## Smallest remaining implementation and checks

User's five-step request permits an explicitly offline source candidate before
physical/loader boot gates are resolved. Current three-file Linux change includes
G12B directly, not W400/AM6 or S922X OPP tables. UART-AO is the only newly enabled
external interface. No RAM size, board regulator, pwrseq or GPIO assertion is added.
Independent USB PHYs, MDIO mux, GPU/video/canvas, DDR PMU, efuse, RNG, clock
measurement, VRTC and watchdog are explicitly disabled; remaining controllers
inherit disabled status. CPU103's lone unresolved OPP reference is removed.

CPU/DDR cooling maps are removed because CPU/GPU cooling implementations are
unavailable; sensors and critical trips remain. **Passive cooling is unavailable;
this is not a boot candidate.** Core providers still have probe effects, initial
firmware clocks/state are unvalidated, and disabling watchdog driver does not stop
firmware watchdog. Secure reservations remain inherited and unvalidated. P-MEM,
P-POWER, P-THERM and existing recovery/runtime gates must resolve these issues;
no functionality is removed from required parity.

Focused source check failed before board existed, then passed. Two clean DTB
builds, compiled-property assertions and schema checks now pass (below).
Missing hardware facts block boot/full acceptance, not this narrowly declared
offline coding work. No deeper new driver/API gap was
established; existing owners and P-LOADER `drd.79` cover remaining qualification
and boot gates. **Offline closeout follows final review and verified preservation;
it does not wait for serial boot or downstream safety packages.**

Affected paths to review at that boundary:

- `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dts`,
  `meson-g12b-w400.dtsi` and their includes: reuse source, but do not mutate
  shared AM6/W400 behavior for an unproven AM6B fix.
- New independent board filename only after naming evidence;
  `Documentation/devicetree/bindings/arm/amlogic.yaml` and DTS `Makefile`.
- `scripts/build-baseline.sh` hardcodes the current target in both make and
  artifact manifest. A changed target needs explicit caller/test review,
  including `tests/test-build-baseline.sh`; preserve historical B-STABLE evidence.
- Radio board-qualified lookup/fixtures; no driver change unless independently
  established. Parent gitlink cannot advance to unreachable local-only commits.

User's implementation request and subsequent explicit approval `0n4` cover
these source edits and exact isolated DTB/schema validation, not boot or a new
full Image/modules build. B-STABLE Image/modules are historical reused components;
no C driver/config change was made. Candidate DTB/config manifests are fresh.
Complete probe/module/rootfs policy review remains a boot prerequisite. Schema
success cannot catch an in-range wrong GPIO provider.

Before `ocs.5`, existing recovery gate and exact target/media/effect approval
must cover selected loader procedure. Required observation must bind actual
selected image/DT, post-fixup reservations, target and boot behavior to the
candidate. Current `ocs.4` serial requirement is unmet; no alternative has been
accepted. Inventory, source checks and unchanged AM6 builds cannot pass that gate.

## Approved build evidence — Step 4

Approval `0n4` bound exact three-file patch SHA-256
`5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d`,
test SHA-256 `f34b521e6e07a238301d6bcf5a024367d598f04eb7f3116254f848ba3fee038f`,
existing S source and existing isolated `am6b-build` / `am6b-baseline` environment.
Preflight verified stopped state, image digest/resources, no host mounts or
published ports, unchanged default VM/context, cached pinned toolchain and free
space. Narrow read-only Git verification/archive of S was expressly permitted;
no ref/index/commit/remote writes or parent gitlink change.

Pristine full S archive (94874 files/links) populated new case-sensitive
`/workspace/drd.15/linux`; old `drd.9` source/builds remained untouched. Exact
patch dry-run/application and post-application hashes passed. An initial space
check stopped because minimal container lacked `awk`; host stdlib check resolved
that without installing anything or creating the directory early. Cached Nix
kernel shell ran offline with unchanged flake/lock. Two initially absent output
directories used ARM64 defconfig; no source/config repair was needed.

| Fresh evidence | Result |
| --- | --- |
| `DT_SCHEMA_FILES=arm/amlogic.yaml dt_binding_check` | PASS; binding, yamllint and style stamps present |
| Candidate and original target with `CHECK_DTBS=1` | PASS; no warning/error diagnostics found |
| Two clean candidate DTB/config manifests | Identical; compiled-property checks pass for both |
| Candidate DTB SHA-256 | `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc` |
| Unchanged original AM6 DTB | `4ab7485dc778c3508f54597cc2cfb143095afe0d78522a541524db44dcf3ac0c`, same as B-STABLE |
| Config | `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`, same as B-STABLE |
| Direct `dt-validate -m -s processed-schema.json` | Exit 0, empty output |
| Source files and symlinks after builds | Hash/link manifests unchanged |
| Dedicated container and VM | Stopped after evidence capture; default VM stayed stopped |

`tests/test-am6b-dts.py` uses `fdtget`, not a handwritten DTS parser, to check
compiled root identity/console, effective disabled states including independent
PHYs, absent fabricated RAM/supplies/pwrseq/CPU OPPs, six CPU descriptions and
retained critical trips. It explicitly reports unavailable passive cooling and
no boot acceptance. Static review of this exact candidate found no issues:
`runtime:delegated-results/6146639b-2c56-4b9e-ba6b-b8a489569308/child-0.json`.

Private reproducible command script: `build-candidate.sh`; exact input/source
manifest: `candidate-manifest.json`; evidence: `build-evidence/`, `build-run.txt`,
preflight and stopped-state JSON. Host independently verified transferred DTBs,
config and manifest equality. About 36 MiB evidence retained; guest free remained
about 21 GiB. No full Image/modules rebuild, real-board probe, serial boot or
hardware acceptance occurred. Decision `140` selects a portable patch series against official S. Public
[`candidate patch`](../../patches/linux/0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch)
is byte-identical to the built input; [reproduction](../linux-sources.md#downstream-patch-series)
keeps original baseline script semantics and makes patched test inputs explicit.
No downstream remote or parent gitlink change is needed. Inspection checkout
edits are a disposable view of the committed patch, not its canonical storage;
removing that exact view requires separate scoped approval and byte/hash checks.
Final bounded source/evidence review found no issues:
`runtime:delegated-results/10fd6346-7bcd-4460-bd93-17260ba851a0/child-0.json`.
Fresh local evidence checks are retained in `candidate-final-checks.txt`; they
also verify the stopped environment and do not upgrade offline results to boot
or full P-ID acceptance.

## Reproducible checks and limits

Candidate check, from project root with the patch applied to the explicitly
selected source and a retained/built DTB (see [reproduction](../linux-sources.md#downstream-patch-series)):

```sh
python3 tests/test-am6b-dts.py "$DTB" "$SRC"
```

Actual: **PASS** for independent identity, binding/Makefile registration and
unchanged AM6/W400 hashes. Historical source-only invocation without arguments
checked the then-patched `linux/` inspection copy and reported compiled checks
NOT RUN; it is not a test for a clean unpatched S checkout.
Both approved guest builds separately passed the compiled checks using candidate
DTB and explicit Linux source path. Results: `candidate-source-checks.txt` and
`build-evidence/candidate-check-{1,2}.txt`.

Historical pre-candidate checks below used private `check-identity.py`; its
clean-S assumptions no longer apply. Do not rerun it as candidate validation.

Expected: clean pinned S; 12 exact stable source files and three D22 blobs;
six unchanged includes; verified retained DTB/config hashes and decoded root;
installed/live DT hash distinction; static source assertions for both radio
lookup paths; existing independent pwrseq/supply entries in retained inventory;
valid report links and explicit incomplete disposition.

Actual focused check: **PASS** for the assertions above; output retained in
`identity-check.txt`. Private `source-manifest.json` records commit/blob/SHA-256
identities; `inputs.sha256` records exact local inputs. No executable
driver/firmware test is represented by the static assertions. Initial offline
read-only boundary review returned no findings (`review.json`; delegated result
`runtime:delegated-results/417063e8-872d-43e0-a52f-aee55fab03b9/child-0.json`).
Project environment/diff checks are retained in `final-checks.txt` before commit.
This validates the partial report, not the missing implementation or hardware.

Read-only pass evidence: `live-preflight.json`, `version-fields.json`,
`live-boot-metadata.json`, `live-loader-metadata.json`, `live-loader-version.json`.
`inspect-boot.py` and `inspect-loader.py` retain artifact/script inspection code;
`collection-commands.md` records SSH options, bounds and other exact reads.
Local `check-inspection.py` covers bounded reads, cumulative limit, leaf/parent
symlinks and nonregular rejection, not a full synthetic end-to-end collector.
`test-loader-inspection.py` failed before its implementation existed, then passed
valid/invalid container size/type/CRC and version-hint redaction fixtures.
Pre-execution safety review of `inspect-boot.py` found no blockers (private ref
`runtime:delegated-results/42bb8032-5a3e-4e6e-9ea0-34ec904d8f35/child-0.json`).
New pass verification is retained separately in `read-only-final-checks.txt`;
no new kernel build/schema result or original runtime acceptance is claimed.

Not verified: physical PCB/SoC/RAM population, executed loader/version and
complete handover/reservation contract, electrical facts, firmware rights,
serial boot, complete actual probe order or parity.
Observed stored/live semantic fixups and script correspondence are now evidenced,
not execution-attested. Existing B-STABLE build/schema evidence remains historical;
this packet makes no no-change acceptance claim. Missing facts block full
acceptance, not required non-Dolby scope. Build VM remains stopped.
