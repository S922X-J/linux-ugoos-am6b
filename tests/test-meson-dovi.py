#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Host-side compile and bit-exact verification of the kernel drm/meson Dolby Vision engine.

Extracts meson_dovi.h, meson_dovi_rpu.c, and meson_dovi_ctrl.c directly from
patches/linux/0056-*.patch, compiles them on the host against minimal
<linux/*.h> shims with -Wall -Wextra -Werror, and validates:
  1. Synthetic Profile 7 FEL and Profile 8.1 RPU parsing, CRC-32, bounds
     checks, composer/DM serialization, and Core 1A/2A/3 + VSIF synthesis.
  2. VSVDB v2 parsing (LG OLED 12-byte payload eb0146d000480a7e86607694),
     TV-LED RGB8 tunnel, LLDV YUV422, LLDV RGB444, and HDR10 outputs.
  3. Optional extra raw RPU files (--rpu FILE) or JSON fixtures (--rpu-json FILE),
     plus automatic inclusion of ../dovi-ko-reverse-eng's retained FEL vector.
  4. When ../dovi-ko-reverse-eng is present, byte-for-byte memcmp parity
     across comp_reg, dm_reg1/2/3, dm_lut1/2, md_reg3, and vsif_buf
     between the kernel files and the standalone clean-room C11 reference.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
DOVI_REPO = REPO_ROOT.parent / "dovi-ko-reverse-eng"

# LG OLED (LG TV SSCR2) 12-byte VSVDB v2 payload
LG_OLED_VSVDB_HEX = "eb0146d000480a7e86607694"

SHIM_HEADERS = {
    "linux/types.h": """#ifndef _SHIM_LINUX_TYPES_H
#define _SHIM_LINUX_TYPES_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;
typedef int8_t s8;
typedef int16_t s16;
typedef int32_t s32;
typedef int64_t s64;
#ifndef S32_MAX
#define S32_MAX INT32_MAX
#endif
#ifndef S32_MIN
#define S32_MIN INT32_MIN
#endif
#ifndef U32_MAX
#define U32_MAX UINT32_MAX
#endif
#ifndef IS_ENABLED
#define IS_ENABLED(x) 1
#endif
#ifndef BIT
#define BIT(nr) (1UL << (nr))
#endif
#ifndef ARRAY_SIZE
#define ARRAY_SIZE(a) (sizeof(a) / sizeof((a)[0]))
#endif
#ifndef min
#define min(a, b) ((a) < (b) ? (a) : (b))
#endif
#ifndef max
#define max(a, b) ((a) > (b) ? (a) : (b))
#endif
#ifndef min_t
#define min_t(type, x, y) ({ type __x = (x); type __y = (y); __x < __y ? __x : __y; })
#endif
#ifndef max_t
#define max_t(type, x, y) ({ type __x = (x); type __y = (y); __x > __y ? __x : __y; })
#endif
#ifndef clamp
#define clamp(val, lo, hi) min(max(val, lo), hi)
#endif
#ifndef clamp_t
#define clamp_t(type, val, lo, hi) ({ type __v = (val); type __lo = (lo); type __hi = (hi); __v < __lo ? __lo : (__v > __hi ? __hi : __v); })
#endif
#endif
""",
    "linux/build_bug.h": """#ifndef _SHIM_LINUX_BUILD_BUG_H
#define _SHIM_LINUX_BUILD_BUG_H
#define static_assert(expr, ...) _Static_assert(expr, #expr)
#endif
""",
    "linux/mutex.h": """#ifndef _SHIM_LINUX_MUTEX_H
#define _SHIM_LINUX_MUTEX_H
struct mutex { int dummy; };
#endif
""",
    "linux/spinlock.h": """#ifndef _SHIM_LINUX_SPINLOCK_H
#define _SHIM_LINUX_SPINLOCK_H
typedef struct { int dummy; } spinlock_t;
#endif
""",
    "linux/errno.h": """#ifndef _SHIM_LINUX_ERRNO_H
#define _SHIM_LINUX_ERRNO_H
#ifdef __linux__
#include_next <linux/errno.h>
#endif
#include <errno.h>
#ifndef EOPNOTSUPP
#define EOPNOTSUPP 95
#endif
#ifndef EBADMSG
#define EBADMSG 74
#endif
#endif
""",
    "linux/string.h": """#ifndef _SHIM_LINUX_STRING_H
#define _SHIM_LINUX_STRING_H
#include <string.h>
#endif
""",
    "linux/limits.h": """#ifndef _SHIM_LINUX_LIMITS_H
#define _SHIM_LINUX_LIMITS_H
#include <limits.h>
#endif
""",
    "linux/math64.h": """#ifndef _SHIM_LINUX_MATH64_H
#define _SHIM_LINUX_MATH64_H
#include <linux/types.h>
static inline s64 div_s64(s64 dividend, s32 divisor)
{
    return dividend / (s64)divisor;
}
static inline s64 div64_s64(s64 dividend, s64 divisor)
{
    return dividend / divisor;
}
static inline u64 div64_u64(u64 dividend, u64 divisor)
{
    return dividend / divisor;
}
static inline u64 div_u64(u64 dividend, u32 divisor)
{
    return dividend / (u64)divisor;
}
#endif
""",
}

HARNESS_C = r"""
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "meson_dovi.h"

#ifdef HAVE_REF_ENGINE
#include "dovi_abi.h"
#include "dovi_rpu.h"
#include "dovi_ctrl.h"
#endif

static int fail_count = 0;

#define CHECK(cond, msg, ...) do { \
    if (!(cond)) { \
        fprintf(stderr, "FAIL: " msg "\n", ##__VA_ARGS__); \
        fail_count++; \
    } \
} while (0)

struct bw {
    u8 buf[512];
    size_t bitpos;
};

static void bw_put_bits(struct bw *w, u32 val, unsigned int n)
{
    for (int i = (int)n - 1; i >= 0; i--) {
        if ((val >> i) & 1u)
            w->buf[w->bitpos >> 3] |= (u8)(0x80u >> (w->bitpos & 7u));
        w->bitpos++;
    }
}

static void bw_put_ue(struct bw *w, u32 v)
{
    u32 x = v + 1u;
    unsigned int bits = 0;
    for (u32 t = x; t > 0; t >>= 1)
        bits++;
    bw_put_bits(w, 0, bits - 1u);
    bw_put_bits(w, x, bits);
}

static void bw_put_se(struct bw *w, s32 v)
{
    u32 code = (v <= 0) ? (u32)(-2 * v) : (u32)(2 * v - 1);
    bw_put_ue(w, code);
}

static size_t build_synthetic_rpu(bool with_fel, u8 *out, size_t cap)
{
    struct bw w;
    memset(&w, 0, sizeof(w));

    /* Prefix 0x19 */
    bw_put_bits(&w, 0x19, 8);
    /* Header: rpu_type=2, rpu_format=18, vdr_rpu_profile=0(P7)/1(P8), level=0 */
    bw_put_bits(&w, 2, 6);
    bw_put_bits(&w, 18, 11);
    bw_put_bits(&w, with_fel ? 0 : 1, 4);
    bw_put_bits(&w, 0, 4);
    bw_put_bits(&w, 1, 1); /* vdr_seq_info_present */
    bw_put_bits(&w, 0, 1); /* chroma_resampling_explicit_filter */
    bw_put_bits(&w, 0, 2); /* coef_data_type = fixed-point */
    bw_put_ue(&w, 14);     /* coef_log2_denom = 14 */
    bw_put_bits(&w, 0, 2); /* vdr_rpu_normalized_idc */
    bw_put_bits(&w, 0, 1); /* bl_video_full_range_flag */
    bw_put_ue(&w, 2);      /* bl_bit_depth_minus8 = 2 (10-bit) */
    bw_put_ue(&w, 2);      /* el_bit_depth_minus8 = 2 (10-bit) */
    bw_put_ue(&w, 4);      /* vdr_bit_depth_minus8 = 4 (12-bit) */
    bw_put_bits(&w, 0, 1); /* spatial_resampling_filter_flag */
    bw_put_bits(&w, 0, 3); /* reserved_zero_3bits */
    bw_put_bits(&w, 0, 1); /* el_spatial_resampling_filter_flag */
    bw_put_bits(&w, with_fel ? 0 : 1, 1); /* disable_residual_flag */

    bw_put_bits(&w, 1, 1); /* vdr_dm_metadata_present_flag */
    bw_put_bits(&w, 0, 1); /* use_prev_vdr_rpu_flag */
    bw_put_ue(&w, 0);      /* vdr_rpu_id */
    bw_put_ue(&w, 0);      /* mapping_color_space */
    bw_put_ue(&w, 0);      /* mapping_chroma_format_idc */

    /* 2 pivots per component (10-bit BL) */
    for (int c = 0; c < 3; c++) {
        bw_put_ue(&w, 0); /* num_pivots_minus2 = 0 -> 2 pivots */
        bw_put_bits(&w, 0, 10);
        bw_put_bits(&w, 1023, 10);
    }
    if (!with_fel) {
        /* no NLQ */
    } else {
        bw_put_bits(&w, 0, 3);  /* nlq_method_idc = linear_dz */
        bw_put_bits(&w, 10, 10); /* nlq_num_pivots_minus2 implicit 2: pivot0 */
        bw_put_bits(&w, 1013, 10);
    }
    bw_put_ue(&w, 0); /* num_x_partitions_minus1 */
    bw_put_ue(&w, 0); /* num_y_partitions_minus1 */

    for (int c = 0; c < 3; c++) {
        bw_put_ue(&w, 0); /* mapping_idc = poly */
        bw_put_ue(&w, 0); /* poly_order_minus1 = 0 -> order 1 */
        bw_put_bits(&w, 0, 1); /* linear_interp_flag = 0 */
        bw_put_se(&w, 0);
        bw_put_bits(&w, 0, 14);
        bw_put_se(&w, 1);
        bw_put_bits(&w, 0, 14);
    }

    if (with_fel) {
        for (int c = 0; c < 3; c++) {
            bw_put_bits(&w, 512, 10); /* nlq_offset */
            bw_put_se(&w, 1);         /* vdr_in_max_int */
            bw_put_bits(&w, 0, 14);   /* vdr_in_max */
            bw_put_se(&w, 0);         /* slope_int */
            bw_put_bits(&w, 128, 14); /* non-zero FEL slope -> not MEL */
            bw_put_se(&w, 0);         /* threshold_int */
            bw_put_bits(&w, 0, 14);   /* threshold */
        }
    }

    /* DM metadata block */
    bw_put_ue(&w, 0); /* affected_dm_metadata_id */
    bw_put_ue(&w, 0); /* current_dm_metadata_id */
    bw_put_ue(&w, 0); /* scene_refresh_flag */
    /* YCCtoRGB 9x16 + 3x32 */
    for (int i = 0; i < 9; i++)
        bw_put_bits(&w, (i % 4 == 0) ? 0x2000u : 0u, 16);
    for (int i = 0; i < 3; i++)
        bw_put_bits(&w, 0, 32);
    /* RGBtoLMS 9x16 */
    for (int i = 0; i < 9; i++)
        bw_put_bits(&w, (i % 4 == 0) ? 0x4000u : 0u, 16);
    bw_put_bits(&w, 65535u, 16); /* signal_eotf = PQ */
    bw_put_bits(&w, 0, 16);      /* signal_eotf_param0 */
    bw_put_bits(&w, 0, 16);      /* signal_eotf_param1 */
    bw_put_bits(&w, 0, 32);      /* signal_eotf_param2 */
    bw_put_bits(&w, 12, 5);      /* signal_bit_depth */
    bw_put_bits(&w, 0, 2);       /* signal_color_space */
    bw_put_bits(&w, 0, 2);       /* signal_chroma_format */
    bw_put_bits(&w, 1, 2);       /* signal_full_range_flag */
    bw_put_bits(&w, 62, 12);     /* source_min_PQ */
    bw_put_bits(&w, 3079, 12);   /* source_max_PQ */
    bw_put_bits(&w, 42, 10);     /* source_diagonal */

    /* 1 CMv2.9 extension block: Level 1 (5 bytes = 40 bits) */
    bw_put_ue(&w, 1); /* num_ext_blocks = 1 */
    while (w.bitpos & 7u)
        bw_put_bits(&w, 0, 1);
    bw_put_ue(&w, 5);      /* ext_block_length = 5 */
    bw_put_bits(&w, 1, 8); /* ext_block_level = 1 */
    bw_put_bits(&w, 62, 12);
    bw_put_bits(&w, 3079, 12);
    bw_put_bits(&w, 1400, 12);
    bw_put_bits(&w, 0, 4);

    /* Align to byte boundary */
    while (w.bitpos & 7u)
        bw_put_bits(&w, 0, 1);

    size_t body_len = w.bitpos >> 3;
    /* CRC-32 over bytes after 0x19 (seed 0 matches meson_dovi_rpu.c) */
    u32 crc = meson_dovi_crc32(w.buf + 1, body_len - 1, 0);
    w.buf[body_len + 0] = (u8)((crc >> 24) & 0xffu);
    w.buf[body_len + 1] = (u8)((crc >> 16) & 0xffu);
    w.buf[body_len + 2] = (u8)((crc >> 8) & 0xffu);
    w.buf[body_len + 3] = (u8)(crc & 0xffu);
    w.buf[body_len + 4] = 0x80u; /* trailing marker */

    size_t total = body_len + 5;
    if (total > cap)
        return 0;
    memcpy(out, w.buf, total);
    return total;
}

