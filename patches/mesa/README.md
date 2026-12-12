# Mesa `panvk` Bifrost v7 (Mali-G52 MP6, `0x7212`) Patches

This directory contains the 5-patch **downstream `S922X-J` prototype/packaging**
series targeting upstream Mesa `main`
(`8314cf0c2f04e05c8fc757abedd54feb815dc768`, `27.0.0-devel`) to pair with
`S922X-J/linux` patches `0074` (10-bit AFBC `OSD1`) and `0075` (`drm/panfrost`
UAPI `1.7`) on the Ugoos AM6B+ (Amlogic S922X-J, Arm Mali-G52 MP6 Bifrost v7).

> **Upstream policy note:** Per Panfrost's AI contribution policy
> (`docs.mesa3d.org/drivers/panfrost.html`), these LLM-assisted patches are for
> downstream `S922X-J` prototyping and `S922X-J/apt` packaging only — **not**
> for direct upstream `src/panfrost/` MR submission. Any upstream `src/panfrost/`
> MR must be human-written from scratch and signed off by the human author.

## Patch Queue (`series`)

1. **`0001-drm-uapi-panfrost_drm.h-sync-with-panfrost-1.7-UAPI.patch`**
   - Syncs `include/drm-uapi/panfrost_drm.h` with `panfrost` kernel UAPI `1.7`:
     `PANFROST_BO_CONTIG = 8`, `enum drm_panfrost_sync_op_flags`,
     `struct drm_panfrost_sync_op` (`16 B`), and 64-byte
     `struct drm_panfrost_submit` (`syncs`, `sync_count`, `sync_stride`).
2. **`0002-panfrost-kmod-panvk-allocate-contiguous-scanout-BOs.patch`**
   - Wires `PAN_KMOD_BO_FLAG_CONTIG` through `pan_kmod` / `panfrost_kmod` and
     requests `PANFROST_BO_CONTIG` in `panvk_AllocateMemory()` strictly for
     WSI swapchain images (`WSI_MEMORY_ALLOCATE_INFO_MESA`) and dedicated 2D
     single-mip/layer/sample display-exportable (`LINEAR` or non-tiled AFBC)
     `DMA_BUF_BIT_EXT` images (keeping offscreen GPU-to-GPU buffers, `OPTIMAL`
     images, and tiled AFBC off CMA, with transparent shmem fallback and a
     `PANVK_DEBUG=no_contig` escape hatch).
   - Cleans CPU cache lines to Point of Coherency (`util_flush_range` /
     `DC CVAC + DSB`) on `FlushMappedMemoryRanges`, `UnmapMemory2KHR`,
     `FreeMemory`, and `GetMemoryFdKHR` for `PAN_KMOD_BO_FLAG_CONTIG` BOs on
     `is_io_coherent` GPUs (G12B Mali-G52) exporting to non-coherent
     `meson-drm`.
   - Guards `panfrost_kmod_bo_make_{evictable,unevictable}()` against sending
     `PANFROST_MADV_DONTNEED` on pinned contiguous BOs.
3. **`0003-panvk-jm-wire-native-DRM-timeline-syncobjs-on-panfro.patch`**
   - Enables native `VK_DEVICE_TIMELINE_MODE_ASSISTED` (`vk_drm_syncobj`) on
     `panfrost >= 1.7` (keeping `vk_sync_timeline` emulation on `< 1.7`).
   - Submits per-JC `drm_panfrost_sync_op` binary/timeline waits and signals
     directly in `DRM_IOCTL_PANFROST_SUBMIT`, fixes 0-JC wait/signal-only
     submits via `vk_drm_syncobj_copy_payloads()`, and propagates submit/wait
     errors via `vk_queue_set_lost()` (`VK_ERROR_DEVICE_LOST`) instead of
     release-compiled-out `assert(!ret)`.
   - Tracks per-batch completion on a monotonic queue `timeline_sync` and
     clones mutable job headers, tiler heap/context, and framebuffer
     descriptors into a lazily allocated 2 MiB per-queue CPU descriptor-cloning
     ring buffer when an in-flight `SIMULTANEOUS_USE_BIT` batch is re-submitted
     (zero CPU stall and zero extra `DRM_IOCTL_PANFROST_SUBMIT` ioctls).
4. **`0004-panfrost-panvk-Bifrost-v7-AFBC-scanout-priority-and-.patch`**
   - Fixes AFBC modifier selection (`32x8|SPARSE|SPLIT|YTR` ordering, keeping
     `iusage.wsi` scoped strictly to WSI swapchains so offscreen 3D and
     `DRM_FORMAT_MODIFIER_EXT` images with GPU-optimal modifiers pick
     `16x16|TILED|SC|SPARSE|YTR`, while deferring `DRM_FORMAT_MOD_LINEAR` to
     pass 1 so `meson-drm` `OSD1` scanout picks `32x8` AFBC before linear).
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
   - Adds native `ubuntu-24.04-arm` GitHub Actions CI building host-only
     `mesa_clc`/`vtn_bindgen2` in Stage 1 and runtime `panfrost` + `panvk` in
     Stage 2 with `-Dmesa-clc=system -Dllvm=disabled -Dglvnd=enabled
     -Db_lto=true -Dallow-broken-lto=true -march=armv8-a+crc+crypto
     -mtune=cortex-a73.cortex-a53`, running `--suite panfrost`, enforcing zero
     non-GLVND shadowing and zero runtime `libLLVM` `NEEDED` entries, and
     packaging `mesa-panvk-bifrost-v7-arm64.tar.xz`.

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
- Native ARM64 Mesa `panfrost` + `panvk` LTO build passes `11/11` `meson test --suite panfrost`,
  GLVND + zero-LLVM packaging guards, and live AM6B+ verification (`vkmark 2025.01`,
  `panvk-bench`, `glmark2-es2-drm`, and targeted `deqp-vk`).
