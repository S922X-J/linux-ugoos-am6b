# Mesa `panvk` Bifrost v7 (Mali-G52 MP6, `0x7212`) — Gates M1–M4 Verification & Benchmark Runbook

Concrete, reproducible execution plan for validating the 75-patch `S922X-J/linux` kernel (`0074` 10-bit AFBC `OSD1` + `0075` `panfrost` UAPI `1.7`) paired with `S922X-J/mesa` (`panvk-bifrost-v7`, patches `0001`–`0005`) on the Ugoos AM6B+ (Amlogic S922X-J, Armbian Noble USB).

Automated harness: [`scripts/panvk-bench-verify.sh`](../scripts/panvk-bench-verify.sh).

---

## 0. Current Verified Baseline (CI & Live AM6B+ Silicon)

| Artifact / Check | Status | Directly Observed Evidence |
| --- | --- | --- |
| `S922X-J/linux` patches `0074`–`0075` | **Live Silicon PASS** (`7.2.11 #7`) | Zero-fuzz apply on `v7.2.11` (`a2de78ee6ed8`), `W=1` & `checkpatch --strict` clean; live AM6B+ verified `panfrost 1.7.0`, `DRM_CAP_SYNCOBJ_TIMELINE=1`, `PANFROST_BO_CONTIG` -> `meson-drm` PRIME + `ADDFB2` + live 4K60 10-bit `XB30` AFBC (`VPU_MAFBC_FORMAT_SPECIFIER_S0=0x00010302`) |
| `S922X-J/mesa` CI (`panvk-bifrost-v7`, `2fbd944`) | **GREEN** (`48980323415`, `ubuntu-24.04-arm`) | `meson test --suite panfrost`: **11/11 OK, 0 Fail**; includes `0003` `SIMULTANEOUS_USE_BIT` `queue->sync` fix |
| `S922X-J/mesa` nightly & signed APT | **LIVE** (`https://s922x-j.github.io/apt/`) | `s922x-j-mesa-panvk` `27.0.0~git202612121339.e9535d6f-2` (`mesa-panvk-bifrost-v7-arm64.tar.xz`, `8.17 MiB`, SHA-256 `e9535d6f7b552a76...`) |
| Live AM6B+ Gates M1–M4 | **PASS (Targeted M1, M2, M3, M4b)** | `1,710/1,710` targeted `deqp-vk` (`0` fail), 4K60 `cage` AFBC + `mpv waylandvk` + 10-bit `XB30` AFBC register proof, 4K `vkmark` AFBC `140` vs `PANVK_DEBUG=noafbc` `79` (`+77.2%`), `100/100` `cage`↔`mpv` cycles (`0` faults, `0` CMA leak); full 3.2M `deqp-vk` mustpass & full 1h unattended soak pending |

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
  vulkan-tools libdrm-tests cage mpv vkmark glmark2-es2-drm python3'