static size_t hex_to_bytes(const char *hex, u8 *out, size_t cap)
{
    size_t len = strlen(hex);
    size_t n = 0;
    for (size_t i = 0; i + 1 < len && n < cap; i += 2) {
        unsigned int v = 0;
        if (sscanf(hex + i, "%2x", &v) != 1)
            break;
        out[n++] = (u8)v;
    }
    return n;
}

static void verify_vector(const char *label, const u8 *rpu_buf, size_t rpu_len,
                          const u8 *vsvdb_buf, size_t vsvdb_len,
                          bool expect_fel, bool run_all_modes)
{
    static struct meson_dovi_rpu_parser kparser;
    static struct meson_dovi_rpu_parsed kparsed;
    static struct meson_dovi_comp_cfg kscratch;
    static struct meson_dovi_ctrl_output kout;
    struct meson_dovi_vsvdb_info kvsvdb;
    struct meson_dovi_ctrl_input kin;
    int rc;

    memset(&kparser, 0, sizeof(kparser));
    rc = meson_dovi_parse_vsvdb(vsvdb_buf, vsvdb_len, &kvsvdb);
    CHECK(rc == 0, "%s: parse VSVDB failed: %d", label, rc);
    CHECK(kvsvdb.valid && kvsvdb.version == 2 && kvsvdb.supports_2160p60 &&
          kvsvdb.low_latency && kvsvdb.std_mode,
          "%s: unexpected VSVDB fields", label);

    rc = meson_dovi_rpu_parse(&kparser, rpu_buf, rpu_len, true, true, &kparsed);
    CHECK(rc == 0, "%s: kernel RPU parse failed: %d", label, rc);
    if (expect_fel) {
        CHECK(!kparsed.header.disable_residual_flag, "%s: expected residual enabled", label);
        CHECK(!kparsed.mel_detected, "%s: expected FEL (not MEL)", label);
    }

    int modes = run_all_modes ? 4 : 1;
    enum meson_dovi_signal_format dsts[4] = {
        MESON_DOVI_FMT_DOVI,
        MESON_DOVI_FMT_DOVI_LL,
        MESON_DOVI_FMT_DOVI_LL,
        MESON_DOVI_FMT_HDR10,
    };
    bool use_ll[4] = { false, true, true, false };
    bool ll_rgb[4] = { false, false, true, false };

    for (int m = 0; m < modes; m++) {
        memset(&kin, 0, sizeof(kin));
        kin.src_format = MESON_DOVI_FMT_DOVI;
        kin.dst_format = dsts[m];
        kin.video_width = 3840;
        kin.video_height = 2160;
        kin.osd_width = 3840;
        kin.osd_height = 2160;
        kin.rpu = &kparsed;
        kin.vsvdb = vsvdb_buf;
        kin.vsvdb_len = vsvdb_len;
        kin.use_ll_flag = use_ll[m];
        kin.el_enabled = expect_fel;
        kin.el_halfsize = expect_fel;
        kin.ll_rgb_desired = ll_rgb[m];

        memset(&kout, 0, sizeof(kout));
        rc = meson_dovi_control_path(&kin, &kscratch, &kout);
        CHECK(rc == 0, "%s mode %d: kernel control_path failed: %d", label, m, rc);

        if (m == 0) {
            CHECK(kout.core3_op_mode == MESON_DOVI_CORE3_YCC_TUNNEL_RGB8 &&
                  kout.core3_diag_ctrl == 0u && !kout.core3_bypass_omap,
                  "%s: TV-LED must use mode=5 OMap, got mode=%u diag=0x%x",
                  label, kout.core3_op_mode, kout.core3_diag_ctrl);
            CHECK(kout.dm_reg1.c2d_coeff1 == 0x08000800u &&
                  kout.dm_reg1.c2d_coeff5 == 0x000cfde1u &&
                  kout.dm_reg2.a2b_coeff1 == 0x4fc025dbu &&
                  kout.dm_reg2.a2b_coeff5 == 0x000f6775u &&
                  kout.dm_reg2.c2d_coeff1 == 0x08000800u &&
                  kout.dm_reg2.c2d_coeff5 == 0x000cfde1u &&
                  kout.dm_lut1.tm_lut_i[255] == 0x07fc0ff0u &&
                  kout.dm_reg3.d2c_coeff1 == 0x011a4000u &&
                  kout.dm_reg3.d2c_coeff5 == 0x000eeb7bu &&
                  kout.dm_reg3.b2a_coeff1 == 0xfe8b42e8u &&
                  kout.dm_reg3.b2a_coeff5 == 0x000e42e9u &&
                  kout.dm_reg3.eotf_param1 == 0u &&
                  kout.dm_reg3.eotf_param2 == 0x9c400000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg1 == 0x06660666u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg5 == 0x000ced65u &&
                  kout.dm_reg3.output_range1 == 0x0000fff0u &&
                  kout.md_reg3.raw_metadata[8] == 0x42000000u &&
                  kout.md_reg3.raw_metadata[9] == 0xfea4feb8u &&
                  kout.md_reg3.raw_metadata[10] == 0x42a4fea4u &&
                  kout.md_reg3.raw_metadata[11] == 0xfea4feb8u &&
                  kout.md_reg3.raw_metadata[12] == 0x42a4fea4u &&
                  kout.md_reg3.raw_metadata[13] == 0x00ffffb8u,
                  "%s: TV-LED dm_reg1/2/3 or md_reg3 mismatch", label);
            CHECK(kout.dm_bytes_len >= 82u &&
                  kout.dm_bytes[60] == 12u && kout.dm_bytes[61] == 2u &&
                  kout.dm_bytes[62] == 1u && kout.dm_bytes[63] == 1u &&
                  kout.md_reg3.raw_metadata[16] == 0x00010102u &&
                  kout.dm_bytes[70] >= 1u && kout.dm_bytes[75] == 1u,
                  "%s: TV-LED output DM must be 12-bit 4:2:2 full-range IPT with leading L1 (len=%u cs=%u cf=%u nblk=%u b0_lvl=%u)",
                  label, kout.dm_bytes_len, kout.dm_bytes[61],
                  kout.dm_bytes[62], kout.dm_bytes[70], kout.dm_bytes[75]);
            CHECK(kout.vsif_len == 31 && kout.vsif_buf[4] == 0x46 &&
                  kout.vsif_buf[5] == 0xd0 && kout.vsif_buf[6] == 0x00,
                  "%s: TV-LED Dolby VSIF header invalid", label);
            CHECK(kout.vsif_buf[7] == 0x02u &&
                  (kout.vsif_buf[8] & 0x8fu) == 0u &&
                  kout.vsif_buf[9] == 0u,
                  "%s: TV-LED VSIF PB4..PB6 mismatch: got 0x%02x 0x%02x 0x%02x (expected 0x02 xx&0x70 0x00)",
                  label, kout.vsif_buf[7], kout.vsif_buf[8], kout.vsif_buf[9]);
            CHECK(kout.md_reg3.size > 0 && kout.md_reg3.size <= MESON_DOVI_MAX_CORE3_MD_WORDS,
                  "%s: invalid md_reg3 size %u", label, kout.md_reg3.size);
        } else if (m == 1) {
            CHECK(kout.dovi_ll_enable &&
                  kout.core3_op_mode == MESON_DOVI_CORE3_HDR10_RGB10 &&
                  kout.core3_diag_ctrl == 0x20u &&
                  kout.dm_reg3.d2c_coeff1 == 0x011a4000u &&
                  kout.dm_reg3.eotf_param1 == meson_dovi_pq12_to_l(kvsvdb.t_min_pq) &&
                  kout.dm_reg3.eotf_param2 == meson_dovi_pq12_to_l(kvsvdb.t_max_pq) &&
                  kout.dm_reg3.output_range1 == 0x00010000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg1 == 0x4a411cc5u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg5 == 0x000ffb7eu &&
                  kout.vsif_len == 31 &&
                  kout.vsif_buf[7] == 0x03u &&
                  (kout.vsif_buf[8] & 0x8fu) == 0u &&
                  kout.vsif_buf[9] == 0u,
                  "%s: LLDV YUV422 invalid (mode=%u diag=0x%x PB4..6=%02x %02x %02x)",
                  label, kout.core3_op_mode, kout.core3_diag_ctrl,
                  kout.vsif_buf[7], kout.vsif_buf[8], kout.vsif_buf[9]);
        } else if (m == 2) {
            CHECK(kout.dovi_ll_enable &&
                  kout.core3_op_mode == MESON_DOVI_CORE3_HDR10_RGB10 &&
                  kout.core3_diag_ctrl == 0x03u &&
                  kout.dm_reg3.output_range1 == 0x00010000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg1 == 0x00000001u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg2 == 0x00000000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg3 == 0x00000001u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg4 == 0x00000000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg5 == 0x00000001u,
                  "%s: LLDV RGB444 invalid (mode=%u diag=0x%x)",
                  label, kout.core3_op_mode, kout.core3_diag_ctrl);
        } else if (m == 3) {
            u32 hsum = 0;
            for (u32 b = 0; b < 30u; b++)
                hsum += kout.hdr10_if_buf[b];
            CHECK(kout.core3_op_mode == MESON_DOVI_CORE3_HDR10_RGB10 &&
                  kout.core3_diag_ctrl == 0u &&
                  kout.dm_reg3.b2a_coeff1 == 0xd7e436feu &&
                  kout.dm_reg3.b2a_coeff5 == 0x000c11ffu &&
                  kout.dm_reg3.eotf_param1 == 0u &&
                  kout.dm_reg3.eotf_param2 == 0x0fa00000u &&
                  kout.dm_reg3.output_range1 == 0x00010000u &&
                  kout.dm_reg3.rgb2yuv_coeff_reg1 == 0x4a411cc5u &&
                  kout.hdr10_if_len == 30u &&
                  kout.hdr10_if_buf[0] == 0x87u &&
                  kout.hdr10_if_buf[4] == 0x02u &&
                  ((u16)kout.hdr10_if_buf[6] | ((u16)kout.hdr10_if_buf[7] << 8)) == 8500u &&
                  ((u16)kout.hdr10_if_buf[8] | ((u16)kout.hdr10_if_buf[9] << 8)) == 39850u &&
                  ((u16)kout.hdr10_if_buf[14] | ((u16)kout.hdr10_if_buf[15] << 8)) == 35400u &&
                  ((u16)kout.hdr10_if_buf[16] | ((u16)kout.hdr10_if_buf[17] << 8)) == 14600u &&
                  ((u16)kout.hdr10_if_buf[18] | ((u16)kout.hdr10_if_buf[19] << 8)) == 15635u &&
                  ((u16)kout.hdr10_if_buf[20] | ((u16)kout.hdr10_if_buf[21] << 8)) == 16450u &&
                  (hsum & 0xffu) == 0u,
                  "%s: HDR10 mode/InfoFrame invalid", label);
        }

        CHECK(kout.dm_lut2.g_2_l[0] != kout.dm_lut2.g_2_l[32],
              "%s mode %d: Core 2A g_2_l LUT uninitialized", label, m);

#ifdef HAVE_REF_ENGINE
        {
            static struct dovi_rpu_parser rparser;
            static struct dovi_rpu_parsed rparsed;
            static struct dovi_ctrl_output rout;
            struct dovi_vsvdb_info rvsvdb;
            struct dovi_ctrl_input rin;

            memset(&rparser, 0, sizeof(rparser));
            CHECK(dovi_parse_vsvdb(vsvdb_buf, vsvdb_len, &rvsvdb) == 0, "%s: ref vsvdb", label);
            CHECK(dovi_rpu_parse(&rparser, rpu_buf, rpu_len,
                                 DOVI_RPU_OPT_VERIFY_CRC | DOVI_RPU_OPT_DETECT_MEL,
                                 &rparsed) == 0,
                  "%s: ref rpu_parse", label);

            memset(&rin, 0, sizeof(rin));
            rin.src_format = DOVI_FORMAT_DOVI;
            rin.dst_format = (enum dovi_signal_format)dsts[m];
            rin.video_width = 3840;
            rin.video_height = 2160;
            rin.vout_width = 3840;
            rin.vout_height = 2160;
            rin.osd_width = 3840;
            rin.osd_height = 2160;
            rin.rpu = &rparsed;
            rin.vsvdb = vsvdb_buf;
            rin.vsvdb_len = vsvdb_len;
            rin.use_ll_flag = use_ll[m];
            rin.el_enabled = expect_fel;
            rin.el_halfsize = expect_fel;
            rin.ll_rgb_desired = ll_rgb[m];

            memset(&rout, 0, sizeof(rout));
            CHECK(dovi_control_path(&rin, &rout) == 0, "%s mode %d: ref ctrl", label, m);

            CHECK(memcmp(&kout.comp_reg, &rout.comp_reg, sizeof(kout.comp_reg)) == 0,
                  "%s mode %d: comp_reg mismatch", label, m);
            CHECK(memcmp(&kout.dm_reg1, &rout.dm_reg1, sizeof(kout.dm_reg1)) == 0,
                  "%s mode %d: dm_reg1 mismatch", label, m);
            CHECK(memcmp(&kout.dm_reg2, &rout.dm_reg2, sizeof(kout.dm_reg2)) == 0,
                  "%s mode %d: dm_reg2 mismatch", label, m);
            CHECK(memcmp(&kout.dm_reg3, &rout.dm_reg3, sizeof(kout.dm_reg3)) == 0,
                  "%s mode %d: dm_reg3 mismatch", label, m);
            CHECK(memcmp(&kout.dm_lut1, &rout.dm_lut1, sizeof(kout.dm_lut1)) == 0,
                  "%s mode %d: dm_lut1 mismatch", label, m);
            CHECK(memcmp(&kout.dm_lut2, &rout.dm_lut2, sizeof(kout.dm_lut2)) == 0,
                  "%s mode %d: dm_lut2 mismatch", label, m);
            CHECK(memcmp(&kout.md_reg3, &rout.md_reg3, sizeof(kout.md_reg3)) == 0,
                  "%s mode %d: md_reg3 mismatch", label, m);
            CHECK(kout.vsif_len == rout.vsif_len &&
                  memcmp(kout.vsif_buf, rout.vsif_buf, kout.vsif_len) == 0,
                  "%s mode %d: vsif mismatch", label, m);
            CHECK(kout.dm_bytes_len == rout.dm_bytes_len &&
                  memcmp(kout.dm_bytes, rout.dm_bytes, kout.dm_bytes_len) == 0,
                  "%s mode %d: dm_bytes mismatch (klen=%u rlen=%u)",
                  label, m, kout.dm_bytes_len, rout.dm_bytes_len);
            CHECK((int)kout.core3_op_mode == (int)rout.core3_op_mode,
                  "%s mode %d: core3_op_mode mismatch (k=%d r=%d)",
                  label, m, (int)kout.core3_op_mode, (int)rout.core3_op_mode);
            CHECK(kout.core3_diag_ctrl == rout.core3_diag_ctrl,
                  "%s mode %d: core3_diag_ctrl mismatch (k=0x%x r=0x%x)",
                  label, m, kout.core3_diag_ctrl, rout.core3_diag_ctrl);
            CHECK(kout.el_active == rout.el_active,
                  "%s mode %d: el_active mismatch (k=%d r=%d)",
                  label, m, (int)kout.el_active, (int)rout.el_active);
        }
#endif
    }

    /* When el_enabled=false on a FEL RPU, EL NLQ registers must be zeroed */
    if (expect_fel) {
        static struct meson_dovi_ctrl_output kout_noel;
        struct meson_dovi_ctrl_input kin_noel;

        memset(&kin_noel, 0, sizeof(kin_noel));
        kin_noel.src_format = MESON_DOVI_FMT_DOVI;
        kin_noel.dst_format = MESON_DOVI_FMT_DOVI;
        kin_noel.video_width = 3840;
        kin_noel.video_height = 2160;
        kin_noel.osd_width = 3840;
        kin_noel.osd_height = 2160;
        kin_noel.rpu = &kparsed;
        kin_noel.vsvdb = vsvdb_buf;
        kin_noel.vsvdb_len = vsvdb_len;
        kin_noel.el_enabled = false;
        memset(&kout_noel, 0, sizeof(kout_noel));
        CHECK(meson_dovi_control_path(&kin_noel, &kscratch, &kout_noel) == 0,
              "%s no-EL: kernel control_path failed", label);
        CHECK(!kout_noel.el_active &&
              kout_noel.comp_reg.el_nlq_offset_y == 0u &&
              kout_noel.comp_reg.el_nlq_offset_u == 0u &&
              kout_noel.comp_reg.el_nlq_off_v == 0u &&
              kout_noel.comp_reg.el_coefficient_y[0] == 0u &&
              kout_noel.comp_reg.el_coefficient_u[0] == 0u &&
              kout_noel.comp_reg.el_coefficient_v[0] == 0u,
              "%s no-EL: EL NLQ registers must be zeroed when el_enabled=false",
              label);
    }
}

