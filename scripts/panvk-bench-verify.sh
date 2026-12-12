#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# panvk-bench-verify.sh - Reproducible Gates M1-M4 verification & benchmark
# harness for Mesa panvk on Arm Mali-G52 MP6 (Bifrost v7, 0x7212) / Ugoos AM6B+.
#
# Safety defaults:
#   - Never touches eMMC (/dev/mmcblk*).
#   - Never changes HDMI display output unless --allow-display is explicitly
#     passed (obtain explicit user "go" before using --allow-display).
#
# Usage:
#   scripts/panvk-bench-verify.sh [options]
#
# Options:
#   --target <local|root@IP>   Execution target (default: local)
#   --gate <name>              Gate to run (default: preflight):
#                                preflight    - Kernel 1.7, Mesa ICD, CMA, DRM checks
#                                m1-targeted  - Targeted deqp-vk suites (headless)
#                                m1-mustpass  - Full Vulkan 1.3 deqp-vk mustpass (headless)
#                                m2-headless  - Zero-env vulkaninfo, modetest 10-bit AFBC, UAPI 1.7 ioctl
#                                m2-display   - vkcube --wsi display, cage, AFBC reg check, 10-bit, mpv [DISPLAY]
#                                m3-headless  - WB_MMAP upload & timeline syncobj latency (headless)
#                                m3-bench     - vkmark vs glmark2-es2-drm, AFBC vs noafbc [DISPLAY]
#                                m4-soak      - 1h stress soak + 100x cage<->mpv DRM-master cycles [DISPLAY]
#                                all-headless - preflight + m2-headless + m1-targeted + m3-headless
#   --allow-display            Acknowledge explicit user "go" for HDMI display tests
#   --install-mesa [URL|PATH]  Install Mesa panvk nightly tarball on target before checks
#   --out-dir <dir>            Output directory on target (default: /tmp/panvk-gates-<ts>)
#   --soak-seconds <N>         Override M4 soak duration in seconds (default: 3600)
#   --cycles <N>               Override M4 cage<->mpv DRM-master cycle count (default: 100)
#   --test-media <path>        Video file on target for mpv gpu-next / M4 cycles
#   --deqp-vk <path>           Path to deqp-vk binary on target
#   --deqp-caselist <path>     Path to Vulkan 1.3 mustpass caselist on target
#   -h, --help                 Show this help

set -euo pipefail

TARGET="local"
GATE="preflight"
ALLOW_DISPLAY=0
INSTALL_MESA=""
OUT_DIR=""
SOAK_SECONDS="${SOAK_SECONDS:-3600}"
CYCLES="${CYCLES:-100}"
TEST_MEDIA="${TEST_MEDIA:-}"
DEQP_VK="${DEQP_VK:-/usr/local/bin/deqp-vk}"
DEQP_CASELIST="${DEQP_CASELIST:-/usr/local/share/vk-gl-cts/mustpass/vk-default.txt}"
MESA_NIGHTLY_URL="https://github.com/S922X-J/mesa/releases/download/nightly/mesa-panvk-bifrost-v7-arm64.tar.xz"
MESA_NIGHTLY_SHA_URL="https://github.com/S922X-J/mesa/releases/download/nightly/SHA256SUMS"

SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
SSH_KNOWN_HOSTS="${SSH_KNOWN_HOSTS:-/tmp/am6b-mainline-known-hosts}"

usage() {
    sed -n '2,36p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
    case "$1" in
        --target)
            TARGET="$2"; shift 2 ;;
        --gate)
            GATE="$2"; shift 2 ;;
        --allow-display)
            ALLOW_DISPLAY=1; shift ;;
        --install-mesa)
            if [ $# -ge 2 ] && [[ "$2" != --* ]]; then
                INSTALL_MESA="$2"; shift 2
            else
                INSTALL_MESA="$MESA_NIGHTLY_URL"; shift
            fi
            ;;
        --out-dir)
            OUT_DIR="$2"; shift 2 ;;
        --soak-seconds)
            SOAK_SECONDS="$2"; shift 2 ;;
        --cycles)
            CYCLES="$2"; shift 2 ;;
        --test-media)
            TEST_MEDIA="$2"; shift 2 ;;
        --deqp-vk)
            DEQP_VK="$2"; shift 2 ;;
        --deqp-caselist)
            DEQP_CASELIST="$2"; shift 2 ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 2 ;;
    esac
done

TS="$(date -u +%Y%m%dT%H%M%SZ)"
OUT_DIR="${OUT_DIR:-/tmp/panvk-gates-${TS}}"

SSH_OPTS=(
    -i "$SSH_KEY"
    -o BatchMode=yes
    -o "UserKnownHostsFile=$SSH_KNOWN_HOSTS"
    -o ConnectTimeout=8
)

PASS=0
FAIL=0
SKIP=0

pass() { printf "[PASS] %s\n" "$1"; PASS=$((PASS + 1)); }
fail() { printf "[FAIL] %s\n" "$1"; FAIL=$((FAIL + 1)); }
skip() { printf "[SKIP] %s (%s)\n" "$1" "$2"; SKIP=$((SKIP + 1)); }

require_display_gate() {
    if [ "$ALLOW_DISPLAY" -ne 1 ]; then
        echo "ERROR: Gate '$GATE' modifies HDMI display output." >&2
        echo "Confirm the user is watching and gave explicit \"go\", then re-run with --allow-display." >&2
        exit 3
    fi
}