```

Notes on split-DRM (`meson` display + `panfrost` GPU) & optional packages:
- **Split-DRM device paths (required on AM6B+):** `meson-drm` KMS and `panfrost` GPU can probe as `card0`/`card1` in either order. Always target `/dev/dri/by-path/platform-ff900000.vpu-card` for KMS (`WLR_DRM_DEVICES`, `vkmark --winsys-options kms-drm-device=...`, `glmark2-es2-drm --winsys-options drm-device=...`, `mpv --drm-device=...`) and `WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128` for `wlroots`/`cage` Vulkan!
- **AFBC toggle env vars:** Use `PANVK_DEBUG=noafbc` for Vulkan (`panvk`) and `PAN_MESA_DEBUG=noafbc` for OpenGL ES (`panfrost` Gallium).
- **G12B register readback:** On 64-bit ARM Ubuntu Noble, `devmem2` silently fails on non-8-byte-aligned addresses (e.g. `0xff90e81c`); `scripts/panvk-bench-verify.sh` uses a Python `/dev/mem` `mmap` reader instead.
- **`deqp-vk`:** Built from Khronos `VK-GL-CTS` (`vulkan-cts-1.4.7.1`, `-DDE_CPU=DE_CPU_ARM_64 -DDEQP_TARGET=surfaceless -DSELECTED_BUILD_TARGETS=deqp-vk -DDEQP_DISABLE_VK_VIDEO_TESTS=ON`) in `ubuntu:24.04` arm64 and installed at `/usr/local/lib/vk-gl-cts/{deqp-vk,vulkan/}` with symlink `/usr/local/bin/deqp-vk` and flattened `/usr/local/share/vk-gl-cts/mustpass/vk-default.txt`.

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
| **M2b** Direct KMS scanout | **[DISPLAY]** | `vkmark --winsys kms --winsys-options kms-drm-device=/dev/dri/by-path/platform-ff900000.vpu-card -b cube:duration=5` *(Ubuntu `vkcube` lacks `--wsi display`, and `VK_KHR_display` on split `panfrost`/`meson` DRM has 0 connectors on `renderD128`)* | 4K60 direct KMS scanout via contiguous CMA BO (`sgt->nents == 1`), 0 errors |
| **M2c** Wayland Vulkan compositor + AFBC | **[DISPLAY]** | `WLR_RENDERER=vulkan WLR_BACKENDS=drm WLR_LIBINPUT_NO_DEVICES=1 WLR_DRM_DEVICES=/dev/dri/by-path/platform-ff900000.vpu-card WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128 cage -- vkcube-wayland --c 360` | Clean 4K60 Wayland Vulkan compositing; `/sys/kernel/debug/dri/*/state` shows `meson_primary_plane` using AFBC modifier (`0x0800000000000062`, not `LINEAR`) and `VPU_MAFBC_SURFACE_CFG=0x1` |
| **M2d** Hardware AFBC & 10-bit `XBGR2101010` `OSD1` registers | **[DISPLAY]** | Captured via Python `/dev/mem` `mmap` during `cage` and live 10-bit `XB30` AFBC `panvk` -> `meson-drm` `ADDFB2`+`SetCrtc` scanout | See G12B register oracle table below |
| **M2e** `mpv` `gpu-next` Vulkan | **[DISPLAY]** | `cage -- mpv --no-config --vo=gpu-next --gpu-api=vulkan --gpu-context=waylandvk /path/to/clip.mp4` *(in `mpv`, `--gpu-context=drm` is OpenGL-only)* | Smooth `libplacebo` Vulkan playback on `Mali-G52 MC2` scanning out through `cage` 4K AFBC (`VPU_MAFBC_SURFACE_CFG=0x1`), 0 DV logic in userspace |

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
| **M3c** AFBC vs. `noafbc` | **[DISPLAY]** | Included in `--gate m3-bench --allow-display` | Uncapped 4K `vkmark` (`--winsys wayland --fullscreen -p mailbox` inside `cage`) AFBC vs `PANVK_DEBUG=noafbc`, and `glmark2-es2-drm` AFBC vs `PAN_MESA_DEBUG=noafbc` |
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

---

## 4. Directly Observed Live AM6B+ Silicon Results (`7.2.11 #7` + `s922x-j-mesa-panvk` `27.0.0~git202612121339.e9535d6f-2`)

Observed on Ugoos AM6B+ (Amlogic S922X-J / Mali-G52 MP6 `0x7212`, `768 MiB` CMA, LG OLED `3840x2160@60`):

- **Gate M1 (Targeted `deqp-vk`, `vulkan-cts-1.4.7.1`, `11,382` cases, `2m43s`):** **`1,710 Passed, 0 Failed, 0 Warnings, 9,672 Not supported`**, **0 GPU faults**
  - `global_priority*`: **5/5 Passed (100%)** | `glsl.shader_clock.*`: **12/12 Passed (100%)** | `drm_format_modifiers.*`: **967 Passed, 0 Failed** | `synchronization.timeline_semaphore.*`: **363 Passed, 0 Failed** | `synchronization2.timeline_semaphore.*`: **361 Passed, 0 Failed** | `wsi.(headless|display).*`: **2 Passed, 0 Failed** (under `surfaceless`).
- **Gate M2 (Zero-env, WSI, 4K60 AFBC & 10-bit `XB30` Hardware Registers):** **PASS, 0 GPU faults**
  - Zero-env `vulkaninfo`: 1 GPU (`Mali-G52 MC2`, `Vulkan 1.3.370`), 5/5 target extensions present, 3/3 JM-unsupported extensions gated off; `SIMULTANEOUS_USE_BIT` 50× pipelined timeline CB reuse verified **`72.70 ms` (`1454.1 us/submit`), `0` faults** (down from 50 `DATA_INVALID_FAULT`s pre-`12c26f0`).
  - `WLR_RENDERER=vulkan cage` + `vkcube-wayland` & `mpv --vo=gpu-next --gpu-api=vulkan --gpu-context=waylandvk`: **4K60 AFBC (`0x800000000000062`)**, `VPU_MAFBC_SURFACE_CFG=0x00000001`, `VPU_MAFBC_FORMAT_SPECIFIER_S0=0x00010205`, `VIU_OSD1_BLK0_CFG_W0=0x40000500`, `VIU_OSD1_MALI_UNPACK_CTRL=0x80103214`.
  - Live 4K60 10-bit `XBGR2101010` (`XB30`) AFBC (`0x800000000000072`) `panvk` `PANFROST_BO_CONTIG` -> `meson-drm` `OSD1` scanout: **`VPU_MAFBC_SURFACE_CFG=0x00000001`**, **`VPU_MAFBC_FORMAT_SPECIFIER_S0=0x00010302`** (`RGBA1010102` + `YTR|SPLIT|32x8`), **`VIU_OSD1_BLK0_CFG_W0=0x40000900`**, **`VIU_OSD1_MALI_UNPACK_CTRL=0x80101234`**.
- **Gate M3 (Benchmarks):**
  - 4K `vkmark` (`--winsys wayland --fullscreen -p mailbox` inside `cage`): AFBC **`Score 140`** (`vertex 179`, `texture 161`, `shading 127`, `effect2d 62`, `desktop 131`, `cube 182`) vs `PANVK_DEBUG=noafbc` **`Score 79`** (`86`/`83`/`79`/`62`/`76`/`89`) — **+77.2% (1.77×) AFBC speedup**. Direct `vkmark --winsys kms` locked 59–60 FPS at 4K (`Score 59`).
  - `glmark2-es2-drm` offscreen 1080p: AFBC **`Score 116`** (`build 174`, `texture 138`, `shading 143`, `effect2d 115`, `desktop 17`) vs `PAN_MESA_DEBUG=noafbc` **`Score 48`** (**+142% / 2.42×**).
  - `WB_MMAP` vs `WC_MMAP` (16 MiB): raw DRM CPU readback `+33.4%` (`3559.2` vs `2667.1 MiB/s`); Vulkan `HOST_CACHED + vkFlush` upload `+16.6%` (`3401.3` vs `2913.1 MiB/s`).
  - Native `panfrost 1.7` 200× distinct-CB chained timeline `vkQueueSubmit2`: `86.23 ms` (`431.2 us/submit`, 0 faults).
- **Gate M4 (Stress & DRM-Master/CMA Cycling):**
  - 30s 4K Vulkan stress burst (`shading 127 FPS`, `effect2d 62 FPS`) + **`100/100`** `cage` (4K Vulkan AFBC) ↔ `mpv` (10-bit HEVC `v4l2m2m` overlay) cycles (`294s`): `failed_cycles=0`, `CmaFree` `745,604 -> 748,956 kB` (**0 CMA leak**), `MemAvailable` `3,561,208 -> 3,561,828 kB` (**0 RAM leak**), `SoC 32.7°C`, **0 GPU faults/resets/OOMs**.
- **Explicitly Pending (Not Yet Run):**
  - Full 3.2M-case Vulkan 1.3 `deqp-vk` mustpass (`--gate m1-mustpass`).
  - Full 1-hour unattended continuous GPU stress soak (`--gate m4-soak --soak-seconds 3600`).