static void check_tm_lut_parity(const char *label,
                                u16 src_min, u16 src_max,
                                u16 tgt_min, u16 tgt_max,
                                bool has_trim,
                                u16 slope, u16 offset, u16 power, u16 sat_gain)
{
    struct meson_dovi_trim_params kt;
    struct meson_dovi_dm_lut klut;

    memset(&kt, 0, sizeof(kt));
    kt.src_min_pq = src_min;
    kt.src_max_pq = src_max;
    kt.src_avg_pq = (u16)((src_min + src_max) / 2u);
    kt.trim_slope = slope;
    kt.trim_offset = offset;
    kt.trim_power = power;
    kt.trim_chroma_wt = 2048u;
    kt.trim_sat_gain = sat_gain;
    kt.has_trim = has_trim;

    memset(&klut, 0xaa, sizeof(klut));
    meson_dovi_fill_tm_lut_ext(&kt, tgt_min, tgt_max, &klut);

    /* Output entries must never exceed 4095 */
    for (u32 i = 0; i < 256u; i++) {
        u16 a = (u16)(klut.tm_lut_i[i] & 0x7fffu);
        u16 b = (u16)((klut.tm_lut_i[i] >> 15) & 0x7fffu);
        CHECK(a <= 4095u && b <= 4095u, "%s: tm_lut_i[%u] out of range (%u, %u)",
              label, i, a, b);
    }

#ifdef HAVE_REF_ENGINE
    {
        struct dovi_trim_params rt;
        struct dovi_dm_lut_ipcore rlut;

        memset(&rt, 0, sizeof(rt));
        rt.src_min_pq = src_min;
        rt.src_max_pq = src_max;
        rt.src_avg_pq = (u16)((src_min + src_max) / 2u);
        rt.trim_slope = slope;
        rt.trim_offset = offset;
        rt.trim_power = power;
        rt.trim_chroma_wt = 2048u;
        rt.trim_sat_gain = sat_gain;
        rt.has_trim = has_trim;

        memset(&rlut, 0x55, sizeof(rlut));
        dovi_fill_tm_lut_ext(&rt, tgt_min, tgt_max, &rlut);

        CHECK(memcmp(&klut, &rlut, sizeof(klut)) == 0,
              "%s: TM LUT mismatch (src=%u..%u tgt=%u..%u trim=%d %u/%u/%u/%u)",
              label, src_min, src_max, tgt_min, tgt_max,
              (int)has_trim, slope, offset, power, sat_gain);
    }
#endif
}

