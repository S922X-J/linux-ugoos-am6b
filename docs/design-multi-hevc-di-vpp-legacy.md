# Design & Audit Reference: Multi-Instance HEVC (`0065`), Legacy HW Codecs, and DI / VPP Post-Processing (`0066`)

**Target platform:** Ugoos AM6B+ (Amlogic S922X-J / G12B), mainline Linux `v7.2.11` (`linux-ugoos-am6b` 66-patch series `0001`–`0066`).
**Scope:** Engineering design and audit covering three post-`0064` tracks:
1. Multi-instance time-sliced HEVC decode (`0065`, enabling concurrent dual-HEVC Profile 7 FEL BL+EL).
2. Legacy hardware video codecs audit (VC-1, MPEG-4 Part 2, AVS2, RealVideo, H.264 MVC).
3. Hardware Deinterlacer (DI) clock prerequisite (`0066`) and `drm/meson` VPP post-processing / color management bring-up.

Every claim below separates **Directly Observed** facts (from mainline Linux `v7.2.11`, `linux-firmware`, patches `0001`–`0064`, and vendor `media_modules-aml` / `common_drivers` sources) from **Hypotheses / HW Verification Gates** requiring live AM6B+ execution.

---

## Part 1: Multi-Instance Time-Sliced HEVC (`0065`)

### 1.1 Directly Observed Hardware & Firmware Facts

1. **Unified single + multi-instance firmware (`g12a_hevc_mmu.bin`):**
   - Upstream `linux-firmware` `meson/vdec/g12a_hevc_mmu.bin` (`LICENCE.amlogic_vdec`) is **already a unified single-instance and multi-instance AMRISC binary**. No closed vendor `video_ucode.bin` extraction is required to run time-sliced multi-instance HEVC on G12B.
2. **Fast context switch via `DOS_SW_RESET3` (IMEM preserved, no LMEM save/restore):**
   - Issuing a soft reset on the HEVC pipeline via `DOS_SW_RESET3` clears decoder state between time-sliced instances while **preserving AMRISC instruction memory (IMEM)**.
   - The host does **not** reload firmware and does **not** save/restore AMRISC local memory (LMEM) on context switches; per-session buffers (workspace, RPM, MMU header/body tables, DPB slots) live in DRAM and are simply re-bound before resuming the next instance.
3. **Only 2 host-saved context bytes per instance:**
   - Across context switches, only **2 bytes of firmware state** must be saved and restored by the host driver per session:
     - `start_decoding_flag`
     - `rps_set_id`
   - Both fields are exchanged through **`HEVC_DECODE_INFO` / `SCRATCH_1`** alongside normal per-session workspace and MMU pointer programming.
4. **Frame-based input bypasses `esparser` (`DECODE_MODE_MULTI_FRAMEBASE = 1`):**
   - Multi-instance HEVC runs in frame-based mode (**`DECODE_MODE_MULTI_FRAMEBASE = 1`**), feeding one complete access unit (AU) per job directly into the HEVC bitstream FIFO/stream-buffer registers.
   - This **bypasses the shared `esparser` block**, avoiding parser stalls, cross-instance stream interleaving hazards, and `esparser` reset latency when switching between a 4K Base Layer (BL) and a 1080p Enhancement Layer (EL).
5. **`MBOX1` (`BIT(31) = 0`) completion/yield trap:**
   - In multi-instance frame-based mode, the AMRISC firmware signals frame decode completion / context-yield status on **`MBOX1`** with **`BIT(31) = 0`** (contrasting with status paths that expect `BIT(31)` set).
   - Treating `BIT(31) == 0` as "no interrupt" or masking it out hangs the scheduler; the multi-instance IRQ handler must explicitly decode `MBOX1` messages when `BIT(31) == 0`.
6. **Opt-in gating via `meson_vdec.hevc_multi=1`:**
   - Patch `0065` keeps single-instance behavior as the safe default (`meson_vdec.hevc_multi=0`) and exposes multi-instance time-sliced HEVC scheduling behind the explicit module parameter **`meson_vdec.hevc_multi=1`**.
   - Single-instance H.264, VP9, MPEG-1/2, and HEVC (including `0062` 10-bit scatter FBC `V4L2_PIX_FMT_AM21C10`) suffer zero behavioral change when `hevc_multi=0`.

