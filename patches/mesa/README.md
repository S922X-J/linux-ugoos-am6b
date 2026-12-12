# Mesa `panvk` Bifrost v7 (Mali-G52 MP6, `0x7212`) Patches

This directory contains the 5-patch series targeting upstream Mesa `main`
(`8314cf0c2f04e05c8fc757abedd54feb815dc768`, `27.0.0-devel`) to pair with
`S922X-J/linux` patches `0074` (10-bit AFBC `OSD1`) and `0075` (`drm/panfrost`
UAPI `1.7`) on the Ugoos AM6B+ (Amlogic S922X-J, Arm Mali-G52 MP6 Bifrost v7).

## Patch Queue (`series`)

1. **`0001-drm-uapi-panfrost_drm.h-sync-with-panfrost-1.7-UAPI.patch`**
   - Syncs `include/drm-uapi/panfrost_drm.h` with `panfrost` kernel UAPI `1.7`:
     `PANFROST_BO_CONTIG = 8`, `enum drm_panfrost_sync_op_flags`,
     `struct drm_panfrost_sync_op` (`16 B`), and 64-byte
     `struct drm_panfrost_submit` (`syncs`, `sync_count`, `sync_stride`).
2. **`0002-panfrost-kmod-panvk-allocate-contiguous-scanout-BOs.patch`**
   - Wires `PAN_KMOD_BO_FLAG_CONTIG` through `pan_kmod` / `panfrost_kmod` and
     requests `PANFROST_BO_CONTIG` in `panvk_AllocateMemory()` for WSI
     (`WSI_MEMORY_ALLOCATE_INFO_MESA`) and non-buffer `DMA_BUF_BIT_EXT` image
     allocations (with transparent shmem fallback if CMA is exhausted and a
     `PANVK_DEBUG=no_contig` escape hatch), unblocking direct `VK_KHR_display`,
     `WLR_RENDERER=vulkan`, and 10-bit AFBC `OSD1` scanout into `meson-drm`.
   - Guards `panfrost_kmod_bo_make_{evictable,unevictable}()` against sending
     `PANFROST_MADV_DONTNEED` on pinned contiguous BOs.
3. **`0003-panvk-jm-wire-native-DRM-timeline-syncobjs-on-panfro.patch`**
   - Enables native `VK_DEVICE_TIMELINE_MODE_ASSISTED` (`vk_drm_syncobj`) on
     `panfrost >= 1.7` (keeping `vk_sync_timeline` emulation on `< 1.7`).
   - Submits per-JC `drm_panfrost_sync_op` binary/timeline waits and signals
     directly in `DRM_IOCTL_PANFROST_SUBMIT` (eliminating post-submit
     `SYNC_FILE` transfer syscalls) and fixes 0-JC wait/signal-only submits via
     non-blocking `vk_drm_syncobj_copy_payloads()`.
4. **`0004-panfrost-panvk-Bifrost-v7-AFBC-scanout-priority-and-.patch`**
   - Fixes AFBC modifier selection (`32x8|SPARSE|SPLIT|YTR` ordering,
     `VK_IMAGE_TILING_DRM_FORMAT_MODIFIER_EXT` `iusage.wsi`, and deferring
     `DRM_FORMAT_MOD_LINEAR` to pass 1 so non-YTR AFBC does not fall back to
     uncompressed linear on `meson-drm` `OSD1`).
   - Wires `VK_KHR_global_priority` to `DRM_IOCTL_PANFROST_JM_CTX_{CREATE,DESTROY}`
     on `panfrost >= 1.5`.
   - Gates `{KHR,EXT}_calibrated_timestamps` and `EXT_present_timing` (plus its
     `presentTiming*` feature bits) on `PAN_ARCH >= 10` so Bifrost v7 does not
     abort or report unsupported timing features in `deqp-vk`.
   - Passes `PANFROST_JD_REQ_CYCLE_COUNT` on JM batches whose VS/FS/CS use
     `has_shader_clk_instr` (`LD_GCLK`), fixing `VK_KHR_shader_clock`.
   - Enables Bifrost v7 without requiring `PAN_I_WANT_A_BROKEN_VULKAN_DRIVER=1`
     (retaining `vk_warn_non_conformant_implementation("panvk")` until official
     Khronos CTS conformance).
5. **`0005-ci-add-S922X-J-panvk-bifrost-v7-arm64-workflow.patch`**
   - Adds native `ubuntu-24.04-arm` GitHub Actions CI building `panfrost` +
     `panvk` + `--suite panfrost` unit tests and packaging
     `mesa-panvk-bifrost-v7-arm64.tar.xz` (removing dead upstream `macos.yml`).

## Applying Against Upstream Mesa (`8314cf0c2f04`)

```sh
git clone --depth 1 https://gitlab.freedesktop.org/mesa/mesa.git
cd mesa
while read -r p; do
    git apply --whitespace=error-all "../linux-ugoos-am6b/patches/mesa/$p"
done < ../linux-ugoos-am6b/patches/mesa/series
```

## Verification Status

- Verified sequential `git apply --whitespace=error-all` with zero fuzz/offset
  across all 5 patches against upstream Mesa `8314cf0c2f04e05c8fc757abedd54feb815dc768`.
- Native ARM64 Mesa `panfrost` + `panvk` build (`S922X-J/mesa` CI) and live
  AM6B+ `VK_KHR_display` / Wayland / `deqp-vk` 1.3 CTS runs are pending.
