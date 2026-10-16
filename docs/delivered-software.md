# Delivered CoreELEC software inventory

**Historical CoreELEC 21 / kernel 4.9 evidence.** Device upgraded since this
inspection; see [current CoreELEC 22 refresh](delivered-software-22.md).
The accompanying `delivered-software.sha256` remains historical, not current.

Inspected 2026-10-15 under `linux-ugoos-am6b-ocs`. User vouches for installation
being as advertised on this board. This assurance is accepted as installation
provenance; a signed-image or reproducible-build verification was not requested.
**Scope is delivered-software collection, not recovery readiness.** No UART or
electrical measurements are prerequisites for this inventory.

Board access was read-only: metadata, existing logs, source/script text and
SHA-256 calculations. No firmware/module bytes or NVRAM contents copied off the
board; no raw disk image, probe, service operation, mount, install or boot.
Reading SSH/logs may generate ordinary audit records. No loader script was run.

## Identity and artifact record

- CoreELEC official `21.3-Omega_nightly_20251102`, Amlogic-ng.arm.
- Reported build commit **C = `ae568d46f2c86d346294f4527cdde022acdcb7a0`**.
- Kernel `4.9.269`, AArch64; build string `#1 SMP PREEMPT Sun Nov 2 21:42:31 IST 2025`.
- Existing USB Cruzer Blade supplies `/flash` (read-only) and `/storage`;
  root is squashfs. Android `/vendor` is separately mounted read-only.
- [26-entry artifact manifest](delivered-software.sha256) records boot files,
  selected modules, firmware, NVRAM hash and installed Dolby loader. Absolute
  paths refer to the board, not this checkout. Symlink hashes cover target bytes.

Hashes identify observed files, not signatures, redistribution rights or proof
of which bytes were loaded earlier. No full storage backup was attempted.

## Selected versus merely installed firmware

| Component | Evidence | Conclusion |
| --- | --- | --- |
| Wi-Fi | Existing kernel log: `Final fw_path=/usr/lib/firmware/brcm/fw_bcm43752a2_ag.bin`; `Final nv_path=/usr/lib/firmware/brcm/nvram_ap6275s.txt` | Driver reported selecting these files; their current hashes are in manifest |
| Wi-Fi running firmware | `Firmware: wl0: Dec 4 2019 01:55:28 version 18.35.387.11 (wlan=r853831) FWID 01-ae9dfd3b` | Firmware-reported version/ID, stronger than filenames alone; not firmware memory readback |
| Wi-Fi alternatives | Installed `fw_bcm43752a2_ag.bin`, `_apsta.bin`, `_p2p.bin` hash identically | These installed names currently resolve to identical bytes, not three distinct builds |
| Android Wi-Fi | Vendor AP6275 `.bin`/`_apsta.bin` match CoreELEC binary hashes; vendor CLM matches CoreELEC CLM hash | Exact observed cross-installation byte identity |
| Bluetooth | Existing service log: `Searching for patch: BCM4362A2.hcd`, `Patch found: /etc/firmware/brcm/BCM4362A2.hcd` | Patch selected/found by service; log alone does not prove successful controller execution |
| Bluetooth aliases | Selected path symlinks into base firmware overlay; SHA-256 equals installed `BCM43752A2.hcd` and `43752A2.hcd`, 59061 bytes | Name difference is not a different payload in this installation |
| Media microcode | Installed `video/video_ucode.bin` and `video/h264_enc.bin`, both hashed | Available files; selected microcode for any particular playback was not observed |

Bluetooth service is active/running. Packaged service runs `hciattach` with
`/dev/ttyS1`, `bcm43xx`, initial 115200 and target 2000000 baud. A separate
patchram template also exists; its existence is not evidence it ran. No HCI
query, radio scan or connection test was issued. Existing log output was scoped
to firmware/module facts and MAC address patterns were redacted before display.

## Modules and Dolby distinction

Installed `dhd.ko` lives under `ap6xxx-aml`; its metadata says `GPL and additional
rights`. `hci_uart` version 2.3 and `btbcm` version 0.1 report GPL. These three
have `4.9.269 SMP preempt mod_unload modversions aarch64` vermagic.
`mali_kbase` reports `r12p0-01rel0 (UK version 11.7)`, GPL, same kernel vermagic.
`amvdec_h265` also reports GPL and that vermagic. Hashes are recorded, not binary
compatibility conclusions. Loaded decoder names include H.265, H.264, VP9 and
AV1 modules; a multi-SoC AV1 module does not establish S922X AV1 capability.

Two different Dolby artifacts exist:

| File | Module metadata | Interpretation |
| --- | --- | --- |
| `/flash/dovi.ko` | `4.9.y SMP preempt mod_unload modversions aarch64`; license field `AML` | Separate AArch64 artifact; hash starts `5ffe2348` |
| `/android/vendor/lib/modules/dovi.ko` | `4.9.y SMP preempt mod_unload modversions ARMv7`; license field `GPL` | Different ARMv7 artifact; hash starts `f96fd14c` |

These are self-declared module fields, not a legal rights determination.
`dovi` is loaded with sysfs taint `PO`; existing log reports license `AML` and
symbol-version disagreements for `module_layout` and `register_dv_functions`.
This is consistent with the USB artifact, but **not an exact loaded-file proof**.
No retained matching loader path message was found in the inspected boot journal.
`modinfo dovi` by name fails because it is outside normal module indexing;
explicit file-path metadata succeeds.