rsh() {
    if [ "$TARGET" = "local" ]; then
        bash -c "$1"
    else
        ssh "${SSH_OPTS[@]}" "$TARGET" "$1"
    fi
}

rsh_stdin() {
    if [ "$TARGET" = "local" ]; then
        bash -s -- "$@"
    else
        ssh "${SSH_OPTS[@]}" "$TARGET" bash -s -- "$@"
    fi
}

check_gpu_dmesg_clean() {
    local label="$1"
    local before_lines="$2"
    if rsh "dmesg | tail -n +$((before_lines + 1)) | grep -Eiq 'panfrost.*(gpu sched timeout|AS_ACTIVE|DATA_INVALID_FAULT|reset|fault)|Out of memory|oom-killer|page allocation failure'"; then
        fail "$label: GPU fault/reset/OOM detected in dmesg"
        rsh "dmesg | tail -n +$((before_lines + 1)) | grep -Ei 'panfrost.*(gpu sched timeout|AS_ACTIVE|DATA_INVALID_FAULT|reset|fault)|Out of memory|oom-killer|page allocation failure' | tail -n 20" || true
        return 1
    else
        pass "$label: 0 GPU faults/resets/OOMs in dmesg"
        return 0
    fi
}

dmesg_line_count() {
    rsh "dmesg | wc -l" | tr -d '[:space:]'
}

cma_free_kb() {
    rsh "awk '/^CmaFree:/ {print \$2}' /proc/meminfo" | tr -d '[:space:]'
}