static size_t build_trimmed_rpu(u16 src_min, u16 src_max,
                                bool use_l8, u16 l2_tgt_pq, u8 l8_tgt_idx,
                                u16 slope, u16 offset, u16 power, u16 sat_gain,
                                u8 *out, size_t cap)
{
    struct bw w;
    memset(&w, 0, sizeof(w));

    bw_put_bits(&w, 0x19, 8);
    bw_put_bits(&w, 2, 6);
    bw_put_bits(&w, 18, 11);
    bw_put_bits(&w, 1, 4); /* P8 */
    bw_put_bits(&w, 0, 4);
    bw_put_bits(&w, 1, 1); /* seq_info_present */
    bw_put_bits(&w, 0, 1);
    bw_put_bits(&w, 0, 2); /* fixed */
    bw_put_ue(&w, 14);
    bw_put_bits(&w, 0, 2);
    bw_put_bits(&w, 0, 1);
    bw_put_ue(&w, 2);
    bw_put_ue(&w, 2);
    bw_put_ue(&w, 4);
    bw_put_bits(&w, 0, 1);
    bw_put_bits(&w, 0, 3);
    bw_put_bits(&w, 0, 1);
    bw_put_bits(&w, 1, 1); /* disable_residual */
    bw_put_bits(&w, 1, 1); /* dm_present */
    bw_put_bits(&w, 0, 1); /* use_prev */
    bw_put_ue(&w, 0);
    bw_put_ue(&w, 0);
    bw_put_ue(&w, 0);
    for (int c = 0; c < 3; c++) {
        bw_put_ue(&w, 0);
        bw_put_bits(&w, 0, 10);
        bw_put_bits(&w, 1023, 10);
    }
    bw_put_ue(&w, 0);
    bw_put_ue(&w, 0);
    for (int c = 0; c < 3; c++) {
        bw_put_ue(&w, 0);
        bw_put_ue(&w, 0);
        bw_put_bits(&w, 0, 1);
        bw_put_se(&w, 0);
        bw_put_bits(&w, 0, 14);
        bw_put_se(&w, 1);
        bw_put_bits(&w, 0, 14);
    }

    bw_put_ue(&w, 0);
    bw_put_ue(&w, 0);
    bw_put_ue(&w, 0);
    for (int i = 0; i < 9; i++)
        bw_put_bits(&w, (i % 4 == 0) ? 0x2000u : 0u, 16);
    for (int i = 0; i < 3; i++)
        bw_put_bits(&w, 0, 32);
    for (int i = 0; i < 9; i++)
        bw_put_bits(&w, (i % 4 == 0) ? 0x4000u : 0u, 16);
    bw_put_bits(&w, 65535u, 16);
    bw_put_bits(&w, 0, 16);
    bw_put_bits(&w, 0, 16);
    bw_put_bits(&w, 0, 32);
    bw_put_bits(&w, 12, 5);
    bw_put_bits(&w, 0, 2);
    bw_put_bits(&w, 0, 2);
    bw_put_bits(&w, 1, 2);
    bw_put_bits(&w, src_min, 12);
    bw_put_bits(&w, src_max, 12);
    bw_put_bits(&w, 42, 10);

    if (!use_l8) {
        /* 2 CMv2.9 ext blocks: L1 + L2 */
        bw_put_ue(&w, 2);
        while (w.bitpos & 7u)
            bw_put_bits(&w, 0, 1);
        /* L1 (5B) */
        bw_put_ue(&w, 5);
        bw_put_bits(&w, 1, 8);
        bw_put_bits(&w, src_min, 12);
        bw_put_bits(&w, src_max, 12);
        bw_put_bits(&w, (u32)((src_min + src_max) / 2u), 12);
        bw_put_bits(&w, 0, 4);
        /* L2 (11B = 7x12-bit + 4-bit pad -> parsed to 14B BE payload) */
        bw_put_ue(&w, 11);
        bw_put_bits(&w, 2, 8);
        bw_put_bits(&w, l2_tgt_pq, 12);
        bw_put_bits(&w, slope, 12);
        bw_put_bits(&w, offset, 12);
        bw_put_bits(&w, power, 12);
        bw_put_bits(&w, 2048u, 12); /* chroma_wt */
        bw_put_bits(&w, sat_gain, 12);
        bw_put_bits(&w, 2048u, 12); /* ms_weight */
        bw_put_bits(&w, 0, 4);
    } else {
        /* 1 CMv2.9 L1 block + 1 CMv4.0 L8 block */
        bw_put_ue(&w, 1);
        while (w.bitpos & 7u)
            bw_put_bits(&w, 0, 1);
        bw_put_ue(&w, 5);
        bw_put_bits(&w, 1, 8);
        bw_put_bits(&w, src_min, 12);
        bw_put_bits(&w, src_max, 12);
        bw_put_bits(&w, (u32)((src_min + src_max) / 2u), 12);
        bw_put_bits(&w, 0, 4);

        /* CMv4.0: 1 block = L8 (10B -> 13B BE payload) */
        bw_put_ue(&w, 1);
        while (w.bitpos & 7u)
            bw_put_bits(&w, 0, 1);
        bw_put_ue(&w, 10);
        bw_put_bits(&w, 8, 8);
        bw_put_bits(&w, l8_tgt_idx, 8);
        bw_put_bits(&w, slope, 12);
        bw_put_bits(&w, offset, 12);
        bw_put_bits(&w, power, 12);
        bw_put_bits(&w, 2048u, 12);
        bw_put_bits(&w, sat_gain, 12);
        bw_put_bits(&w, 2048u, 12);
    }

    while (w.bitpos & 7u)
        bw_put_bits(&w, 0, 1);

    size_t body_len = w.bitpos >> 3;
    u32 crc = meson_dovi_crc32(w.buf + 1, body_len - 1, 0);
    w.buf[body_len + 0] = (u8)((crc >> 24) & 0xffu);
    w.buf[body_len + 1] = (u8)((crc >> 16) & 0xffu);
    w.buf[body_len + 2] = (u8)((crc >> 8) & 0xffu);
    w.buf[body_len + 3] = (u8)(crc & 0xffu);
    w.buf[body_len + 4] = 0x80u;

    size_t total = body_len + 5;
    if (total > cap)
        return 0;
    memcpy(out, w.buf, total);
    return total;
}

