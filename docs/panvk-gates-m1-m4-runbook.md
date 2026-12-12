# Mesa `panvk` Bifrost v7 (Mali-G52 MP6, `0x7212`) — Gates M1–M4 Verification & Benchmark Runbook

Concrete, reproducible execution plan for validating the 75-patch `S922X-J/linux` kernel (`0074` 10-bit AFBC `OSD1` + `0075` `panfrost` UAPI `1.7`) paired with `S922X-J/mesa` (`panvk-bifrost-v7`, patches `0001`–`0005`) on the Ugoos AM6B+ (Amlogic S922X-J, Armbian Noble USB).

Automated harness: [`scripts/panvk-bench-verify.sh`](../scripts/panvk-bench-verify.sh).

---

## 0. Current Verified Baseline (CI vs. Live Silicon)

| Artifact / Check | Status | Directly Observed Evidence |
| --- | --- | --- |
| `S922X-J/linux` patches `0074`–`0075` | Built (`W=1`), `checkpatch --strict` clean | Zero warnings/checks on `v7.2.11` (`a2de78ee6ed8`); live silicon pass pending |
| `S922X-J/mesa` CI (`panvk-bifrost-v7`, `aa2af25c9c36`) | **GREEN** (`48930040581`, `ubuntu-24.04-arm`) | `meson test --suite panfrost`: **11/11 OK, 0 Fail** (`panfrost_tiling`, `cs_builder_tests`, `panfrost_attribute`, `panfrost_blend`, `panfrost_clear`, `panfrost_tests`, `valhall_disasm`, `bifrost_tests`, `valhall_tests`, `valhall_asm`, `panvk symbols check`) |
| `S922X-J/mesa` nightly tarball | **LIVE** (`releases/tag/nightly`) | `mesa-panvk-bifrost-v7-arm64.tar.xz` (`7.8 MiB`), SHA-256 `edd81c757e7fc55d2b86b29bf362753fa0bc4b5ca21975285da39e4b54a8e6fd` |
| Live AM6B+ Gates M1–M4 | **Partial** | Zero-env `vulkaninfo` (`Mali-G52 MC2`, `Vulkan 1.3.370`) **PASS** on UAPI `1.6`; full Gates M1–M4 pending 75-patch kernel (`1.7`) deployment |

> **Display Safety Rule:** Commands tagged **[DISPLAY]** change LG OLED HDMI output. Never run them (or pass `--allow-display`) until the user confirms they are watching and gives explicit `"go"`. Never modify eMMC (`/dev/mmcblk*`).

---

## 1. Target Preparation (AM6B+ Armbian Noble USB)

Install the verified `S922X-J/mesa` nightly tarball and userspace test/benchmark tools on the AM6B+ (non-visual, over SSH):

```sh
# 1. Install Mesa panvk Bifrost v7 nightly + run preflight (checks kernel 7.x, panfrost 1.7, CMA, ICD)
scripts/panvk-bench-verify.sh \
  --target root@10.11.0.22 \
  --install-mesa \
  --gate preflight

# 2. Install Vulkan / Wayland / benchmark tools on Armbian Noble arm64
ssh root@10.11.0.22 'apt-get update && apt-get install -y --no-install-recommends \
  vulkan-tools libdrm-tests cage mpv glmark2-es2-drm devmem2 python3'
```

Notes on optional native arm64 packages:
- **`vkmark`**: build from upstream `vkmark/vkmark` with `-Dkms=true -Dwayland=true` if not packaged in Noble apt.
- **`deqp-vk` + `deqp-runner`**: build Khronos `VK-GL-CTS` (`main` / `vulkan-cts-1.3.*`) targeting `aarch64` (`-DDEQP_TARGET=null` or `wayland` + `fbo` offscreen surface) and install `deqp-vk` at `/usr/local/bin/deqp-vk` and `vk-default.txt` at `/usr/local/share/vk-gl-cts/mustpass/vk-default.txt`.

---

## 2. Gate Command Matrix

### Gate M1 — Completeness (`meson test` + `deqp-vk`)