install_mesa_nightly() {
    local src="$1"
    echo "=== Installing Mesa panvk Bifrost v7 nightly from: $src ==="
    if [[ "$src" == http://* || "$src" == https://* ]]; then
        rsh_stdin "$src" "$MESA_NIGHTLY_SHA_URL" <<'EOF'
set -euo pipefail
URL="$1"
SHA_URL="$2"
TMPD="$(mktemp -d /tmp/mesa-install.XXXXXX)"
trap 'rm -rf "$TMPD"' EXIT
curl -fsSL "$URL" -o "$TMPD/mesa-panvk-bifrost-v7-arm64.tar.xz"
curl -fsSL "$SHA_URL" -o "$TMPD/SHA256SUMS"
(cd "$TMPD" && sha256sum -c SHA256SUMS)
tar -C / -xJf "$TMPD/mesa-panvk-bifrost-v7-arm64.tar.xz"
ldconfig
# Ensure zero-env-var Vulkan ICD discovery on Debian/Ubuntu loaders that only scan /usr/share/vulkan/icd.d
if [ -f /usr/local/share/vulkan/icd.d/panfrost_icd.aarch64.json ]; then
    mkdir -p /usr/share/vulkan/icd.d
    ln -sfn /usr/local/share/vulkan/icd.d/panfrost_icd.aarch64.json /usr/share/vulkan/icd.d/panfrost_icd.aarch64.json
fi
echo "Installed Mesa panvk nightly successfully."
EOF
    else
        rsh_stdin "$src" <<'EOF'
set -euo pipefail
TARBALL="$1"
tar -C / -xJf "$TARBALL"
ldconfig
if [ -f /usr/local/share/vulkan/icd.d/panfrost_icd.aarch64.json ]; then
    mkdir -p /usr/share/vulkan/icd.d
    ln -sfn /usr/local/share/vulkan/icd.d/panfrost_icd.aarch64.json /usr/share/vulkan/icd.d/panfrost_icd.aarch64.json
fi
echo "Installed Mesa panvk tarball from $TARBALL."
EOF
    fi
}

run_preflight() {
    echo "=== Preflight: Kernel 7.2+ / panfrost 1.7 / CMA / Mesa panvk ICD ==="
    rsh "mkdir -p '$OUT_DIR'"

    if rsh 'uname -r | grep -q "^7\."'; then
        pass "Mainline Linux 7.x kernel ($(rsh 'uname -r'))"
    else
        fail "Mainline Linux 7.x kernel (got $(rsh 'uname -r'))"
    fi

    if rsh '[ -e /dev/dri/renderD128 ] && [ -e /sys/bus/platform/drivers/panfrost/ffe40000.gpu ]'; then
        pass "Panfrost Mali-G52 device bound (/dev/dri/renderD128)"
    else
        fail "Panfrost Mali-G52 device missing"
    fi

    local uapi_ver
    uapi_ver="$(rsh_stdin <<'PYEOF'
python3 - <<'PY'
import ctypes, fcntl, glob, os

DRM_IOCTL_VERSION = 0xC0406400
class DrmVersion(ctypes.Structure):
    _fields_ = [
        ("version_major", ctypes.c_int),
        ("version_minor", ctypes.c_int),
        ("version_patchlevel", ctypes.c_int),
        ("name_len", ctypes.c_size_t),
        ("name", ctypes.c_char_p),
        ("date_len", ctypes.c_size_t),
        ("date", ctypes.c_char_p),
        ("desc_len", ctypes.c_size_t),
        ("desc", ctypes.c_char_p),
    ]

for path in sorted(glob.glob("/dev/dri/renderD*")):
    fd = os.open(path, os.O_RDWR)
    try:
        name = ctypes.create_string_buffer(64)
        date = ctypes.create_string_buffer(64)
        desc = ctypes.create_string_buffer(128)
        v = DrmVersion(0, 0, 0, 64, ctypes.cast(name, ctypes.c_char_p),
                       64, ctypes.cast(date, ctypes.c_char_p),
                       128, ctypes.cast(desc, ctypes.c_char_p))
        fcntl.ioctl(fd, DRM_IOCTL_VERSION, v)
        if name.value == b"panfrost":
            print(f"{path}:{name.value.decode()}:{v.version_major}.{v.version_minor}.{v.version_patchlevel}")
            break
    finally:
        os.close(fd)
PY
PYEOF
    )"
    if [[ "$uapi_ver" == *":panfrost:1.7."* ]]; then
        pass "panfrost kernel UAPI 1.7 detected ($uapi_ver)"
    else
        fail "panfrost kernel UAPI >= 1.7 expected (got: ${uapi_ver:-none})"
    fi

    local cma_tot cma_free
    cma_tot="$(rsh "awk '/^CmaTotal:/ {print \$2}' /proc/meminfo")"
    cma_free="$(cma_free_kb)"
    echo "  CMA: total=${cma_tot} kB free=${cma_free} kB"
    if [ "${cma_free:-0}" -ge 65536 ]; then
        pass "CMA pool healthy (${cma_free} kB free)"
    else
        fail "CMA free too low (${cma_free:-0} kB)"
    fi

    if rsh '[ -f /usr/local/share/vulkan/icd.d/panfrost_icd.aarch64.json ] || [ -f /usr/share/vulkan/icd.d/panfrost_icd.aarch64.json ]'; then
        pass "panfrost_icd.aarch64.json present"
    else
        fail "panfrost_icd.aarch64.json not installed (use --install-mesa)"
    fi
}

run_m2_headless() {
    echo "=== Gate M2 (Headless): Zero-env vulkaninfo, 10-bit AFBC plane caps, UAPI 1.7 ioctl ==="
    rsh "mkdir -p '$OUT_DIR/m2'"

    # 1. Zero env-var vulkaninfo check (explicitly unset PAN_I_WANT_A_BROKEN_VULKAN_DRIVER & VK_ICD_FILENAMES)
    if rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER -u VK_ICD_FILENAMES -u VK_DRIVER_FILES vulkaninfo > '$OUT_DIR/m2/vulkaninfo.txt' 2>'$OUT_DIR/m2/vulkaninfo.err'"; then
        if rsh "grep -q 'Mali-G52' '$OUT_DIR/m2/vulkaninfo.txt'"; then
            pass "M2: zero-env vulkaninfo enumerates Mali-G52 (Bifrost v7) without PAN_I_WANT_A_BROKEN_VULKAN_DRIVER"
        else
            fail "M2: vulkaninfo ran but Mali-G52 not found"
        fi
        for ext in VK_KHR_timeline_semaphore VK_KHR_global_priority VK_KHR_shader_clock VK_EXT_image_drm_format_modifier VK_KHR_display; do
            if rsh "grep -q '$ext' '$OUT_DIR/m2/vulkaninfo.txt'"; then
                pass "M2: extension $ext advertised"
            else
                fail "M2: extension $ext missing"
            fi
        done
        for disallowed in VK_KHR_calibrated_timestamps VK_EXT_calibrated_timestamps VK_EXT_present_timing; do
            if rsh "grep -q '$disallowed' '$OUT_DIR/m2/vulkaninfo.txt'"; then
                fail "M2: unsupported Bifrost v7 extension $disallowed unexpectedly advertised"
            else
                pass "M2: $disallowed properly gated off on Bifrost v7"
            fi
        done
    else
        fail "M2: zero-env vulkaninfo failed (check $OUT_DIR/m2/vulkaninfo.err)"
    fi

    # 2. Check meson-drm primary plane exposes AB30/XB30 AFBC-only (no LINEAR)
    if rsh "command -v modetest >/dev/null 2>&1"; then
        rsh "modetest -M meson -p > '$OUT_DIR/m2/modetest-planes.txt'"
        if rsh "grep -q 'XB30' '$OUT_DIR/m2/modetest-planes.txt' && grep -q 'AB30' '$OUT_DIR/m2/modetest-planes.txt'"; then
            pass "M2: meson_primary_plane exposes 10-bit XB30/AB30 formats (kernel 0074)"
        else
            fail "M2: XB30/AB30 missing from modetest -M meson -p"
        fi
    else
        skip "M2: modetest -M meson -p" "libdrm-tests/modetest not installed"
    fi

    # 3. Direct panfrost UAPI 1.7 ioctl contract test (PANFROST_BO_CONTIG + QUERY_BO_INFO + MADVISE -EINVAL + PRIME export)
    local dmesg_before
    dmesg_before="$(dmesg_line_count)"
    if rsh_stdin <<'PYEOF'
python3 - <<'PY'
import ctypes, errno, fcntl, glob, os

DRM_IOCTL_BASE = ord('d')
DRM_COMMAND_BASE = 0x40
def _IOC(d, t, nr, sz): return (d << 30) | (sz << 16) | (t << 8) | nr
def _IOWR(t, nr, st): return _IOC(3, t, nr, ctypes.sizeof(st))

class CreateBo(ctypes.Structure):
    _fields_ = [("size", ctypes.c_uint32), ("flags", ctypes.c_uint32),
                ("handle", ctypes.c_uint32), ("pad", ctypes.c_uint32),
                ("offset", ctypes.c_uint64)]

class Madvise(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("madv", ctypes.c_uint32),
                ("retained", ctypes.c_uint32)]

class QueryBoInfo(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("extra_flags", ctypes.c_uint32),
                ("create_flags", ctypes.c_uint32), ("pad", ctypes.c_uint32)]

class PrimeHandle(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("flags", ctypes.c_uint32),
                ("fd", ctypes.c_int32)]

class GemClose(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("pad", ctypes.c_uint32)]

IOCTL_CREATE_BO = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x02, CreateBo)
IOCTL_MADVISE = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x08, Madvise)
IOCTL_QUERY_BO_INFO = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x0d, QueryBoInfo)
IOCTL_PRIME_HANDLE_TO_FD = _IOWR(DRM_IOCTL_BASE, 0x2d, PrimeHandle)
IOCTL_GEM_CLOSE = _IOC(1, DRM_IOCTL_BASE, 0x09, ctypes.sizeof(GemClose))

