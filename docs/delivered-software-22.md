# Delivered CoreELEC 22 software refresh

Observed over read-only SSH on 2026-10-16 UTC under `linux-ugoos-am6b-drd.8`.
This supersedes the [CoreELEC 21 runtime inventory](delivered-software.md) for
current installation identity, not its historical observations. User-provided
upgrade identity was independently confirmed. No probes, service changes,
firmware loading, board writes beyond ordinary SSH audit records, or Dolby
collection occurred. No firmware bytes, raw calibration, full DT or unique
identifiers were copied. Hashes were calculated on the board.

## Current identity

| Field | Observed value |
| --- | --- |
| Kernel | `5.15.196`, `aarch64` |
| Kernel build | `#1 SMP PREEMPT Sat Oct 3 22:18:42 CEST 2026` |
| Distribution | CoreELEC official `22.0-Piers_rc1` |
| Build ID | `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af` |
| Project / device / architecture | `Amlogic-ce` / `Amlogic-no` / `Amlogic-no.aarch64` |
| Live DT model | `UGOOS AM6B` |
| Live DT compatible | `amlogic, g12b` (space preserved) |
| Live `amlogic-dt-id` | `g12b_AM6b_b4g` |
| Mount metadata | `/flash`: read-only vfat; `/`: read-only squashfs; `/storage`: read-write ext4 |

The [18-entry SHA-256 manifest](delivered-software-22.sha256) identifies current
boot artifacts, live flattened DT, selected installed modules and firmware.
Paths refer to the board. Symlink hashes cover target bytes. `/flash/kernel.img`
is present; the historical `/flash/KERNEL` path is absent. Boot `dtb.img` and
`/sys/firmware/fdt` differ in hash; this does not identify why or establish exact
boot-file selection. DT strings are software descriptions, not PCB/RAM proof.
No raw DT was retained, since it may contain unit-specific identifiers.

## Firmware: selected versus installed

Existing `dmesg` reports:

```text
Final fw_path=/usr/lib/firmware/brcm/fw_bcm43752a2_ag.bin
Final nv_path=/usr/lib/firmware/brcm/nvram_ap6275s.txt
Firmware: wl0: Jan 18 2024 14:50:40 version 18.35.387.23.217 (ga18eaaff) FWID 01-e47f9a86
```

This replaces the historical Wi-Fi version `18.35.387.11`. The current `_ag.bin`
hash differs from `_ag_apsta.bin` and `_ag_p2p.bin`; the latter two match each
other. Do not carry forward the old claim that all three names contain identical
bytes. NVRAM was hashed only; no calibration contents inspected.

Existing boot journal reports `Searching for patch: BCM4362A2.hcd` and
`Patch found: /etc/firmware/brcm/BCM4362A2.hcd`. Its hash equals installed
`BCM43752A2.hcd` and `43752A2.hcd`. Both inspected BCM aliases resolve to
`/usr/lib/kernel-overlays/base/lib/firmware/brcm/BCM4362A2.hcd`.
Selection/found messages do not prove successful controller execution.

`/usr/lib/firmware/video/video_ucode.bin` is installed and hashed. Other SoC
subdirectories also contain that filename; neither existence nor hash proves
which microcode any playback selected. No playback or radio test was run.

## Module evidence

| Installed file under `/lib/modules/5.15.196/` | Metadata |
| --- | --- |
| `ap6xxx-aml/dhd_sdio.ko` | name `dhd`; license `GPL and additional rights` |
| `extra/midgard/mali_kbase_bifrost.ko` | name `mali_kbase`; version `r44p0-01eac0 (UK version 11.39)`; GPL |
| `kernel/drivers/bluetooth/hci_uart.ko` | version `2.3`; GPL |
| `kernel/drivers/bluetooth/btbcm.ko` | version `0.1`; GPL |
| `media_modules-aml/amvdec_h265.ko` | GPL |

All five report `5.15.196 SMP preempt mod_unload modversions aarch64` vermagic.
`/proc/modules` contains `dhd`, `mali_kbase`, `hci_uart`, `btbcm` and
`amvdec_h265`. Exact loaded-file byte identity is not established by matching
names. GPU sysfs version matches the installed Bifrost module version; existing
log reports `mali ffe40000.bifrost: Kernel DDK version r44p0-01eac0`.
Historical GPU version `r12p0-01rel0` no longer describes this runtime.

Loaded decoder names also include AV1, H.266 and AVS3. These multi-SoC modules
do not establish S922X capabilities. Module license fields are self-declarations,
not firmware redistribution rights or a source-to-binary reproduction.

## Collection and remaining work

Collection used `uname`, `/etc/os-release`, three named live DT properties,
`/proc/mounts`, filtered `/proc/modules`, `modinfo` on the five named files,
`/sys/module/mali_kbase/version`, scoped `dmesg`/boot-journal selection messages,
firmware/module path discovery and `sha256sum` of manifest paths. MAC patterns
were redacted before displaying log lines. No arbitrary registers or peripheral
interfaces were read. The Bluetooth unit-scoped journal query returned no patch
messages; the boot journal contained the quoted `hciattach` messages. Name-only
`modinfo dhd` and `modinfo mali_kbase` failed; explicit discovered paths worked.
An initial `printf` heading failed; subsequent metadata commands still ran.

The advertised build ID is **not yet mapped to exact kernel, external driver,
firmware recipe revisions or selected patches**. Old build C and its 4.9/ng
source mapping must not be reused as current 5.15/no inputs. Refresh that mapping
in `drd.1/.2/.3`, along with detailed live DT/controller evidence and any required
firmware rights review. Prior pin/bus observations remain historical until
rechecked on this installation. No source pins changed.

This refresh does not complete platform/peripheral/media audits or prove
mainline support, recovery, measured wiring, radio performance or media behavior.
Existing unmodified upstream compilation evidence remains separate and valid
for its recorded inputs.
