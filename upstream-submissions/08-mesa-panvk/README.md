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

- **Directly observed (CI + live AM6B+ headless verification):**
  - All 8 patches apply cleanly with zero fuzz (`git apply --whitespace=error-all`) against Mesa `8314cf0c2f04e05c8fc757abedd54feb815dc768` and produce a tree byte-for-byte identical to `patches/mesa/0001`–`0004`.
  - Pre-`SIMULTANEOUS_USE_BIT`-fix native ARM64 build (`ubuntu-24.04-arm`, `-Dgallium-drivers=panfrost -Dvulkan-drivers=panfrost -Dbuild-tests=true`) **GREEN** in `S922X-J/mesa` run `48930040581` (`meson test --suite panfrost`: **11/11 OK, 0 Fail**).
  - Live AM6B+ (`7.2.11 #7`, `panfrost` `1.7.0`, `s922x-j-mesa-panvk` `27.0.0~git20261212.edd81c75-2`) headless PASS (`scripts/panvk-bench-verify.sh --gate all-headless` `PASS=19 FAIL=0 SKIP=1`, custom headless Vulkan 1.3 suite `26/26 PASS`): zero-env 1-GPU `Mali-G52 MC2` `Vulkan 1.3.370`, all 5 extensions advertised + 3 JM-unsupported extensions gated off, bit-exact 1M compute (`3.85 ms`), monotonic `VK_KHR_shader_clock`, native `1.7` wait-before-signal + 200x chained `vkQueueSubmit2` (`431.2 us/submit`, 0 GPU faults with distinct CBs), `LOW`/`MEDIUM`/`HIGH` `VK_KHR_global_priority`, 8-bit `AB24` & 10-bit `AB30` AFBC (`0x800000000000072`) render + `DMA-BUF` -> `meson-drm` `PRIME` + `ADDFB2` dry-run PASS (0 modeset), `WB_MMAP` readback `+33.4%` (`3559.2` vs `2667.1 MiB/s`) & Vulkan `HOST_CACHED` upload `+16.6%` (`3401` vs `2913 MiB/s`), 0 GPU faults/resets/OOMs, 0 CMA leak.
- **Pending live AM6B+ verification (see `docs/panvk-gates-m1-m4-runbook.md`):**
  - Rebuild `S922X-J/mesa` with the `0003` `panvk_queue_prepare_batch()` `SIMULTANEOUS_USE_BIT` fix and re-run `mode=2` pipelined CB reuse (expect 0 `DATA_INVALID_FAULT`).
  - Gate M1: targeted `deqp-vk` suites + full Vulkan 1.3 `deqp-vk` mustpass on Mali-G52 MP6 (`0x7212`).
  - Gate M2 (display): `vkcube --wsi display`, `WLR_RENDERER=vulkan cage`, G12B AFBC + 10-bit `XBGR2101010` scanout, `mpv --vo=gpu-next --gpu-api=vulkan`.
  - Gate M3 (display): `vkmark` vs `glmark2-es2-drm`, AFBC vs `noafbc`, native timeline `1.7` vs emulated `1.6`.
  - Gate M4: 1-hour stress soak + 100× `cage`↔`mpv` DRM-master/CMA cycles.

---

## AI Disclosure & Human Sign-Off Checklist

- **AI Assistance:** Drafted and split with `Antigravity:gemini-4-neon-high` (`Assisted-by:` trailer included on every patch; `Signed-off-by:` intentionally omitted until human review).
- **Pre-MR Checklist:**
  - [ ] Human reviews every patch in `0001`–`0008` and adds `Signed-off-by:` (`git am -s`)
  - [ ] Rebase onto current upstream `gitlab.freedesktop.org/mesa/mesa` `main`
  - [ ] Run live AM6B+ Gates M1–M4 (`scripts/panvk-bench-verify.sh`) and attach observed results to the MR descriptions
  - [ ] Cross-link MR 1 (`0001`–`0003`) with the `dri-devel` kernel UAPI `1.7` mailing-list thread (`07-dri-devel-panfrost/`)
  - [ ] Verify Mesa GitLab CI pipeline passes (format/lint + Panfrost/panvk builds + unit tests)