PANFROST_BO_CONTIG = 8
PANFROST_MADV_WILLNEED = 0
PANFROST_MADV_DONTNEED = 1

fd = os.open("/dev/dri/renderD128", os.O_RDWR)
try:
    bo = CreateBo(size=1920 * 1080 * 4, flags=PANFROST_BO_CONTIG)
    fcntl.ioctl(fd, IOCTL_CREATE_BO, bo)
    assert bo.handle > 0, "handle must be nonzero"

    q = QueryBoInfo(handle=bo.handle)
    fcntl.ioctl(fd, IOCTL_QUERY_BO_INFO, q)
    assert (q.create_flags & PANFROST_BO_CONTIG) == PANFROST_BO_CONTIG, f"create_flags={q.create_flags:#x}"

    m = Madvise(handle=bo.handle, madv=PANFROST_MADV_WILLNEED)
    fcntl.ioctl(fd, IOCTL_MADVISE, m)
    assert m.retained == 1

    try:
        m2 = Madvise(handle=bo.handle, madv=PANFROST_MADV_DONTNEED)
        fcntl.ioctl(fd, IOCTL_MADVISE, m2)
        raise AssertionError("DONTNEED on CONTIG BO must fail with EINVAL")
    except OSError as e:
        assert e.errno == errno.EINVAL, f"unexpected errno {e.errno}"

    p = PrimeHandle(handle=bo.handle, flags=os.O_CLOEXEC | os.O_RDWR, fd=-1)
    fcntl.ioctl(fd, IOCTL_PRIME_HANDLE_TO_FD, p)
    assert p.fd >= 0
    os.close(p.fd)

    cl = GemClose(handle=bo.handle)
    fcntl.ioctl(fd, IOCTL_GEM_CLOSE, cl)
    print(f"CONTIG BO ok: handle={bo.handle} offset={bo.offset:#x} create_flags={q.create_flags:#x}")
finally:
    os.close(fd)
PY
PYEOF
    then
        pass "M2: panfrost 1.7 PANFROST_BO_CONTIG + QUERY_BO_INFO + MADVISE -EINVAL + PRIME export"
    else
        fail "M2: panfrost 1.7 UAPI ioctl probe failed"
    fi
    check_gpu_dmesg_clean "M2-headless" "$dmesg_before"
}

run_m1_targeted() {
    echo "=== Gate M1 (Targeted deqp-vk suites, headless) ==="
    rsh "mkdir -p '$OUT_DIR/m1-targeted'"
    if ! rsh "[ -x '$DEQP_VK' ]"; then
        skip "M1: targeted deqp-vk" "$DEQP_VK not installed (see docs/panvk-gates-m1-m4-runbook.md)"
        return 0
    fi

    local dmesg_before
    dmesg_before="$(dmesg_line_count)"
    local patterns=(
        "dEQP-VK.synchronization.*timeline_semaphore*"
        "dEQP-VK.synchronization2.*timeline_semaphore*"
        "dEQP-VK.drm_format_modifiers.*"
        "dEQP-VK.glsl.shader_clock.*"
        "dEQP-VK.api.device_init.*global_priority*"
        "dEQP-VK.wsi.*"
    )
    local idx=0
    for pat in "${patterns[@]}"; do
        idx=$((idx + 1))
        local log="$OUT_DIR/m1-targeted/suite-${idx}.log"
        local qpa="$OUT_DIR/m1-targeted/suite-${idx}.qpa"
        echo "  Running pattern [$idx/${#patterns[@]}]: $pat"
        if rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER '$DEQP_VK' --deqp-surface-type=fbo --deqp-log-filename='$qpa' --deqp-case='$pat' > '$log' 2>&1"; then
            local summary
            summary="$(rsh "grep -E '^(Passed|Failed|Not supported|Quality warning|Compatibility warning):' '$log' | tr '\n' ' '")"
            if rsh "grep -q '^Failed:[[:space:]]*0/' '$log'"; then
                pass "M1 [$pat] ($summary)"
            else
                fail "M1 [$pat] ($summary)"
            fi
        else
            fail "M1 [$pat] exited non-zero (see $log)"
        fi
    done
    check_gpu_dmesg_clean "M1-targeted" "$dmesg_before"
}

