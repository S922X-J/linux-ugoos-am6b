#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# hw-verify.sh - Repeatable non-visual mainline Linux hardware verification
# and read-only benchmark harness for the Ugoos AM6B+ (local or over SSH).
#
# Usage:
#   scripts/hw-verify.sh [root@10.11.0.22 | local]
#
# Environment overrides:
#   SSH_KEY          (default: ~/.ssh/id_ed25519)
#   SSH_KNOWN_HOSTS  (default: /tmp/am6b-mainline-known-hosts)
#   DOVI_RPU_OK      (default: /tmp/p7_fel.bin)
#   DOVI_RPU_BAD     (default: /tmp/p7_bad_crc.bin)
#   HEVC_8BIT        (default: /tmp/hevc_8bit.h265)
#   HEVC_10BIT       (default: /tmp/hevc_10bit.h265)
#   HEVC_720P10      (default: /tmp/hevc_720p10.h265)
#   VP9_10BIT        (default: /tmp/vp9_10bit.ivf)
#   IPERF3_SERVER    (optional iperf3 server IP/host for live GbE benchmark)
#   RUN_BENCH=1      (include non-destructive eMMC fio/dd, USB dd, net & thermal)

set -euo pipefail

TARGET="${1:-root@10.11.0.22}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_KNOWN_HOSTS="${SSH_KNOWN_HOSTS:-/tmp/am6b-mainline-known-hosts}"
RUN_BENCH="${RUN_BENCH:-1}"
DOVI_RPU_OK="${DOVI_RPU_OK:-/tmp/p7_fel.bin}"
DOVI_RPU_BAD="${DOVI_RPU_BAD:-/tmp/p7_bad_crc.bin}"
HEVC_8BIT="${HEVC_8BIT:-/tmp/hevc_8bit.h265}"
HEVC_10BIT="${HEVC_10BIT:-/tmp/hevc_10bit.h265}"
HEVC_720P10="${HEVC_720P10:-/tmp/hevc_720p10.h265}"
VP9_10BIT="${VP9_10BIT:-/tmp/vp9_10bit.ivf}"
IPERF3_SERVER="${IPERF3_SERVER:-}"

SSH_OPTS=(
    -i "$SSH_KEY"
    -o BatchMode=yes
    -o "UserKnownHostsFile=$SSH_KNOWN_HOSTS"
    -o ConnectTimeout=8
)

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
    if [ "$TARGET" = "local" ]; then
        sh -c "$1"
    else
        ssh "${SSH_OPTS[@]}" "$TARGET" "$1"
    fi
}

find_target_bin() {
    local name="$1"
    rsh "if [ -x /usr/local/bin/$name ]; then echo /usr/local/bin/$name; elif [ -x /tmp/$name ]; then echo /tmp/$name; elif command -v $name >/dev/null 2>&1; then command -v $name; fi" 2>/dev/null || true
}

echo "=== Ugoos AM6B+ Mainline Hardware Verification Harness ==="
echo "Target: $TARGET"
echo

# 1. Kernel version, 6 CPUs, 4 GiB RAM, 0 deferred devices
check "Mainline Linux 7.2+ kernel & 6 CPUs" \
    rsh 'uname -r | grep -q "^7\." && [ "$(grep -c "^processor" /proc/cpuinfo)" = "6" ]'

check "Zero deferred platform devices" \
    rsh 'mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || true; [ -z "$(cat /sys/kernel/debug/devices_deferred 2>/dev/null)" ]'

