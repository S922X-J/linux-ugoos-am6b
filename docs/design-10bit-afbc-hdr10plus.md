# Design Specification: True 10-bit Zero-Copy AFBC (`meson-vdec` -> `drm/meson` VD1+VD2) & HDR10+ Dynamic Metadata

**Target platform:** Ugoos AM6B+ (Amlogic S922X-J / G12B), mainline Linux 6.18+ (`linux-ugoos-am6b` series after patch `0061`).  
**Scope:** Implementation-ready design for patches `0062`–`0064` (plus future multi-instance `meson-vdec` note for dual-HEVC FEL).

Every hardware fact below is tagged as either **Observed** (verified directly in mainline Linux, patches `0001`–`0061`, or Amlogic vendor `common_drivers` / `media_modules-aml` sources) or **Hypothesis / Needs HW Verification**.

---

## Part 1: True 10-bit Zero-Copy `meson-vdec` HEVC Output & G12B VD2 10-bit AFBC (`AFBCD1`)

### 1.1 Directly Observed Hardware & Code Facts

#### A. Why `meson-vdec` HEVC currently outputs only 8-bit NV12M on G12A/G12B
- **Observed (`0043`, `0044`, `0053`, `0054`):** On G12A/G12B (`g12a_hevc_mmu.bin`), `meson-vdec` **already decodes 10-bit HEVC bitstreams internally in 10-bit Amlogic FBC (MMU/scatter mode)**:
  - `codec_hevc_process_rpm()` detects `hevc->is_10bit = !!param->p.bit_depth` and reports `bitdepth = 10` via `amvdec_src_change()`.
  - `codec_hevc_use_fbc()` returns `is_10bit`, and `codec_hevc_use_mmu()` returns `revision >= VDEC_REVISION_G12A && codec_hevc_use_fbc(...)`.
  - `codec_hevc_setup_decode_head()` programs `HEVCD_MPP_DECOMP_CTL1 = BIT(4)` (MMU/scatter), clears `HEVC_SAO_CTRL5[9]` (mem-saving disabled for 10-bit, 4096 B per 64x32 superblock), and writes `HEVC_CM_BODY_LENGTH`, `HEVC_CM_HEADER_OFFSET`, and `HEVC_CM_HEADER_LENGTH`.
  - `codec_hevc_setup_workspace()` (`0053`) programs `HEVC_SAO_MMU_VH0_ADDR`, `HEVC_SAO_MMU_VH1_ADDR`, and `HEVC_ASSIST_MMU_MAP_ADDR` on resume.
  - `codec_hevc_set_sao()` enables **both** compressed write (`HEVC_DBLK_CFGB |= BIT(8)`) **and** uncompressed double-write (`HEVC_DBLK_CFGB |= BIT(9)`) whenever `sess->pixfmt_cap == V4L2_PIX_FMT_NV12M`.
- **Observed bottleneck in mainline `meson-vdec`:**
  1. `vdec_formats_g12a[]` (`vdec_platform.c`, `0054`) only lists `.pixfmts_cap = { V4L2_PIX_FMT_NV12M, 0 }`.
  2. `codec_hevc_use_downsample()` (`codec_hevc_common.h:40`) unconditionally returns `is_10bit`, ignoring `pixfmt`.
  3. `vdec_try_fmt_common()` and `vdec_queue_setup()` (`vdec.c:205-251, 533-550`) only accept `V4L2_PIX_FMT_NV12M` and `V4L2_PIX_FMT_YUV420M`.
  4. In `0043`, `codec_hevc_fill_mmu_map()` hardcodes `first_page = comm->fbc_buffer_paddr[vb->index] >> 12` (driver-private `dma_alloc_coherent()` memory) rather than pages owned by the exported `vb2_buffer`.

#### B. G12B DOS HEVC cannot output linear 10-bit P010
- **Observed (`media_modules-aml` `decoder_cpu_ver_info.c:96-112, 420, 533, 1317` and `vh265.c:6300-6310, 16323`):**
  - Hardware SAO P010 double-write (`HEVC_SAO_CTRL3[1]`, `HEVC_SAO_CTRL8[27:24] = 8`, `HEVC_CONFIG_P010_LE = 0x77007`) is gated by `is_support_p010_mode()` (`platform_dos_dev->is_support_p010`).
  - `AM_MESON_CPU_MAJOR_ID_G12A` and `AM_MESON_CPU_MAJOR_ID_G12B` have `.is_support_p010 = false` (only T3X/S5/S6-class SoCs implement SAO P010 double-write).
  - On G12B, the SAO uncompressed double-write unit always downsamples 10-bit bitstreams to 8-bit NV12/NV21.
- **Architectural consequence:** On G12B (S922X-J), **Amlogic FBC (`DRM_FORMAT_YUV420_10BIT` + `DRM_FORMAT_MOD_AMLOGIC_FBC(...)`) is the ONLY zero-copy 10-bit output path from `meson-vdec` HEVC (and VP9)**.

#### C. `drm/meson` VD1 already supports 10-bit Amlogic FBC (with minor bugs to fix)
- **Observed (`linux/drivers/gpu/drm/meson/meson_overlay.c:490-540, 690-717, 754-833` and `meson_crtc.c:308-310, 394-440`):**
  - `meson_overlay_plane` (VD1) already advertises `DRM_FORMAT_YUV420_8BIT` and `DRM_FORMAT_YUV420_10BIT` with modifiers:
    - `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, 0)` (10-bit MMU)
    - `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, AMLOGIC_FBC_OPTION_MEM_SAVING)` (8-bit MMU)
    - `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_BASIC, 0)` (10-bit basic)
    - `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_BASIC, AMLOGIC_FBC_OPTION_MEM_SAVING)` (8-bit basic)
  - In `AMLOGIC_FBC_LAYOUT_SCATTER`, VD1 sets `AFBC_MODE |= AFBC_SCATTER_MODE` (`BIT(29)`), `AFBC_HEAD_BADDR = gem->dma_addr >> 4`, and `AFBC_BODY_BADDR = 0`.
  - On G12A/G12B, `meson_g12a_crtc_enable_vd1()` routes AFBCD0 into VD1 via `VD1_AFBCD0_MISC_CTRL` (`0x1a0a`) = `VD1_AXI_SEL_AFBC | AFBC_VD1_SEL` (`BIT(12) | BIT(10)`).