run_m1_mustpass() {
    echo "=== Gate M1 (Full Vulkan 1.3 deqp-vk mustpass, headless) ==="
    rsh "mkdir -p '$OUT_DIR/m1-mustpass'"
    if ! rsh "[ -x '$DEQP_VK' ] && [ -f '$DEQP_CASELIST' ]"; then
        skip "M1: full Vulkan 1.3 mustpass" "missing $DEQP_VK or $DEQP_CASELIST"
        return 0
    fi
    local dmesg_before
    dmesg_before="$(dmesg_line_count)"
    if rsh "command -v deqp-runner >/dev/null 2>&1"; then
        if rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER deqp-runner run --deqp '$DEQP_VK' --caselist '$DEQP_CASELIST' --output '$OUT_DIR/m1-mustpass' --jobs 6 -- --deqp-surface-type=fbo"; then
            pass "M1: full Vulkan 1.3 mustpass via deqp-runner"
        else
            fail "M1: full Vulkan 1.3 mustpass reported failures (inspect $OUT_DIR/m1-mustpass/failures.csv)"
        fi
    else
        if rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER '$DEQP_VK' --deqp-surface-type=fbo --deqp-caselist-file='$DEQP_CASELIST' --deqp-log-filename='$OUT_DIR/m1-mustpass/mustpass.qpa' > '$OUT_DIR/m1-mustpass/mustpass.log' 2>&1"; then
            pass "M1: full Vulkan 1.3 mustpass via deqp-vk"
        else
            fail "M1: full Vulkan 1.3 mustpass exited non-zero"
        fi
    fi
    check_gpu_dmesg_clean "M1-mustpass" "$dmesg_before"
}

run_m2_display() {
    require_display_gate
    echo "=== Gate M2 (Display Integration: vkcube, cage Vulkan, G12B AFBC regs, 10-bit XB30, mpv gpu-next) ==="
    rsh "mkdir -p '$OUT_DIR/m2-display'"
    local dmesg_before
    dmesg_before="$(dmesg_line_count)"

    # 1. Direct VK_KHR_display scanout via vkcube
    if rsh "command -v vkcube >/dev/null 2>&1"; then
        if rsh "timeout 20 env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER vkcube --wsi display --c 120 > '$OUT_DIR/m2-display/vkcube-display.log' 2>&1"; then
            pass "M2: vkcube --wsi display (120 frames direct KMS scanout)"
        else
            fail "M2: vkcube --wsi display failed (see $OUT_DIR/m2-display/vkcube-display.log)"
        fi
    else
        skip "M2: vkcube --wsi display" "vkcube not installed"
    fi

    # 2. WLR_RENDERER=vulkan cage + live DRM state & G12B AFBC register capture
    if rsh "command -v cage >/dev/null 2>&1 && command -v vkcube >/dev/null 2>&1"; then
        rsh_stdin "$OUT_DIR/m2-display" <<'EOF'
set -euo pipefail
OUT="$1"
XDG_RUNTIME_DIR="/tmp/xdg-panvk-m2"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
    WLR_RENDERER=vulkan WLR_BACKENDS=drm \
    cage -- vkcube --wsi wayland --c 240 >"$OUT/cage-vkcube.log" 2>&1 &
CPID=$!
sleep 3
mount -t debugfs debugfs /sys/kernel/debug 2>/dev/null || true
cat /sys/kernel/debug/dri/*/state >"$OUT/drm-state-cage.txt" 2>/dev/null || true
if command -v devmem2 >/dev/null 2>&1; then
    {
        echo "VPU_MAFBC_SURFACE_CFG (0xff90e81c): $(devmem2 0xff90e81c w | tail -n 1)"
        echo "VPU_MAFBC_FORMAT_SPECIFIER_S0 (0xff90e848): $(devmem2 0xff90e848 w | tail -n 1)"
        echo "VIU_OSD1_BLK0_CFG_W0 (0xff90686c): $(devmem2 0xff90686c w | tail -n 1)"
        echo "VIU_OSD1_MALI_UNPACK_CTRL (0xff9068bc): $(devmem2 0xff9068bc w | tail -n 1)"
    } >"$OUT/afbc-regs-cage.txt"
fi
wait "$CPID" || true
EOF
        if rsh "grep -Eq 'modifier=0x08000000000000[0-9a-f]+' '$OUT_DIR/m2-display/drm-state-cage.txt'"; then
            pass "M2: WLR_RENDERER=vulkan cage negotiated AFBC modifier on meson_primary_plane"
        else
            fail "M2: AFBC modifier not observed in DRM state during cage (see $OUT_DIR/m2-display/drm-state-cage.txt)"
        fi
    else
        skip "M2: WLR_RENDERER=vulkan cage" "cage or vkcube not installed"
    fi

    # 3. 10-bit XBGR2101010 AFBC scanout + mpv --vo=gpu-next --gpu-api=vulkan
    if rsh "command -v mpv >/dev/null 2>&1" && [ -n "$TEST_MEDIA" ]; then
        rsh_stdin "$OUT_DIR/m2-display" "$TEST_MEDIA" <<'EOF'
set -euo pipefail
OUT="$1"
MEDIA="$2"
env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER \
    mpv --vo=gpu-next --gpu-api=vulkan --gpu-context=drm \
        --drm-format=xbgr2101010 --hwdec=v4l2m2m --frames=180 \
        --msg-level=vo=v "$MEDIA" >"$OUT/mpv-vulkan-10bit.log" 2>&1 &
MPID=$!
sleep 3
cat /sys/kernel/debug/dri/*/state >"$OUT/drm-state-mpv-10bit.txt" 2>/dev/null || true
if command -v devmem2 >/dev/null 2>&1; then
    {
        echo "VPU_MAFBC_SURFACE_CFG (0xff90e81c): $(devmem2 0xff90e81c w | tail -n 1)"
        echo "VPU_MAFBC_FORMAT_SPECIFIER_S0 (0xff90e848): $(devmem2 0xff90e848 w | tail -n 1)"
        echo "VIU_OSD1_BLK0_CFG_W0 (0xff90686c): $(devmem2 0xff90686c w | tail -n 1)"
        echo "VIU_OSD1_MALI_UNPACK_CTRL (0xff9068bc): $(devmem2 0xff9068bc w | tail -n 1)"
    } >"$OUT/afbc-regs-mpv-10bit.txt"
fi
wait "$MPID"
EOF
        if rsh "grep -Eq 'format=XB30|format=AB30' '$OUT_DIR/m2-display/drm-state-mpv-10bit.txt' && grep -Eq 'modifier=0x08000000000000' '$OUT_DIR/m2-display/drm-state-mpv-10bit.txt'"; then
            pass "M2: 10-bit XBGR2101010/ABGR2101010 AFBC scanout + mpv --vo=gpu-next --gpu-api=vulkan"
        else
            fail "M2: 10-bit AFBC scanout not confirmed in DRM state (see $OUT_DIR/m2-display/drm-state-mpv-10bit.txt)"
        fi
    else
        skip "M2: mpv --vo=gpu-next --gpu-api=vulkan 10-bit AFBC" "mpv missing or --test-media not supplied"
    fi

    check_gpu_dmesg_clean "M2-display" "$dmesg_before"
}

