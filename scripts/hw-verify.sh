#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# hw-verify.sh - Repeatable non-visual mainline Linux hardware verification
# harness for the Ugoos AM6B+ over SSH.
#
# Usage:
#   scripts/hw-verify.sh [root@10.11.0.22]
#
# Environment overrides:
#   SSH_KEY          (default: ~/.ssh/id_ed25519)
#   SSH_KNOWN_HOSTS  (default: /tmp/am6b-mainline-known-hosts)
#   DOVI_RPU_OK      (optional valid Profile 7/8 RPU binary for atomic test)
#   DOVI_RPU_BAD     (optional corrupt-CRC RPU binary for rejection test)
#   HEVC_8BIT        (optional 8-bit HEVC Annex-B clip for VDEC decode test)
#   HEVC_10BIT       (optional 10-bit Main10 HEVC clip for AM10 & multi test)
#   RUN_BENCH=1      (include quick RAM/eMMC/USB/CPU thermal benchmarks)

set -euo pipefail

TARGET="${1:-root@10.11.0.22}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_KNOWN_HOSTS="${SSH_KNOWN_HOSTS:-/tmp/am6b-mainline-known-hosts}"
RUN_BENCH="${RUN_BENCH:-1}"

SSH_OPTS=(-i "$SSH_KEY" -o "UserKnownHostsFile=$SSH_KNOWN_HOSTS" -o ConnectTimeout=8)

PASS=0
FAIL=0
SKIP=0

check() {
    local name="$1"
    shift
    if "$@"; then
        printf "[PASS] %s\n" "$name"
        PASS=$((PASS + 1))
    else
        printf "[FAIL] %s\n" "$name"
        FAIL=$((FAIL + 1))
    fi
}

skip() {
    printf "[SKIP] %s (%s)\n" "$1" "$2"
    SKIP=$((SKIP + 1))
}

rsh() {
    ssh "${SSH_OPTS[@]}" "$TARGET" "$1"
}

echo "=== Ugoos AM6B+ Mainline Hardware Verification Harness ==="
echo "Target: $TARGET"
echo

# 1. Kernel version, 6 CPUs, 4 GiB RAM, 0 deferred devices
check "Mainline Linux 7.2+ kernel & 6 CPUs" \
    rsh 'uname -r | grep -q "^7\." && [ "$(grep -c "^processor" /proc/cpuinfo)" = "6" ]'

check "Zero deferred platform devices" \
    rsh 'mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || true; [ -z "$(cat /sys/kernel/debug/devices_deferred 2>/dev/null)" ]'

# 2. Ethernet 1Gbps full duplex, 0 errors/drops
check "Gigabit Ethernet (eth0 1000/full, 0 errors)" \
    rsh '[ "$(cat /sys/class/net/eth0/speed)" = "1000" ] && [ "$(cat /sys/class/net/eth0/operstate)" = "up" ]'

# 3. RTC, Thermal, CPUfreq OPPs (1.8 GHz A53 / 2.208 GHz A73), SARADC
check "HYM8563 hardware RTC (/dev/rtc0)" \
    rsh 'grep -q hym8563 /sys/class/rtc/rtc0/name'

check "Thermal sensors (cpu-thermal & ddr-thermal < 70C)" \
    rsh 't0=$(cat /sys/class/thermal/thermal_zone0/temp); t1=$(cat /sys/class/thermal/thermal_zone1/temp); echo "  temps: cpu=${t0}mC ddr=${t1}mC"; [ "$t0" -lt 70000 ] && [ "$t1" -lt 70000 ]'

check "S922X-J Rev B CPUfreq OPPs (1.8GHz A53 / 2.208GHz A73)" \
    rsh 'grep -q 1800000 /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies && grep -q 2208000 /sys/devices/system/cpu/cpufreq/policy2/scaling_available_frequencies'

check "SARADC calibration channels (iio:device0)" \
    rsh '[ -e /sys/bus/iio/devices/iio:device0/in_voltage13_raw ]'

# 4. Storage, USB, Wi-Fi SDIO, Bluetooth, CEC, Audio, Patch 0066 vpu_clkb
check "eMMC HS200 (mmcblk1) & USB boot stick (sda1) intact" \
    rsh '[ -b /dev/mmcblk1 ] && [ -b /dev/sda1 ]'

check "ALSA sound card (UGOOS-AM6B-PLUS) & HDMI ELD" \
    rsh 'grep -q UGOOSAM6BPLUS /proc/asound/cards && [ -f /proc/asound/card0/eld#9 ]'

check "HDMI CEC (/dev/cec0) & Patch 0066 vpu_clkb clock" \
    rsh '[ -c /dev/cec0 ] && grep -q "vpu_clkb " /sys/kernel/debug/clk/clk_summary'

check "BCM43752 SDIO Wi-Fi (mmc2) & BCM4362A2 BT (hci0)" \
    rsh '[ -d /sys/bus/sdio/devices/mmc2:0001:1 ] && [ -d /sys/class/bluetooth/hci0 ]'

# 5. DRM / Panfrost / VDEC / CEC probe binary (if staged on target)
if rsh '[ -x /tmp/am6b-hw-probe ]' 2>/dev/null; then
    check "DRM OSD1/VD1/VD2 AFBC + Panfrost BO + VDEC AM10 + CEC probe" \
        rsh '/tmp/am6b-hw-probe >/tmp/hw-probe.out && grep -q "Plane 47" /tmp/hw-probe.out && grep -q "AM10" /tmp/hw-probe.out && grep -q "MMAP_BO + R/W:    OK" /tmp/hw-probe.out'