- **Observed mainline bugs in `meson_overlay.c`:**
  1. **Line 414:** `vd1_afbc_mif_ver_scope` uses `AFBC_MIF_BLK_END_H((afbc_bottom / 4) - 1)` (`GENMASK(9, 0)`) instead of `AFBC_MIF_BLK_END_V` (`GENMASK(11, 0)`). Safe up to 4096 px height (`2160/4 - 1 = 539 < 1024`), but wrong macro and clips above 4096 lines.
  2. **Lines 313–314 & 372–373:** `vd_start_lines += crop_left; vd_end_lines += crop_left;` and `hd_start_lines += crop_top; hd_end_lines += crop_top;` (horizontal/vertical crop offsets are swapped).
  3. **Line 737–742:** `meson_overlay_atomic_disable()` disables `VD1_BLEND_SRC_CTRL` and `VD1_IF0_GEN_REG + 0x17b0`, but never clears `AFBC_ENABLE` (`0x1ae0`) or `VD1_AFBCD0_MISC_CTRL` (`0x1a0a`).

#### D. G12B (S922X-J) HAS a dedicated second AFBC decoder (`AFBCD1`) for VD2
- **Observed (`common_drivers` `video_hw.c:1880-1935, 2835-2972, 14150, 14426-14430`, `video_reg.c:359-384`, `viu_regs.h:159-195`, `vpu_ctrl.h:277`):**
  - On G12A, G12B, and SM1, `glayer_info[0].afbc_support = true` (VD1) **and** `glayer_info[1].afbc_support = true` (VD2), and `layer_cap` advertises both `LAYER0_AFBC` and `LAYER1_AFBC` (`video.c:15522-15530`).
  - VD2 has a full, independent 18-register AFBC decoder (`AFBCD1`) at VCBUS `0x3180`–`0x3191` plus routing register `VD2_AFBCD1_MISC_CTRL` (`0x1a0b`).
  - **VPU SRAM Power Domain (`vpu_ctrl.h:277` vs mainline `drivers/pmdomain/amlogic/meson-ee-pwrc.c:162-167`):**
    - `VPU_AFBC_DEC1` is `HHI_VPU_MEM_PD_REG0` bits `[23:22]` (`VPU_AFBC_DEC` is `HHI_VPU_MEM_PD_REG1` bits `[17:16]`).
    - Mainline `g12a_pwrc_mem_vpu[]` already clears **all** `HHI_VPU_MEM_PD_REG0..2` fields on VPU power-on, so **`AFBCD1` SRAM is already powered on by mainline `meson-ee-pwrc`**.

| Register (VCBUS word offset) | VD1 (`AFBCD0`) | VD2 (`AFBCD1`) | Notes (G12A/G12B) |
| --- | --- | --- | --- |
| Misc / AXI / data mux | `VD1_AFBCD0_MISC_CTRL` (`0x1a0a`) | `VD2_AFBCD1_MISC_CTRL` (`0x1a0b`) | `BIT(12)` AXI sel AFBC, `BIT(10)` data sel AFBC; bits `21:20,16,14,11,9,8,7:0 = 0`; bit 22 is TL1+ only |
| Enable | `AFBC_ENABLE` (`0x1ae0`) | `VD2_AFBC_ENABLE` (`0x3180`) | `0x1700` (`0x1600 \| BIT(8)` `AFBC_DEC_ENABLE`); `0` to disable |
| Mode | `AFBC_MODE` (`0x1ae1`) | `VD2_AFBC_MODE` (`0x3181`) | `MIF_URGENT(3) \| HOLD_LINE_NUM(8) \| BURST_LEN(2) \| COMPBITS_YUV(...) \| [BLK_MEM_MODE] \| [SCATTER_MODE]` |
| Size in | `AFBC_SIZE_IN` (`0x1ae2`) | `VD2_AFBC_SIZE_IN` (`0x3182`) | `(hsize << 16) \| vsize` |
| Default color | `AFBC_DEC_DEF_COLOR` (`0x1ae3`) | `VD2_AFBC_DEC_DEF_COLOR` (`0x3183`) | 10-bit: `Y=1023, U=512, V=512`; 8-bit: `Y=1023, U=128, V=128` |
| Conv linebuf | `AFBC_CONV_CTRL` (`0x1ae4`) | `VD2_AFBC_CONV_CTRL` (`0x3184`) | `AFBC_CONV_LBUF_LEN(256)` (`0x100`) on G12A/G12B (`video.c:14143-14144`) |
| Linebuf depth | `AFBC_LBUF_DEPTH` (`0x1ae5`) | `VD2_AFBC_LBUF_DEPTH` (`0x3185`) | Default HW reset value (not written by `video_hw.c` on G12) |
| Header addr | `AFBC_HEAD_BADDR` (`0x1ae6`) | `VD2_AFBC_HEAD_BADDR` (`0x3186`) | `head_dma_addr >> 4` |
| Body addr | `AFBC_BODY_BADDR` (`0x1ae7`) | `VD2_AFBC_BODY_BADDR` (`0x3187`) | `0` in scatter mode; `body_dma_addr >> 4` in basic mode |
| Size out | `AFBC_SIZE_OUT` (`0x1ae8`) | `VD2_AFBC_SIZE_OUT` (`0x3188`) | `(hsize_out << 16) \| vsize_out` |
| Out Y scope | `AFBC_OUT_YSCOPE` (`0x1ae9`) | `VD2_AFBC_OUT_YSCOPE` (`0x3189`) | Optional / unused on G12 |
| Status (RO) | `AFBC_STAT` (`0x1aea`) | `VD2_AFBC_STAT` (`0x318a`) | Read-only status |
| Chroma fmt ctrl | `AFBC_VD_CFMT_CTRL` (`0x1aeb`) | `VD2_AFBC_VD_CFMT_CTRL` (`0x318b`) | 4:2:0: `HORZ_RPT_PIXEL0 \| HORZ_Y_C_RATIO(1) \| HORZ_FMT_EN \| VERT_RPT_LINE0 \| VERT_INITIAL_PHASE(12) \| VERT_PHASE_STEP(8) \| VERT_FMT_EN` |
| Chroma fmt W | `AFBC_VD_CFMT_W` (`0x1aec`) | `VD2_AFBC_VD_CFMT_W` (`0x318c`) | `VD_H_WIDTH(w) \| VD_V_WIDTH(w / 2)` |
| MIF hor scope | `AFBC_MIF_HOR_SCOPE` (`0x1aed`) | `VD2_AFBC_MIF_HOR_SCOPE` (`0x318d`) | `BLK_BGN_H(l/32) \| BLK_END_H(r/32 - 1)` |
| MIF ver scope | `AFBC_MIF_VER_SCOPE` (`0x1aee`) | `VD2_AFBC_MIF_VER_SCOPE` (`0x318e`) | `BLK_BGN_V(t/4) \| BLK_END_V(b/4 - 1)` |
| Pixel hor scope | `AFBC_PIXEL_HOR_SCOPE` (`0x1aef`) | `VD2_AFBC_PIXEL_HOR_SCOPE` (`0x318f`) | `DEC_PIXEL_BGN_H(...) \| DEC_PIXEL_END_H(...)` |
| Pixel ver scope | `AFBC_PIXEL_VER_SCOPE` (`0x1af0`) | `VD2_AFBC_PIXEL_VER_SCOPE` (`0x3190`) | `DEC_PIXEL_BGN_V(...) \| DEC_PIXEL_END_V(...)` |
| Chroma fmt H | `AFBC_VD_CFMT_H` (`0x1af1`) | `VD2_AFBC_VD_CFMT_H` (`0x3191`) | `AFBC_VD_HEIGHT((b - t) / 2)` |