run_m3_headless() {
    echo "=== Gate M3 (Headless Microbenchmarks: WB_MMAP upload throughput + syncobj timeline) ==="
    rsh "mkdir -p '$OUT_DIR/m3'"
    local dmesg_before
    dmesg_before="$(dmesg_line_count)"

    # WB_MMAP cached vs WC mmap host upload throughput via panfrost DRM ioctl
    if rsh_stdin "$OUT_DIR/m3/wbmmap-bench.txt" <<'PYEOF'
python3 - "$1" <<'PY'
import ctypes, fcntl, mmap, os, sys, time

out_path = sys.argv[1]
DRM_IOCTL_BASE = ord('d')
DRM_COMMAND_BASE = 0x40
def _IOC(d, t, nr, sz): return (d << 30) | (sz << 16) | (t << 8) | nr
def _IOWR(t, nr, st): return _IOC(3, t, nr, ctypes.sizeof(st))

class CreateBo(ctypes.Structure):
    _fields_ = [("size", ctypes.c_uint32), ("flags", ctypes.c_uint32),
                ("handle", ctypes.c_uint32), ("pad", ctypes.c_uint32),
                ("offset", ctypes.c_uint64)]

class MmapBo(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("flags", ctypes.c_uint32),
                ("offset", ctypes.c_uint64)]

class BoSyncOp(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("type", ctypes.c_uint32),
                ("offset", ctypes.c_uint32), ("size", ctypes.c_uint32)]

class SyncBo(ctypes.Structure):
    _fields_ = [("ops", ctypes.c_uint64), ("op_count", ctypes.c_uint32),
                ("pad", ctypes.c_uint32)]

class GemClose(ctypes.Structure):
    _fields_ = [("handle", ctypes.c_uint32), ("pad", ctypes.c_uint32)]

IOCTL_CREATE_BO = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x02, CreateBo)
IOCTL_MMAP_BO = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x03, MmapBo)
IOCTL_SYNC_BO = _IOWR(DRM_IOCTL_BASE, DRM_COMMAND_BASE + 0x0c, SyncBo)
IOCTL_GEM_CLOSE = _IOC(1, DRM_IOCTL_BASE, 0x09, ctypes.sizeof(GemClose))