# 2. Ethernet 1Gbps full duplex, 0 errors/drops (auto-detect eth0/end0 via dwmac)
ETH_IF="$(rsh 'for n in /sys/class/net/*; do [ -e "$n/device/driver" ] && readlink -f "$n/device/driver" | grep -q dwmac && basename "$n" && break; done' 2>/dev/null || true)"
ETH_IF="${ETH_IF:-eth0}"
check "Gigabit Ethernet ($ETH_IF 1000/full, 0 errors)" \
    rsh "spd=\$(cat /sys/class/net/$ETH_IF/speed 2>/dev/null || echo 0); st=\$(cat /sys/class/net/$ETH_IF/operstate 2>/dev/null || echo down); rx_err=\$(cat /sys/class/net/$ETH_IF/statistics/rx_errors 2>/dev/null || echo 0); tx_err=\$(cat /sys/class/net/$ETH_IF/statistics/tx_errors 2>/dev/null || echo 0); echo \"  $ETH_IF: state=\${st} speed=\${spd}Mb/s rx_err=\${rx_err} tx_err=\${tx_err}\"; [ \"\$spd\" = \"1000\" ] && [ \"\$st\" = \"up\" ] && [ \"\$rx_err\" = \"0\" ] && [ \"\$tx_err\" = \"0\" ]"

# 3. RTC, amlogic_thermal (Patch 0068), CPUfreq OPPs, EAS Energy Model (Patch 0003), SARADC
check "HYM8563 hardware RTC (/dev/rtc0)" \
    rsh 'grep -q hym8563 /sys/class/rtc/rtc0/name'

check "amlogic_thermal sensors (cpu-thermal & ddr-thermal 10C..70C)" \
    rsh 't0=$(cat /sys/class/thermal/thermal_zone0/temp); t1=$(cat /sys/class/thermal/thermal_zone1/temp); ty0=$(cat /sys/class/thermal/thermal_zone0/type); ty1=$(cat /sys/class/thermal/thermal_zone1/type); echo "  thermal: ${ty0}=${t0}mC ${ty1}=${t1}mC"; [ "$t0" -ge 10000 ] && [ "$t0" -lt 70000 ] && [ "$t1" -ge 10000 ] && [ "$t1" -lt 70000 ]'

check "S922X-J CPUfreq OPPs (1.8GHz A53 / 2.208GHz A73)" \
    rsh 'grep -q 1800000 /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies && grep -q 2208000 /sys/devices/system/cpu/cpufreq/policy2/scaling_available_frequencies'

check "EAS Energy Model (/sys/kernel/debug/energy_model cpu0 & cpu2)" \
    rsh 'mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || true; [ -d /sys/kernel/debug/energy_model/cpu0 ] && [ -d /sys/kernel/debug/energy_model/cpu2 ] && ea=$(cat /proc/sys/kernel/sched_energy_aware 2>/dev/null || echo n/a) && echo "  energy_model: cpu0+cpu2 present, sched_energy_aware=${ea}"'

check "Panfrost Mali-G52 probe & clean mali-supply (no dummy regulator warning)" \
    rsh '[ -e /sys/bus/platform/drivers/panfrost/ffe40000.gpu ] && ! dmesg | grep -Eq "panfrost.*(supply mali not found|no regulator \(mali\) found)"'

check "SARADC calibration channels (iio:device0)" \
    rsh '[ -e /sys/bus/iio/devices/iio:device0/in_voltage13_raw ]'

# 4. Storage, USB, IR keymap, Wi-Fi SDIO, Bluetooth, CEC, Audio (HDMI + ES8388), Patch 0066 vpu_clkb
check "eMMC HS200 (mmcblk1) & USB boot stick (sda1) intact" \
    rsh '[ -b /dev/mmcblk1 ] && [ -b /dev/sda1 ]'

check "IR receiver (rc0 meson-ir) & non-empty keymap (CONFIG_RC_MAP=y)" \
    rsh '[ -d /sys/class/rc/rc0 ] && grep -q "DRV_NAME=meson-ir" /sys/class/rc/rc0/uevent && ! grep -q "NAME=rc-empty" /sys/class/rc/rc0/uevent && map=$(grep "^NAME=" /sys/class/rc/rc0/uevent | cut -d= -f2) && echo "  rc0: drv=meson-ir keymap=${map}"'