*Note:* Neither `AFBC_*` (`0x1ae0`) nor `VD2_AFBC_*` (`0x3180`) uses `MESON_G12A_VIU_OFFSET` (`0x17b0`). When AFBCD1 is active on VD2, `VD2_IF0_GEN_REG` (`+ 0x17b0` = `0x3220`) must be written `0`, and `VD2_AFBCD1_MISC_CTRL` (`0x1a0b`) set to `VD2_AXI_SEL_AFBC | AFBC_VD2_SEL` (`BIT(12) | BIT(10)`). When linear MIF is active on VD2, `VD2_AFBC_ENABLE` (`0x3180`) and `VD2_AFBCD1_MISC_CTRL` (`0x1a0b`) must be `0`.

#### E. Linear 10-bit MIF (`G12_VD1_IF0_GEN_REG3` / `G12_VD2_IF0_GEN_REG3`)
- **Observed (`viu_regs.h:295, 326`, `video_hw.c:2418-2449, 3007-3039`):**
  - On G12A/G12B, `G12_VD1_IF0_GEN_REG3 = 0x3216` and `G12_VD2_IF0_GEN_REG3 = 0x3236` (note: **not** `VD1_IF0_GEN_REG3 (0x1aa7) + 0x17b0`, which would wrongly hit `0x3257`!).
  - Bits `[9:8]` select `bit_mode`: `0` = 8-bit, `1` = 10-bit 2-byte/sample 4:2:0/4:2:2, `2` = 10-bit 4:4:4, `3` = 10-bit full-pack 4:2:2; bits `[2:1]` = `burst_len`; bit `[0]` = `0` for linear (`VFRAME_FLAG_VIDEO_LINEAR`), `1` for canvas block mode.
- **Hypothesis / Needs HW Verification:** Whether `bit_mode = 1` on G12B expects MSB-aligned 16-bit words matching `DRM_FORMAT_P010` (`bits [15:6]`) or LSB-aligned `[9:0]` (and exact `MESON_CANVAS_ENDIAN_*` byte-swap setting for 16-bit samples) must be verified on AM6B+ hardware before exposing `DRM_FORMAT_P010` on VD1/VD2. Because G12B `meson-vdec` cannot output P010, linear P010 is **secondary** (useful only for software-decoded EL or test-pattern generators like `dovi-fel-play`), whereas **10-bit AFBC is the primary zero-copy path**.

#### F. Dual-stream HEVC (Profile 7 FEL BL + EL) constraint in `meson-vdec`
- **Observed (`linux/drivers/staging/media/meson/vdec/vdec.c:289-292`):**
  - `vdec_start_streaming()` enforces a single active session (`if (core->cur_sess && core->cur_sess != sess) return -EBUSY;`).
  - Therefore, patches `0062` + `0063` immediately unlock:
    1. **End-to-end 10-bit zero-copy HDR10, HLG, HDR10+, and Dolby Vision Profile 5 / Profile 8.1 / Profile 7 MEL** (`meson-vdec` 10-bit AFBC -> VD1 `AFBCD0`).
    2. **End-to-end 10-bit Profile 7 FEL** via **10-bit AFBC BL (`meson-vdec` -> VD1 `AFBCD0`) + 10-bit EL on VD2** once either:
       - a follow-up patch (`0065`) adds time-sliced multi-instance HEVC context switching to `meson-vdec` (matching vendor `vh265_multi` where BL and EL share the single HEVC core via per-frame workspace/context swap), **or**
       - userspace software-decodes the 1080p EL on the 4x Cortex-A73 cores and feeds VD2 (8-bit NV12 immediately, or 10-bit P010 once `G12_VD2_IF0_GEN_REG3` bit alignment is hardware-verified).

---

### 1.2 Zero-Copy Buffer Layout & DMA-BUF Lifetime Design (Self-Contained Scatter FBC)

A critical lifetime hazard exists if `meson-vdec` exports only the MMU header (`mmu_header_paddr[idx]`) while keeping the compressed body in private `comm->fbc_buffer_paddr[idx]` allocations (as `0043` currently does): closing or reconfiguring the V4L2 session frees `fbc_buffer`, causing AFBCD0/AFBCD1 use-after-free while the last frame is still scanned out on screen.

**Solution — Self-Contained Contiguous Scatter FBC CAPTURE Buffer (`vb2_dma_contig`, 1 plane):**