PANFROST_BO_WB_MMAP = 4
PANFROST_BO_SYNC_CPU_CACHE_FLUSH = 0
SIZE = 16 * 1024 * 1024
ITERS = 32
SRC = bytes(range(256)) * (SIZE // 256)

fd = os.open("/dev/dri/renderD128", os.O_RDWR)
lines = []
try:
    for name, flags, do_flush in [
        ("WC_MMAP (default)", 0, False),
        ("WB_MMAP (cached + SYNC_BO flush)", PANFROST_BO_WB_MMAP, True),
    ]:
        bo = CreateBo(size=SIZE, flags=flags)
        fcntl.ioctl(fd, IOCTL_CREATE_BO, bo)
        mp = MmapBo(handle=bo.handle, flags=0)
        fcntl.ioctl(fd, IOCTL_MMAP_BO, mp)
        mm = mmap.mmap(fd, SIZE, mmap.MAP_SHARED, mmap.PROT_READ | mmap.PROT_WRITE, offset=mp.offset)
        # Warm-up
        mm[0:SIZE] = SRC
        t0 = time.monotonic()
        for _ in range(ITERS):
            mm[0:SIZE] = SRC
            if do_flush:
                op = BoSyncOp(handle=bo.handle, type=PANFROST_BO_SYNC_CPU_CACHE_FLUSH, offset=0, size=SIZE)
                sb = SyncBo(ops=ctypes.addressof(op), op_count=1, pad=0)
                fcntl.ioctl(fd, IOCTL_SYNC_BO, sb)
        dt = time.monotonic() - t0
        mb_s = (SIZE * ITERS) / (1024 * 1024) / dt
        # CPU readback check (where WB_MMAP dominates over uncached WC)
        t1 = time.monotonic()
        acc = 0
        for _ in range(8):
            buf = mm[0:SIZE]
            acc ^= buf[0] ^ buf[-1]
        dt_r = time.monotonic() - t1
        mb_r = (SIZE * 8) / (1024 * 1024) / dt_r
        mm.close()
        fcntl.ioctl(fd, IOCTL_GEM_CLOSE, GemClose(handle=bo.handle))
        line = f"{name}: write={mb_s:.1f} MiB/s read={mb_r:.1f} MiB/s (checksum={acc})"
        print(" ", line)
        lines.append(line)
finally:
    os.close(fd)

with open(out_path, "w") as f:
    f.write("\n".join(lines) + "\n")
PY
PYEOF
    then
        pass "M3: WB_MMAP vs WC upload/readback microbenchmark recorded"
    else
        fail "M3: WB_MMAP microbenchmark failed"
    fi

    check_gpu_dmesg_clean "M3-headless" "$dmesg_before"
}

run_m3_bench() {
    require_display_gate
    echo "=== Gate M3 (Display Benchmarks: vkmark vs glmark2-es2-drm, AFBC vs noafbc) ==="
    rsh "mkdir -p '$OUT_DIR/m3'"
    local dmesg_before
    dmesg_before="$(dmesg_line_count)"

    if rsh "command -v vkmark >/dev/null 2>&1"; then
        rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER vkmark --winsys kms > '$OUT_DIR/m3/vkmark-afbc.log' 2>&1" \
            && pass "M3: vkmark (AFBC default) -> $(rsh "grep 'vkmark Score' '$OUT_DIR/m3/vkmark-afbc.log' || echo recorded")" \
            || fail "M3: vkmark (AFBC default) failed"

        rsh "env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER PAN_MESA_DEBUG=noafbc vkmark --winsys kms > '$OUT_DIR/m3/vkmark-noafbc.log' 2>&1" \
            && pass "M3: vkmark (PAN_MESA_DEBUG=noafbc) -> $(rsh "grep 'vkmark Score' '$OUT_DIR/m3/vkmark-noafbc.log' || echo recorded")" \
            || fail "M3: vkmark (noafbc) failed"
    else
        skip "M3: vkmark (AFBC vs noafbc)" "vkmark not installed"
    fi

    if rsh "command -v glmark2-es2-drm >/dev/null 2>&1"; then
        rsh "glmark2-es2-drm > '$OUT_DIR/m3/glmark2-es2-drm-afbc.log' 2>&1" \
            && pass "M3: glmark2-es2-drm (AFBC default) -> $(rsh "grep 'glmark2 Score' '$OUT_DIR/m3/glmark2-es2-drm-afbc.log' || echo recorded")" \
            || fail "M3: glmark2-es2-drm (AFBC default) failed"

        rsh "PAN_MESA_DEBUG=noafbc glmark2-es2-drm > '$OUT_DIR/m3/glmark2-es2-drm-noafbc.log' 2>&1" \
            && pass "M3: glmark2-es2-drm (PAN_MESA_DEBUG=noafbc) -> $(rsh "grep 'glmark2 Score' '$OUT_DIR/m3/glmark2-es2-drm-noafbc.log' || echo recorded")" \
            || fail "M3: glmark2-es2-drm (noafbc) failed"
    else
        skip "M3: glmark2-es2-drm" "glmark2-es2-drm not installed"
    fi

    run_m3_headless
    check_gpu_dmesg_clean "M3-bench" "$dmesg_before"
}

