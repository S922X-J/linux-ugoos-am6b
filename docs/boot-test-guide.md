# Ugoos AM6B+ Non-Destructive USB/microSD Boot-Test Guide

Step-by-step procedure for test-booting the mainline Linux `v7.2.11`+ AM6B+ kernel
from a dedicated microSD card or separate USB drive while leaving the existing
CoreELEC USB stick and internal eMMC completely untouched.

---

## 1. Directly Observed AM6B+ Boot Chain

Read-only inspection of the live AM6B+ (`fw_printenv`, `/flash`, `/proc/cmdline`,
`/proc/iomem`, and `/sys/module/ramoops/parameters/*` on CoreELEC 22 / Linux 5.15.196)
established the following exact bootloader behavior:

- **Bootloader:** `U-Boot 2015.01` (`aml_dt=g12b_AM6b_b4g`, `ethaddr=90:0e:b3:fd:9e:e9`).
- **Saved `bootcmd` (already configured by CoreELEC's earlier `aml_autoscript`):**
  ```text
  if test ${bootfromnand} = 1; then setenv bootfromnand 0; saveenv; else run bootfromsd; run bootfromusb; run bootfromemmc; fi; run storeboot
  ```
- **Boot search priority:**
  1. **microSD** (`bootfromsd`): `mmcinfo` → `fatload mmc 0:1 ${loadaddr} cfgload`
  2. **USB storage** (`bootfromusb`): `usb start; usb storage` → `fatload usb 0:1 ${loadaddr} cfgload`
  3. **eMMC** (`bootfromemmc`): scans `mmc 1:1..23` for `cfgload`
  4. **Vendor Android eMMC** (`storeboot`)
- **Script execution hook (`cfgloadsd` / `cfgloadusb`):**
  ```text
  if fatload <dev> 0:1 ${loadaddr} cfgload; then
      setenv device <dev>; setenv devnr 0; setenv partnr 1;
      source ${loadaddr}; autoscr ${loadaddr}; run cfgload_env;
  fi
  ```
  - `cfgload` is a U-Boot legacy script image (`magic=0x27051956`, `IH_OS_LINUX=5`,
    `IH_ARCH_ARM64=22`, `IH_TYPE_SCRIPT=6`, `IH_COMP_NONE=0`).
  - `cfgload_env` is a plain-text environment snippet (`ceboot=...`) imported via
    `env import -t ${loadaddr} ${filesize}; run ceboot` if `source`/`autoscr` returns.
- **CoreELEC vs. Mainline payload formats:**
  - CoreELEC `/flash/kernel.img` is an Android boot image (`ANDROID!`, 2048-byte pages,
    LZO-compressed kernel + initrd) paired with gzipped multi-DTB `/flash/dtb.img`
    (`AML_` v2), launched with `bootm ${loadaddr}`.
  - Mainline Linux builds an uncompressed ARM64 `Image` and raw FDT
    `meson-g12b-ugoos-am6b-plus.dtb`, launched via `booti`.
- **Safe RAM load map** (observed from `fw_printenv`, `/proc/iomem`, and `meson-g12b-ugoos-am6b-plus.dts`):

| Physical Range | Owner | Notes |
| --- | --- | --- |
| `0x00000000`–`0x0007ffff` | Reserved (`dmc_monitor`) | Avoid |
| `0x01000000` / `0x01080000` | U-Boot `dtb_mem_addr` / `loadaddr` | Used to load `cfgload` itself |
| `0x04e00000`–`0x072fffff` | `defendkey`, `iotrace`, BL31/BL32 `secmon` | `no-map` secure carveout |
| `0x07400000`–`0x074fffff` | `ramoops@7400000` (1 MiB) | **Must not be overwritten** so warm-reboot logs survive |
| `0x08080000` | Mainline `Image` (`kernel_addr_r`) | Above `ramoops`; ~127 MiB headroom before DTB |
| `0x10000000` | Mainline DTB (`fdt_addr_r`) | Below saved `fdt_high=0x20000000` |
| `0x13000000` | Optional `uInitrd` (`ramdisk_addr_r`) | Below splash `fb_addr=0x3d800000` |

> **Static-analysis caveat (hypothesis / untested on live U-Boot):**
> As documented in [docs/work-packages/P-ID.md](work-packages/P-ID.md), Hardkernel's
> Amlogic G12B U-Boot 2015.01 `common/bootm.c` calls `rsvmem check` when
> `CONFIG_CMD_RSVMEM` is enabled, expecting `/reserved-memory/linux,secmon` and `/secmon`
> in the DTB. Mainline `meson-g12b-ugoos-am6b-plus.dtb` uses upstream `secmon@5000000` /
> `secmon@5300000`. If Ugoos's U-Boot enforces `rsvmem check` during `booti`, U-Boot will
> reject the DTB and fall through to `storeboot` (Android on eMMC) without modifying
> your CoreELEC USB or eMMC.

---

## 2. Non-Destructive Media Preparation (Leave CoreELEC Untouched)

**Never modify your working CoreELEC USB drive, and never copy `aml_autoscript` onto
test media.** Because U-Boot's saved `bootcmd` already checks `mmc 0:1` and `usb 0:1`
for `cfgload`, no `saveenv` or bootloader modification is needed.

### Choose test media

- **Option A — Dedicated microSD card (recommended):**
  `bootfromsd` runs **before** `bootfromusb`. You can leave your CoreELEC USB drive set
  aside (or even untouched in its USB port, though unplugging it during first boot keeps
  `LABEL=` resolution unambiguous). Removing the microSD card immediately reverts to
  CoreELEC.
- **Option B — Separate USB flash drive:**
  Power off the AM6B+, unplug and set aside the working CoreELEC USB drive, and plug in
  a separate test USB drive. Swapping the CoreELEC USB back in reverts immediately.

### Partition the test media (on a host machine)

Create a standard **MBR (`msdos`)** partition table with two partitions on the test
microSD or test USB drive:

1. **Partition 1 (`FAT32`, 256–512 MiB, label `AM6B_BOOT`):** U-Boot `fatload` boot partition.
2. **Partition 2 (`ext4`, remaining space, label `AM6B_ROOT`):** Minimal ARM64 Linux rootfs
   (e.g., Debian/Ubuntu/Armbian/Alpine `aarch64` base) configured with:
   - `openssh-server` enabled on boot with your SSH public key in `/root/.ssh/authorized_keys`
   - DHCP client on `eth0` (wired Gigabit Ethernet — built into the kernel via
     `CONFIG_STMMAC_ETH=y` + `CONFIG_DWMAC_MESON=y` + `CONFIG_MDIO_BUS_MUX_MESON_G12A=y`)
   - `/etc/fstab` mounting only `LABEL=AM6B_ROOT` (`/`) and optionally `LABEL=AM6B_BOOT`
     (`/boot`, `ro`) — **do not mount any internal eMMC (`mmcblk1*` / `mmcblk0*`) partitions**.

### Stage the boot kit (never writes raw block devices)

First, if you built with `scripts/build-am6b.sh`, install modules into a staging tree
inside the ARM64 build container:

```sh
make -C /path/to/out/src O=/path/to/out/build \
    INSTALL_MOD_PATH=/path/to/out/modules modules_install
```

(Optional) Also compile `tools/dovi-drm-test.c` for ARM64 into `/path/to/out/tools/dovi-drm-test`:

```sh
mkdir -p /path/to/out/tools
gcc -O2 -Wall -Wextra -Werror tools/dovi-drm-test.c -o /path/to/out/tools/dovi-drm-test
```

Then run `scripts/stage-boot-usb.sh` to assemble a safe directory tree:

```sh
bash scripts/stage-boot-usb.sh \
    --build-dir /path/to/out \
    --stage-dir /tmp/am6b-stage \
    --modules /path/to/out/modules/lib/modules \
    --root LABEL=AM6B_ROOT
```

Inspect `/tmp/am6b-stage/boot/cfgload.txt` and `/tmp/am6b-stage/boot/SHA256SUMS`, then
copy the staged files onto your **mounted** test partitions:

```sh
# Copy Partition 1 (FAT32) boot files
cp -v /tmp/am6b-stage/boot/* /mnt/AM6B_BOOT/

# Overlay Partition 2 (ext4) modules, test tools, and am6b-firstboot-check.sh
sudo cp -a /tmp/am6b-stage/rootfs-overlay/. /mnt/AM6B_ROOT/

sync
```

Double-check that `/mnt/AM6B_BOOT/aml_autoscript` does **not** exist before unmounting.

---

## 3. Firmware Inventory (CoreELEC Observed vs. Mainline Lookup)

Wired Ethernet, HDMI display/DRM, Dolby Vision, audio, thermal/OPP, RTC, and USB do
**not** require external firmware blobs for initial bring-up. Wi-Fi, Bluetooth, and
`meson-vdec` hardware video decode require firmware under `/lib/firmware`:

| Subsystem | Observed on Live CoreELEC (`/usr/lib/firmware/`) | Mainline Kernel Lookup (`/lib/firmware/`) |
| --- | --- | --- |
| BCM43752 Wi-Fi (`brcmfmac`) | `brcm/fw_bcm43752a2_ag.bin`<br>`brcm/fw_bcm43752a2_ag_apsta.bin`<br>`brcm/fw_bcm43752a2_ag_p2p.bin`<br>`brcm/clm_bcm43752a2_ag.blob`<br>`brcm/nvram_ap6275s.txt` | `brcm/brcmfmac43752-sdio.ugoos,am6b-plus.bin`<br>`brcm/brcmfmac43752-sdio.ugoos,am6b-plus.txt`<br>`brcm/brcmfmac43752-sdio.ugoos,am6b-plus.clm_blob`<br>(falls back to un-qualified `brcmfmac43752-sdio.*`) |
| BCM43752 Bluetooth (`hci_bcm`) | `brcm/BCM43752A2.hcd`<br>`brcm/43752A2.hcd` | `brcm/BCM4362A2.ugoos,am6b-plus.hcd` / `brcm/BCM4362A2.hcd` (if subversion `0x1111`), or `brcm/BCM43752A2.hcd` per HCI subversion |
| Video Decode (`meson-vdec`) | `video/video_ucode.bin` (vendor packed microcode; **no** `meson/vdec/` dir on CoreELEC) | Upstream `linux-firmware`:<br>`meson/vdec/g12a_h264.bin`<br>`meson/vdec/g12a_hevc_mmu.bin`<br>`meson/vdec/g12a_vp9.bin`<br>`meson/vdec/gxl_mpeg12.bin` |

> Note: `configs/am6b-plus.fragment` enables `.xz` and `.zst` compressed firmware loading
> (`CONFIG_FW_LOADER_COMPRESS_XZ=y`, `CONFIG_FW_LOADER_COMPRESS_ZSTD=y`), so standard
> distro `linux-firmware` packages work directly for `meson/vdec/*.bin*`. See
> [docs/work-packages/B-RADIO.md](work-packages/B-RADIO.md) regarding BCM43752 NVRAM/CLM
> provenance before copying proprietary radio blobs.

---

## 4. First Boot & Switching Back to CoreELEC

### Booting mainline

1. On running CoreELEC, shut down cleanly: `ssh root@10.11.0.22 poweroff`
2. Wait for the power LED to turn off, then unplug DC power.
3. Insert the test microSD card (or remove the CoreELEC USB and insert the test USB).
4. Connect Ethernet and HDMI, then apply DC power.
5. Watch your DHCP server / router leases for the AM6B+ MAC (`90:0e:b3:fd:9e:e9`) and
   watch HDMI for the Linux framebuffer console (`console=tty0`).

### Switching back to CoreELEC

1. Power off (`poweroff` over SSH, or disconnect DC power if hung).
2. Remove the test microSD card (or swap back the untouched CoreELEC USB drive).
3. Power on. U-Boot returns immediately to your unmodified CoreELEC installation.

---

## 5. Headless Boot Failure Recovery & Reading `pstore` / `ramoops`

Because no UART cable is currently attached, early kernel crashes rely on
`ramoops@7400000` (`CONFIG_PSTORE_RAM=y`, `CONFIG_PSTORE_CONSOLE=y`, 1 MiB at
`0x07400000`–`0x074fffff`) and HDMI `tty0`.

### Distinguishing failure modes

1. **Android boots from eMMC instead of Linux:**
   U-Boot did not execute `booti` (either FAT32 partition 1 / `cfgload` was not found,
   `Image`/DTB failed `fatload`, or U-Boot's `rsvmem check` rejected the mainline DTB).
   No harm was done; power off and swap back to CoreELEC.
2. **Board hangs / no SSH / dark HDMI:**
   - **DRAM retention rule:** `ramoops` lives in LPDDR4 at `0x07400000`. Pulling DC power
     erases DRAM. If the kernel panicked and `CONFIG_MESON_GXBB_WATCHDOG=y` (or a soft
     reset) triggers a **warm reboot**, DRAM at `0x07400000` survives across the reset.
   - **Observed `ramoops` layout mismatch between mainline DT and CoreELEC:**
     - **Mainline DT (`meson-g12b-ugoos-am6b-plus.dts`):** `mem_size=0x100000`,
       `record-size=0x8000`, `console-size=0x4000`, `ftrace-size=0`, `pmsg-size=0`.
       Dmesg oops slots occupy `0x07400000`–`0x074fbfff`; the console ring occupies
       **`0x074fc000`–`0x074fffff`** (last 16 KiB).
     - **Live CoreELEC (`/sys/module/ramoops/parameters/*`):** `mem_size=0x100000`,
       `record_size=0x20000`, `console_size=0x40000`, `ftrace_size=0x80000`,
       `pmsg_size=0x20000`. CoreELEC reads `dmesg` at `0x07400000`–`0x0741ffff`,
       `console` at `0x07420000`–`0x0745ffff`, and `pmsg` at `0x074e0000`–`0x074fffff`.
   - **How to read `pstore` after a warm reboot:**
     - If you warm-reboot into a working mainline kernel (same DT layout):
       ```sh
       ls -la /sys/fs/pstore/
       cat /sys/fs/pstore/console-ramoops-0
       cat /sys/fs/pstore/dmesg-ramoops-*
       ```
     - If you warm-reboot back into CoreELEC (note: only warm reboot preserves DRAM;
       CoreELEC's `dmesg-ramoops-*` overlaps mainline's first oops slots at `0x07400000`,
       while mainline's `console` ring at `0x074fc000` sits inside CoreELEC's unused
       `pmsg` window `0x074e0000`–`0x074fffff`):
       ```sh
       ls -la /sys/fs/pstore/
       cat /sys/fs/pstore/*
       ```
       (If `pstore` is not mounted automatically, mount it read-only first:
       `mount -t pstore -o ro pstore /sys/fs/pstore`.)

---

## 6. First-Boot Verification Commands

Once logged in over SSH to the booted mainline system, run the staged collector first:

```sh
sudo /usr/local/bin/am6b-firstboot-check.sh
```

It saves full logs under `/tmp/am6b-firstboot-<UTC-timestamp>/` and prints a summary.
To run individual checks manually:

### Kernel, DT, RAM, and `pstore`

```sh
uname -a
cat /proc/cmdline
tr '\0' '\n' < /proc/device-tree/model
head -n 10 /proc/meminfo
ls -la /sys/fs/pstore
dmesg | grep -iE 'ramoops|pstore|secmon|cma|error|fail'
```

### CPU OPPs, PWM Regulators (`VDDCPU_A` / `VDDCPU_B`), and Thermal

```sh
cat /sys/devices/system/cpu/online
grep . /sys/devices/system/cpu/cpufreq/policy*/{related_cpus,scaling_governor,scaling_cur_freq,scaling_available_frequencies}
for r in /sys/class/regulator/regulator.*; do
    echo "$(basename "$r"): $(cat "$r/name" 2>/dev/null) $(cat "$r/microvolts" 2>/dev/null || echo n/a) uV ($(cat "$r/state" 2>/dev/null))"
done
grep . /sys/class/thermal/thermal_zone*/{type,temp}
```

Verify `VDDCPU_A` and `VDDCPU_B` stay within `680000`–`1040000` uV.

### DRM Connectors, EDID, and Dolby Vision Properties

```sh
grep . /sys/class/drm/card*-*/status
cat /sys/class/drm/card0-HDMI-A-1/modes
dovi-drm-test --list
```

Expected `dovi-drm-test --list` output includes `DOVI_OUTPUT_MODE`
(`off`, `tv-led`, `lldv-yuv422`, `lldv-rgb444`, `hdr10`) and `DOVI_RPU_METADATA`.
Dry-run atomic validation (no visible mode change):

```sh
dovi-drm-test --mode tv-led --test-only
dovi-drm-test --mode off
```

### Audio, V4L2 Video Decode, Network, and Storage Safety

```sh
aplay -l
v4l2-ctl --list-devices
v4l2-ctl -d /dev/video0 --list-formats-ext --list-formats-out-ext
ip a
lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT   # confirm internal eMMC is unmounted
```
