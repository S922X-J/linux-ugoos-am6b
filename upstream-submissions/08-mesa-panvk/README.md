# Upstream Mesa (`mesa/mesa`) MR Kit — `panvk` Bifrost v7 (Mali-G52 MP6, `0x7212`)

Clean, atomic 8-patch series targeting canonical upstream
`https://gitlab.freedesktop.org/mesa/mesa` (`main`, verified against base
`8314cf0c2f04e05c8fc757abedd54feb815dc768`, `27.0.0-devel`).

All 8 patches apply sequentially with zero fuzz (`git apply --whitespace=error-all`)
and produce a tree byte-for-byte identical to the CI-verified `S922X-J/mesa`
`panvk-bifrost-v7` source (`patches/mesa/0001`–`0004`, excluding the fork-only
GitHub Actions workflow `0005`).

> **Zero Dolby Vision logic in userspace:** None of these patches contain any
> Dolby Vision, HDR10+, or Amlogic vendor-specific logic.

---

## Recommended Upstream GitLab MR Grouping

| MR / Order | Patches | Kernel Dependency | Merge Gate |
| --- | --- | --- | --- |
| **MR 1 — `panfrost` 1.7 UAPI Consumer** | `0001`–`0003` | `panfrost` UAPI `1.7` (`upstream-submissions/07-dri-devel-panfrost/`) | Per `Documentation/gpu/drm-uapi.rst`, open in parallel with `dri-devel` kernel review; merge **after** `drm-misc-next` lands UAPI `1.7` |
| **MR 2 — Bifrost v7 Scanout, Priority & CTS Fixes** | `0004`–`0007` | `panfrost >= 1.5` (`0005` only); zero `1.7` dependency (`0004`, `0006` apply independently to `main`; `0005`/`0007` touch `jm/panvk_vX_gpu_queue.c` after `0003` and can be cherry-picked ahead of MR 1 if desired) | Independent of kernel `1.7`; ready for upstream `mesa/mesa` review once live Gate M1/M2 verification passes |
| **MR 3 — Enable Bifrost v7 by Default** | `0008` | Recommended after MR 1 + MR 2 | Gated on Gate M1 (Vulkan 1.3 `deqp-vk` mustpass baseline on Mali-G52 `0x7212`); preserves `vk_warn_non_conformant_implementation("panvk")` until Khronos CTS conformance |

---

## Patch Breakdown (`series`)

1. **`0001-drm-uapi-panfrost_drm.h-sync-with-panfrost-1.7-UAPI.patch`**
   - Syncs `include/drm-uapi/panfrost_drm.h` verbatim with `07-dri-devel-panfrost/` (`PANFROST_BO_CONTIG`, `enum drm_panfrost_sync_op_flags`, `struct drm_panfrost_sync_op`, 64-byte `struct drm_panfrost_submit`).
2. **`0002-panfrost-kmod-panvk-allocate-contiguous-scanout-BOs.patch`**
   - Wires `PAN_KMOD_BO_FLAG_CONTIG` <-> `PANFROST_BO_CONTIG` (`panfrost >= 1.7`) for WSI and exported DMA-BUF image allocations with transparent shmem fallback, `PANVK_DEBUG=no_contig` escape hatch, and `madvise` skip on pinned contiguous BOs.
3. **`0003-panvk-jm-wire-native-DRM-timeline-syncobjs-on-panfro.patch`**
   - Enables native `VK_DEVICE_TIMELINE_MODE_ASSISTED` (`vk_drm_syncobj`) and `drm_panfrost_sync_op` waits/signals on `panfrost >= 1.7`, drops `jm` `QueueWaitIdle` in favor of `vk_common_QueueWaitIdle`, fixes 0-JC submits via `vk_drm_syncobj_copy_payloads()`, waits on `queue->sync` in `panvk_queue_prepare_batch()` before resetting in-place JM descriptors on `batch->issued` (fixing `SIMULTANEOUS_USE_BIT` / pipelined CB reuse `DATA_INVALID_FAULT`), and keeps `vk_sync_timeline` emulation on `< 1.7`.
