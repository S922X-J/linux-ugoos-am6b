# P-ID — board identity and minimal DTS

**Work:** `linux-ugoos-am6b-drd.15` · **Date:** 2026-10-16
**Partial; implementation and boot acceptance blocked.** No AM6B filename,
compatible, safe baseline patch or new build selected. This report does not
satisfy the whole offline package or its runtime validation `ocs.5`.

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

Tracked outputs are this report and the
[passive collection proposal](../../.pi/plans/2026-10-16-p-id-passive-collection-plan.md).
Kernel, binding, Makefile, config, build script, source pin and firmware remain
unchanged. Initial offline phase made no board connection. The subsequent
read-only pass below uses the user's new explicit permission, not historical
permissions. No probe, measurement, firmware acquisition/load, VM startup,
service change, reboot, boot, deployment or publishing occurred.

## Identity and source-to-artifact ledger

| Layer | Exact evidence | Limit / missing link |
| --- | --- | --- |
| Intended fixture | User-designated AM6B+; prior R22 observation reports `UGOOS AM6B`, compatible `amlogic, g12b` (space preserved), DT ID `g12b_AM6b_b4g` | No PCB revision/markings, board-population correspondence or physical RAM/SoC identification recovered; software strings are not physical proof |
| Installed reference | CoreELEC 22.0-Piers_rc1; Linux 5.15.196 / aarch64; advertised C22 `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` | Identity freshly matched below; Amlogic-no device classification remains prior evidence; no running config recovered |
| Reference source | K22 `968a93c28223f72ff94e706eabb0277292bac878`; D22 `4dbe1c27ae176fde4c1cbef7506618fd7f62b976` | Recipe/source correspondence, not reproduced installed binaries |
| Installed image | `/flash/kernel.img`, SHA-256 `e22e42506a92fcae1a185f1a26bcb58b3f3b33812f7630777c0e6387b358c7ec` | Stored-file identity, not proof loader selected these bytes |
| Installed rootfs | `/flash/SYSTEM`, SHA-256 `6cc8c66a516361a87f6244c850337844acb55895b4d8fe932b72ea8681419e94` | No selected mainline rootfs or startup/module policy |
| Installed DT | `/flash/dtb.img`, SHA-256 `abf2a8d01439d71e5147537cba36286f7ebd259ffe818a5c95374fd57cce19c4` | Exact bytes not retained; no proof selected by loader |
| Observed live FDT | `/sys/firmware/fdt`, SHA-256 `ab0b6116ea385f5f5a866f89e698b71d38f4a522aca371b3e9621563008856bb` | Hash differs from installed DT; cause unknown. No raw FDT retained because it may contain unit identifiers |
| Loader / secure firmware | Still not identified; cached `androidboot.bootloader` is present but not a validated version; two named chosen-version properties absent | Need attributable version/build and selected image/DT path, transformations, memory/secure fixups and nonpersistent handover procedure; no bootloader/firmware payload acquisition implied |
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
The DTS Makefile selects `meson-g12b-ugoos-am6.dtb`. No new filename or compatible
is chosen here. A later distinct board description must justify exact naming and
fallback compatibility, preserve attribution and add binding/Makefile coverage.
Do not silently relabel existing AM6 for all its users.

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
| Fixed/PWM regulators, clocks, initial OPPs, thermal | GPIOH_8 and AO cell-15 conflicts; 1250/1500 ns transfer and voltage differences; P-POWER `drd.26`, P-THERM `drd.28`. No guessed safe voltage, disabled cooling or harmless-provider exemption |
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

Before coding, obtain attributable PCB/population and loader/selected-DT evidence;
reconcile safety facts with owners above. Then freeze exact board file/compatible,
independent consumers to disable, remaining authorized probe effects and selected
rootfs/config. If evidence establishes a deeper driver/API gap, create exact
implementation/build children blocking runtime validation and attach every added
terminal leaf directly to `drd.7` before coding. No speculative child or new driver
is justified by missing identity evidence alone; **drd.15 stays unfinished**.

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

Before implementation/build effects, obtain bounded authority for these exact
files/stack and verified case-sensitive full build environment. No permission
is inherited from B-STABLE. Required checks: failing/repeatable identity/provider/
status assertions first, relevant `dt_binding_check`, `CHECK_DTBS` target and
direct `dt-validate`, reproducible Image/modules/DTB build with manifest, then
review flattened DT against complete probe/module/rootfs policy. Schema success
cannot catch an in-range wrong GPIO provider.

Before `ocs.5`, existing recovery gate and exact target/media/effect approval
must cover selected loader procedure. Serial evidence must bind actual selected
image/DT, post-fixup reservations, target and boot behavior to the candidate.
Inventory, source checks and unchanged AM6 build results cannot pass that gate.

## Reproducible checks and limits

Run from project root:

```sh
python3 .pi/runs/linux-ugoos-am6b-drd.15/P-ID/check-identity.py
```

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

Not verified: PCB/SoC/RAM population, loader/version/selected bytes/fixups,
physical electrical facts, firmware rights/compatibility, new candidate build,
serial boot, complete actual probe order or hardware parity. Existing B-STABLE
build/schema evidence is retained at its original scope; this packet makes no
no-change acceptance claim. Missing facts block implementation/acceptance, not
required non-Dolby scope.