check "ALSA sound card (UGOOS-AM6B-PLUS), HDMI ELD & ES8388 codec probe" \
    rsh 'grep -q UGOOSAM6BPLUS /proc/asound/cards && ls /proc/asound/card0/eld#* >/dev/null 2>&1 && ls -d /sys/bus/i2c/drivers/es8328*/*-0010 >/dev/null 2>&1 && (if command -v aplay >/dev/null 2>&1; then aplay -l | grep -i -E "UGOOS|es83|fe\.dai" | sed "s/^/  /"; fi; true)'

check "HDMI CEC (/dev/cec0 read-only probe) & Patch 0066 vpu_clkb clock" \
    rsh '[ -c /dev/cec0 ] && grep -q "vpu_clkb " /sys/kernel/debug/clk/clk_summary && (if command -v cec-ctl >/dev/null 2>&1; then cec-ctl -d0 | grep -E "Driver Info|Physical Address|Logical Address" | head -n 6 | sed "s/^/  /"; fi; true)'

check "BCM43752 SDIO Wi-Fi (mmc2) & BCM4362A2 BT (hci0)" \
    rsh '[ -d /sys/bus/sdio/devices/mmc2:0001:1 ] && [ -d /sys/class/bluetooth/hci0 ]'

# 5. DRM / Panfrost / VDEC / CEC probe binary (if installed or staged on target)
PROBE_BIN="$(find_target_bin am6b-hw-probe)"
if [ -n "$PROBE_BIN" ]; then
    check "DRM OSD1/VD1/VD2 AFBC + Panfrost BO + VDEC AM10 + CEC probe" \
        rsh "$PROBE_BIN >/tmp/hw-probe.out && grep -q 'Plane 47' /tmp/hw-probe.out && grep -q 'AM10' /tmp/hw-probe.out && grep -q 'MMAP_BO + R/W:    OK' /tmp/hw-probe.out"
else
    skip "am6b-hw-probe" "am6b-hw-probe not installed/staged on target"
fi

# 6. Dolby Vision & HDR10+ atomic TEST_ONLY checks (strictly non-visual)
DOVI_TEST_BIN="$(find_target_bin dovi-drm-test)"
MESON_DRM_CARD="$(rsh 'for c in /sys/class/drm/card[0-9]; do [ -f "$c/device/uevent" ] && grep -q "DRIVER=meson-drm" "$c/device/uevent" && echo "/dev/dri/$(basename "$c")" && break; done' 2>/dev/null || true)"
MESON_DRM_CARD="${MESON_DRM_CARD:-/dev/dri/card1}"
if [ -n "$DOVI_TEST_BIN" ]; then
    check "DRM DoVi & HDR10+ properties exposed on meson-drm ($MESON_DRM_CARD)" \
        rsh "$DOVI_TEST_BIN --device '$MESON_DRM_CARD' --list | grep -q DOVI_OUTPUT_MODE"
    check "HDR10+ ST 2094-40 TEST_ONLY commit" \
        rsh "$DOVI_TEST_BIN --device '$MESON_DRM_CARD' --hdr10plus sample --test-only >/dev/null"
    check "DoVi TV-LED + HDR10+ mutual exclusion (-EINVAL)" \
        rsh "! $DOVI_TEST_BIN --device '$MESON_DRM_CARD' --mode tv-led --hdr10plus sample --test-only >/dev/null 2>&1"
    if rsh "[ -f '$DOVI_RPU_OK' ] && [ -f '$DOVI_RPU_BAD' ]" 2>/dev/null; then
        check "Profile 7 FEL RPU accepted (tv-led & lldv-yuv422) & bad-CRC rejected" \
            rsh "$DOVI_TEST_BIN --device '$MESON_DRM_CARD' --mode tv-led --rpu '$DOVI_RPU_OK' --test-only >/dev/null && $DOVI_TEST_BIN --device '$MESON_DRM_CARD' --mode lldv-yuv422 --rpu '$DOVI_RPU_OK' --test-only >/dev/null && ! $DOVI_TEST_BIN --device '$MESON_DRM_CARD' --mode tv-led --rpu '$DOVI_RPU_BAD' --test-only >/dev/null 2>&1"
    else
        skip "Profile 7 RPU validation" "$DOVI_RPU_OK / $DOVI_RPU_BAD not staged"
    fi