4. **`0004-panfrost-panvk-fix-AFBC-modifier-negotiation-for-WSI.patch`**
   - Orders `32x8|SPARSE|SPLIT|YTR` before `32x8|SPARSE|SPLIT`, sets `iusage.wsi` for `VK_IMAGE_TILING_DRM_FORMAT_MODIFIER_EXT`, and defers `DRM_FORMAT_MOD_LINEAR` out of pass 0 when an explicit modifier list is given so non-YTR AFBC does not fall back to linear.
5. **`0005-panvk-jm-wire-VK_KHR_global_priority-to-panfrost-1.5.patch`**
   - Allocates per-queue JM contexts via `DRM_IOCTL_PANFROST_JM_CTX_{CREATE,DESTROY}` on `panfrost >= 1.5`, passes `jm_ctx_handle` in submit, maps `EPERM`/`EACCES` to `VK_ERROR_NOT_PERMITTED_KHR`, and lifts the JM MEDIUM-only priority clamp.
6. **`0006-panvk-gate-calibrated_timestamps-and-EXT_present_tim.patch`**
   - Gates `VK_KHR_calibrated_timestamps`, `VK_EXT_calibrated_timestamps`, and `VK_EXT_present_timing` (plus `presentTiming*` features) on `PAN_ARCH >= 10` since JM GPUs do not implement `VK_QUERY_TYPE_TIMESTAMP`.
7. **`0007-panvk-jm-set-PANFROST_JD_REQ_CYCLE_COUNT-for-VK_KHR_.patch`**
   - Propagates `has_shader_clk_instr` (`LD_GCLK`) into `batch->needs_cycle_count` and sets `PANFROST_JD_REQ_CYCLE_COUNT` on JM batches for `VK_KHR_shader_clock`.
8. **`0008-panvk-enable-Bifrost-v7-without-PAN_I_WANT_A_BROKEN_.patch`**
   - Enables Bifrost v7 (`case 7:`) enumeration without `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1` while retaining `vk_warn_non_conformant_implementation("panvk")`.

---

## Observed Verification vs. Pending Hardware Gates

