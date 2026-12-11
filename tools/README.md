# Userspace Dolby Vision DRM Tools

Standalone, zero-dependency C11 utilities using only standard Linux kernel DRM
UAPI headers (`<drm/drm.h>`, `<drm/drm_mode.h>`, `<drm/drm_fourcc.h>`) to test
and demonstrate `drm/meson`'s G12A/G12B Dolby Vision and Profile 7 FEL atomic
KMS interface on Ugoos AM6B+ (Amlogic S922X-J).

## Building

No `libdrm`, `ffmpeg`, or other external libraries are required:

```sh
gcc -std=c11 -O2 -Wall -Wextra -Werror tools/dovi-drm-test.c -o dovi-drm-test
gcc -std=c11 -O2 -Wall -Wextra -Werror tools/dovi-fel-play.c -o dovi-fel-play
gcc -std=c11 -O2 -Wall -Wextra -Werror tools/am6b-hw-probe.c -o am6b-hw-probe
gcc -std=c11 -O2 -Wall -Wextra -Werror -pthread tools/vdec-test.c -o vdec-test
```

## Tools

### `dovi-drm-test.c`

Minimal CRTC-property probe and single-commit atomic utility for `DOVI_OUTPUT_MODE`,
`DOVI_RPU_METADATA`, and `HDR10PLUS_METADATA`.

- Lists CRTC property IDs (`DOVI_OUTPUT_MODE`, `DOVI_RPU_METADATA`,
  `HDR10PLUS_METADATA`) and `DOVI_OUTPUT_MODE` enum values (`off`, `tv-led`,
  `lldv-yuv422`, `lldv-rgb444`, `hdr10`).
- Uploads a single raw RPU blob (up to 4096 bytes; rejects larger files) and/or a
  27-byte ST 2094-40 App Version 1 HDR10+ VSIF payload (`--hdr10plus sample|off|file.bin`)
  and submits one `DRM_IOCTL_MODE_ATOMIC` commit (optional `--test-only` and
  `--event` VBLANK wait; HDR10+-only commits omit `ALLOW_MODESET` to verify
  zero-modeset per-frame updates).

Examples:

```sh
./dovi-drm-test --list
./dovi-drm-test --mode tv-led --rpu sample.rpu --test-only
./dovi-drm-test --mode tv-led --rpu sample.rpu --event
./dovi-drm-test --mode lldv-yuv422 --rpu sample.rpu --event
./dovi-drm-test --mode off
./dovi-drm-test --hdr10plus sample --event
./dovi-drm-test --hdr10plus off
```

### `dovi-fel-play.c`

End-to-end atomic DRM reference prototype showing how userspace players
(Kodi / mpv / FFmpeg) drive `drm/meson` for single-layer Dolby Vision and
dual-layer Profile 7 FEL playback:

1. **Dynamic discovery (no hardcoded IDs):** discovers the CRTC exposing
   `DOVI_OUTPUT_MODE` + `DOVI_RPU_METADATA`, resolves enum names dynamically,
   and identifies `OSD1` (primary), `VD1` (`meson_overlay_plane`), and `VD2`
   (`meson_vd2_el_plane`) planes.
2. **Annex-B HEVC & raw RPU extraction:** streams `.hevc`/`.h265` elementary
   streams to extract per-frame HEVC UNSPEC62 (`(nal_hdr >> 1) & 0x3f == 62`,
   `0x19` prefix) Dolby Vision RPU NAL units — as well as raw single/concatenated
   RPU files — rejecting any RPU exceeding 4096 bytes rather than truncating.
3. **VD1 + VD2 + OSD1 dumb buffers:** allocates linear `DRM_FORMAT_NV12` dumb
   framebuffers for **VD1** (Base Layer; synthetic BT.2020/PQ SMPTE color bars +
   grayscale wedge, or `--bl-nv12 <file>`) and optionally **VD2** (Profile 7 FEL
   Enhancement Layer at `--el half` or `--el full`, synthetic residual pattern
   or `--el-nv12 <file>`), plus an optional transparent `DRM_FORMAT_ARGB8888`
   **OSD1** badge (`--osd on|off`) to exercise **Core 2A** alongside Core 1A,
   Core 3, and HDMI VSIF.