1. **Buffer geometry (single CAPTURE plane, 64 KiB aligned):**
   - `header_size = MMU_COMPRESS_HEADER_SIZE` (`0x48000` = 288 KiB, covers up to 4096x2160; page-aligned since `0x48000 % 4096 == 0`).
   - `body_size = amvdec_amfbc_body_size(width, height, is_10bit, use_mmu)`:
     - 10-bit (`is_10bit = 1`): `ALIGN(w, 64)/64 * ALIGN(h, 32)/32 * 4096` (for 3840x2160: `60 * 68 * 4096 = 16,711,680` B = `4,080` 4 KiB pages).
     - 8-bit MMU mem-saving (`is_10bit = 0, use_mmu = 1`): `ALIGN(w, 64)/64 * ALIGN(h, 32)/32 * 3200` (for 3840x2160: `13,056,000` B = `3,188` 4 KiB pages).
   - `plane_size = ALIGN(header_size + body_size, SZ_64K)` (for 3840x2160 10-bit: `17,039,360` B = 16.25 MiB).
   - **Check against `MMU_MAP_SIZE` (`0x4800` = 4,608 `u32` page entries):** `4,080 <= 4,608` (and for 4096x2160: `64 * 68 = 4,352 <= 4,608`), so `MMU_MAP_SIZE = 0x4800` holds the entire 4K 10-bit body map without resizing.

2. **Hardware register programming when outputting FBC (`!codec_hevc_use_downsample()`):**
   - Let `base_paddr = vb2_dma_contig_plane_dma_addr(vb, 0)`.
   - `head_paddr = base_paddr` (offset `0` in the DMA-BUF).
   - `body_paddr = base_paddr + MMU_COMPRESS_HEADER_SIZE` (offset `0x48000` in the DMA-BUF).
   - **No private `fbc_buffer` or `mmu_header` allocations at all!** Only `comm->mmu_map_vaddr` (`0x4800` bytes scratch table for DOS MMU) is allocated.
   - `codec_hevc_setup_buffers_gxl()`: writes `head_paddr >> 5` into `HEVCD_MPP_ANC2AXI_TBL_DATA` (slot `vb->index`).
   - `codec_hevc_fill_mmu_map()`: populates `mmu_map[i] = (body_paddr >> 12) + i` for `i = 0 .. DIV_ROUND_UP(body_size, SZ_4K) - 1`.
   - `codec_hevc_set_sao()`:
     - `HEVC_CM_HEADER_START_ADDR = head_paddr`
     - `HEVC_CM_BODY_START_ADDR = body_paddr` (required by hardware even in MMU mode; matches `0043`)
     - `HEVC_SAO_CTRL5 |= BIT(10)` (use `HEVC_CM_HEADER_START_ADDR`), `HEVC_SAO_CTRL9 |= BIT(0)` (enable MMU)
     - `HEVC_DBLK_CFGB`: set `BIT(8)` (compressed write) and **clear `BIT(9)`** (disable 8-bit NV12M double-write, saving ~12.4 MiB/frame of DDR write bandwidth at 4K!).
   - **DMA-BUF export to `drm/meson`:**
     - Userspace calls `VIDIOC_EXPBUF` on CAPTURE plane 0 -> gets 1 `dmabuf_fd`.
     - Userspace calls `drmModeAddFB2WithModifiers()` with `handles[0] = bo_handle`, `pitches[0] = ALIGN(width, 64)`, `offsets[0] = 0`, `pixel_format = DRM_FORMAT_YUV420_10BIT` (or `_8BIT`), `modifier[0] = DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, is_10bit ? 0 : AMLOGIC_FBC_OPTION_MEM_SAVING)`.
     - `drm/meson` (`meson_overlay.c`) programs `AFBC_HEAD_BADDR = gem->dma_addr >> 4` (`head_paddr >> 4`) and `AFBC_BODY_BADDR = 0`.
     - **Lifetime guarantee:** Because `head_paddr` and all 4 KiB pages referenced by the header (`body_paddr .. body_paddr + body_size`) live inside the single exported `vb2_dma_contig` allocation, the kernel's standard DMA-BUF refcount keeps both header and body pinned until `drm/meson` retires the framebuffer.
   - **Note on `AMLOGIC_FBC_LAYOUT_BASIC` (non-MMU):** **Hypothesis / Needs HW Verification** — `g12a_hevc_mmu.bin` is specifically built for MMU/scatter mode; whether `use_mmu = 0` (`HEVCD_MPP_DECOMP_CTL1 = 0`, `HEVC_CM_HEADER_OFFSET = body_size`) works cleanly with `g12a_hevc_mmu.bin` on G12B is untested. Standardizing on self-contained `SCATTER` matches upstream `g12a_hevc_mmu.bin` and vendor `vh265.c` (`mmu_enable = 1` on G12A/G12B) directly.

### 1.3 V4L2 <-> DRM Format & Modifier Negotiation

V4L2 `v4l2_pix_format_mplane` carries no DRM modifier field, so compressed vendor layouts are exposed as dedicated V4L2 pixel formats (matching mainline `V4L2_PIX_FMT_MT21C` / `V4L2_PIX_FMT_MT2110T` in `include/uapi/linux/videodev2.h`).

| Bitstream depth (`sess->bitdepth`) | V4L2 CAPTURE `pixelformat` | V4L2 planes | DRM `pixel_format` | DRM `modifier` | Notes |
| --- | --- | --- | --- | --- | --- |
| 10-bit | `V4L2_PIX_FMT_AM21C10` (`'A','M','1','0'`) *(new UAPI fourcc)* | 1 | `DRM_FORMAT_YUV420_10BIT` | `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, 0)` | True 10-bit zero-copy; double-write disabled |
| 8-bit | `V4L2_PIX_FMT_AM21C` (`'A','M','2','1'`) *(new UAPI fourcc)* | 1 | `DRM_FORMAT_YUV420_8BIT` | `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, AMLOGIC_FBC_OPTION_MEM_SAVING)` | Optional 8-bit zero-copy AFBC (lower DDR BW) |
| 8-bit or 10-bit | `V4L2_PIX_FMT_NV12M` | 2 | `DRM_FORMAT_NV12` | `DRM_FORMAT_MOD_LINEAR` | Legacy/CPU-accessible fallback (8-bit downsampled on 10-bit streams) |

