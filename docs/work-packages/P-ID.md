# P-ID — board identity and minimal DTS

**Work:** `linux-ugoos-am6b-drd.15` · **Date:** 2026-10-16
**Partial; independent source candidate implemented, build/schema passed.**
Selected `meson-g12b-ugoos-am6b-plus.dts` / `ugoos,am6b-plus` for the user-identified
product, not a measured PCB revision. No boot-ready candidate or hardware
acceptance. Full P-ID acceptance and runtime validation `ocs.5` remain open.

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
permission does not authorize boot or build-VM startup. No probe, measurement,
firmware acquisition/load, board service change, reboot, boot, deployment or
publishing occurred. Subsequent approval `0n4` authorized one isolated build-VM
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
| Loader / secure firmware | Cached hint says `U-Boot`, not a version; installed `aml_autoscript`, `cfgload` and `cfgload_env` match pinned C22 source/recipe | Executed loader binary/version, secure firmware identity and nonpersistent handover still unproven; static correspondence is not execution evidence |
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

## Source findings and naming decision

Fresh inspection uses S, not the matrix's historical U. The six-file AM6 include
chain remains byte-identical to U `8d3ae59288f1e7d58d76558a6ee96d533bc5019f`:
AM6 → W400 → G12B / S922X → G12 → G12-common. B-FACTS retains the full flattened
565-node inventory and 141 compatible/reservation/GPIO entries, including
status inherited from ancestors. This packet hashes those retained inventories;
it does not claim another complete traversal or driver-effect audit.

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

## Baseline effect disposition: still blocked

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
established; existing owners cover remaining gates. **drd.15 stays unfinished**.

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
must cover selected loader procedure. Serial evidence must bind actual selected
image/DT, post-fixup reservations, target and boot behavior to the candidate.
Inventory, source checks and unchanged AM6 build results cannot pass that gate.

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
edits remain present; cleanup/deletion was not authorized by that format choice.
Final bounded source/evidence review found no issues:
`runtime:delegated-results/10fd6346-7bcd-4460-bd93-17260ba851a0/child-0.json`.
Fresh local evidence checks are retained in `candidate-final-checks.txt`; they
also verify the stopped environment and do not upgrade offline results to boot
or full P-ID acceptance.

## Reproducible checks and limits

Current source check, from project root:

```sh
python3 tests/test-am6b-dts.py
```

Actual: **PASS** for independent identity, binding/Makefile registration and
unchanged AM6/W400 hashes; source-only invocation reports compiled checks NOT RUN.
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