4. **VSYNC-paced atomic flips & clean teardown:** performs the initial wire-format
   switch with `DRM_MODE_ATOMIC_ALLOW_MODESET | DRM_MODE_PAGE_FLIP_EVENT`,
   submits steady-state per-frame commits with `DRM_MODE_ATOMIC_NONBLOCK |
   DRM_MODE_PAGE_FLIP_EVENT` while polling for `DRM_EVENT_FLIP_COMPLETE`, and
   restores `DOVI_OUTPUT_MODE=off` + disables VD2/VD1 (restoring saved OSD1 when
   possible) on exit or `SIGINT`/`SIGTERM`.

Examples:

```sh
# Inspect CRTC, DOVI_OUTPUT_MODE enums, and OSD1/VD1/VD2 planes
./dovi-fel-play --list

# Validate Annex-B HEVC UNSPEC62 RPU extraction without opening DRM
./dovi-fel-play --parse-only --hevc clip.hevc

# Single-layer TV-LED test with synthetic PQ bars + Core 2A OSD1 badge (5s)
./dovi-fel-play --mode tv-led --rpu sample.rpu --seconds 5

# Profile 7 FEL (half-res 1080p VD2 EL on 2160p VD1 BL) cycling RPUs from .hevc
./dovi-fel-play --mode tv-led --hevc fel_clip.hevc --el half --frames 120

# LLDV YUV422 full-res EL without OSD1 (Core 2A bypassed)
./dovi-fel-play --mode lldv-yuv422 --rpu sample.rpu --el full --osd off --seconds 10

# Dry-run atomic validation only
./dovi-fel-play --mode tv-led --rpu sample.rpu --el half --test-only
```

## Notes for Player Integration

- Switching `DOVI_OUTPUT_MODE` across wire-format boundaries (`off` <-> `tv-led`
  / `lldv-yuv422` / `lldv-rgb444`) triggers `mode_changed = true` in `drm/meson`
  to renegotiate the HDMI bridge bus format; include `DRM_MODE_ATOMIC_ALLOW_MODESET`
  on mode-entry and teardown commits, and omit it on steady-state per-frame RPU
  updates.
- `meson_vd2_el_plane` supports linear YUV formats (`NV12`, `NV21`, `YUV420`,
  `YUV422`, `YUYV`) with scale factors between `0.5x` (half-res 1080p EL
  upscaled 2x by Core 1A composer) and `1.0x` (full-res EL).
- `DOVI_RPU_METADATA` blobs must be `<= 4096` bytes (`MESON_DOVI_WORK_BUF_SIZE`)
  and contain a valid CRC32-checked Dolby Vision RPU (`0x19...`, with optional
  Annex-B start code and `0x7c 0x01` HEVC UNSPEC62 header).

### `am6b-hw-probe.c`

Non-visual UAPI hardware probe inspecting `meson-drm` connectors, active mode,
`OSD1`/`VD1`/`VD2` planes and Amlogic FBC modifiers, `panfrost` BO allocate +
mmap R/W, `meson-vdec` V4L2 formats (`AM10`, `AM21`, `NM12`), and `/dev/cec0`
logical/physical address state.

### `vdec-test.c`

Stateful V4L2 M2M HEVC hardware decode test supporting single-instance (`NM12`,
`AM21`, `AM10` 10-bit scatter FBC) and concurrent dual-instance (`--dual`)
decoding to verify Patch 0062 (`AM10`) and Patch 0065 (`meson_vdec.hevc_multi=1`).

### `scripts/hw-verify.sh`

Repeatable SSH hardware verification harness that exercises all non-visual
subsystems (SMP, deferred devices, Gigabit Ethernet, RTC, thermals, CPUfreq,
SARADC, eMMC/USB, ALSA/HDMI ELD, CEC, `vpu_clkb`, Wi-Fi/BT, DRM/Panfrost/VDEC
UAPI, Dolby Vision / HDR10+ atomic validation, single/dual HEVC hardware decode,
and non-destructive storage/thermal checks):

```sh
scripts/hw-verify.sh root@10.11.0.22
```