**Negotiation flow (FFmpeg / Kodi / mpv / custom player):**
1. Open `/dev/video0`, set OUTPUT format `V4L2_PIX_FMT_HEVC`, subscribe to `V4L2_EVENT_SOURCE_CHANGE`, `STREAMON(OUTPUT)`, feed SPS/PPS + first IDR.
2. Receive `V4L2_EVENT_SOURCE_CHANGE`. `vdec_enum_fmt()` on CAPTURE filters by `sess->bitdepth`:
   - When `sess->bitdepth == 10`: advertises `[V4L2_PIX_FMT_AM21C10, V4L2_PIX_FMT_NV12M]` (defaulting `G_FMT` to `V4L2_PIX_FMT_NV12M` unless userspace explicitly `S_FMT`s `V4L2_PIX_FMT_AM21C10`, preserving 100% backward compatibility with existing FFmpeg/GStreamer clients!).
   - When `sess->bitdepth == 8`: advertises `[V4L2_PIX_FMT_NV12M, V4L2_PIX_FMT_AM21C]`.
3. Userspace calls `S_FMT(CAPTURE, V4L2_PIX_FMT_AM21C10)`, `REQBUFS(CAPTURE, MMAP)` (note: `bytesperline = ALIGN(width, 64)`, `sizeimage = ALIGN(0x48000 + body_size, SZ_64K)`), `EXPBUF`, and imports the DMA-BUF into `drm/meson` VD1 (or VD2) with `DRM_FORMAT_YUV420_10BIT` + `DRM_FORMAT_MOD_AMLOGIC_FBC(AMLOGIC_FBC_LAYOUT_SCATTER, 0)`.
4. **Crop / conformance window (`V4L2_SEL_TGT_COMPOSE`):** Add `vidioc_g_selection` to `meson-vdec` exposing `hevc->dst_width` x `hevc->dst_height` (conformance window crop) so userspace passes coded `fb->width/height` (e.g. `3840x2176` or `1920x1088`) to `AddFB2` and visible `src_w/src_h` (`3840x2160` / `1920x1080`) to DRM plane state.

---

## Part 2: HDR10+ Dynamic Metadata (SMPTE ST 2094-40 App Version 1 VSIF, IEEE OUI `0x90848b`)

### 2.1 Directly Observed Hardware & Driver Facts

#### A. Coexistence with HDR10 Static DRM InfoFrame on Synopsys DW-HDMI 2.0a
- **Observed (`linux/drivers/gpu/drm/bridge/synopsys/dw-hdmi.h`, patches `0025`, `0055`, `0058`):**
  - HDR10+ dynamic metadata is carried in an HDMI **Vendor-Specific InfoFrame (VSIF, packet type `0x81`, version `0x01`, length `27 = 0x1b`, IEEE OUI `0x90848b`)**.
  - Unlike Dolby Vision (which suppresses the HDR DRM InfoFrame and overrides AVI colorimetry/range in `0058`), **HDR10+ MUST coexist with**:
    1. CTA-861.3 **HDR DRM InfoFrame** (`HDMI_INFOFRAME_TYPE_DRM = 0x87`, `EOTF = SMPTE ST 2084`, `static_metadata_type = 0`, mastering display + MaxCLL/MaxFALL) — set via the standard `HDR_OUTPUT_METADATA` connector property (`0025` + `0026`).
    2. **AVI InfoFrame** with `BT2020_YCC` / `BT2020_RGB` colorimetry — set via the standard `Colorspace` connector property (`0006` + `0009`).
    3. **10-bit (or 12-bit) YCbCr 4:2:2 / 4:4:4 / 4:2:0 output** — already supported by `0007`–`0019` (`max bpc = 10` or `12`).
  - **Independent DW-HDMI hardware slots (verified in `dw-hdmi.h` and vendor `hdmi_tx_hw.c:2426-2573`):**
    - **VSIF slot:** `HDMI_FC_VSDSIZE` (`0x102A`), `HDMI_FC_VSDIEEEID0..2` (`0x1029`, `0x1030`, `0x1031`), `HDMI_FC_VSDPAYLOAD0..23` (`0x1032`–`0x1049`), enabled by `HDMI_FC_DATAUTO0[3]` (`0x10B3`) + `HDMI_FC_PACKET_TX_EN[4]` (`0x10E3`).
    - **DRM InfoFrame slot:** `HDMI_FC_DRM_HB0..1`, `HDMI_FC_DRM_PB0..25`, `HDMI_FC_DRM_UP`, enabled by `HDMI_FC_PACKET_TX_EN[7]` (`0x10E3`).
    - Because these are separate hardware registers and TX enable bits, **HDR10+ VSIF and HDR10 DRM InfoFrame transmit concurrently with zero hardware conflict**.

#### B. Audit of `0055` + `0058` (`dw_hdmi_bridge_write_vsi_infoframe()`) for HDR10+
- **What already works (`0058`):**
  - `dw_hdmi_is_dolby_vsi()` checks only OUI `0x00d046` (`46 d0 00`) and HDMI 1.4b 24-byte DV (`03 0c 00`, len `0x18`).
  - For HDR10+ OUI `0x90848b` (`8b 84 90`), `is_dolby == false`: `dw-hdmi` does **not** suppress `HDMI_FC_DRM_*` and does **not** override AVI colorimetry/quantization.
  - `hdmi_write_vsi_infoframe()` (`0055`) already writes `HDMI_FC_VSDSIZE = buffer[2]` (`0x1b`), `HDMI_FC_VSDIEEEID0..2 = buffer[4..6]` (`0x8b, 0x84, 0x90`), and all 24 bytes `buffer[7..30]` into `HDMI_FC_VSDPAYLOAD0..23`.