### 1.2 Hypotheses & Gate 0 Hardware Verification Plan

The following behaviors cannot be proved offline and must be verified sequentially on live AM6B+ silicon:

- **Gate 0a — Zero-regression baseline (`meson_vdec.hevc_multi=0`):**
  - Confirm existing single-instance HEVC (8-bit NV12M and 10-bit `V4L2_PIX_FMT_AM21C10`), H.264, VP9, and MPEG-1/2 decode identically to patch `0064`.
- **Gate 0b — Single-stream multi-mode bring-up (`meson_vdec.hevc_multi=1`):**
  - Decode one 4K 10-bit HEVC clip through `DECODE_MODE_MULTI_FRAMEBASE = 1` (bypassing `esparser`).
  - Verify `MBOX1` (`BIT(31) = 0`) interrupts arrive on every AU, `DOS_SW_RESET3` preserves IMEM without firmware reload, `start_decoding_flag` / `rps_set_id` round-trip cleanly via `HEVC_DECODE_INFO`/`SCRATCH_1`, and output matches Gate 0a frame-for-frame.
- **Gate 0c — Concurrent Dual-HEVC Profile 7 FEL (4K BL + 1080p EL):**
  - Open two simultaneous `/dev/video0` HEVC contexts, both negotiating `V4L2_PIX_FMT_AM21C10` (10-bit self-contained scatter FBC from `0062`).
  - Confirm time-sliced per-AU scheduling sustains >= 24 fps with zero DPB/reference corruption across IDR, CRA, and B-frame hierarchies, and feeds `drm/meson` VD1 (`AFBCD0`) + VD2 (`AFBCD1`, `0063`) end-to-end via `tools/dovi-fel-play`.
- **Gate 0d — Teardown, error resilience & mixed-codec arbitration:**
  - Verify closing one HEVC instance mid-stream leaves the surviving instance intact, malformed/truncated AUs recover via watchdog/reset without wedging `DOS`, and non-HEVC VDEC1 codecs cleanly serialize or return `-EBUSY`.

---

## Part 2: Legacy Hardware Video Codecs Audit

### 2.1 Directly Observed Firmware, UAPI & Driver Matrix

Audited against upstream `linux-firmware` (`meson/vdec/`), vendor CoreELEC `video_ucode.bin`, upstream Linux `v7.2.11` `include/uapi/linux/videodev2.h`, and vendor `media_modules-aml`:

| Codec | Firmware Source | Firmware Redistributable? | Upstream V4L2 Stateful UAPI | Amlogic DOS Engine | Vendor Driver Complexity | Mainline AM6B+ Disposition |
| --- | --- | --- | --- | --- | --- | --- |
| **VC-1** (WMV9 / Blu-ray) | Vendor `video_ucode.bin` only (absent from `linux-firmware`) | **No** (proprietary packed blob) | `V4L2_PIX_FMT_VC1_ANNEX_G` / `_L` exist | VDEC1 | High (AP/SP/MP framing, interlace/pulldown, canvas/post-proc quirks) | **CPU SW decode via FFmpeg** (`LGPL-2.1+`/`GPL-2.0+`) |
| **MPEG-4 Part 2** (DivX / Xvid) | Upstream `linux-firmware` (`meson/vdec/gxl_mpeg4_5.bin`) | **Yes** (`LICENCE.amlogic_vdec`) | `V4L2_PIX_FMT_MPEG4` exists | VDEC1 | Medium-High (packed B-frames, DivX 3.11/4/5, GMC/Qpel workarounds) | **CPU SW decode via FFmpeg** (only legacy codec redistributably feasible for optional future HW port) |
| **AVS2** | Vendor `video_ucode.bin` only (absent from `linux-firmware`) | **No** (proprietary packed blob) | **None** (no upstream stateful AVS2 fourcc) | HEVC / H265 core | High (separate RPM/MMU/10-bit path) | **CPU SW decode via FFmpeg** |
| **RealVideo** (RV8 / RV9 / RV10) | Vendor `video_ucode.bin` only (absent from `linux-firmware`) | **No** (proprietary packed blob) | **None** (no upstream V4L2 fourcc) | VDEC1 | High (custom slice-offset header injection) | **CPU SW decode via FFmpeg** |
| **H.264 MVC** (3D Blu-ray) | Vendor `video_ucode.bin` only (absent from `linux-firmware`) | **No** (proprietary packed blob) | **None** (no dual-view stateful MVC V4L2 UAPI) | VDEC1 | Very High (base+dependent view DPB coupling + HDMI 3D frame-packing) | **CPU SW decode via FFmpeg** |

