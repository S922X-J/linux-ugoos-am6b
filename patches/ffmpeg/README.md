# FFmpeg 6.1.1 V4L2-M2M DRM_PRIME + Amlogic FBC Patch

This directory contains a clean, **zero-Dolby-Vision-code** patch for Ubuntu
Noble's FFmpeg 6.1.1 (`n6.1.1`) enabling zero-copy `AV_PIX_FMT_DRM_PRIME`
DMA-BUF export on `*_v4l2m2m` hardware decoders (including Amlogic `meson-vdec`
10-bit/8-bit scatter FBC).

## What `0001-avcodec-v4l2_m2m-add-DRMPRIME-export-and-Amlogic-FBC.patch` Does

1. **Generic `VIDIOC_EXPBUF` -> `AVDRMFrameDescriptor` (`AV_PIX_FMT_DRM_PRIME`):**
   - Advertises `HW_CONFIG_INTERNAL(DRM_PRIME)` on all `*_v4l2m2m` decoders and
     negotiates output pixel format via `ff_get_format()` so stock `mpv
     --hwdec=v4l2m2m` automatically receives zero-copy DMA-BUF frames while
     software callers (`ffmpeg -c:v hevc_v4l2m2m -f null -`) continue receiving
     linear `NV12`/`YUV420P`.
   - Exports CAPTURE planes via `VIDIOC_EXPBUF` (`O_RDONLY | O_CLOEXEC`) and
     holds `V4L2Buffer` refcounts until `AVFrame` unref, closing exported fds
     cleanly on buffer teardown / resolution change.
2. **Amlogic Scatter FBC & Linear FourCC Mapping (with `#ifndef` fallbacks):**

   | V4L2 Capture FourCC | DRM FourCC | DRM Modifier | Notes |
   | --- | --- | --- | --- |
   | `V4L2_PIX_FMT_AM21C10` (`AM10`) | `DRM_FORMAT_YUV420_10BIT` | `DRM_FORMAT_MOD_AMLOGIC_FBC(SCATTER, 0)` | 10-bit HEVC/VP9 (`MEM_SAVING=0`, `HEVC_SAO_CTRL5 BIT(9)=0`) |
   | `V4L2_PIX_FMT_AM21C` (`AM21`) | `DRM_FORMAT_YUV420_8BIT` | `DRM_FORMAT_MOD_AMLOGIC_FBC(SCATTER, MEM_SAVING)` | 8-bit HEVC/VP9 |
   | `NV12`/`NV12M`, `NV21`/`NV21M`, `NV16`/`NV16M`, `YUV420`/`YUV420M`, `YVU420`/`YVU420M` | Matching `DRM_FORMAT_*` | `DRM_FORMAT_MOD_LINEAR` | H.264 / MPEG-2 / MPEG-4 / VC-1 / fallback |

3. **`V4L2_EVENT_SOURCE_CHANGE` Capture Format Re-Selection:**
   - Re-enumerates `VIDIOC_ENUM_FMT` on `V4L2_EVENT_SOURCE_CHANGE` so 10-bit
     bitstreams switch to `V4L2_PIX_FMT_AM21C10` once `meson-vdec` (kernel
     patch `0062`) publishes `bitdepth=10` before `VIDIOC_REQBUFS(CAPTURE)`.
4. **Direct `VIDIOC_G_SELECTION(V4L2_SEL_TGT_COMPOSE)` Visible Crop:**
   - Queries `VIDIOC_G_SELECTION(V4L2_SEL_TGT_COMPOSE)` directly without
     requiring `VIDIOC_S_SELECTION` (which `meson-vdec` does not implement),
     cropping padded coded surfaces (e.g. `3840x2176 -> 3840x2160`) and
     populating `AVFrame->crop_left` / `AVFrame->crop_top` for non-zero
     left/top conformance crop windows.
5. **APT Pin-Priority `1001` (`s922x-j-ffmpeg.pref`):**
   - Prevents Ubuntu Noble security updates (`7:6.1.1-3ubuntu5.1 >
     7:6.1.1-3ubuntu5+am6b*`) from silently clobbering `S922X-J` `ffmpeg` /
     `libav*` packages and breaking `AM21C10`/`DRM_PRIME`. Installed
     automatically by `build-ffmpeg-noble.sh --install` (or standalone via
     `--install-apt-pin`) and integrated into `s922x-j-archive-keyring`.

## Building on Armbian Noble (AM6B+)

```sh
sudo bash patches/ffmpeg/build-ffmpeg-noble.sh \
    --work-dir /var/tmp/ffmpeg-am6b \
    --install
```

## Stock `mpv` Playback Test (Zero `mpv` Patches Required)

```sh
mpv --vo=gpu --gpu-context=drm --hwdec=v4l2m2m \
    --drm-draw-plane=primary --drm-drmprime-video-plane=overlay \
    --audio-spdif=ac3,eac3,dts,dts-hd,truehd \
    /path/to/4k-hevc-10bit.mkv
```

Stock `mpv` renders UI/subtitles via Panfrost Mali-G52 on `OSD1` (`primary`) and
places the zero-copy `AM21C10` DMA-BUF directly on `VD1` (`overlay`). Any Dolby
Vision / HDR10+ signaling happens transparently inside the kernel
`meson-vdec` + `meson-drm` bridge with zero userspace DV logic.

## Verification Status

- Verified clean `--fuzz=0` (`patch`) and `git apply --check --whitespace=error-all`
  against upstream FFmpeg `n6.1.1`.
- Native arm64 Ubuntu Noble package build and live AM6B+ hardware playback
  verification are pending next Armbian boot.