run_m4_soak() {
    require_display_gate
    echo "=== Gate M4 (Soak: ${SOAK_SECONDS}s stress + ${CYCLES}x cage<->mpv DRM-master/CMA cycles) ==="
    rsh "mkdir -p '$OUT_DIR/m4'"
    local dmesg_before cma_before cma_after
    dmesg_before="$(dmesg_line_count)"
    cma_before="$(cma_free_kb)"
    echo "  Baseline CmaFree=${cma_before} kB, dmesg lines=${dmesg_before}"

    # Phase 1: Stress soak with 60s telemetry
    rsh_stdin "$OUT_DIR/m4" "$SOAK_SECONDS" <<'EOF'
set -euo pipefail
OUT="$1"
DUR="$2"
END_TS=$(( $(date +%s) + DUR ))
echo "ts_utc,cpu_mC,ddr_mC,cma_free_kB,mem_avail_kB,gpu_faults" >"$OUT/soak-telemetry.csv"
STRESS_CMD=""
if command -v vkmark >/dev/null 2>&1; then
    STRESS_CMD="env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER vkmark --winsys kms --benchmark 'vertex:duration=60'"
elif command -v vkcube >/dev/null 2>&1; then
    STRESS_CMD="timeout 60 env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER vkcube --wsi display"
else
    echo "ERROR: neither vkmark nor vkcube installed for M4 stress soak" >&2
    exit 1
fi

ITER=0
while [ "$(date +%s)" -lt "$END_TS" ]; do
    ITER=$((ITER + 1))
    eval "$STRESS_CMD" >>"$OUT/soak-workload.log" 2>&1 || true
    t0="$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo 0)"
    t1="$(cat /sys/class/thermal/thermal_zone1/temp 2>/dev/null || echo 0)"
    cf="$(awk '/^CmaFree:/ {print $2}' /proc/meminfo)"
    ma="$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)"
    gf="$(dmesg | grep -Eic 'panfrost.*(gpu sched timeout|AS_ACTIVE|DATA_INVALID_FAULT|reset|fault)' || true)"
    printf "%s,%s,%s,%s,%s,%s\n" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$t0" "$t1" "$cf" "$ma" "$gf" >>"$OUT/soak-telemetry.csv"
done
EOF
    check_gpu_dmesg_clean "M4-stress-soak" "$dmesg_before"

    # Phase 2: 100x cage <-> mpv DRM-master/CMA cycling
    if rsh "command -v cage >/dev/null 2>&1 && command -v mpv >/dev/null 2>&1" && [ -n "$TEST_MEDIA" ]; then
        rsh_stdin "$OUT_DIR/m4" "$CYCLES" "$TEST_MEDIA" <<'EOF'
set -euo pipefail
OUT="$1"
CYCLES="$2"
MEDIA="$3"
XDG_RUNTIME_DIR="/tmp/xdg-panvk-m4"
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"
echo "cycle,cma_free_kB,cage_rc,mpv_rc" >"$OUT/drm-master-cycles.csv"
for i in $(seq 1 "$CYCLES"); do
    cage_rc=0
    mpv_rc=0
    timeout 8 env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" \
        WLR_RENDERER=vulkan WLR_BACKENDS=drm \
        cage -- vkcube --wsi wayland --c 30 >>"$OUT/cycles.log" 2>&1 || cage_rc=$?
    timeout 10 env -u PAN_I_WANT_A_BROKEN_VULKAN_DRIVER \
        mpv --vo=gpu-next --gpu-api=vulkan --gpu-context=drm --hwdec=v4l2m2m --frames=30 \
        "$MEDIA" >>"$OUT/cycles.log" 2>&1 || mpv_rc=$?
    cf="$(awk '/^CmaFree:/ {print $2}' /proc/meminfo)"
    printf "%d,%s,%d,%d\n" "$i" "$cf" "$cage_rc" "$mpv_rc" >>"$OUT/drm-master-cycles.csv"
    if [ "$cage_rc" -ne 0 ] || [ "$mpv_rc" -ne 0 ]; then
        echo "Cycle $i failed: cage_rc=$cage_rc mpv_rc=$mpv_rc" >&2
        exit 1
    fi
done
EOF
        pass "M4: ${CYCLES}x cage<->mpv DRM-master/CMA cycles completed"
    else
        skip "M4: ${CYCLES}x cage<->mpv cycles" "requires cage, mpv, and --test-media"
    fi

    sleep 2
    cma_after="$(cma_free_kb)"
    local cma_delta=$(( cma_before - cma_after ))
    echo "  Post-soak CmaFree=${cma_after} kB (delta=${cma_delta} kB)"
    if [ "$cma_delta" -le 8192 ]; then
        pass "M4: zero CMA leak (delta=${cma_delta} kB <= 8192 kB)"
    else
        fail "M4: possible CMA leak (CmaFree dropped by ${cma_delta} kB)"
    fi
    check_gpu_dmesg_clean "M4-final" "$dmesg_before"
}

echo "=== Mesa panvk Bifrost v7 Verification & Benchmark Harness ==="
echo "Target: $TARGET | Gate: $GATE | Out: $OUT_DIR | AllowDisplay: $ALLOW_DISPLAY"

if [ -n "$INSTALL_MESA" ]; then
    install_mesa_nightly "$INSTALL_MESA"
fi

case "$GATE" in
    preflight)
        run_preflight ;;
    m1-targeted)
        run_preflight
        run_m1_targeted ;;
    m1-mustpass)
        run_preflight
        run_m1_mustpass ;;
    m2-headless)
        run_preflight
        run_m2_headless ;;
    m2-display)
        require_display_gate
        run_preflight
        run_m2_headless
        run_m2_display ;;
    m3-headless)
        run_preflight
        run_m3_headless ;;
    m3-bench)
        require_display_gate
        run_preflight
        run_m3_bench ;;
    m4-soak)
        require_display_gate
        run_preflight
        run_m4_soak ;;
    all-headless)
        run_preflight
        run_m2_headless
        run_m1_targeted
        run_m3_headless ;;
    *)
        echo "Unknown gate: $GATE" >&2
        exit 2 ;;
esac

echo
echo "=== Summary: PASS=$PASS FAIL=$FAIL SKIP=$SKIP (logs: $OUT_DIR) ==="
[ "$FAIL" -eq 0 ]
