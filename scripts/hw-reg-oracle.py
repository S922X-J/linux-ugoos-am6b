#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Read-only AM6B+ (Amlogic S922X-J / G12B) hardware register oracle.

Captures VPU/VPP/Core 1A/2A/3, Synopsys dw-hdmi (8-bit DWC), HDMI TOP, and
HHI PLL/PHY registers over SSH using a strictly O_RDONLY /dev/mem helper
(/tmp/rdreg), diffs candidate snapshots against CoreELEC golden snapshots,
and verifies meson_dovi.h VCBUS register offsets against vendor headers.
"""

import argparse
import json
import os
import re
import shlex
import subprocess
import sys
import time
from pathlib import Path

VCBUS_BASE = 0xFF900000
HDMITX_DWC_BASE = 0xFF600000
HDMITX_TOP_BASE = 0xFF608000
HHI_BASE = 0xFF63C000

# Named VCBUS registers (32-bit word offset -> physical VCBUS_BASE + off*4)
VCBUS_REGS = [
    ("VIU_MISC_CTRL0", 0x1A06),
    ("VIU_MISC_CTRL1", 0x1A07),
    ("VD1_AFBCD0_MISC_CTRL", 0x1A0A),
    ("VD2_AFBCD1_MISC_CTRL", 0x1A0B),
    ("DOLBY_PATH_CTRL", 0x1A0C),
    ("OSD_PATH_MISC_CTRL", 0x1A0E),
    ("MALI_AFBCD_TOP_CTRL", 0x1A0F),
    ("VIU_OSD1_CTRL_STAT", 0x1A10),
    ("VIU_OSD1_BLK0_CFG_W0", 0x1A1B),
    ("VIU_OSD1_CTRL_STAT2", 0x1A2D),
    ("VIU_OSD1_MALI_UNPACK_CTRL", 0x1A2F),
    ("VIU_OSD1_EOTF_CTL", 0x1AD4),
    ("VIU_OSD1_OETF_CTL", 0x1ADC),
    ("VENC_DVI_SETTING", 0x1B62),
    ("ENCP_VIDEO_EN", 0x1B80),
    ("ENCP_VIDEO_MODE", 0x1B8D),
    ("ENCP_VIDEO_MODE_ADV", 0x1B8E),
    ("ENCP_VIDEO_YC_DLY", 0x1B96),
    ("ENCP_VIDEO_RGBIN_CTRL", 0x1BBD),
    ("VENC_DVI_SETTING_MORE", 0x1C51),
    ("VPP_DUMMY_DATA", 0x1D00),
    ("VPP_LINE_IN_LENGTH", 0x1D01),
    ("VPP_PIC_IN_HEIGHT", 0x1D02),
    ("VPP_SC_MISC", 0x1D19),
    ("VPP_POSTBLEND_H_SIZE", 0x1D21),
    ("VPP_MISC", 0x1D26),
    ("VPP_OFIFO_SIZE", 0x1D27),
    ("VPP_VADJ_CTRL", 0x1D40),
    ("VPP_VADJ_CTRL_1D44", 0x1D44),
    ("VPP_MATRIX_CTRL", 0x1D5F),
    ("VPP_MATRIX_COEF00_01", 0x1D60),
    ("VPP_MATRIX_COEF02_10", 0x1D61),
    ("VPP_MATRIX_COEF11_12", 0x1D62),
    ("VPP_MATRIX_COEF20_21", 0x1D63),
    ("VPP_MATRIX_COEF22", 0x1D64),
    ("VPP_MATRIX_OFFSET0_1", 0x1D65),
    ("VPP_MATRIX_OFFSET2", 0x1D66),
    ("VPP_MATRIX_PRE_OFFSET0_1", 0x1D67),
    ("VPP_MATRIX_PRE_OFFSET2", 0x1D68),
    ("VPP_DUMMY_DATA1", 0x1D69),
    ("VPP_GAINOFF_CTRL0", 0x1D6A),
    ("VPP_GCLK_CTRL0", 0x1D72),
    ("VPP_GCLK_CTRL1", 0x1D73),
    ("VPP_MISC1", 0x1D76),
    ("VPP_DOLBY_CTRL", 0x1D93),
    ("VPP_VLTI_CTRL", 0x1D99),
    ("VPP_HLTI_CTRL", 0x1D9A),
    ("VPP_VE_ENABLE_CTRL", 0x1DA1),
    ("VPP_OUT_H_V_SIZE", 0x1DA5),
    ("VPP_XVYCC_MISC", 0x1DCF),
    ("VPP_CLIP_MISC0", 0x1DD9),
    ("VPP_CLIP_MISC1", 0x1DDA),
    ("VPP_MATRIX_COEF13_14", 0x1DDB),
    ("VPP_MATRIX_COEF15_25", 0x1DDC),
    ("VPP_MATRIX_COEF23_24", 0x1DDD),
    ("VPP_MATRIX_CLIP", 0x1DDE),
    ("VD1_BLEND_SRC_CTRL", 0x1DFB),
    ("VD2_BLEND_SRC_CTRL", 0x1DFC),
    ("OSD1_BLEND_SRC_CTRL", 0x1DFD),
    ("VPU_VIU_VENC_MUX_CTRL", 0x271A),
    ("VPU_HDMI_SETTING", 0x271B),
    ("VPU_HDMI_DATA_OVR", 0x2727),
    ("VPU_HDMI_FMT_CTRL", 0x2743),
    ("VPU_HDMI_DITH_CNTL", 0x27FC),
    ("G12_VD1_IF0_GEN_REG", 0x3200),
    ("G12_VD1_IF0_GEN_REG3", 0x3216),
    ("G12_VIU_VD1_FMT_CTRL", 0x3218),
    ("G12_VIU_VD1_FMT_W", 0x3219),
    ("G12_VD1_IF0_GEN_REG2", 0x321D),
    ("G12_VD2_IF0_GEN_REG", 0x3220),
    ("G12_VD2_IF0_GEN_REG3", 0x3236),
    ("G12_VIU_VD2_FMT_CTRL", 0x3238),
    ("G12_VIU_VD2_FMT_W", 0x3239),
    ("G12_VD2_IF0_GEN_REG2", 0x323D),
    ("VPP_VADJ1_MISC", 0x3280),
    ("VPP_VADJ1_3289", 0x3289),
    ("VPP_VADJ2_MISC", 0x32A0),
    ("VPP_VADJ2_32A9", 0x32A9),
    ("VPP_POST_MATRIX_EN_CTRL", 0x32BD),
    ("VD1_HDR2_CTRL", 0x3800),
    ("VD1_HDR2_MATRIXI_EN_CTRL", 0x383B),
    ("VD1_HDR2_MATRIXO_EN_CTRL", 0x383C),
    ("VD2_HDR2_CTRL", 0x3850),
    ("VD2_HDR2_MATRIXI_EN_CTRL", 0x388B),
    ("VD2_HDR2_MATRIXO_EN_CTRL", 0x388C),
    ("OSD1_HDR2_CTRL", 0x38A0),
    ("OSD1_HDR2_MATRIXI_EN_CTRL", 0x38DB),
    ("OSD1_HDR2_MATRIXO_EN_CTRL", 0x38DC),
    ("VPP_POST_BLEND_BLEND_DUMMY_DATA", 0x3968),
    ("VPP_POST_BLEND_DUMMY_ALPHA", 0x3969),
    ("VPP_POST2_MATRIX_EN_CTRL", 0x39AD),
    ("VIU_OSD_BLEND_CTRL", 0x39B0),
    ("VIU_OSD_BLEND_DUMMY_DATA0", 0x39B9),
    ("VIU_OSD_BLEND_CTRL1", 0x39C0),
    ("VPP_WRAP_OSD1_MATRIX_EN_CTRL", 0x3D6D),
    ("SRSHARP0_ENABLE", 0x3E27),
    ("SRSHARP1_ENABLE", 0x3F27),
    # Core 1A controls & status/CRC
    ("CORE1A_REG1_CTRL", 0x3301),
    ("CORE1A_REG2", 0x3302),
    ("CORE1A_REG4", 0x3304),
    ("CORE1A_REG_33E7", 0x33E7),
    ("CORE1A_CRC_33EA", 0x33EA),
    ("CORE1A_CRC_33EB", 0x33EB),
    ("CORE1A_CRC_33EF", 0x33EF),
    ("CORE1A_CLKGATE_CTRL", 0x33F2),
    ("CORE1A_SWAP_CTRL0", 0x33F3),
    ("CORE1A_SWAP_CTRL1", 0x33F4),
    ("CORE1A_SWAP_CTRL2", 0x33F5),
    ("CORE1A_SWAP_CTRL3", 0x33F6),
    ("CORE1A_SWAP_CTRL4", 0x33F7),
    ("CORE1A_SWAP_CTRL5", 0x33F8),
    ("CORE1A_DMA_CTRL", 0x33F9),
    ("CORE1A_DMA_STATUS", 0x33FA),
    ("CORE1A_STATUS0", 0x33FB),
    ("CORE1A_STATUS1", 0x33FC),
    ("CORE1A_STATUS2", 0x33FD),
    ("CORE1A_STATUS3", 0x33FE),
    # Core 2A controls & status
    ("CORE2A_REG1_CTRL", 0x3401),
    ("CORE2A_REG2", 0x3402),
    ("CORE2A_CLKGATE_CTRL", 0x3432),
    ("CORE2A_SWAP_CTRL0", 0x3433),
    ("CORE2A_SWAP_CTRL1", 0x3434),
    ("CORE2A_SWAP_CTRL2", 0x3435),
    ("CORE2A_SWAP_CTRL3", 0x3436),
    ("CORE2A_SWAP_CTRL4", 0x3437),
    ("CORE2A_SWAP_CTRL5", 0x3438),
    ("CORE2A_DMA_CTRL", 0x3439),
    ("CORE2A_DMA_STATUS", 0x343A),
    ("CORE2A_STATUS0", 0x343B),
    ("CORE2A_STATUS1", 0x343C),
    ("CORE2A_STATUS2", 0x343D),
    ("CORE2A_STATUS3", 0x343E),
    # Core 3 controls & CRC
    ("CORE3_REG1_OPMODE", 0x3601),
    ("CORE3_REG2", 0x3602),
    ("CORE3_REG4", 0x3604),
    ("CORE3_REG5", 0x3605),
    ("CORE3_CLKGATE_CTRL", 0x36F0),
    ("CORE3_SWAP_CTRL0", 0x36F1),
    ("CORE3_SWAP_CTRL1", 0x36F2),
    ("CORE3_SWAP_CTRL2", 0x36F3),
    ("CORE3_SWAP_CTRL3", 0x36F4),
    ("CORE3_SWAP_CTRL4", 0x36F5),
    ("CORE3_SWAP_CTRL5", 0x36F6),
    ("CORE3_SWAP_CTRL6", 0x36F7),
    ("CORE3_DIAG_CTRL", 0x36F8),
    ("CORE3_STATUS_36F9", 0x36F9),
    ("CORE3_STATUS_36FA", 0x36FA),
    ("CORE3_CRC_CTRL", 0x36FB),
    ("CORE3_IN_CSC_CRC", 0x36FC),
    ("CORE3_OUT_CSC_CRC", 0x36FD),
]

# AFBC0 (VD1: 0x1AE0..0x1AF1) and AFBC1 (VD2: 0x3180..0x3191)
for _i in range(0x12):
    VCBUS_REGS.append((f"AFBC0_REG_{_i:02X}", 0x1AE0 + _i))
for _i in range(0x12):
    VCBUS_REGS.append((f"AFBC1_REG_{_i:02X}", 0x3180 + _i))

# Core 1A dm_reg1[0..26], comp_reg[0..172], Core 2A dm_reg2[0..23], Core 3 dm_reg3[0..25], md_reg3[0..128]
for _i in range(27):
    VCBUS_REGS.append((f"CORE1A_DM_REG1_{_i:02d}", 0x3306 + _i))
for _i in range(173):
    VCBUS_REGS.append((f"CORE1A_COMP_REG_{_i:03d}", 0x3332 + _i))
for _i in range(24):
    VCBUS_REGS.append((f"CORE2A_DM_REG2_{_i:02d}", 0x3406 + _i))
for _i in range(26):
    VCBUS_REGS.append((f"CORE3_DM_REG3_{_i:02d}", 0x3606 + _i))
for _i in range(129):
    VCBUS_REGS.append((f"CORE3_MD_REG3_{_i:03d}", 0x3624 + _i))

# Safe non-secure HDMI TX TOP registers (32-bit word offset -> HDMITX_TOP_BASE + off*4)
# Excludes secure-world HDCP registers (0x010..0x01C, 0x01F, 0x02A).
HDMITX_TOP_REGS = [
    ("HDMITX_TOP_SW_RESET", 0x000),
    ("HDMITX_TOP_CLK_CNTL", 0x001),
    ("HDMITX_TOP_BIST_CNTL", 0x006),
    ("HDMITX_TOP_TMDS_CLK_PTTN_01", 0x00A),
    ("HDMITX_TOP_TMDS_CLK_PTTN_23", 0x00B),
    ("HDMITX_TOP_TMDS_CLK_PTTN_CNTL", 0x00C),
    ("HDMITX_TOP_STAT0", 0x00E),
    ("HDMITX_TOP_DISABLE_NULL", 0x030),
    ("HDMITX_TOP_MISC_CNTL", 0x032),
]

# HHI VPU SRAM power, VPU clocks, and HDMI clocks / PLL / PHY (32-bit byte offset from HHI_BASE)
HHI_REGS = [
    ("HHI_VPU_MEM_PD_REG0", 0x104),
    ("HHI_VPU_MEM_PD_REG1", 0x108),
    ("HHI_VPU_MEM_PD_REG2", 0x134),
    ("HHI_VPU_CLK_CNTL", 0x1BC),
    ("HHI_HDMI_CLK_CNTL", 0x1CC),
    ("HHI_VPU_CLKB_CNTL", 0x20C),
    ("HHI_HDMI_PLL_CNTL0", 0x320),
    ("HHI_HDMI_PLL_CNTL1", 0x324),
    ("HHI_HDMI_PLL_CNTL2", 0x328),
    ("HHI_HDMI_PLL_CNTL3", 0x32C),
    ("HHI_HDMI_PLL_CNTL4", 0x330),
    ("HHI_HDMI_PLL_CNTL5", 0x334),
    ("HHI_HDMI_PLL_CNTL6", 0x338),
    ("HHI_HDMI_PHY_CNTL0", 0x3A0),
    ("HHI_HDMI_PHY_CNTL1", 0x3A4),
    ("HHI_HDMI_PHY_CNTL2", 0x3A8),
    ("HHI_HDMI_PHY_CNTL3", 0x3AC),
    ("HHI_HDMI_PHY_CNTL4", 0x3B0),
    ("HHI_HDMI_PHY_CNTL5", 0x3B4),
]

# Synopsys dw-hdmi DWC registers (8-bit direct byte offset from HDMITX_DWC_BASE)
DWC_REGS = [
    ("TX_INVID0", 0x0200),
    ("TX_INSTUFFING", 0x0201),
    ("VP_STATUS", 0x0800),
    ("VP_PR_CD", 0x0801),
    ("VP_STUFF", 0x0802),
    ("VP_REMAP", 0x0803),
    ("VP_CONF", 0x0804),
    ("FC_INVIDCONF", 0x1000),
    ("FC_INHACTV0", 0x1001),
    ("FC_INHACTV1", 0x1002),
    ("FC_AVICONF3", 0x1017),
    ("FC_GCP", 0x1018),
    ("FC_AVICONF0", 0x1019),
    ("FC_AVICONF1", 0x101A),
    ("FC_AVICONF2", 0x101B),
    ("FC_AVIVID", 0x101C),
    ("FC_VSDIEEEID0", 0x1029),
    ("FC_VSDSIZE", 0x102A),
    ("FC_VSDIEEEID1", 0x1030),
    ("FC_VSDIEEEID2", 0x1031),
    ("FC_DATAUTO0", 0x10B3),
    ("FC_DATAUTO1", 0x10B4),
    ("FC_DATAUTO2", 0x10B5),
    ("FC_DATAUTO3", 0x10B7),
    ("FC_PRCONF", 0x10E0),
    ("FC_SCRAMBLER_CTRL", 0x10E1),
    ("FC_PACKET_TX_EN", 0x10E3),
    ("FC_DRM_UP", 0x1167),
    ("FC_DRM_HB0", 0x1168),
    ("FC_DRM_HB1", 0x1169),
    ("MC_CLKDIS", 0x4001),
    ("MC_SWRSTZ", 0x4002),
    ("MC_OPCTRL", 0x4003),
    ("MC_FLOWCTRL", 0x4004),
    ("MC_PHYRSTZ", 0x4005),
    ("MC_LOCKONCLOCK", 0x4006),
    ("CSC_CFG", 0x4100),
    ("CSC_SCALE", 0x4101),
    ("A_VIDPOLCFG", 0x5009),
]
for _i in range(24):
    DWC_REGS.append((f"FC_VSDPAYLOAD{_i}", 0x1032 + _i))
for _i in range(26):
    DWC_REGS.append((f"FC_DRM_PB{_i}", 0x116A + _i))

# Default noise/benign registers ignored during strict pass/fail diff
DEFAULT_IGNORE_PREFIXES = (
    "HHI_HDMI_PLL_CNTL",  # PLL lock/frac details differ by fractional rate (59.94 vs 60)
    "HHI_HDMI_PHY_CNTL",  # PHY tuning varies by cable/rate
    "FC_DRM_PB",          # Only relevant in HDR10 (checked explicitly when PACKET_TX_EN[7]=1)
    "CORE3_MD_REG3_",     # Diffed separately when CORE3_REG1_OPMODE in (1, 5)
)


def ssh_run(
    host: str,
    cmd: str,
    known_hosts: str | None = None,
    stdin_data: str | None = None,
    timeout: int = 20,
) -> str:
    argv = ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10"]
    if known_hosts:
        argv += ["-o", "StrictHostKeyChecking=no", "-o", f"UserKnownHostsFile={known_hosts}"]
    argv += [host, cmd]
    res = subprocess.run(
        argv,
        input=stdin_data,
        check=True,
        text=True,
        capture_output=True,
        timeout=timeout,
    )
    return res.stdout


def kodi_rpc(host: str, known_hosts: str | None, payload: dict) -> str:
    body = json.dumps(payload)
    return ssh_run(
        host,
        "curl -s --max-time 10 -X POST -H Content-Type:application/json --data-binary @- http://127.0.0.1:8080/jsonrpc",
        known_hosts=known_hosts,
        stdin_data=body,
        timeout=20,
    )


def parse_rdreg_output(text: str) -> dict[int, int]:
    vals: dict[int, int] = {}
    for line in text.splitlines():
        m = re.match(r"^\s*(0x[0-9a-fA-F]+)\s*=\s*(0x[0-9a-fA-F]+)\s*$", line)
        if m:
            vals[int(m.group(1), 16)] = int(m.group(2), 16)
    return vals


def cmd_capture(args: argparse.Namespace) -> int:
    rdreg = args.rdreg
    kh = args.known_hosts
    addrs_32 = (
        [VCBUS_BASE + off * 4 for _, off in VCBUS_REGS]
        + [HDMITX_TOP_BASE + off * 4 for _, off in HDMITX_TOP_REGS]
        + [HHI_BASE + off for _, off in HHI_REGS]
    )
    addrs_8 = [HDMITX_DWC_BASE + off for _, off in DWC_REGS]

    # Chunk 32-bit reads in batches of 128 to stay well below any shell/rdreg limits
    vals_32: dict[int, int] = {}
    for i in range(0, len(addrs_32), 128):
        chunk = addrs_32[i : i + 128]
        cmd_32 = f"{rdreg} l " + " ".join(f"0x{a:08x}" for a in chunk)
        vals_32.update(parse_rdreg_output(ssh_run(args.host, cmd_32, kh)))

    cmd_8 = f"{rdreg} b " + " ".join(f"0x{a:08x}" for a in addrs_8)
    meta_cmd = (
        "uname -a; "
        "cat /sys/class/amhdmitx/amhdmitx0/config 2>/dev/null || true; "
        "echo '---DV_CLASS---'; "
        "for f in dv_mode src_format support_info ko_info cur_crc; do "
        "  [ -r /sys/class/amdolby_vision/$f ] && { echo \"[$f]\"; cat /sys/class/amdolby_vision/$f; }; "
        "done; "
        "echo '---DV_PARAMS---'; "
        "for p in dolby_vision_enable dolby_vision_mode dolby_vision_policy dolby_vision_ll_policy dolby_vision_flags; do "
        "  for d in /sys/module/amdolby_vision/parameters /sys/module/am_vecm/parameters /sys/module/aml_media/parameters; do "
        "    [ -r $d/$p ] && echo \"$p=$(cat $d/$p)\"; "
        "  done; "
        "done; true"
    )

    out_8 = ssh_run(args.host, cmd_8, kh)
    meta_txt = ssh_run(args.host, meta_cmd, kh)

    vals_8 = parse_rdreg_output(out_8)

    regs: dict[str, str] = {}
    for name, off in VCBUS_REGS:
        addr = VCBUS_BASE + off * 4
        if addr in vals_32:
            regs[name] = f"0x{vals_32[addr]:08x}"
    for name, off in HDMITX_TOP_REGS:
        addr = HDMITX_TOP_BASE + off * 4
        if addr in vals_32:
            regs[name] = f"0x{vals_32[addr]:08x}"
    for name, off in HHI_REGS:
        addr = HHI_BASE + off
        if addr in vals_32:
            regs[name] = f"0x{vals_32[addr]:08x}"
    for name, off in DWC_REGS:
        addr = HDMITX_DWC_BASE + off
        if addr in vals_8:
            regs[name] = f"0x{vals_8[addr]:02x}"

    snap = {
        "label": args.label,
        "host": args.host,
        "captured_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "meta": meta_txt,
        "registers": regs,
    }
    out_path = Path(args.output)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(snap, indent=2) + "\n")
    print(f"Captured {len(regs)} registers -> {out_path}")
    return 0


DEFAULT_COREELEC_MODES = [
    (
        "coreelec-golden-tv-led",
        "tv-led",
        0,
        True,
        "/storage/knuth/qbittorrent/downloads/Swan.Song.2021.2160p.ATVP.WEB-DL.DDP5.1.Atmos.DV.HDR.H.265-FLUX.mkv",
    ),
    (
        "coreelec-golden-tv-led-fel",
        "tv-led-fel",
        0,
        True,
        "/storage/knuth/qbittorrent/downloads/Mission.Impossible.1996.UHD.BluRay.2160p.TrueHD.5.1.DV.HEVC.REMUX-FraMeSToR.mkv",
    ),
    (
        "coreelec-golden-lldv-yuv422",
        "lldv-yuv422",
        1,
        True,
        "/storage/knuth/qbittorrent/downloads/Swan.Song.2021.2160p.ATVP.WEB-DL.DDP5.1.Atmos.DV.HDR.H.265-FLUX.mkv",
    ),
    (
        "coreelec-golden-hdr10",
        "hdr10",
        0,
        False,
        "/storage/knuth/qbittorrent/downloads/The.Book.of.Boba.Fett.S01.2160p.WEB-DL.DDP5.1.Atmos.HDR.H.265-NOSiViD/The.Book.of.Boba.Fett.S01E01.Chapter.1.2160p.WEB-DL.DDP5.1.Atmos.HDR.H.265-NOSiViD.mkv",
    ),
]


def _state_matches_mode(stem: str, state_txt: str) -> bool:
    dv_active = "current dv_mode = off" not in state_txt and "current dv_mode =" in state_txt
    vd1_active = bool(re.search(r"vd1\(inst\d+\):\s*(?!NONE\b)\S+", state_txt))
    if stem in ("tv-led", "tv-led-fel"):
        return dv_active and vd1_active and ("IPT_TUNNEL" in state_txt or "DV-Std" in state_txt)
    if stem == "lldv-yuv422":
        ll_signal = (
            "DV-LL" in state_txt
            or "Lowlatency" in state_txt
            or ("YUV422" in state_txt and "IPT_TUNNEL" not in state_txt)
        )
        return dv_active and vd1_active and ll_signal
    if stem == "hdr10":
        eotf_line = "\n".join(
            ln for ln in state_txt.splitlines() if ln.strip().startswith("EOTF:")
        )
        hdr_signal = (
            ("HDR" in eotf_line or "2084" in eotf_line or "PQ" in eotf_line)
            and "DV-" not in eotf_line
            and "DolbyVision" not in eotf_line
        )
        return hdr_signal and "current dv_mode = off" in state_txt
    return vd1_active


def cmd_capture_coreelec_modes(args: argparse.Namespace) -> int:
    host = args.host
    kh = args.known_hosts
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    modes = DEFAULT_COREELEC_MODES
    if args.only:
        wanted = {s.strip() for s in args.only.split(",") if s.strip()}
        modes = [m for m in DEFAULT_COREELEC_MODES if m[1] in wanted]
        if not modes:
            raise ValueError(f"No modes matched --only={args.only!r}")

    orig_ll = ssh_run(
        host, "cat /sys/module/aml_media/parameters/dolby_vision_ll_policy", kh
    ).strip()
    orig_led = 0
    try:
        led_resp = json.loads(
            kodi_rpc(
                host,
                kh,
                {
                    "jsonrpc": "2.0",
                    "method": "Settings.GetSettingValue",
                    "params": {"setting": "coreelec.amlogic.dolbyvisionled"},
                    "id": 2,
                },
            )
        )
        if "result" in led_resp and "value" in led_resp["result"]:
            orig_led = led_resp["result"]["value"]
    except Exception as exc:
        print(f"Warning: could not read coreelec.amlogic.dolbyvisionled ({exc}); assuming 0", flush=True)

    kodi_rpc(
        host,
        kh,
        {"jsonrpc": "2.0", "method": "Application.SetMute", "params": {"mute": True}, "id": 1},
    )

    try:
        for label, stem, ll_pol, dump_dv, fpath in modes:
            print(f"=== Capturing {label} (ll_policy={ll_pol}) ===", flush=True)
            sym_dir = f"/tmp/oracle-clips/{stem}"
            sym_path = f"{sym_dir}/{stem}.mkv"
            ssh_run(
                host,
                f"mkdir -p {shlex.quote(sym_dir)} && ln -sf {shlex.quote(fpath)} {shlex.quote(sym_path)}",
                kh,
            )
            if ll_pol != 0:
                kodi_rpc(
                    host,
                    kh,
                    {
                        "jsonrpc": "2.0",
                        "method": "Settings.SetSettingValue",
                        "params": {"setting": "coreelec.amlogic.dolbyvisionled", "value": 1},
                        "id": 3,
                    },
                )
            else:
                kodi_rpc(
                    host,
                    kh,
                    {
                        "jsonrpc": "2.0",
                        "method": "Settings.SetSettingValue",
                        "params": {"setting": "coreelec.amlogic.dolbyvisionled", "value": orig_led},
                        "id": 3,
                    },
                )
            ssh_run(
                host,
                f"echo {ll_pol} > /sys/module/aml_media/parameters/dolby_vision_ll_policy",
                kh,
            )
            resp = kodi_rpc(
                host,
                kh,
                {
                    "jsonrpc": "2.0",
                    "method": "Player.Open",
                    "params": {"item": {"file": sym_path}},
                    "id": 10,
                },
            )
            print(f"  open ({sym_path}): {resp.strip()}", flush=True)

            # Poll up to 15s (every 1s) until the expected active playback mode locks
            st = ""
            locked = False
            for attempt in range(1, 16):
                time.sleep(1.0)
                st = ssh_run(
                    host,
                    "cat /sys/class/amdolby_vision/dv_mode | tail -n 1; "
                    "cat /sys/class/amdolby_vision/src_format; "
                    "cat /sys/class/amhdmitx/amhdmitx0/config",
                    kh,
                )
                if _state_matches_mode(stem, st):
                    print(f"  locked after {attempt}s", flush=True)
                    locked = True
                    break

            if not locked:
                print(f"ERROR: {label} did not reach expected state within 15s!", file=sys.stderr)
                print("--- Last observed state ---", file=sys.stderr)
                print(st.strip(), file=sys.stderr)
                try:
                    klog = ssh_run(host, "tail -n 30 /storage/.kodi/temp/kodi.log 2>/dev/null || true", kh)
                    print("--- kodi.log tail ---", file=sys.stderr)
                    print(klog.strip(), file=sys.stderr)
                except Exception as exc:
                    print(f"(failed to read kodi.log: {exc})", file=sys.stderr)
                raise RuntimeError(f"{label} failed to lock expected mode; refusing to overwrite golden snapshot")

            # Seek past intro to 00:02:00 for representative active frames and re-verify lock
            try:
                kodi_rpc(
                    host,
                    kh,
                    {
                        "jsonrpc": "2.0",
                        "method": "Player.Seek",
                        "params": {
                            "playerid": 1,
                            "value": {"time": {"hours": 0, "minutes": 2, "seconds": 0, "milliseconds": 0}},
                        },
                        "id": 11,
                    },
                )
                time.sleep(2.0)
            except Exception as exc:
                print(f"  seek warning (continuing with locked stream): {exc}", flush=True)

            st = ssh_run(
                host,
                "cat /sys/class/amdolby_vision/dv_mode | tail -n 1; "
                "cat /sys/class/amdolby_vision/src_format; "
                "cat /sys/class/amhdmitx/amhdmitx0/config",
                kh,
            )
            for ln in st.strip().splitlines():
                print(f"  state: {ln}", flush=True)
            if not _state_matches_mode(stem, st):
                raise RuntimeError(f"{label} lost expected playback state after seek:\n{st}")

            cap_args = argparse.Namespace(
                host=host,
                rdreg=args.rdreg,
                known_hosts=kh,
                label=label,
                output=str(out_dir / f"{stem}.json"),
            )
            cmd_capture(cap_args)

            if dump_dv:
                ssh_run(host, "dmesg -c >/dev/null; echo 0x70 > /sys/class/amdolby_vision/dv_mode", kh)
                time.sleep(0.6)
                dv_log = ssh_run(host, "dmesg", kh)
                dump_path = out_dir / f"{stem}-dv-dump.txt"
                dump_path.write_text(dv_log)
                print(f"  dv_dump: {len(dv_log.splitlines())} lines -> {dump_path}", flush=True)

            kodi_rpc(
                host,
                kh,
                {"jsonrpc": "2.0", "method": "Player.Stop", "params": {"playerid": 1}, "id": 12},
            )
            time.sleep(2.5)
            if ll_pol != 0:
                kodi_rpc(
                    host,
                    kh,
                    {
                        "jsonrpc": "2.0",
                        "method": "Settings.SetSettingValue",
                        "params": {"setting": "coreelec.amlogic.dolbyvisionled", "value": orig_led},
                        "id": 13,
                    },
                )
                ssh_run(
                    host,
                    f"echo {orig_ll} > /sys/module/aml_media/parameters/dolby_vision_ll_policy",
                    kh,
                )
    finally:
        for desc, fn in [
            (
                "restore coreelec.amlogic.dolbyvisionled",
                lambda: kodi_rpc(
                    host,
                    kh,
                    {
                        "jsonrpc": "2.0",
                        "method": "Settings.SetSettingValue",
                        "params": {"setting": "coreelec.amlogic.dolbyvisionled", "value": orig_led},
                        "id": 97,
                    },
                ),
            ),
            ("restore ll_policy", lambda: ssh_run(host, f"echo {orig_ll} > /sys/module/aml_media/parameters/dolby_vision_ll_policy", kh)),
            ("stop player", lambda: kodi_rpc(host, kh, {"jsonrpc": "2.0", "method": "Player.Stop", "params": {"playerid": 1}, "id": 98})),
            ("unmute Kodi", lambda: kodi_rpc(host, kh, {"jsonrpc": "2.0", "method": "Application.SetMute", "params": {"mute": False}, "id": 99})),
            ("cleanup /tmp/oracle-clips", lambda: ssh_run(host, "rm -rf /tmp/oracle-clips", kh)),
        ]:
            try:
                fn()
            except Exception as exc:
                print(f"Cleanup warning ({desc}): {exc}", file=sys.stderr)
        print(
            f"Cleanup complete (dolbyvisionled={orig_led}, ll_policy={orig_ll}, player stopped, Kodi unmuted, /tmp/oracle-clips removed).",
            flush=True,
        )
    return 0


def decode_key_fields(regs: dict[str, str]) -> list[str]:
    def rv(k: str) -> int:
        return int(regs.get(k, "0x0"), 16)

    lines = []
    avi0 = rv("FC_AVICONF0")
    avi1 = rv("FC_AVICONF1")
    avi2 = rv("FC_AVICONF2")
    avi3 = rv("FC_AVICONF3")
    cs_map = {0: "RGB", 1: "YUV422", 2: "YUV444", 3: "YUV420"}
    lines.append(
        f"HDMI AVI: cs={cs_map.get(avi0 & 3, '?')} vic={rv('FC_AVIVID')} "
        f"col={(avi1 >> 6) & 3} ext_col={(avi2 >> 4) & 7} "
        f"rgb_q={(avi2 >> 2) & 3} ycc_q={(avi3 >> 2) & 3}"
    )
    lines.append(
        f"HDMI VSD: oui={rv('FC_VSDIEEEID0'):02x}{rv('FC_VSDIEEEID1'):02x}{rv('FC_VSDIEEEID2'):02x} "
        f"size=0x{rv('FC_VSDSIZE'):02x} PB4..6={rv('FC_VSDPAYLOAD0'):02x} {rv('FC_VSDPAYLOAD1'):02x} {rv('FC_VSDPAYLOAD2'):02x} "
        f"DATAUTO0..2={rv('FC_DATAUTO0'):02x} {rv('FC_DATAUTO1'):02x} {rv('FC_DATAUTO2'):02x} TX_EN=0x{rv('FC_PACKET_TX_EN'):02x}"
    )
    lines.append(
        f"HDMI TX/VP/MC: INVID0=0x{rv('TX_INVID0'):02x} VP_PR_CD=0x{rv('VP_PR_CD'):02x} "
        f"VP_REMAP=0x{rv('VP_REMAP'):02x} VP_CONF=0x{rv('VP_CONF'):02x} "
        f"MC_CLKDIS=0x{rv('MC_CLKDIS'):02x} MC_FLOWCTRL=0x{rv('MC_FLOWCTRL'):02x}"
    )
    lines.append(
        f"VPU/VPP: PATH=0x{rv('DOLBY_PATH_CTRL'):x} DOLBY_CTRL=0x{rv('VPP_DOLBY_CTRL'):x} "
        f"MTX_CTRL=0x{rv('VPP_MATRIX_CTRL'):x} HDMI_SET=0x{rv('VPU_HDMI_SETTING'):x} "
        f"FMT=0x{rv('VPU_HDMI_FMT_CTRL'):x} DITH=0x{rv('VPU_HDMI_DITH_CNTL'):x}"
    )
    lines.append(
        f"CORES: C1A(ctrl=0x{rv('CORE1A_REG1_CTRL'):x} swap0=0x{rv('CORE1A_SWAP_CTRL0'):x}) "
        f"C2A(swap0=0x{rv('CORE2A_SWAP_CTRL0'):x}) "
        f"C3(op=0x{rv('CORE3_REG1_OPMODE'):x} swap0=0x{rv('CORE3_SWAP_CTRL0'):x} "
        f"swap6=0x{rv('CORE3_SWAP_CTRL6'):x} diag=0x{rv('CORE3_DIAG_CTRL'):x})"
    )
    return lines


def cmd_diff(args: argparse.Namespace) -> int:
    gold = json.loads(Path(args.golden).read_text())
    cand = json.loads(Path(args.candidate).read_text())
    g_regs = gold["registers"]
    c_regs = cand["registers"]

    print(f"=== GOLDEN ({gold['label']}) ===")
    for ln in decode_key_fields(g_regs):
        print("  " + ln)
    print(f"=== CANDIDATE ({cand['label']}) ===")
    for ln in decode_key_fields(c_regs):
        print("  " + ln)

    keys = sorted(set(g_regs) | set(c_regs))
    diffs = []
    ignored = []
    missing = 0
    for k in keys:
        if args.common_only and (k not in g_regs or k not in c_regs):
            missing += 1
            continue
        gv = g_regs.get(k, "<missing>")
        cv = c_regs.get(k, "<missing>")
        if gv == cv:
            continue
        if not args.all and any(k.startswith(p) for p in DEFAULT_IGNORE_PREFIXES):
            ignored.append((k, gv, cv))
        else:
            diffs.append((k, gv, cv))

    miss_note = f", {missing} missing-in-one" if missing else ""
    print(f"\n=== REGISTER DIFFS ({len(diffs)} active, {len(ignored)} ignored{miss_note}) ===")
    for k, gv, cv in diffs:
        print(f"  {k:34s}  gold={gv:10s}  cand={cv:10s}")
    if args.verbose and ignored:
        print(f"\n--- Ignored ({len(ignored)}) ---")
        for k, gv, cv in ignored:
            print(f"  {k:34s}  gold={gv:10s}  cand={cv:10s}")
    return 0 if not diffs else 1


def cmd_verify_offsets(args: argparse.Namespace) -> int:
    hdr_text = Path(args.header).read_text()
    ref_files = [Path(p) for p in args.refs]
    ref_map: dict[str, set[int]] = {}
    pat = re.compile(r"^\s*#define\s+([A-Z0-9_]+)\s+(0x[0-9a-fA-F]+)\b")
    for rf in ref_files:
        if not rf.exists():
            continue
        for line in rf.read_text(errors="ignore").splitlines():
            m = pat.match(line)
            if m:
                ref_map.setdefault(m.group(1), set()).add(int(m.group(2), 16))

    # Ground-truth overrides verified directly from CoreELEC recovered-kernel.elf
    elf_verified = {
        "VPP_CLIP_MISC0": 0x1DD9,
        "VPP_CLIP_MISC1": 0x1DDA,
        "VPP_MATRIX_CLIP": 0x1DDE,
        "G12_VD1_IF0_GEN_REG3": 0x3216,
        "VPP_VADJ1_MISC": 0x3280,
        "VD1_HDR2_CTRL": 0x3800,
        "VD1_HDR2_MATRIXI_EN_CTRL": 0x383B,
        "VD1_HDR2_MATRIXO_EN_CTRL": 0x383C,
        "VD2_HDR2_CTRL": 0x3850,
        "VD2_HDR2_MATRIXI_EN_CTRL": 0x388B,
        "VD2_HDR2_MATRIXO_EN_CTRL": 0x388C,
        "OSD1_HDR2_MATRIXI_EN_CTRL": 0x38DB,
        "OSD1_HDR2_MATRIXO_EN_CTRL": 0x38DC,
    }
    for k, v in elf_verified.items():
        ref_map.setdefault(k, set()).add(v)

    errors = 0
    checked = 0
    for line in hdr_text.splitlines():
        m = pat.match(line)
        if not m:
            continue
        name, val = m.group(1), int(m.group(2), 16)
        if name.startswith("DOLBY_CORE"):
            continue
        if name in ref_map:
            checked += 1
            if val not in ref_map[name]:
                exp = ", ".join(f"0x{x:x}" for x in sorted(ref_map[name]))
                print(f"ERROR: {name} = 0x{val:x} (expected {exp})")
                errors += 1
            else:
                print(f"OK: {name} = 0x{val:x}")
    print(f"Verified {checked} non-core register defines ({errors} errors)")
    return 0 if errors == 0 else 1


def main() -> int:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_cap = sub.add_parser("capture")
    p_cap.add_argument("--host", default="root@10.11.0.22")
    p_cap.add_argument("--rdreg", default="/tmp/rdreg")
    p_cap.add_argument("--known-hosts", default=None)
    p_cap.add_argument("label")
    p_cap.add_argument("output")
    p_cap.set_defaults(func=cmd_capture)

    p_ce = sub.add_parser("capture-coreelec-modes")
    p_ce.add_argument("--host", default="root@10.11.0.22")
    p_ce.add_argument("--rdreg", default="/tmp/rdreg")
    p_ce.add_argument("--known-hosts", default=None)
    p_ce.add_argument("--out-dir", required=True)
    p_ce.add_argument("--only", default=None, help="Comma-separated stems (e.g. lldv-yuv422,hdr10)")
    p_ce.set_defaults(func=cmd_capture_coreelec_modes)

    p_diff = sub.add_parser("diff")
    p_diff.add_argument("golden")
    p_diff.add_argument("candidate")
    p_diff.add_argument("--all", action="store_true")
    p_diff.add_argument("--common-only", action="store_true")
    p_diff.add_argument("-v", "--verbose", action="store_true")
    p_diff.set_defaults(func=cmd_diff)

    p_ver = sub.add_parser("verify-offsets")
    p_ver.add_argument("header")
    p_ver.add_argument("refs", nargs="*")
    p_ver.set_defaults(func=cmd_verify_offsets)

    args = ap.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