| Sub-gate | Display? | Command | Pass Criterion |
| --- | :---: | --- | --- |
| **M1a** CI unit tests | No | `meson test -C build --suite panfrost --print-errorlogs` (CI run `48930040581`) | **PASS (observed):** 11/11 OK, 0 Fail |
| **M1b** Targeted `deqp-vk` | No | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m1-targeted` | 0 failures across timeline syncobj, `drm_format_modifiers`, `glsl.shader_clock`, `global_priority`, and headless `wsi` suites; 0 GPU faults in `dmesg` |
| **M1c** Vulkan 1.3 mustpass | No | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m1-mustpass` | Full `vk-default.txt` run completes with 0 kernel GPU faults/resets/OOMs; log exact pass/fail/skip breakdown to establish Bifrost v7 baseline for upstream `case 7:` MR |

Targeted `deqp-vk` filters executed by `m1-targeted`:
1. `dEQP-VK.synchronization.*timeline_semaphore*`
2. `dEQP-VK.synchronization2.*timeline_semaphore*`
3. `dEQP-VK.drm_format_modifiers.*`
4. `dEQP-VK.glsl.shader_clock.*`
5. `dEQP-VK.api.device_init.*global_priority*`
6. `dEQP-VK.wsi.*` (`--deqp-surface-type=fbo`)

---

### Gate M2 — Integration (Zero-Env Enumeration, WSI, AFBC, 10-bit `OSD1`, `mpv`)