- **Three concrete bugs/gaps in `0055`/`0058` to fix in `0064`:**
  1. **Direct DV -> HDR10+ transition without intervening clear:** In `0058` `dw_hdmi_bridge_write_vsi_infoframe()`, if `hdmi->custom_vsi` previously held a Dolby VSI (`was_dolby == true`) and is directly overwritten with an HDR10+ VSIF (`is_dolby == false`), `hdmi_config_AVI()` and `hdmi_config_drm_infoframe()` are **not** re-run (they are only restored inside `dw_hdmi_bridge_clear_vsi_infoframe()`). Fix: compute `was_dolby` before overwriting `custom_vsi`, and when `was_dolby && !is_dolby`, re-run `hdmi_config_AVI()` and `hdmi_config_drm_infoframe()`.
  2. **Frame cadence (`HDMI_FC_DATAUTO1`/`DATAUTO2`) and `HDMI_FC_PACKET_TX_EN[4]`:**
     - Mainline `0055` writes `HDMI_FC_DATAUTO1 = 1` and `HDMI_FC_DATAUTO2 = 0x11` (copied from static 4K VIC VSIF).
     - **Observed (`common_drivers` `hdmi_tx_hw.c:2549-2553`):** Vendor `hdmitx20` writes `HDMITX_DWC_FC_DATAUTO1 = 0` (0 frame skip = transmit every single frame), `HDMITX_DWC_FC_DATAUTO2 = 0x10` (1 packet per frame, line spacing 0), and explicitly sets `HDMITX_DWC_FC_PACKET_TX_EN` bit 4 (`0x10`, VSD TX enable).
     - For per-frame dynamic metadata (both HDR10+ and Dolby Vision), `HDMI_FC_DATAUTO1 = 0`, `HDMI_FC_DATAUTO2 = 0x10`, and `hdmi_modb(hdmi, BIT(4), BIT(4), HDMI_FC_PACKET_TX_EN)` should be programmed when `custom_vsi_active` is true so dynamic updates are never delayed by an extra frame and never silently blocked if boot firmware cleared `FC_PACKET_TX_EN[4]`.
  3. **Mode-reconfigure / `dw_hdmi_setup()` interaction:** Because `hdmi_config_vendor_specific_infoframe()` already checks `if (hdmi->custom_vsi_active)`, HDR10+ VSIF survives modesets cleanly, and `dw_hdmi_bridge_clear_vsi_infoframe()` already restores any mode-required HDMI 1.4b 4K VIC VSIF without touching `HDMI_FC_DRM_*` (when `!was_dolby`).

### 2.2 Exact HDR10+ VSIF Wire & Register Byte Layout

**Observed (`common_drivers` `hdmi_tx_main.c:1280-1384`, `hdmi_tx_hw.c:2510-2543`, SMPTE ST 2094-40 / CTA-861-G Application Version 1):**

Total raw InfoFrame buffer passed to `dw_hdmi_bridge_write_vsi_infoframe()` = **31 bytes** (`HDMI_INFOFRAME_HEADER_SIZE (4) + 27`).

| Raw `buf[i]` | CTA-861 Field | DW-HDMI Register | Bit Layout / Value |
| --- | --- | --- | --- |
| `buf[0]` | `HB0` (Packet Type) | *(HW fixed `0x81`)* | `0x81` (`HDMI_INFOFRAME_TYPE_VENDOR`) |
| `buf[1]` | `HB1` (Version) | *(HW fixed `0x01`)* | `0x01` |
| `buf[2]` | `HB2` (Length) | `HDMI_FC_VSDSIZE` (`0x102A`) | `0x1b` (`27` bytes = 3 OUI + 24 payload) |
| `buf[3]` | `PB0` (Checksum) | *(HW auto-computed)* | `(256 - sum(HB0..HB2, PB1..PB27)) & 0xff` |
| `buf[4]` | `PB1` (OUI LSB) | `HDMI_FC_VSDIEEEID0` (`0x1029`) | `0x8b` |
| `buf[5]` | `PB2` (OUI Mid) | `HDMI_FC_VSDIEEEID1` (`0x1030`) | `0x84` |
| `buf[6]` | `PB3` (OUI MSB) | `HDMI_FC_VSDIEEEID2` (`0x1031`) | `0x90` (IEEE OUI `0x90848b`, HDR10+ Technologies LLC) |
| `buf[7]` | `PB4` | `HDMI_FC_VSDPAYLOAD0` (`0x1032`) | `[7:6]` `application_version` (`0x01`), `[5:1]` `targeted_system_display_maximum_luminance` (5-bit, units of 32 cd/m^2, 0..31), `[0]` reserved (`0`) |
| `buf[8]` | `PB5` | `HDMI_FC_VSDPAYLOAD1` (`0x1033`) | `average_maxrgb` (8-bit, units of 16 cd/m^2) |
| `buf[9..17]` | `PB6..PB14` | `HDMI_FC_VSDPAYLOAD2..10` (`0x1034`–`0x103C`) | `distribution_values[0..8]` (9 x 8-bit percentile MaxRGB values) |
| `buf[18]` | `PB15` | `HDMI_FC_VSDPAYLOAD11` (`0x103D`) | `[7:4]` `num_bezier_curve_anchors` (0..9), `[3:0]` `knee_point_x[9:6]` |
| `buf[19]` | `PB16` | `HDMI_FC_VSDPAYLOAD12` (`0x103E`) | `[7:2]` `knee_point_x[5:0]`, `[1:0]` `knee_point_y[9:8]` |
| `buf[20]` | `PB17` | `HDMI_FC_VSDPAYLOAD13` (`0x103F`) | `[7:0]` `knee_point_y[7:0]` (10-bit Bezier knee point X, Y) |
| `buf[21..29]` | `PB18..PB26` | `HDMI_FC_VSDPAYLOAD14..22` (`0x1040`–`0x1048`) | `bezier_curve_anchors[0..8]` (9 x 8-bit Bezier anchor offsets) |
| `buf[30]` | `PB27` | `HDMI_FC_VSDPAYLOAD23` (`0x1049`) | `[7]` `graphics_overlay_flag`, `[6]` `no_delay_flag`, `[5:0]` reserved (`0`) |

### 2.3 EDID HDR10+ VSDB Detection

**Observed (`common_drivers` `hdmitx_edid_parse.c:704-735, 1597-1600`):**
- HDR10+ sink support is advertised inside the CTA-861 EDID extension block as a **Vendor-Specific Video Data Block (VSVDB)** (CTA Tag `7` = Extended Tag, Extended Tag Code `0x01`):
  - Byte 0: `(7 << 5) | length`, where `length >= 5` (standard 6-byte block header = `0xe5`)
  - Byte 1: `0x01` (Extended Tag: Vendor-Specific Video Data Block)
  - Bytes 2–4: `0x8b, 0x84, 0x90` (IEEE OUI `0x90848b`, LSB-first)
  - Byte 5: bits `[1:0]` = `application_version` (e.g., `0x01` for ST 2094-40 Application Version 1; bits `[7:2]` reserved)