Installed `/usr/lib/coreelec/dovi-loader` matches [source at C][loader] exactly:
3717 bytes, SHA-256 `a3267bb57a52f726eb38bd3683af261ff52b9de12a617a6cb452b12389705e11`.
Its ng load order is `/storage/.config/dovi.ko`, `/flash/dovi.ko`,
`/storage/dovi.ko`, vendor `dovi.ko`, then vendor `dovi_vs10.ko`, returning on
successful insertion. The two storage candidates and vendor VS10 file are
currently absent. Current files/order do not prove their state at earlier boot.
The loader mounts vendor storage and inserts/removes modules when executed;
we read it as text only.

## Open build source: exact input mapping

Official recipes at C were fetched as complete text, HTTP 200, without executing
build code. Package `GPL` labels do not establish the rights of every included
firmware blob. Recipe archive checksums were inspected but archives were not
downloaded or independently hashed.

| Component | Recipe-selected source revision | Source evidence |
| --- | --- | --- |
| Kernel | `0241805fd0dc6ef5d0ab17d5dcd58e1eb75a0d13` | [Prior recipe trace](rtc-radio-dependencies.md); same inspected board/RTC/Wi-Fi-glue files as V |
| ap6xxx Wi-Fi driver | `c952e40780e1278a5fe2105acf6d6f1622ea4a9b` | [ap6xxx recipe][wifi] |
| Broadcom firmware package | `cc05b0e463ce966d1ccf0230cffa50f7f4dd3376` | [Firmware recipe][firmware]; creates aliases from HCD embedded chip names |
| External media modules | `60561618f2bf154c1438d3c790b625ff01f215c3` | [Media recipe][media]; differs from original 21.2 inventory pin |
| Mali kernel driver | `be29f1f274e3798d3ab2d7c489e47f8de20e8cf3` | [GPU recipe][gpu] |

This maps advertised build inputs, installed paths and metadata. Except for the
loader's exact source hash match and the observed cross-file hashes, no
source-to-binary reproduction is claimed.

### Patch selection

The [complete Git tree at C][tree] returned 6030 entries with `truncated=false`.
[Unpack logic][unpack] selects direct package/project/device patches and named
`PKG_PATCH_DIRS`, architecture/version subdirectories when present. With the
inspected ng recipe (`PKG_PATCH_DIRS=amlogic-4.9`), the conventional selected
kernel paths contain three direct package patches and six direct device patches:

```text
projects/Amlogic-ce/packages/linux/patches/
  linux-004_lower_undefined_mode_timeout.patch
  linux-007_die_floppy_die.patch
  linux-009_disable_i8042_check_on_apple_mac.patch
projects/Amlogic-ce/devices/Amlogic-ng/patches/linux/
  linux-02-fix_bluetooth_reconnect.patch
  linux-03-stop-hid-generic-from-grabing-xbone.patch
  linux-04-xpadneo.patch
  linux-10-add-compatibility-macro-for-input_event_sec.patch
  linux-temp-02-fo_on_source.patch
  linux-uapi-fix_linux-if.h-userspace-compilation-errors.patch
```

All nine complete patches were fetched; touched paths cover x86 boot, floppy,
i8042, Bluetooth L2CAP, HID, input/network UAPI and Amlogic amcsc. None names the
RTC driver, Wi-Fi glue or AM6 DTS files. Package `default/` and `raspberrypi/`
patches are not selected merely because they exist. This is source-derived
selection under advertised configuration, not a recovered builder execution log.

Two direct media package patches were also fetched: `002-fix-building.patch`
and `003-multi-decoders-limit-maximum-number-of-decoder.patch`, affecting decoder
interfaces/fake video and decoder utility/profile files. They must accompany the
media source pin when comparing behavior. Other package transformations and
external driver builds were not reconstructed in this pass.

## What this establishes

We can now name and hash delivered artifacts, identify reported Wi-Fi firmware
selection/version and Bluetooth patch selection, distinguish both Dolby binaries,
and map major components to CoreELEC's advertised source inputs. Recovery and
electrical measurements are deliberately outside this collection task.

Useful next read-only work: inspect selected ap6xxx firmware-selection code and
metadata licenses, and compare delivered DT properties with upstream bindings.
Rebuilds, firmware redistribution and hardware experiments are separate tasks.

[loader]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux-drivers/amlogic/opentee_linuxdriver/scripts/dovi-loader.sh
[wifi]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux-drivers/amlogic/ap6xxx-aml/package.mk
[firmware]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux-firmware/brcmfmac_sdio-firmware-aml/package.mk
[media]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux-drivers/amlogic/media_modules-aml/package.mk
[gpu]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/projects/Amlogic-ce/packages/linux-drivers/gpu-aml/package.mk
[tree]: https://api.github.com/repos/CoreELEC/CoreELEC/git/trees/ae568d46f2c86d346294f4527cdde022acdcb7a0?recursive=1
[unpack]: https://raw.githubusercontent.com/CoreELEC/CoreELEC/ae568d46f2c86d346294f4527cdde022acdcb7a0/scripts/unpack
