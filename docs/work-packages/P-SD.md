# P-SD — Removable SD detection and I/O

**Owner:** `linux-ugoos-am6b-drd.20` (offline); runtime: `drd.21`.
**Checkpoint:** 2026-10-17. **Not complete; no SD hardware acceptance.**

Contract: [packet rules](../non-dolby-work-packages.md#packet-rules),
[acceptance](../non-dolby-acceptance.md), [platform evidence](../platform-evidence.md),
[B-FACTS](B-FACTS.md#f5--sd-emmc-and-symbolic-translation),
[B-STABLE](B-STABLE.md), [P-ID](P-ID.md).
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.20/P-SD/`.

## Decision

**Do not flip upstream card-detect polarity.** The apparent active-high vendor
versus active-low upstream conflict is explained by the driver: D22 negates the
GPIO helper result; S uses that result directly. With the inspected declarations,
both interpret physical low as card present. This resolves the source semantics,
not measured wiring, bias, installed binary behavior or successful detection.

Reuse upstream MMC, GPIO, pinctrl and regulator interfaces. No driver, binding,
DTS, configuration, patch-series or gitlink change is selected at this checkpoint.
The independent AM6B+ candidate still disables SD. Its static check is not an SD
no-change build/validation result. Supplies, safe enablement and actual I/O remain
open in `drd.20`; inventory alone cannot close it or pass `drd.21`.

## Source and rights ledger

| Key | Exact input and use |
| --- | --- |
| S | Linux v7.2.11 `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`, selected by B-STABLE. This package does not refresh the pin. |
| Candidate | S plus `patches/linux/0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch`; P-ID DTB SHA-256 `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc`. SD remains disabled. |
| K22 | linux-amlogic `968a93c28223f72ff94e706eabb0277292bac878`: MMC core parser and GPIO helper. |
| D22 | common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`: matching AXG host driver and AM6B/W400/CoreELEC DTS declarations. |
| V | Historical linux-amlogic `5ad4836e9c34a20ae8b64da126d70c5c0ee3ec3f`: AM6B 4g include chain and older `amlsd` implementation. Not current installed software. |
| R22 | Retained `drd.1-platform/evidence/live-detail.txt` and MMC inventory in the cited platform report; no new target collection. Software descriptions, not voltage or throughput measurements. |

`source-manifest.json` records 37 files with revision, path, Git blob and SHA-256.
Fetched D22 blobs match the retained complete tree; K22 blobs match the exact-ref
GitHub directory response. Fetch wrappers and normalized bodies are both retained;
only the helper's extra terminal newline is removed when the Git hash proves it.
Local S/V files are checked against their immutable Git objects.

The S host driver and inspected S MMC core files are `GPL-2.0-only`;
D22 host sources carry `(GPL-2.0+ OR MIT)` notices. S Meson MMC binding is
`(GPL-2.0-only OR BSD-2-Clause)`, and S board DTS is `(GPL-2.0+ OR MIT)`.
V `amlsd` retains its GPLv2-or-later notice. No vendor code or binary is imported
into the candidate. No new external firmware is selected for removable SD.
Existing loader rights/handover remain P-ID/P-LOADER concerns; source licenses do
not license firmware. Future card-test content must be owned or lawfully usable;
unit/card identifiers and raw target records stay private.

## Detection reconciliation

Source line numbers below refer to normalized files, not the five-line HTTP
metadata prefix in `*.fetch.txt`.

- D22 `drivers/mmc/host/meson-gx-mmc.c:4690` matches
  `amlogic,meson-axg-mmc`, the retained SD compatible. The separately inspected
  `meson-g12a-mmc.c` matches a different compatible and is not the selected path.
- D22 `meson-gx-mmc.c:3487–3495,4111` installs `meson_mmc_get_cd()`, calls
  `mmc_gpio_get_cd()`, then returns `!status` for valid 0/1 reads.
- K22 `drivers/mmc/core/host.c:325–343` requests CD with override disabled;
  `slot-gpio.c:84–96,189–206` reads a logical GPIO and applies `cd-inverted`
  through the descriptor. The inspected board SD declarations do not add it.
- S `drivers/mmc/host/meson-gx-mmc.c:1128` uses `mmc_gpio_get_cd()` directly;
  S W400 selects main-provider `GPIOC_6 GPIO_ACTIVE_LOW`. K22/D22 use
  main-provider `GPIOC_6 GPIO_ACTIVE_HIGH`. B-FACTS verifies different numeric
  provider offsets (S 47, D22 48); copying numeric cells across trees is wrong.

| Raw CD level | D22 active-high descriptor, then `!status` | S active-low descriptor, no driver inversion | Incorrect S copy of vendor active-high flag |
| --- | --- | --- | --- |
| 0 | Present | Present | Absent |
| 1 | Absent | Absent | Present |

This table assumes valid reads and the inspected source/declarations, not an
attestation of the running binary or the physical connector. `cd-inverted` is
another inversion, not a corrective property to add blindly. D22 treats only
`-EINVAL` as present; other negative results are negated to zero. The supplied
K22 helper returns `-ENOSYS` when no CD GPIO exists. S propagates that helper
error rather than applying the vendor wrapper. Do not port these error semantics.

Both core parsers default to 200 ms debounce. Generic GPIO IRQ handling uses
both edges and falls back to polling when IRQ setup fails. Neither source path
proves actual bias, debounce quality, hotplug behavior or interrupt delivery.
The S data/CMD pin group has pull-ups; it does not establish CD-pin bias.

D22 also contains `meson_mmc_cd_detect()` and SD/UART multiplexing logic
(`meson-gx-mmc.c:3930–4033`). Its sampler is asymmetric and its UART classifier
has no overall timeout. No caller/registration for that detector was established
in the inspected files; generic K22 GPIO IRQ handling does not call it. Board UART
pinctrl entries are commented out. Historical V has additional SD/UART/JTAG pin
states. These remain applicability questions, not working AM6B+ capabilities or
reasons to copy vendor routines. No diagnostic adapter or pin switching is approved.

## Capability and electrical inventory

| Dimension | Positive/negative evidence | Remaining requirement |
| --- | --- | --- |
| SD host and data path | S/D22 describe controller B at `0xffe05000`, AXG compatible, four data bits; upstream implementation exists. Candidate currently disables it. | Establish exact physical slot and qualified board enablement; no enumeration claim. |
| Default/high-speed SD | V W400 `sd` child sets 400 kHz minimum/50 MHz maximum and SD/MMC high-speed caps. D22 W400's 200 MHz parent value is overridden to 50 MHz by `coreelec_g12b_common.dtsi`; R22 reports 50 MHz. S W400 sets SD high-speed/50 MHz. | Enumerate actual negotiated legacy/high-speed modes and 1-/4-bit use with an identified card; 50 MHz is a declaration, not measured throughput or safe timing margin. |
| UHS and 1.8 V | D22 common include deletes SDR12/25/50/104 flags; S W400 has no UHS declaration. This does not establish all hardware capability exclusions. | Keep unresolved supported-mode questions visible; no UHS/DDR or voltage-switch enablement without board-specific evidence. SDHC/SDXC capacity coverage and any removable MMC/SDIO support are unqualified, not inferred from generic core support or `cap-mmc-highspeed`. |
| VMMC/VQMMC | S W400 connects both to fixed VDDAO_3V3. D22 SD supply references are commented out. D22's VDDIO_C node cites P200 schematics, and CoreELEC deletes its GPIO. | Resolve actual AM6B+ slot-power and signal-rail topology, control polarity, shared consumers, safe levels and ramp/settle requirements with P-POWER `drd.26`. Never copy unrelated-board rail constants. |
| Voltage callback | D22 returns success if both supply handles are missing (`meson-gx-mmc.c:3538–3566`); S without VQMMC accepts only 3/3.3-V signaling (`:1086–1108`). | A successful callback is not evidence of an electrical switch. No fabricated dummy supply or claimed 1.8-V transition. |
| Detect/hotplug | Source semantics agree on low-present; retained collection found no SD card in MMC list. | Empty-slot state alone cannot qualify polarity. Bind inserted/removed observations, bias and debounce to exact slot/card; test idle removal/reinsertion before any separately reviewed in-flight case. |
| Write protection | S/D22 declare `disable-wp`; no physical WP sensing evidence. | Do not treat adapter lock tab or this property as a write-safety guard. |
| I/O integrity/performance | No measured removable-SD result in retained packet. | Matched vendor/mainline fixture, mode, workload, duration and sustained-rate comparison; no unexplained regression, corruption or unhandled I/O errors. |
| Power/state recovery | Generic power handling exists; no slot power-cycle/suspend/resume result. | Qualify supported startup, error recovery and PM restoration with P-PM `drd.36/.37`; no power-cut/removal stress inferred. |

No supported capability is dropped. Missing fixtures or evidence block acceptance.
The board-specific mode inventory is not yet complete; generic driver capabilities
and comments cannot fill it.

## Smallest implementation boundary and checks

Once electrical facts justify enablement, review an additive change to the
independent `arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dts`, not a
polarity edit to shared AM6/W400. Reuse upstream host, C-bank pin groups and
standard regulator bindings. The exact rail nodes/flags remain unselected.

Review surfaces before that change:

- `drivers/mmc/host/meson-gx-mmc.c`, `drivers/mmc/core/{host,slot-gpio,regulator,sd}.c`;
  no driver change justified by this investigation.
- Independent board DTS; shared W400 and `meson-g12-common.dtsi` as comparisons.
- `Documentation/devicetree/bindings/mmc/{amlogic,meson-gx-mmc,mmc-controller,mmc-controller-common}.yaml`.
- `tests/test-am6b-dts.py`: currently requires SD disabled. Preserve its original
  candidate fixture; add a separately identified SD-enabled fixture/check rather
  than silently dropping the disabled-controller assertion.
- Ordered portable patch series and source reproduction docs. Do not change the
  baseline script's historical target or advance the gitlink to local-only code.

Before implementation: focused checks must reject a wrong provider, pin, polarity,
missing/mismatched supplies and unauthorized timings while preserving disabled
eMMC/SDIO and independent-board identity. Then approved case-sensitive build,
MMC/regulator binding checks, target-DTB validation, compiled-property checks,
unchanged original AM6 target and pinned Image/modules evidence. Schema alone
cannot detect an in-range wrong GPIO provider or prove a rail safe.

No deeper driver gap is established, so no speculative implementation child is
created. `drd.20` retains unresolved qualification and candidate/build work. If
facts reveal a deeper state/API gap, create its exact implementation/build child
before coding and make it block `drd.21`; every new terminal leaf must directly
block `drd.7`. This checkpoint changes no dependencies or acceptance criteria.

## Runtime fixture contract — not an executable test grant

`drd.21` owns full runtime acceptance after its existing baseline/recovery/pilot
gates. Safe boot-SD qualification for `ocs.5` remains distinct; it cannot wait on
a runtime leaf that itself requires baseline boot. Offline analysis has no UART
or boot prerequisite. New collection or physical attachment needs its own bounds.

Before any SD I/O, freeze these currently missing fields privately:

1. Exact unit, physical slot, disposable card identity/capacity, host/controller
   association, block device and partitions. Do not rely on `mmcblkN` ordering.
2. Current mounts/holders and root/boot dependencies, automount policy, backup
   requirements and independent recovery. Never remove the active root/boot card.
3. Vendor/mainline source/config/DT/loader and userspace identities, card modes,
   lawful deterministic data/hash, precise workload, byte count, duration and
   measurement method. Select expectations before observing results.
4. Explicit byte/LBA intervals for every write, including partition/filesystem
   metadata if applicable. Prefer a pre-existing sacrificial fixture; creating it
   is itself a separately approved effect. No internal eMMC access/write is implied.
5. Ordered insertion/enumeration/read checks, approved bounded write/readback only
   if granted, checksum comparison, synchronized idle removal and reinsertion.
   No blanket `mmc_test`, format, discard, stress or power-cut command.
6. Stop on identity/mount drift, unexpected internal-device access, bad detect,
   rail uncertainty, voltage/timing mismatch, I/O errors, corruption or lost
   control. Stop further effects and preserve evidence; rollback must not add an
   unapproved destructive write. Record exact recovery before execution.

## Fresh evidence and remaining gates

From project root:

```sh
python3 -I -B .pi/runs/linux-ugoos-am6b-drd.20/P-SD/check-sources.py
PATH=/nix/store/52xxmh7wpswd3dwzvzpy6xng4rcacqg3-dtc-1.7.2/bin:$PATH \
python3 -I -B tests/test-am6b-dts.py \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/build-evidence/meson-g12b-ugoos-am6b-plus.dtb \
  .pi/runs/linux-ugoos-am6b-drd.15/P-ID/closeout/candidate-source
```

- Source identities, call-path assertions and valid-read polarity truth table:
  **PASS**, including opposite-result controls for an incorrect active-high S copy.
  This is a source-bound model, not C execution or a physical measurement.
- Existing candidate source/compiled-property check: **PASS**, including disabled
  SD. First invocation lacked `fdtget` on PATH; the documented already-installed
  dtc path resolved it without installation or configuration changes.
- Independent bounded source review agreed on the inversion and supply limits;
  parent verified the matching AXG path. Private README records review provenance.
- New SD-enabled build/schema checks: **NOT RUN**; no candidate selected or build
  authority obtained. Existing B-STABLE/P-ID results are historical, not SD parity.
- Physical supply/detect/timing qualification, disposable-media fixture and all
  card I/O: **NOT RUN**. No board access, VM startup, firmware load or kernel edit.

The user confirmed neither electrical evidence nor a known-good disposable card
is available and selected preservation of this offline checkpoint, leaving
`drd.20` unfinished. No device-check preparation or new effects follow.

Next gate: obtain attributable AM6B+ electrical/slot evidence and exact disposable
fixture details; review the smallest collection or candidate/build proposal.
`drd.20` stays open. `drd.21` and `ocs.5` remain blocked by its unfinished work.