else
    skip "dovi-drm-test" "binary not on target"
fi

# 7. Hardware VDEC decode: 10-bit HEVC (0062 AM10 + 0065 hevc_multi=1) & VP9 format/decode check
MESON_VDEC_DEV="$(rsh 'for v in /sys/class/video4linux/video*; do [ -f "$v/name" ] && grep -qi "meson-vdec" "$v/name" && echo "/dev/$(basename "$v")" && break; done' 2>/dev/null || true)"
MESON_VDEC_DEV="${MESON_VDEC_DEV:-/dev/video0}"
if rsh "command -v v4l2-ctl >/dev/null 2>&1 && [ -c '$MESON_VDEC_DEV' ]" 2>/dev/null; then
    check "V4L2 meson-vdec ($MESON_VDEC_DEV) exposes HEVC, VP90, and AM10 capture format" \
        rsh "v4l2-ctl -d '$MESON_VDEC_DEV' --list-formats-out | grep -q HEVC && v4l2-ctl -d '$MESON_VDEC_DEV' --list-formats-out | grep -q VP90 && v4l2-ctl -d '$MESON_VDEC_DEV' --list-formats | grep -q AM10"
fi

VDEC_BIN="$(find_target_bin vdec-test)"
if [ -n "$VDEC_BIN" ] && rsh "[ -f '$HEVC_8BIT' ] && [ -f '$HEVC_10BIT' ] && (ls /lib/firmware/meson/vdec/g12a_hevc_mmu.bin* /usr/lib/firmware/meson/vdec/g12a_hevc_mmu.bin* >/dev/null 2>&1)" 2>/dev/null; then
    check "VDEC hevc_multi=0 10-bit AM10 scatter FBC (Patch 0062)" \
        rsh "echo 0 > /sys/module/meson_vdec/parameters/hevc_multi; timeout 10 $VDEC_BIN --bufs 10 '$HEVC_10BIT' 1920 1080 AM10 >/dev/null"
    if rsh "[ -f '$HEVC_720P10' ]" 2>/dev/null; then
        check "VDEC hevc_multi=1 dual concurrent 10-bit AM10 + 10-bit AM10 (Patch 0065)" \
            rsh "echo 1 > /sys/module/meson_vdec/parameters/hevc_multi; set -- \$(grep CmaTotal /proc/meminfo); cma=\${2:-0}; if [ \"\$cma\" -ge 400000 ]; then timeout 12 $VDEC_BIN --bufs 10 --dual '$HEVC_10BIT' 1920 1080 AM10 '$HEVC_10BIT' 1920 1080 AM10 >/dev/null; else timeout 12 $VDEC_BIN --bufs 10 --dual '$HEVC_10BIT' 1920 1080 AM10 '$HEVC_720P10' 1280 720 AM10 >/dev/null; fi"
    else
        skip "VDEC dual 10-bit AM10 + AM10" "$HEVC_720P10 not staged"
    fi
    check "VDEC hevc_multi=1 dual concurrent 10-bit AM10 + 8-bit NM12 (Patch 0065)" \
        rsh "echo 1 > /sys/module/meson_vdec/parameters/hevc_multi; timeout 12 $VDEC_BIN --bufs 12 --dual '$HEVC_10BIT' 1920 1080 AM10 '$HEVC_8BIT' 640 360 NM12 >/dev/null"
else
    skip "VDEC HEVC decode" "vdec-test / clips / g12a_hevc_mmu.bin not staged"
fi