| Sub-gate | Display? | Command | Pass Criterion |
| --- | :---: | --- | --- |
| **M2a** Zero-env `vulkaninfo` + `modetest` + UAPI `1.7` ioctl | No | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m2-headless` | `vulkaninfo` enumerates `Mali-G52` with **zero env vars** (`PAN_I_WANT_A_BROKEN_VULKAN_DRIVER` unset); advertises `VK_KHR_timeline_semaphore`, `VK_KHR_global_priority`, `VK_KHR_shader_clock`, `VK_EXT_image_drm_format_modifier`, `VK_KHR_display`; does **not** advertise `VK_{KHR,EXT}_calibrated_timestamps` or `VK_EXT_present_timing`; `modetest -M meson -p` lists `XB30`/`AB30`; `PANFROST_BO_CONTIG` creates, reports in `QUERY_BO_INFO`, rejects `DONTNEED` (`-EINVAL`), and exports `PRIME` fd |
| **M2b** Direct `VK_KHR_display` | **[DISPLAY]** | `env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER vkcube --wsi display --c 120` | 120 frames scan out cleanly onto LG OLED via contiguous CMA BO (`sgt->nents == 1`), 0 errors |
| **M2c** Wayland Vulkan compositor + AFBC | **[DISPLAY]** | `WLR_RENDERER=vulkan WLR_BACKENDS=drm cage -- vkcube --wsi wayland --c 240` | Clean Wayland Vulkan compositing; `/sys/kernel/debug/dri/*/state` shows `meson_primary_plane` using AFBC modifier (`0x080000000000006*`, not `LINEAR`) |
| **M2d** Hardware AFBC & 10-bit `XBGR2101010` `OSD1` registers | **[DISPLAY]** | Captured automatically by `--gate m2-display --allow-display --test-media /path/to/clip.mkv` | See G12B register oracle table below |
| **M2e** `mpv` Vulkan + V4L2 M2M | **[DISPLAY]** | `mpv --vo=gpu-next --gpu-api=vulkan --gpu-context=drm --drm-format=xbgr2101010 --hwdec=v4l2m2m /path/to/clip.mkv` | Smooth playback, 0 dropped frames, `format=XB30` + AFBC modifier active on `meson_primary_plane`, 0 DV logic in userspace |

#### G12B (`S922X-J`) `OSD1` AFBC Hardware Register Oracle

> **Hardware Note (directly observed in `drivers/gpu/drm/meson/meson_osd_afbcd.c`):** `OSD1_AFBCD_ENABLE` (`0x31a0`) is used on **GXM** (`S912`). On **G12A/G12B (`S922X-J`)**, `meson-drm` uses the Arm Mali AFBC 1.2 block (`VPU_MAFBC_*`, VPU base `0xff900000`, `_REG(x) = x << 2`) plus `VIU_OSD1_BLK0_CFG_W0`:

| Register | VCBUS Offset | Physical Addr | Expected Active Value (G12B AFBC `OSD1`) |
| --- | --- | --- | --- |
| `VPU_MAFBC_SURFACE_CFG` | `0x3a07` | `0xff90e81c` | Bit `0` (`VPU_MAFBC_S0_ENABLE`) == `1` |
| `VPU_MAFBC_FORMAT_SPECIFIER_S0` | `0x3a12` | `0xff90e848` | Bits `[3:0]` == `2` (`MAFBC_FMT_RGBA1010102`) for 10-bit `XB30`/`AB30`, or `5` (`MAFBC_FMT_RGBA8888`) for 8-bit; bit `8` = YTR, bit `9` = SPLIT, bits `[17:16]` = `1` (32x8) |
| `VIU_OSD1_BLK0_CFG_W0` | `0x1a1b` | `0xff90686c` | Bit `30` (`OSD_MALI_SRC_EN`) == `1`; bits `[11:8]` == `9` (`OSD_MALI_COLOR_MODE_RGBA1010102`) for 10-bit |
| `VIU_OSD1_MALI_UNPACK_CTRL` | `0x1a2f` | `0xff9068bc` | `OSD1_MALI_ORDER_ABGR` (validates R/B channel order is not swapped) |

---

### Gate M3 — Benchmarks (Vulkan vs. GLES, AFBC, Timeline Syncobj, `WB_MMAP`)

| Benchmark | Display? | Command | Metric Captured |
| --- | :---: | --- | --- |
| **M3a** `WB_MMAP` vs. WC upload/readback | No | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m3-headless` | Write + CPU readback MiB/s comparing default WC BO vs `PANFROST_BO_WB_MMAP` + `PANFROST_IOCTL_SYNC_BO` flush (`16 MiB x 32`) |
| **M3b** `vkmark` vs. `glmark2-es2-drm` | **[DISPLAY]** | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m3-bench --allow-display` | Composite score + per-scene FPS on `panvk` (Vulkan) vs `panfrost` Gallium (GLES2) at identical KMS mode |
| **M3c** AFBC vs. `PAN_MESA_DEBUG=noafbc` | **[DISPLAY]** | Included in `--gate m3-bench --allow-display` | `vkmark` and `glmark2-es2-drm` score delta with AFBC enabled vs `PAN_MESA_DEBUG=noafbc` |
| **M3d** Native timeline syncobj (`1.7`) vs. emulated (`1.6`) | No | Run `dEQP-VK.synchronization.*timeline_semaphore*` + micro-loop timing 10,000 `vkQueueSubmit2` timeline wait/signal pairs on `panfrost 1.7` vs `panfrost 1.6` (or `PANVK` fallback build forcing `has_timeline_sync = false`) | Per-submit latency (us), total elapsed wall time, and `strace -c` syscall count (`DRM_IOCTL_PANFROST_SUBMIT` vs `DRM_IOCTL_SYNCOBJ_HANDLE_TO_FD` / `SYNC_FILE` transfer overhead) |

---

### Gate M4 — Stability & CMA Soak

| Sub-gate | Display? | Command | Pass Criterion |
| --- | :---: | --- | --- |
| **M4a** 1-hour continuous GPU stress soak | **[DISPLAY]** | `scripts/panvk-bench-verify.sh --target root@10.11.0.22 --gate m4-soak --allow-display --soak-seconds 3600 --cycles 100 --test-media /path/to/clip.mkv` | 60-second CSV telemetry (`cpu_mC`, `ddr_mC`, `cma_free_kB`, `mem_avail_kB`, `gpu_faults`); **0** panfrost GPU faults/resets/timeouts, **0** kernel OOMs, thermal `< 80°C` |
| **M4b** 100× `cage` ↔ `mpv` DRM-master / CMA cycles | **[DISPLAY]** | Included in `--gate m4-soak --allow-display` | 100/100 cycles exit `0`; post-idle `CmaFree` within `8 MiB` of baseline (zero CMA leak); **0** GPU faults/resets/OOMs |

---

## 3. Recording Results

All logs, DRM state snapshots, register dumps, and CSV telemetry are saved under `/tmp/panvk-gates-<UTC-timestamp>/` on the AM6B+. Copy results back for verification and upstream MR cover letters:

```sh
scp -r root@10.11.0.22:/tmp/panvk-gates-* ./panvk-gate-results/
```
