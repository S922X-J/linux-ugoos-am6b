# Buildroot (`S922X-J/buildroot`) Patch Series for Ugoos AM6B+

Clean, zero-fuzz patches targeting `S922X-J/buildroot` `master` (verified
against `413db5b4`) for the **Ugoos AM6B+** (`ugoos_am6b_plus_defconfig`,
aarch64 / glibc / systemd).

## Patch Series (`series`)

1. **`0001-board-add-Ugoos-AM6B-S922X-J-mainline-target.patch`**
   - **`configs/ugoos_am6b_plus_defconfig`**: aarch64 (`cortex-a73.cortex-a53`),
     glibc, Linux 7.2 headers (`BR2_PACKAGE_HOST_LINUX_HEADERS_CUSTOM_7_2=y`),
     systemd, `S922X-J/linux` (`am6b-v7.2.11`) with
     `meson-g12b-ugoos-am6b-plus.dtb`, Mesa Panfrost EGL/GLES2, `libdrm`,
     `libv4l`/`v4l-utils`, FFmpeg 9.1 (`--enable-v4l2-m2m`), stock `mpv`,
     PipeWire + WirePlumber + ALSA UCM (`BR2_PACKAGE_ALSA_LIB_UCM=y`),
     `libcec`, and OpenSSH.
   - **`board/ugoos/am6b-plus/`**:
     - `linux.fragment`: `CONFIG_DRM_MESON_DOVI=y`, `CONFIG_CMA_SIZE_MBYTES=512`,
       `CONFIG_VIDEO_MESON_VDEC=m`, `CONFIG_DRM_PANFROST=m`,
       `CONFIG_RC_MAP=y`/`CONFIG_IR_NEC_DECODER=y`, `CONFIG_PSTORE_RAM/CONSOLE`,
       ES8388 + `simple-audio-amplifier`, BCM43752 Wi-Fi/BT, PWM/RTC/GbE/watchdog.
     - `cfgload.cmd` + `genimage.cfg` + `post-build.sh` + `post-image.sh`:
       builds MBR FAT32 (`BOOT`, 256 MiB) + ext4 (`BR_ROOT`, 1024 MiB)
       `sdcard.img` booting non-destructively via stock eMMC U-Boot 2015.01
       `/cfgload` (`0x08080000` Image, `0x10000000` DTB) without touching eMMC.
     - `rootfs-overlay/`: zero-copy DRMPRIME `/etc/mpv/mpv.conf`, WirePlumber
       0.4/0.5 `UGOOS-AM6B-PLUS` rules, `/usr/share/alsa/ucm2/` UCM2 profile,
       and `am6b-boot-ssh-key.service` + `am6b-import-boot-ssh-keys.sh` for
       FAT32 `/boot/authorized_keys` drop-in headless SSH (zero baked keys).
     - `patches/ffmpeg/0001-avcodec-v4l2_m2m-add-DRMPRIME-export-and-Amlogic-FBC.patch`:
       generic, zero-DV-code FFmpeg 9.1 `VIDIOC_EXPBUF` `DRM_PRIME` +
       `AM21C10`/`AM21C` scatter FBC + `SOURCE_CHANGE` + `G_SELECTION` crop.
2. **`0002-ci-add-dedicated-S922X-J-Ugoos-AM6B-Buildroot-image-.patch`**
   - Removes upstream `.github/workflows/repo-lockdown.yml`.
   - Adds `.github/workflows/build-am6b-plus.yml` (`ubuntu-24.04`, cached `dl/`
     + `~/.buildroot-ccache`, resolves `S922X-J/linux` SHA for `am6b-v7.2.11`,
     builds `ugoos_am6b_plus_defconfig`, outputs
     `buildroot-ugoos-am6b-plus-aarch64.img.xz` + `SHA256SUMS` artifacts, and
     publishes GitHub Releases on `v*` tags).

## Local Build Command

```sh
make ugoos_am6b_plus_defconfig
make
```

## Verification Status

- Verified clean `git apply --check` on `0001` + `0002` against
  `S922X-J/buildroot` `master` (`413db5b4`), clean `--whitespace=error-all` on
  `0002` and nested FFmpeg 9.1 patch against upstream FFmpeg `n9.1`,
  `YAML.safe_load` PASS on `build-am6b-plus.yml`, `bash -n` PASS on all hook
  scripts, zero DV code in FFmpeg, and zero AI `Signed-off-by:`.
- Full Buildroot cross-build and live AM6B+ boot pending CI execution.