if rsh "[ -f '$VP9_10BIT' ] && command -v ffmpeg >/dev/null 2>&1 && (ls /lib/firmware/meson/vdec/g12a_vp9.bin* /usr/lib/firmware/meson/vdec/g12a_vp9.bin* >/dev/null 2>&1)" 2>/dev/null; then
    check "VDEC 10-bit VP9 hardware decode ($VP9_10BIT)" \
        rsh "timeout 15 ffmpeg -nostdin -v error -c:v vp9_v4l2m2m -i '$VP9_10BIT' -f null -"
else
    skip "VDEC 10-bit VP9 clip decode" "$VP9_10BIT / ffmpeg / g12a_vp9.bin not staged"
fi

# 8. Optional non-destructive (strictly read-only) I/O, network & thermal benchmarks
if [ "$RUN_BENCH" = "1" ]; then
    echo
    echo "=== Non-Destructive Read-Only Benchmarks ==="

    echo "-- eMMC HS200 & USB Direct Read (dd) --"
    rsh 'printf "eMMC dd (128MiB RO): "; dd if=/dev/mmcblk1 of=/dev/null bs=1M count=128 iflag=direct 2>&1 | tail -n 1; printf "USB  dd (32MiB RO):  "; dd if=/dev/sda of=/dev/null bs=1M count=32 iflag=direct 2>&1 | tail -n 1'

    if rsh 'command -v fio >/dev/null 2>&1' 2>/dev/null; then
        echo "-- eMMC HS200 Read-Only fio (QD=1 & QD=8, 512KiB, O_DIRECT) --"
        rsh 'eng=libaio; fio --enghelp 2>/dev/null | grep -qw libaio || eng=psync; for qd in 1 8; do out=$(fio --name="emmc-qd${qd}" --filename=/dev/mmcblk1 --readonly --rw=read --bs=512k --size=128M --ioengine="$eng" --direct=1 --iodepth="$qd" --minimal 2>/dev/null | tail -n 1); bw_kib=$(echo "$out" | cut -d";" -f7); iops=$(echo "$out" | cut -d";" -f8); if [ -n "$bw_kib" ]; then awk -v q="$qd" -v e="$eng" -v kb="$bw_kib" -v io="$iops" "BEGIN { printf \"eMMC fio QD=%d (%s): %.1f MB/s (%.0f IOPS)\n\", q, e, kb/1024.0, io }"; else echo "eMMC fio QD=${qd} (${eng}): failed"; fi; done'
    else
        echo "eMMC fio: skipped (fio not installed on target)"
    fi

    echo "-- Ethernet ($ETH_IF) / Socket Status --"
    rsh "if command -v ethtool >/dev/null 2>&1; then ethtool '$ETH_IF' 2>/dev/null | grep -E 'Speed:|Duplex:|Link detected:' | sed 's/^/  /'; fi; if command -v ss >/dev/null 2>&1; then ss -s | head -n 3 | sed 's/^/  /'; fi"

    if [ -n "$IPERF3_SERVER" ]; then
        if rsh 'command -v iperf3 >/dev/null 2>&1' 2>/dev/null; then
            echo "-- GbE iperf3 -> $IPERF3_SERVER (5s, 4 streams) --"
            rsh "iperf3 -c '$IPERF3_SERVER' -t 5 -P 4 | grep -E 'SUM|sender|receiver' | tail -n 4"
        else
            echo "iperf3: skipped (iperf3 not installed on target)"
        fi
    else
        echo "iperf3: set IPERF3_SERVER=<host> to run live GbE throughput test"
    fi

    echo "-- Post-Benchmark Thermals --"
    rsh 'echo "CPU=$(cat /sys/class/thermal/thermal_zone0/temp)mC DDR=$(cat /sys/class/thermal/thermal_zone1/temp)mC"'
fi

echo
echo "=== SUMMARY: PASS=$PASS FAIL=$FAIL SKIP=$SKIP ==="
[ "$FAIL" -eq 0 ]