int main(int argc, char **argv)
{
    u8 rpu[4096];
    u8 vsvdb[32];
    size_t vsvdb_len = hex_to_bytes(argv[1], vsvdb, sizeof(vsvdb));

    /* 1. Built-in synthetic Profile 7 FEL & Profile 8.1 vectors + negative bounds */
    size_t n_fel = build_synthetic_rpu(true, rpu, sizeof(rpu));
    CHECK(n_fel > 20, "synthetic FEL build failed");
    verify_vector("synthetic-P7-FEL", rpu, n_fel, vsvdb, vsvdb_len, true, true);

    /* Negative bounds checks */
    {
        static struct meson_dovi_rpu_parser p;
        static struct meson_dovi_rpu_parsed out;
        memset(&p, 0, sizeof(p));
        CHECK(meson_dovi_rpu_parse(&p, rpu, 8, true, true, &out) < 0,
              "truncated RPU must fail");
        rpu[n_fel - 2] ^= 0xff;
        CHECK(meson_dovi_rpu_parse(&p, rpu, n_fel, true, true, &out) < 0,
              "corrupted CRC must fail");
    }

    size_t n_p8 = build_synthetic_rpu(false, rpu, sizeof(rpu));
    CHECK(n_p8 > 20, "synthetic P8.1 build failed");
    verify_vector("synthetic-P8.1", rpu, n_p8, vsvdb, vsvdb_len, false, true);

    /* 1b. Security/edge-case regression tests */
    {
        static struct meson_dovi_rpu_parser p;
        static struct meson_dovi_rpu_parsed parsed;
        static struct meson_dovi_comp_cfg ccfg, cscratch;
        static struct meson_dovi_comp_reg creg;
        static struct meson_dovi_ctrl_output kout;
        struct meson_dovi_ctrl_input kin;
        struct meson_dovi_vsvdb_info v1_info;
        struct meson_dovi_vsif_param vparam;
        u8 vsif[32];
        int vlen;

        /* Dry-run validate must not pollute parser slot cache */
        memset(&p, 0, sizeof(p));
        CHECK(meson_dovi_rpu_validate(&p, rpu, n_p8, true, true, &parsed) == 0,
              "meson_dovi_rpu_validate failed");
        CHECK(!p.slot_valid[0], "rpu_validate must not mutate parser slot_valid");

        /* signal_bit_depth = 31 (untrusted 5-bit RPU field) must clamp safely to 16 */
        parsed.dm.signal_bit_depth = 31;
        parsed.dm.signal_full_range_flag = 0;
        memset(&kin, 0, sizeof(kin));
        kin.src_format = MESON_DOVI_FMT_DOVI;
        kin.dst_format = MESON_DOVI_FMT_DOVI;
        kin.video_width = 3840;
        kin.video_height = 2160;
        kin.osd_width = 3840;
        kin.osd_height = 2160;
        kin.rpu = &parsed;
        kin.vsvdb = vsvdb;
        kin.vsvdb_len = vsvdb_len;
        CHECK(meson_dovi_control_path(&kin, &cscratch, &kout) == 0,
              "signal_bit_depth=31 SMPTE control_path failed");
        CHECK((kout.dm_reg1.s_range & 0xffffu) == (219u << 8),
              "signal_bit_depth=31 SMPTE r_span must clamp to 16-bit");

        parsed.dm.signal_full_range_flag = 1;
        CHECK(meson_dovi_control_path(&kin, &cscratch, &kout) == 0,
              "signal_bit_depth=31 FULL control_path failed");
        CHECK((kout.dm_reg1.s_range & 0xffffu) == 65535u,
              "signal_bit_depth=31 FULL r_span must clamp to 16-bit");

        /* VSVDB v1 12-byte with low_latency=0 must emit legacy 28-byte HDMI 1.4b VSIF */
        memset(&v1_info, 0, sizeof(v1_info));
        v1_info.valid = true;
        v1_info.version = 1;
        v1_info.length = 12;
        v1_info.low_latency = false;
        v1_info.std_mode = true;
        v1_info.dm_version = 3;
        memset(&vparam, 0, sizeof(vparam));
        vparam.dolby_vision_signal = 1;
        vparam.lowlatency = 0;
        vparam.src_dm_version = 3;
        vlen = meson_dovi_build_vsif(&v1_info, &vparam, vsif, sizeof(vsif));
        CHECK(vlen == 28 && vsif[2] == 0x18u &&
              vsif[4] == 0x03u && vsif[5] == 0x0cu && vsif[6] == 0x00u,
              "VSVDB v1 12B low_latency=0 must use 28-byte HDMI 1.4b VSIF (got len=%d)", vlen);

        v1_info.low_latency = true;
        vlen = meson_dovi_build_vsif(&v1_info, &vparam, vsif, sizeof(vsif));
        CHECK(vlen == 31 && vsif[4] == 0x46u && vsif[5] == 0xd0u && vsif[6] == 0x00u &&
              vsif[7] == 0x62u,
              "VSVDB v1 12B low_latency=1 TV-LED must emit 31-byte Dolby VSIF PB4=0x62 (got len=%d pb4=0x%02x)",
              vlen, vsif[7]);

        /* Chroma num_pivots[1..2] cap to 5 and negative 8->10-bit EL slope promotion */
        memset(&ccfg, 0, sizeof(ccfg));
        ccfg.rpu_bl_bit_depth = 8;
        ccfg.rpu_el_bit_depth = 8;
        ccfg.rpu_vdr_bit_depth = 12;
        ccfg.coefficient_log2_denom = 14;
        ccfg.num_pivots[0] = 9;
        ccfg.num_pivots[1] = 8;
        ccfg.num_pivots[2] = 7;
        ccfg.disable_residual_flag = 0;
        ccfg.nlq_coeff_int[0][0] = -1;
        ccfg.nlq_coeff[0][0] = 0;
        CHECK(meson_dovi_pack_comp_regs(&ccfg, &cscratch, 3840, 2160, &creg) == 0,
              "pack_comp_regs 8b->10b failed");
        CHECK(creg.bl_num_pivots_u == 5 && creg.bl_num_pivots_v == 5,
              "chroma pivots must cap to 5 (got u=%u v=%u)",
              creg.bl_num_pivots_u, creg.bl_num_pivots_v);
        /* -1.0 >> 2 = -0.25 in Q14 = -4096 = 0x00fff000 (24-bit two's complement) */
        CHECK(creg.el_coefficient_y[0] == 0x00fff000u,
              "negative 8->10b EL slope corrupted: got 0x%06x expected 0x00fff000",
              creg.el_coefficient_y[0]);
    }

    /* 1c. M-4 & Section 8 TM-LUT parity and edge-case fixtures */
    {
        /* High-peak VSVDB v2: t_min=60 (code 3), t_max=3680 (code 25) */
        static const u8 vsvdb_hi[12] = {
            0xeb, 0x01, 0x46, 0xd0, 0x00, 0x48, 0x18, 0xca, 0x86, 0x60, 0x76, 0x94
        };
        size_t n;

        /* (a) Source fits target + neutral L2 trim (M-4 regression) */
        n = build_trimmed_rpu(62, 3079, false, 3680, 0,
                              2048, 2048, 2048, 2048, rpu, sizeof(rpu));
        CHECK(n > 20, "build fits+neutral-L2 failed");
        verify_vector("fits-neutral-L2", rpu, n, vsvdb_hi, sizeof(vsvdb_hi), false, true);

        /* Explicitly verify neutral L2 trim does NOT stretch x=2997..3270 */
        {
            struct meson_dovi_trim_params kt;
            struct meson_dovi_dm_lut klut;
            memset(&kt, 0, sizeof(kt));
            kt.src_min_pq = 62;
            kt.src_max_pq = 3079;
            kt.trim_slope = 2048;
            kt.trim_offset = 2048;
            kt.trim_power = 2048;
            kt.trim_chroma_wt = 2048;
            kt.trim_sat_gain = 2048;
            kt.has_trim = true;
            meson_dovi_fill_tm_lut_ext(&kt, 62, 3696, &klut);
            CHECK((klut.tm_lut_i[187] & 0x7fffu) == 2992u,
                  "M-4 regression: i=187 mapped to %u instead of 2992",
                  klut.tm_lut_i[187] & 0x7fffu);
            CHECK((klut.tm_lut_i[204] & 0x7fffu) == 3264u,
                  "M-4 regression: i=204 mapped to %u instead of 3264",
                  klut.tm_lut_i[204] & 0x7fffu);
            CHECK(meson_dovi_pq12_to_l(20u) == 0x000000a7u &&
                  meson_dovi_pq12_to_l(3030u) == 0x0dfc4017u,
                  "Golden ST 2084 pq12_to_l mismatch (20->0x%08x, 3030->0x%08x)",
                  meson_dovi_pq12_to_l(20u), meson_dovi_pq12_to_l(3030u));
        }

        /* (b) Source fits target + non-neutral L2 and L8 trims */
        n = build_trimmed_rpu(62, 2900, false, 3680, 0,
                              2300, 2128, 1900, 2400, rpu, sizeof(rpu));
        CHECK(n > 20, "build fits+nonneutral-L2 failed");
        verify_vector("fits-nonneutral-L2", rpu, n, vsvdb_hi, sizeof(vsvdb_hi), false, true);

        n = build_trimmed_rpu(62, 2900, true, 0, 48,
                              1800, 1950, 2250, 1700, rpu, sizeof(rpu));
        CHECK(n > 20, "build fits+nonneutral-L8 failed");
        verify_vector("fits-nonneutral-L8", rpu, n, vsvdb_hi, sizeof(vsvdb_hi), false, true);

        /* (c) Normal roll-off + L2 and L8 trims (tm_lut_i & tm_lut_s parity) */
        n = build_trimmed_rpu(15, 3696, false, 3030, 0,
                              2300, 2128, 2200, 1600, rpu, sizeof(rpu));
        CHECK(n > 20, "build rolloff+L2 failed");
        verify_vector("rolloff-L2", rpu, n, vsvdb, vsvdb_len, false, true);

        n = build_trimmed_rpu(15, 3696, true, 0, 27,
                              1850, 2200, 1750, 2500, rpu, sizeof(rpu));
        CHECK(n > 20, "build rolloff+L8 failed");
        verify_vector("rolloff-L8", rpu, n, vsvdb, vsvdb_len, false, true);

        /* (d) Degenerate range + trim */
        check_tm_lut_parity("degen-src-eq+trim", 3000, 3000, 62, 3696, true, 2400, 2100, 2200, 1800);
        check_tm_lut_parity("degen-src-inv+trim", 3500, 1000, 62, 3696, true, 2400, 2100, 2200, 1800);
        check_tm_lut_parity("degen-tgt-inv+trim", 62, 3079, 3000, 2000, true, 2400, 2100, 2200, 1800);

        /* (e) knee > t_max and s_max <= knee with s_min < t_min (with & without trim) */
        check_tm_lut_parity("knee-gt-tmax-notrim", 2500, 3500, 62, 2000, false, 2048, 2048, 2048, 2048);
        check_tm_lut_parity("knee-gt-tmax-trim",   2500, 3500, 62, 2000, true,  2300, 2100, 2200, 1700);
        check_tm_lut_parity("smax-le-knee-notrim", 10,   2000, 100, 3000, false, 2048, 2048, 2048, 2048);
        check_tm_lut_parity("smax-le-knee-trim",   10,   2000, 100, 3000, true,  1900, 2000, 2100, 2300);

        /* Deterministic pseudo-random differential sweep across 10,000 TM-LUT configs */
        {
            u32 rng = 0x12345678u;
            for (u32 iter = 0; iter < 10000u; iter++) {
                rng = rng * 1664525u + 1013904223u;
                u16 s_min = (u16)((rng >> 16) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                u16 s_max = (u16)((rng >> 16) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                u16 t_min = (u16)((rng >> 16) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                u16 t_max = (u16)((rng >> 16) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                bool has_trim = ((rng >> 31) != 0);
                u16 slope = (u16)((rng >> 16) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                u16 offset = (u16)((rng >> 16) & 0x0fffu);
                u16 power = (u16)((rng >> 4) & 0x0fffu);
                rng = rng * 1664525u + 1013904223u;
                u16 sat = (u16)((rng >> 16) & 0x0fffu);
                check_tm_lut_parity("fuzz-tm", s_min, s_max, t_min, t_max,
                                    has_trim, slope, offset, power, sat);
            }
        }

        /* (f) Oversized ext blocks (-EOVERFLOW in dm_bytes > 512 and core3_md > 509) */
        {
            static struct meson_dovi_rpu_parsed big;
            static struct meson_dovi_comp_cfg cscratch;
            static struct meson_dovi_ctrl_output kout;
            struct meson_dovi_ctrl_input kin;

            memset(&big, 0, sizeof(big));
            big.has_dm = true;
            big.dm.signal_bit_depth = 12;
            big.dm.source_max_pq = 3079;
            /* 10 blocks x (5 + 40) = 450 + 71 = 521 > 512 -> -EOVERFLOW */
            big.dm.num_ext_blocks = 10;
            for (u32 b = 0; b < 10; b++) {
                big.dm.ext_blocks[b].level = 254;
                big.dm.ext_blocks[b].length = 40;
            }
            memset(&kin, 0, sizeof(kin));
            kin.src_format = MESON_DOVI_FMT_DOVI;
            kin.dst_format = MESON_DOVI_FMT_DOVI;
            kin.video_width = 3840;
            kin.video_height = 2160;
            kin.rpu = &big;
            kin.vsvdb = vsvdb;
            kin.vsvdb_len = vsvdb_len;
            CHECK(meson_dovi_control_path(&kin, &cscratch, &kout) == -EOVERFLOW,
                  "dm_bytes > 512 must return -EOVERFLOW");

            /* 71 + 10*(5+39) = 511 -> fits 512 dm_bytes, exceeds 509 Core 3 MD in TV-LED */
            for (u32 b = 0; b < 10; b++)
                big.dm.ext_blocks[b].length = 39;
            CHECK(meson_dovi_control_path(&kin, &cscratch, &kout) == -EOVERFLOW,
                  "core3_md > 509 in TV-LED must return -EOVERFLOW");

            /* Same 511-byte DM in LLDV mode (no Core 3 MD) must succeed */
            kin.dst_format = MESON_DOVI_FMT_DOVI_LL;
            kin.use_ll_flag = true;
            CHECK(meson_dovi_control_path(&kin, &cscratch, &kout) == 0 &&
                  kout.dm_bytes_len == 511u,
                  "511-byte DM in LLDV must succeed");
        }
    }

    /* 2. External real-world RPU vectors passed on CLI */
    int extra_count = 0;
    for (int i = 2; i < argc; i++) {
        FILE *fp = fopen(argv[i], "rb");
        if (!fp) {
            fprintf(stderr, "FAIL: cannot open %s\n", argv[i]);
            return 1;
        }
        size_t n = fread(rpu, 1, sizeof(rpu), fp);
        fclose(fp);
        bool is_fel_candidate = strstr(argv[i], "first-candidate") != NULL;
        verify_vector(argv[i], rpu, n, vsvdb, vsvdb_len,
                      is_fel_candidate, is_fel_candidate);
        extra_count++;
    }

    if (fail_count) {
        fprintf(stderr, "FAILED: %d check(s) failed\n", fail_count);
        return 1;
    }
    printf("PASS: kernel meson_dovi_rpu.c + meson_dovi_ctrl.c verified "
           "(2 built-in + %d external vector(s)%s)\n",
           extra_count,
#ifdef HAVE_REF_ENGINE
           ", bit-exact parity with standalone C11 engine"
#else
           ""
#endif
    );
    return 0;
}
"""


def extract_new_files_from_patch(patch_path: Path, out_dir: Path, names: set[str]) -> None:
    text = patch_path.read_text(encoding="utf-8")
    sections = re.split(r"(?=^diff --git )", text, flags=re.MULTILINE)
    for sec in sections:
        m = re.match(r"^diff --git a/\S+ b/(\S+)", sec)
        if not m:
            continue
        base = Path(m.group(1)).name
        if base not in names:
            continue
        lines = []
        in_hunk = False
        for line in sec.splitlines():
            if line.startswith("@@ "):
                in_hunk = True
                continue
            if not in_hunk:
                continue
            if line.startswith("+"):
                lines.append(line[1:])
            elif line.startswith(" "):
                lines.append(line[1:])
            elif line.startswith("-- "):
                break
        (out_dir / base).write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rpu", action="append", default=[], help="Extra raw RPU .bin file(s)")
    ap.add_argument("--rpu-json", action="append", default=[], help="JSON file(s) with rpu_hex entries")
    ap.add_argument("--skip-ref", action="store_true",
                    help="Allow running without ../dovi-ko-reverse-eng C11 reference parity checks")
    ap.add_argument("--dovi-repo", type=Path, default=DOVI_REPO,
                    help="Path to dovi-ko-reverse-eng checkout for C11 reference parity")
    args = ap.parse_args()
    dovi_repo = args.dovi_repo.resolve()

    p56 = REPO_ROOT / "patches/linux/0056-drm-meson-add-clean-room-Dolby-Vision-RPU-control-pa.patch"
    assert p56.is_file(), f"missing {p56}"

    with tempfile.TemporaryDirectory(prefix="meson-dovi-test-") as td:
        tmp = Path(td)
        shim_dir = tmp / "shim"
        for rel, content in SHIM_HEADERS.items():
            dst = shim_dir / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_text(content, encoding="utf-8")

        src_dir = tmp / "src"
        src_dir.mkdir()
        extract_new_files_from_patch(
            p56, src_dir, {"meson_dovi.h", "meson_dovi_rpu.c", "meson_dovi_ctrl.c"}
        )

        harness = tmp / "harness.c"
        harness.write_text(HARNESS_C, encoding="utf-8")

        vec_files: list[Path] = []
        fel_candidate = (
            dovi_repo
            / "artifacts/dovi-ko-reverse-eng-fmw/oracle/derivatives/resume-20261014/first-candidate.bin"
        )
        if not fel_candidate.is_file():
            fel_candidate = (
                DOVI_REPO
                / "artifacts/dovi-ko-reverse-eng-fmw/oracle/derivatives/resume-20261014/first-candidate.bin"
            )
        if fel_candidate.is_file():
            vec_files.append(fel_candidate)

        for rpu_path in args.rpu:
            vec_files.append(Path(rpu_path))

        for jpath in args.rpu_json:
            data = json.loads(Path(jpath).read_text(encoding="utf-8"))
            items = data.items() if isinstance(data, dict) else enumerate(data)
            for idx, val in items:
                if not isinstance(val, dict):
                    continue
                hex_list = []
                if val.get("rpu_hex"):
                    hex_list.append(val["rpu_hex"])
                elif isinstance(val.get("rpus"), list):
                    hex_list.extend(h for h in val["rpus"] if isinstance(h, str))
                for sub_i, hex_str in enumerate(hex_list):
                    vp = tmp / f"studio_{idx}_{sub_i}.bin"
                    vp.write_bytes(bytes.fromhex(hex_str))
                    vec_files.append(vp)

        exe = tmp / "meson_dovi_test"
        cmd = [
            os.environ.get("CC", "cc"),
            "-std=c11",
            "-O2",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-fsanitize=undefined",
            "-fno-sanitize-recover=all",
            f"-I{shim_dir}",
            f"-I{src_dir}",
            str(src_dir / "meson_dovi_rpu.c"),
            str(src_dir / "meson_dovi_ctrl.c"),
            str(harness),
        ]

        have_ref = (dovi_repo / "src/dovi_rpu.c").is_file() and (
            dovi_repo / "src/dovi_ctrl.c"
        ).is_file()
        if not have_ref and not args.skip_ref:
            print(
                f"ERROR: C11 reference engine not found under {dovi_repo / 'src'} "
                "(pass --skip-ref to skip parity checks)",
                file=sys.stderr,
            )
            return 1
        if have_ref and not args.skip_ref:
            cmd.extend(
                [
                    "-DHAVE_REF_ENGINE",
                    f"-I{dovi_repo / 'include'}",
                    str(dovi_repo / "src/dovi_rpu.c"),
                    str(dovi_repo / "src/dovi_ctrl.c"),
                ]
            )

        cmd.extend(["-o", str(exe)])
        subprocess.run(cmd, check=True)

        run_cmd = [str(exe), LG_OLED_VSVDB_HEX] + [str(v) for v in vec_files]
        return subprocess.run(run_cmd, check=False).returncode


if __name__ == "__main__":
    sys.exit(main())