*Note on AV1:* Neither CoreELEC nor mainline has hardware AV1 decoding on S922X-J — the G12B silicon has **no AV1 hardware block**; both rely on software `dav1d` on CPU.

### 2.2 Engineering Rationale & Hypotheses

- **Directly Observed licensing boundary:** Four of the five legacy formats (**VC-1, AVS2, RealVideo, H.264 MVC**) have **no redistributable AMRISC firmware** in upstream `linux-firmware`. Supporting them in hardware would require extracting non-redistributable segments from Amlogic's closed `video_ucode.bin`, violating the project's clean redistributability posture.
- **CPU headroom on S922X-J:** The AM6B+'s **4× Cortex-A73 (up to 2.2 GHz) + 2× Cortex-A53** cores comfortably software-decode SD and 1080p VC-1, MPEG-4 Part 2, RealVideo, and H.264 MVC streams via FFmpeg with higher specification fidelity than legacy AMRISC microcodes and zero risk to VDEC stability.
- **Only redistributable HW candidate (`gxl_mpeg4_5.bin`):** MPEG-4 Part 2 is the sole legacy format with redistributable upstream firmware (`meson/vdec/gxl_mpeg4_5.bin`).
  - **Hypothesis / HW Gate (if ever pursued):** `gxl_mpeg4_5.bin` was built for GXL/GXM; confirming that G12B VDEC1 executes `gxl_mpeg4_5.bin` cleanly without register/canvas regressions requires live AM6B+ testing, and remains low priority given trivial CPU decode cost for SD/1080p MPEG-4.

---

## Part 3: Hardware Deinterlacer (DI) & VPP Post-Processing (`0066`)

### 3.1 Directly Observed Hardware Facts — G12B Deinterlacer (DI)

1. **MMIO register block:** G12B DI registers reside in VCBUS at **`0x1700`+** (`DI_PRE_CTRL`, `DI_POST_CTRL`, `DI_EI_CTRL`, `DI_NR_CTRL`, `DI_MCDI_*`, `DI_IF0_*`/`DI_IF1_*`/`DI_IF2_*`, and post-write MIF controls).
2. **Interrupts:** Two dedicated GIC SPIs:
   - **SPI 46** — DI pre-processing IRQ (`di_pre`).
   - **SPI 40** — DI post-processing IRQ (`di_post`).
3. **VPU SRAM Power Domain:** `VPU_DI_PRE` and `VPU_DI_POST` power-down bits in `HHI_VPU_MEM_PD_REG0` are **already cleared (powered on)** by mainline `drivers/pmdomain/amlogic/meson-ee-pwrc.c` (`g12a_pwrc_mem_vpu[]`).
4. **Clock tree prerequisite (`0066`):**
   - G12B DI requires **`CLKID_VPU_CLKB`** sourced from **`CLKID_VPU_CLKB_TMP`** (in `drivers/clk/meson/g12a.c` / G12B DT).
   - Patch **`0066`** wires `CLKID_VPU_CLKB_TMP` / `CLKID_VPU_CLKB` cleanly in mainline (`GPL-2.0+`) so the DI clock domain is properly managed and ready for future DI driver bring-up without breaking `CHECK_DTBS=y` or existing VPU clock consumers.
5. **Memory-to-Memory (`post-wr-support`) architecture:**
   - G12B DI implements **`post-wr-support`** (post-deinterlace writeback MIF to DRAM), enabling a clean, self-contained **V4L2 M2M deinterlacer driver** (field buffers in -> progressive NV12/YUV frames out) completely decoupled from `drm/meson`'s live VPP scanout FIFO.