- **Directly observed (CI + live AM6B+ silicon verification):**
  - All 8 patches apply cleanly with zero fuzz (`git apply --whitespace=error-all`) against Mesa `8314cf0c2f04e05c8fc757abedd54feb815dc768` and produce a tree byte-for-byte identical to `patches/mesa/0001`–`0004` (`4a5a72a19178d8b191e291a06bb7a46c941e0dde`).
  - Native ARM64 CI build (`ubuntu-24.04-arm`, `-Dgallium-drivers=panfrost -Dvulkan-drivers=panfrost -Dbuild-tests=true`, including the `0003` `SIMULTANEOUS_USE_BIT` fix) **GREEN** in `S922X-J/mesa` run `48980323415` (`2fbd944`, `meson test --suite panfrost`: **11/11 OK, 0 Fail**).
  - Live AM6B+ (`7.2.11 #7`, `panfrost` `1.7.0`, `s922x-j-mesa-panvk` `27.0.0~git202612121339.e9535d6f-2`) **Gates M1–M4 PASS (0 GPU faults / 0 resets / 0 OOMs):**
    - **Zero-env & UAPI `1.7`:** `vulkaninfo` enumerates 1 GPU (`Mali-G52 MC2`, `Vulkan 1.3.370`) without `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER`; all 5 target extensions advertised and all 3 JM-unsupported extensions gated off; `SIMULTANEOUS_USE_BIT` 50× pipelined timeline CB reuse verified **`0` GPU faults** (`72.70 ms`, `1454.1 us/submit`, down from `50` `DATA_INVALID_FAULT`s pre-fix); 200× distinct-CB chained timeline `vkQueueSubmit2` (`431.2 us/submit`, 0 faults).
    - **Gate M1 targeted `deqp-vk` (`vulkan-cts-1.4.7.1`, 11,382 cases):** **`1,710 Passed, 0 Failed, 0 Warnings`** (`global_priority` `5/5`, `glsl.shader_clock` `12/12`, `drm_format_modifiers` `967/0`, `synchronization.timeline_semaphore` `363/0`, `synchronization2.timeline_semaphore` `361/0`, `wsi.(headless|display)` `2/0`, rest `Not supported`).
    - **Gate M2 live 4K60 display & 10-bit AFBC scanout:** `WLR_RENDERER=vulkan cage` + `vkcube-wayland` and `cage` + `mpv --vo=gpu-next --gpu-api=vulkan --gpu-context=waylandvk` both PASS at `3840x2160` AFBC (`0x800000000000062`, `VPU_MAFBC_SURFACE_CFG=0x1`); 4K60 10-bit `XB30` AFBC (`0x800000000000072`) `panvk` -> `meson-drm` `OSD1` scanout verified via live G12B registers (`VPU_MAFBC_SURFACE_CFG=0x00000001`, `VPU_MAFBC_FORMAT_SPECIFIER_S0=0x00010302`, `VIU_OSD1_BLK0_CFG_W0=0x40000900`, `VIU_OSD1_MALI_UNPACK_CTRL=0x80101234`).
    - **Gate M3 benchmarks:** 4K `vkmark` (`mailbox` inside `WLR_RENDERER=vulkan cage`): AFBC **`Score 140`** (`vertex 179`, `texture 161`, `shading 127`, `effect2d 62`, `desktop 131`, `cube 182`) vs `PANVK_DEBUG=noafbc` **`Score 79`** (**+77.2% / 1.77× AFBC gain**); `glmark2-es2-drm` offscreen 1080p AFBC `Score 116` (`desktop 17`) vs `PAN_MESA_DEBUG=noafbc` `Score 48` (**+142%**); `WB_MMAP` readback `+33.4%` (`3559.2` vs `2667.1 MiB/s`) & Vulkan `HOST_CACHED` upload `+16.6%` (`3401` vs `2913 MiB/s`).
    - **Gate M4 stability:** 30s 4K Vulkan stress burst + **`100/100`** `cage <-> mpv` DRM-master/CMA cycles (`294s`): `0` failed cycles, `0` CMA leak (`CmaFree` `745,604 -> 748,956 kB`), `0` RAM leak, `SoC 32.7°C`, `0` GPU faults/OOMs.
- **Pending before final MR 3 (`0008` enable-by-default) merge:**
  - Full 3.2M-case Vulkan 1.3 `deqp-vk` mustpass baseline on Mali-G52 MP6 (`0x7212`).
  - Full 1-hour unattended continuous GPU stress soak (Gate M4a).

---

## AI Disclosure & Human Sign-Off Checklist

- **AI Assistance:** Drafted and split with `Antigravity:gemini-4-neon-high` (`Assisted-by:` trailer included on every patch; `Signed-off-by:` intentionally omitted until human review).
- **Pre-MR Checklist:**
  - [ ] Human reviews every patch in `0001`–`0008` and adds `Signed-off-by:` (`git am -s`)
  - [ ] Rebase onto current upstream `gitlab.freedesktop.org/mesa/mesa` `main`
  - [ ] Run live AM6B+ Gates M1–M4 (`scripts/panvk-bench-verify.sh`) and attach observed results to the MR descriptions
  - [ ] Cross-link MR 1 (`0001`–`0003`) with the `dri-devel` kernel UAPI `1.7` mailing-list thread (`07-dri-devel-panfrost/`)
  - [ ] Verify Mesa GitLab CI pipeline passes (format/lint + Panfrost/panvk builds + unit tests)