- **Integration in `drm/meson`:**
  - Parse the CTA-861 extension blocks on HPD in `meson_encoder_hdmi_hpd_notify()` (alongside `meson_dovi_update_edid()`, gated independently of `CONFIG_DRM_MESON_DOVI`!), storing `bool hdr10plus_supported` and `u8 hdr10plus_app_version` on `struct meson_encoder_hdmi`.
  - Clear both flags on disconnect (`status != connector_status_connected`).
  - Expose read-only connector property `HDR10PLUS_VERSION` (immutable/dynamic `uint` range `0..3`, updated on HPD via `drm_object_property_set_value()`, `0` = unsupported, `1` = App Version 1 supported) — or let userspace inspect raw `EDID` blob directly (having both EDID raw blob + driver-cached `hdr10plus_supported` for validation gives zero ambiguity).

### 2.4 Minimal DRM Property & `dw-hdmi` Integration (`0064`)

**Why Connector Property (not CRTC):**
- Unlike Dolby Vision (which configures VPU Core 1A/2A/3 hardware), HDR10+ is pure HDMI InfoFrame signaling paired with standard 10-bit PQ BT.2020 pixels.
- Placing `HDR10PLUS_METADATA` on the **HDMI connector** mirrors upstream `HDR_OUTPUT_METADATA`, keeps it independent of `CONFIG_DRM_MESON_DOVI`, and requires zero VPU pipeline changes.

**UAPI Contract (minimal, self-describing, zero-modeset):**
1. **Connector property:** `HDR10PLUS_METADATA` (`DRM_MODE_PROP_BLOB | DRM_MODE_PROP_ATOMIC`) on `meson_encoder_hdmi`'s `drm_bridge_connector` (or via a `meson_connector` / CRTC property if `drm_bridge_connector` cannot attach custom driver-private properties directly — **Observed note:** `meson_encoder_hdmi.c` uses generic `drm_bridge_connector_init()`, which owns `drm_connector_funcs`! Attaching a custom mutable atomic property on `drm_bridge_connector` would require modifying `drm_bridge_connector.c`, whereas **`meson_crtc.c` (`0057`) already implements custom `meson_crtc_state`, `atomic_set_property`, and `atomic_get_property`!**).
   - **Recommended cleanest mainline-compatible choice:** Attach `HDR10PLUS_METADATA` (`DRM_MODE_PROP_BLOB | DRM_MODE_PROP_ATOMIC`) on **`meson_crtc`** right next to `DOVI_RPU_METADATA` (guarded by `meson_vpu_is_compatible(priv, VPU_COMPATIBLE_G12A)` or unconditional on all `meson_crtc` with `dw-hdmi` bridge — zero edits to generic `drm_bridge_connector.c`!).
2. **Blob payload format (`27` bytes exact, `PB1..PB27`):**
   - Accept either **NULL / 0** (disable HDR10+ VSIF) or an exact **27-byte** CTA-861 VSIF payload (`PB1..PB27`) where:
     - `blob[0..2] == { 0x8b, 0x84, 0x90 }` (OUI `0x90848b`)
     - `(blob[3] >> 6) == 1` (Application Version 1)
     - `(blob[14] >> 4) <= 9` (`num_bezier_curve_anchors <= 9`)
   - Kernel constructs the 31-byte raw packet `{ 0x81, 0x01, 0x1b, checksum, blob[0..26] }` and calls `dw_hdmi_bridge_write_vsi_infoframe()`.
   - Passing exact 27-byte CTA-861 payload avoids inventing a bespoke kernel UAPI struct while giving players (Kodi / mpv / FFmpeg `AVDynamicHDRPlus`) a deterministic, 1:1 mapping to SMPTE ST 2094-40 VSIF bytes and keeping validation trivial (`len == 27` + 3 header checks).
3. **Validation & mutual exclusion (`atomic_check`):**
   - Reject (`-EINVAL`) if `hdr10plus_meta != NULL` and `dovi_mode != MESON_DOVI_MODE_OFF` (Dolby Vision and HDR10+ cannot share the single DW-HDMI VSD slot simultaneously).
   - Reject (`-EINVAL`) if blob length != 27 or OUI != `0x90848b` or `app_version != 1` or `num_bezier_curve_anchors > 9`.
   - Do **not** force `crtc_state->mode_changed = true` when `hdr10plus_meta` changes (per-frame zero-modeset updates, identical to `0026`).
4. **Commit & teardown (`meson_crtc_atomic_flush` / `atomic_disable`):**
   - On `meson_crtc_atomic_flush()`: if `dovi_mode == MESON_DOVI_MODE_OFF`, compare old vs new `hdr10plus_meta` blob:
     - Non-NULL & changed -> pack 31-byte VSIF and call `meson_encoder_hdmi_update_vsi(priv, vsif, 31)`; track `priv->hdr10plus_vsi_sent = true`.
     - NULL & `hdr10plus_vsi_sent` -> call `meson_encoder_hdmi_update_vsi(priv, NULL, 0)`; clear `priv->hdr10plus_vsi_sent = false`.
   - On `meson_g12a_crtc_atomic_disable()`: if `priv->hdr10plus_vsi_sent`, clear VSI via `meson_encoder_hdmi_update_vsi(priv, NULL, 0)` and reset flag.

---

## Part 3: Recommended Mainline-Compatible Patch Breakdown (`0062`–`0064` + Future `0065`)