6. **Why full DI M2M waits for live HW register readback:**
   - Vendor `amlogic/media/di_multi` spans tens of thousands of lines of stateful motion-adaptive/MCDI/NR register sequences with undocumented G12B canvas/MIF burst sizes, motion-buffer (`mcinfo`/`mcvec`) alignment constraints, and pre/post IRQ-ack ordering.
   - Implementing blind DMA register writes without live AM6B+ register readback risks VPU bus hangs or DMA memory corruption. Meanwhile, **Mali-G52 Panfrost shader deinterlacing (YADIF / bob / weave in Kodi or mpv)** provides immediate, blob-free deinterlacing for interlaced broadcast/DVD media.

### 3.2 Directly Observed Hardware Facts — `drm/meson` VPP Color Management & Post-Processing

1. **`L_GAMMA` (`0x1400`) is an `ENCL`/LCD-only trap:**
   - On G12A/G12B, `L_GAMMA_CNTL_PORT` (`0x1400`) and the associated 10-bit RGB gamma table belong exclusively to the **`ENCL` (LCD / LVDS / MIPI-DSI)** output pipeline.
   - The Ugoos AM6B+ outputs video exclusively over **HDMI (`ENCP`)** (and optional CVBS `ENCI`). Wiring `L_GAMMA` (`0x1400`) to DRM's CRTC `GAMMA_LUT` property on AM6B+ has **zero effect on HDMI output** and must not be exposed as an active HDMI LUT.
2. **HDMI `ENCP` color matrix path (`VPP_POST2_MATRIX` / `VPP_POST_MATRIX`):**
   - For HDMI `ENCP` on G12B, post-blend 3×3 color-transform matrix (CTM) adjustments live in **`VPP_POST2_MATRIX`** / **`VPP_POST_MATRIX`** (controlled alongside `VPP_MATRIX_CTRL`).
   - This is the legitimate hardware target for a future mainline DRM CRTC `CTM` property on SDR output.
3. **Strict Dolby Vision bypass invariant:**
   - When `CONFIG_DRM_MESON_DOVI` is active (**TV-LED RGB8 tunneling** or **LLDV**), **`VPP_POST2_MATRIX`, `VPP_POST_MATRIX`, and all downstream VPP post-processing/sharpening/LUT blocks MUST be forced strictly to bypass / identity**.
   - Any non-identity matrix, gamma, or luma modification after DV Core 3 corrupts the bit-packed 12-bit RGB8 tunnel (breaking TV-LED DV lock immediately) or distorts LLDV PQ output.
4. **Super-Resolution (`SR0`/`SR1`) & Dynamic Nonlinear Luma (`DNLP`):**
   - Vendor `amvecm` drives `SR0`/`SR1` and `DNLP` from proprietary panel-tuning databases (`pq.db`). These enhancements are unnecessary for reference HTPC cinema playback, rely on non-redistributable vendor tuning data, and must stay bypassed for HDR10/HDR10+/Dolby Vision anyway.

### 3.3 Hypotheses & Live Hardware Bring-Up Plan

- **Gate 1 — `0066` Clock & MMIO Readback Smoke Test:**
  - Verify `vpu_clkb_tmp` / `vpu_clkb` enable and target frequency in `/sys/kernel/debug/clk/clk_summary` on live AM6B+.
  - Confirm read-only access to DI VCBUS `0x1700`+ registers succeeds cleanly without VPU/bus faults when `VPU_DI_PRE`/`VPU_DI_POST` SRAM domains are enabled.
- **Gate 2 — `drm/meson` HDMI `ENCP` CTM (`VPP_POST2_MATRIX` / `VPP_POST_MATRIX`) Verification:**
  - Validate coefficient scaling, pre/post offset bit widths, and overflow clamping on live SDR HDMI output.
  - Verify automatic hardware bypass whenever `DOVI_OUTPUT_MODE != off` (and restoration when returning to `off`).
- **Gate 3 — Clean-Room DI V4L2 M2M (`post-wr-support`) Bring-Up (Future):**
  - Capture a read-only live CoreELEC register snapshot of DI pre/post (`0x1700`+) during 1080i playback to confirm exact G12B MIF canvas/stride/burst settings.
  - Implement a minimal, clean-room `GPL-2.0+` V4L2 M2M deinterlacer using `post-wr-support` + SPI 46 / SPI 40 with strict DMA buffer bounds and no vendor `di_multi` code reuse.