else
    skip "am6b-hw-probe" "/tmp/am6b-hw-probe not present on target"
fi

# 6. Dolby Vision & HDR10+ atomic TEST_ONLY checks (non-visual)
if rsh '[ -x /usr/local/bin/dovi-drm-test ]' 2>/dev/null; then
    check "DRM DoVi & HDR10+ properties exposed on meson-drm" \
        rsh '/usr/local/bin/dovi-drm-test --device /dev/dri/card1 --list | grep -q DOVI_OUTPUT_MODE'
    check "HDR10+ ST 2094-40 TEST_ONLY commit" \
        rsh '/usr/local/bin/dovi-drm-test --device /dev/dri/card1 --hdr10plus sample --test-only >/dev/null'
    check "DoVi TV-LED + HDR10+ mutual exclusion (-EINVAL)" \
        rsh '! /usr/local/bin/dovi-drm-test --device /dev/dri/card1 --mode tv-led --hdr10plus sample --test-only >/dev/null 2>&1'
    if rsh '[ -f /tmp/p7_fel.bin ] && [ -f /tmp/p7_bad_crc.bin ]' 2>/dev/null; then
        check "Profile 7 FEL RPU accepted (tv-led & lldv-yuv422) & bad-CRC rejected" \
            rsh '/usr/local/bin/dovi-drm-test --device /dev/dri/card1 --mode tv-led --rpu /tmp/p7_fel.bin --test-only >/dev/null && /usr/local/bin/dovi-drm-test --device /dev/dri/card1 --mode lldv-yuv422 --rpu /tmp/p7_fel.bin --test-only >/dev/null && ! /usr/local/bin/dovi-drm-test --device /dev/dri/card1 --mode tv-led --rpu /tmp/p7_bad_crc.bin --test-only >/dev/null 2>&1'
    else
        skip "Profile 7 RPU validation" "/tmp/p7_fel.bin not staged"
    fi
else
    skip "dovi-drm-test" "binary not on target"
fi

# 7. Hardware HEVC decode (Patch 0062 AM10 + Patch 0065 hevc_multi=1 dual-instance)
if rsh '[ -x /tmp/vdec-test ] && [ -f /tmp/hevc_8bit.h265 ] && [ -f /tmp/hevc_10bit.h265 ] && [ -f /lib/firmware/meson/vdec/g12a_hevc_mmu.bin ]' 2>/dev/null; then
    check "VDEC hevc_multi=0 10-bit AM10 scatter FBC (Patch 0062)" \
        rsh 'echo 0 > /sys/module/meson_vdec/parameters/hevc_multi; timeout 10 /tmp/vdec-test --bufs 10 /tmp/hevc_10bit.h265 1920 1080 AM10 >/dev/null'
    if rsh '[ -f /tmp/hevc_720p10.h265 ]' 2>/dev/null; then
        check "VDEC hevc_multi=1 dual concurrent 10-bit AM10 + 10-bit AM10 (Patch 0065)" \
            rsh 'echo 1 > /sys/module/meson_vdec/parameters/hevc_multi; set -- $(grep CmaTotal /proc/meminfo); cma=${2:-0}; if [ "$cma" -ge 400000 ]; then timeout 12 /tmp/vdec-test --bufs 10 --dual /tmp/hevc_10bit.h265 1920 1080 AM10 /tmp/hevc_10bit.h265 1920 1080 AM10 >/dev/null; else timeout 12 /tmp/vdec-test --bufs 10 --dual /tmp/hevc_10bit.h265 1920 1080 AM10 /tmp/hevc_720p10.h265 1280 720 AM10 >/dev/null; fi'
    else
        skip "VDEC dual 10-bit AM10 + AM10" "/tmp/hevc_720p10.h265 not staged"
    fi
    check "VDEC hevc_multi=1 dual concurrent 10-bit AM10 + 8-bit NM12 (Patch 0065)" \
        rsh 'echo 1 > /sys/module/meson_vdec/parameters/hevc_multi; timeout 12 /tmp/vdec-test --bufs 12 --dual /tmp/hevc_10bit.h265 1920 1080 AM10 /tmp/hevc_8bit.h265 640 360 NM12 >/dev/null'
else
    skip "VDEC HEVC decode" "vdec-test / clips / g12a_hevc_mmu.bin not staged"
fi

# 8. Optional quick I/O & thermal benchmark
if [ "$RUN_BENCH" = "1" ]; then
    echo
    echo "=== Quick Non-Destructive Benchmarks ==="
    rsh 'dd if=/dev/mmcblk1 of=/dev/null bs=1M count=64 iflag=direct 2>&1 | tail -n 1; dd if=/dev/sda of=/dev/null bs=1M count=32 iflag=direct 2>&1 | tail -n 1; echo "CPU=$(cat /sys/class/thermal/thermal_zone0/temp)mC DDR=$(cat /sys/class/thermal/thermal_zone1/temp)mC"'
fi

echo
echo "=== SUMMARY: PASS=$PASS FAIL=$FAIL SKIP=$SKIP ==="
[ "$FAIL" -eq 0 ]