| Patch | Subsystem / Files | Concrete Changes | Verification Criteria |
| --- | --- | --- | --- |
| **`0062`** | `media: meson: vdec:` (`include/uapi/linux/videodev2.h`, `v4l2-ioctl.c`, `vdec.c`, `vdec_platform.c`, `codec_hevc_common.{c,h}`, `codec_hevc.c`, `codec_vp9.c`) | Add `V4L2_PIX_FMT_AM21C10` (10-bit scatter FBC) and `V4L2_PIX_FMT_AM21C` (8-bit scatter FBC mem-saving) to `vdec_formats_g12a` HEVC (and VP9). Make `codec_hevc_use_downsample()` return `0` for FBC capture formats (clearing `HEVC_DBLK_CFGB[9]` to skip 8-bit double-write). Size CAPTURE plane 0 to `ALIGN(0x48000 + body_size, SZ_64K)` with header at offset `0` and `mmu_map` pointing to `paddr + 0x48000` (zero private FBC/header allocations; self-contained DMA-BUF lifetime). Filter `enum_fmt` by `sess->bitdepth` and expose conformance crop via `vidioc_g_selection`. | `v4l2-ctl --list-formats-ext` lists `NV12M` + `AM21C10`; 4K10 HEVC decode -> `VIDIOC_EXPBUF` -> `drmModeAddFB2WithModifiers(YUV420_10BIT, AMLOGIC_FBC(SCATTER, 0))` on VD1 displays clean 10-bit PQ gradient with zero banding and zero DMA-BUF teardown faults. |
| **`0063`** | `drm/meson:` (`meson_registers.h`, `meson_drv.h`, `meson_viu.c`, `meson_overlay.c`, `meson_crtc.c`) | Define `VD2_AFBC_*` (`0x3180`–`0x3191`) and `VD2_AFBCD1_MISC_CTRL` (`0x1a0b`) bit macros (`VD2_AXI_SEL_AFBC`, `AFBC_VD2_SEL`). Add `DRM_FORMAT_YUV420_8BIT` / `DRM_FORMAT_YUV420_10BIT` + `DRM_FORMAT_MOD_AMLOGIC_FBC(...)` to `meson_vd2_el_plane`, programming `VD2_AFBC_*` and `VD2_AFBCD1_MISC_CTRL` at VSYNC (while disabling `VD2_IF0_GEN_REG` and keeping `VD2_BLEND_SRC_CTRL = 0` so EL feeds Core 1A). Disable `VD2_AFBC_ENABLE` and `VD2_AFBCD1_MISC_CTRL` in `meson_viu_init()` and `meson_vd2_atomic_disable()`. Fix VD1 `AFBC_MIF_BLK_END_V` macro (`meson_overlay.c:414`), swapped crop offsets (`313–314`/`372–373`), and `AFBC_ENABLE` teardown on `meson_overlay_atomic_disable()`. | VD2 accepts `DRM_FORMAT_YUV420_10BIT` + `AMLOGIC_FBC(SCATTER, 0)` on G12B; Core 1A FEL composition works with AFBC on both VD1 and VD2; clean transition AFBC <-> linear NV12 on both planes with no VPU lockup. |
| **`0064`** | `drm/bridge: dw-hdmi` & `drm/meson:` (`dw-hdmi.c`, `dw-hdmi.h`, `meson_drv.h`, `meson_crtc.c`, `meson_encoder_hdmi.{c,h}`) | In `dw-hdmi`: (1) fix `was_dolby && !is_dolby` direct VSI overwrite to restore AVI + DRM InfoFrame, (2) program `HDMI_FC_DATAUTO1 = 0`, `HDMI_FC_DATAUTO2 = 0x10`, and `HDMI_FC_PACKET_TX_EN |= BIT(4)` for every-frame custom VSI delivery. In `drm/meson`: parse CTA-861 VSVDB OUI `0x90848b` on HPD; add `HDR10PLUS_METADATA` CRTC blob property (27-byte ST 2094-40 App Ver 1 payload, validated in `atomic_check`, mutually exclusive with `DOVI_OUTPUT_MODE != off`); emit/clear VSIF on `atomic_flush` without modeset while preserving `HDR_OUTPUT_METADATA` DRM InfoFrame. | Sink HDR10+ badge activates on 4K10 PQ + `HDR_OUTPUT_METADATA` + `HDR10PLUS_METADATA`; per-frame Bezier/MaxRGB updates incur zero modesets/blackouts; clearing `HDR10PLUS_METADATA` drops back cleanly to static HDR10; simultaneous `DOVI_OUTPUT_MODE != off` + `HDR10PLUS_METADATA` rejected with `-EINVAL`. |
| **`0065` *(future)*** | `media: meson: vdec:` (`vdec.c`, `codec_hevc.c`, `vdec_hevc.c`) | Time-sliced multi-instance HEVC session scheduling (removing single-`core->cur_sess` `-EBUSY` gate via per-frame workspace save/restore) to allow concurrent hardware 10-bit AFBC decode of Profile 7 FEL BL (4K) + EL (1080p) directly into VD1 `AFBCD0` + VD2 `AFBCD1`. | Concurrent dual `/dev/video0` HEVC sessions decode 4K10 BL + 1080p10 EL at 24 fps zero-copy into VD1 + VD2 + Core 1A composer. |

---

## Part 4: Open Items Requiring First-Boot Hardware Verification on AM6B+

1. **`AFBCD1` (`VD2_AFBC_*`) with Core 1A composer (`DOLBY_PATH_CTRL`):** Vendor `video_hw.c` confirms `AFBCD1` exists on G12B and feeds VD2; verify on AM6B+ that `VD2_AFBCD1_MISC_CTRL = BIT(12) | BIT(10)` routes AFBCD1 output cleanly into Core 1A EL input when `DOLBY_PATH_CTRL[1] = 0` and `VD2_BLEND_SRC_CTRL = 0`.
2. **Self-contained Scatter FBC in `meson-vdec` (`HEVC_CM_BODY_START_ADDR` + `mmu_map`):** Verify on AM6B+ that pointing `HEVC_CM_HEADER_START_ADDR = paddr` and `mmu_map[i] = ((paddr + 0x48000) >> 12) + i` inside a single `vb2_dma_contig` buffer produces clean 4K10 decode + VD1 AFBCD0 scanout with `HEVC_DBLK_CFGB[9] = 0` (double-write disabled).
3. **Linear 10-bit MIF (`G12_VDx_IF0_GEN_REG3[9:8] = 1`):** Only needed if software-decoded P010 EL is desired before `0065` lands; test bit alignment (`[15:6]` vs `[9:0]`) and endian swap on AM6B+.
4. **HDR10+ exit behavior on strict TVs:** Verify whether simply clearing `HDMI_FC_DATAUTO0[3]` (`dw_hdmi_bridge_clear_vsi_infoframe()`) is sufficient for Samsung/LG/Panasonic sinks to exit HDR10+ back to static HDR10, or if a 1-frame zero-payload VSIF (`HDR10_PLUS_ZERO_VSIF` as in `hdmi_tx_main.c:1325`) is needed for certain sinks.
