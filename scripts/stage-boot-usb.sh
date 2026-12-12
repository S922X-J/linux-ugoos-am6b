#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

# Non-destructive boot-kit staging script for Ugoos AM6B+ (Amlogic S922X-J / G12B).
#
# Prepares a staging directory containing:
#   <STAGE_DIR>/boot/           - FAT32 partition 1 payload (cfgload, cfgload_env,
#                                 Image, meson-g12b-ugoos-am6b-plus.dtb, optional uInitrd)
#   <STAGE_DIR>/rootfs-overlay/ - Linux rootfs overlay (modules, optional firmware,
#                                 dovi-drm-test, am6b-firstboot-check.sh)
#
# Safety invariants:
#   - NEVER writes to raw block devices (/dev/*).
#   - NEVER generates aml_autoscript or emits U-Boot saveenv/defenv commands.
#   - Uses RAM load addresses above secmon (0x05000000..0x07300000) and
#     ramoops@7400000 (0x07400000..0x07500000) so warm-reboot pstore logs survive.

SCRIPT_NAME=$(basename -- "$0")
REPO_ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)

BUILD_DIR=""
STAGE_DIR=""
MODULES_PATH=""
INITRD_PATH=""
FIRMWARE_DIR=""
TOOLS_DIR="$REPO_ROOT/tools"
ROOT_SPEC=""
ROOTFSTYPE="ext4"
EXTRA_CMDLINE=""
DTB_NAME="meson-g12b-ugoos-am6b-plus.dtb"
DRY_RUN=0

# Safe RAM addresses for Ugoos AM6B+ U-Boot 2015.01:
#   0x05000000..0x07300000 : BL31/BL32 secmon (no-map)
#   0x07400000..0x07500000 : ramoops@7400000 (1 MiB pstore ring)
#   0x08080000..~0x0c000000: uncompressed ARM64 Image (~35-60 MiB)
#   0x10000000             : FDT (< fdt_high=0x20000000)
#   0x13000000             : optional uInitrd (< fb_addr=0x3d800000)
KERNEL_ADDR_R="0x08080000"
FDT_ADDR_R="0x10000000"
RAMDISK_ADDR_R="0x13000000"

usage() {
    cat <<EOF
Usage:
  bash scripts/$SCRIPT_NAME [OPTIONS] BUILD_DIR STAGE_DIR
  bash scripts/$SCRIPT_NAME --build-dir DIR --stage-dir DIR [OPTIONS]

Stage a non-destructive Ugoos AM6B+ USB/microSD mainline boot kit into STAGE_DIR.
This script ONLY writes to a normal directory and NEVER touches block devices.

Options:
  --build-dir DIR      Kernel build output dir (from scripts/build-am6b.sh or flat dir
                       containing Image and $DTB_NAME)
  --stage-dir DIR      Target staging directory (must NOT be under /dev)
  --modules PATH       Kernel modules tree (usr/lib/modules/... or lib/modules/...)
                       or tarball (.tar/.tar.gz/.tar.xz/.tar.zst)
  --initrd PATH        Optional initrd/initramfs image (wrapped as uInitrd if raw)
  --firmware-dir DIR   Optional firmware directory to copy into rootfs-overlay/usr/lib/firmware
  --tools-dir DIR      Path to tools directory (default: $REPO_ROOT/tools)
  --root SPEC          Kernel root= argument (required; without --initrd use
                       PARTUUID=<disksig>-02 from blkid, PARTLABEL=... on GPT,
                       or /dev/mmcblkXp2; LABEL=/UUID= require --initrd)
  --rootfstype TYPE    Kernel rootfstype= argument (default: $ROOTFSTYPE)
  --extra-cmdline STR  Extra kernel command-line parameters appended to bootargs
  --dtb-name FILE      DTB filename (default: $DTB_NAME)
  --dry-run            Validate inputs and print planned staging actions without writing
  -h, --help           Show this help message
EOF
}

die() {
    echo "ERROR: $*" >&2
    exit 1
}

warn() {
    echo "WARN: $*" >&2
}

info() {
    echo "==> $*"
}

POSITIONAL=()
while [ "$#" -gt 0 ]; do
    case "$1" in
        --build-dir)
            [ "$#" -ge 2 ] || die "--build-dir requires an argument"
            BUILD_DIR="$2"
            shift 2
            ;;
        --stage-dir)
            [ "$#" -ge 2 ] || die "--stage-dir requires an argument"
            STAGE_DIR="$2"
            shift 2
            ;;
        --modules)
            [ "$#" -ge 2 ] || die "--modules requires an argument"
            MODULES_PATH="$2"
            shift 2
            ;;
        --initrd)
            [ "$#" -ge 2 ] || die "--initrd requires an argument"
            INITRD_PATH="$2"
            shift 2
            ;;
        --firmware-dir)
            [ "$#" -ge 2 ] || die "--firmware-dir requires an argument"
            FIRMWARE_DIR="$2"
            shift 2
            ;;
        --tools-dir)
            [ "$#" -ge 2 ] || die "--tools-dir requires an argument"
            TOOLS_DIR="$2"
            shift 2
            ;;
        --root)
            [ "$#" -ge 2 ] || die "--root requires an argument"
            ROOT_SPEC="$2"
            shift 2
            ;;
        --rootfstype)
            [ "$#" -ge 2 ] || die "--rootfstype requires an argument"
            ROOTFSTYPE="$2"
            shift 2
            ;;
        --extra-cmdline)
            [ "$#" -ge 2 ] || die "--extra-cmdline requires an argument"
            EXTRA_CMDLINE="$2"
            shift 2
            ;;
        --dtb-name)
            [ "$#" -ge 2 ] || die "--dtb-name requires an argument"
            DTB_NAME="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            while [ "$#" -gt 0 ]; do
                POSITIONAL+=("$1")
                shift
            done
            ;;
        -*)
            die "Unknown option: $1 (use --help for usage)"
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done

if [ "${#POSITIONAL[@]}" -gt 0 ]; then
    if [ -z "$BUILD_DIR" ]; then
        BUILD_DIR="${POSITIONAL[0]}"
        if [ "${#POSITIONAL[@]}" -ge 2 ] && [ -z "$STAGE_DIR" ]; then
            STAGE_DIR="${POSITIONAL[1]}"
        fi
        if [ "${#POSITIONAL[@]}" -gt 2 ]; then
            die "Too many positional arguments"
        fi
    elif [ -z "$STAGE_DIR" ] && [ "${#POSITIONAL[@]}" -eq 1 ]; then
        STAGE_DIR="${POSITIONAL[0]}"
    else
        die "Unexpected positional arguments: ${POSITIONAL[*]}"
    fi
fi

[ -n "$BUILD_DIR" ] || { usage >&2; die "BUILD_DIR is required"; }
[ -n "$STAGE_DIR" ] || { usage >&2; die "STAGE_DIR is required"; }
[ -n "$ROOT_SPEC" ] || { usage >&2; die "--root SPEC is required (without --initrd, use PARTUUID=<disksig>-02 from 'blkid', PARTLABEL=<name> on GPT, or /dev/mmcblkXp2; LABEL=/UUID= require --initrd)"; }

# Reject raw block/character devices and dangerous system paths unconditionally.
case "$STAGE_DIR" in
    /|/dev|/dev/*|/flash|/flash/*|/boot|/boot/*|/sys|/sys/*|/proc|/proc/*)
        die "Refusing to stage into unsafe/device path: $STAGE_DIR"
        ;;
esac
if [ -b "$STAGE_DIR" ] || [ -c "$STAGE_DIR" ]; then
    die "Refusing to write to device node: $STAGE_DIR"
fi
if [ -L "$STAGE_DIR" ]; then
    die "Refusing to stage into symlink path: $STAGE_DIR"
fi

[ -d "$BUILD_DIR" ] || die "BUILD_DIR does not exist or is not a directory: $BUILD_DIR"
BUILD_DIR=$(cd -- "$BUILD_DIR" && pwd -P)

find_first_file() {
    local candidate
    for candidate in "$@"; do
        if [ -f "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

IMAGE_SRC=$(find_first_file \
    "$BUILD_DIR/build/arch/arm64/boot/Image" \
    "$BUILD_DIR/arch/arm64/boot/Image" \
    "$BUILD_DIR/Image") || die "Could not locate ARM64 Image in $BUILD_DIR"

DTB_SRC=$(find_first_file \
    "$BUILD_DIR/build/arch/arm64/boot/dts/amlogic/$DTB_NAME" \
    "$BUILD_DIR/arch/arm64/boot/dts/amlogic/$DTB_NAME" \
    "$BUILD_DIR/$DTB_NAME") || die "Could not locate $DTB_NAME in $BUILD_DIR"

# Sanity-check ARM64 Image magic ("ARM\x64" at offset 56) and FDT magic (0xd00dfeed at offset 0).
verify_binary_headers() {
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$IMAGE_SRC" "$DTB_SRC" <<'PY'
import struct, sys

img_path, dtb_path = sys.argv[1], sys.argv[2]
with open(img_path, "rb") as f:
    hdr = f.read(64)
if len(hdr) < 64 or hdr[56:60] != b"ARM\x64":
    sys.stderr.write(f"ERROR: {img_path} does not have ARM64 Image magic ('ARM\\x64' at offset 56)\n")
    sys.exit(1)

with open(dtb_path, "rb") as f:
    magic = f.read(4)
if magic != b"\xd0\x0d\xfe\xed":
    sys.stderr.write(f"ERROR: {dtb_path} is not a raw FDT (expected 0xd00dfeed magic)\n")
    sys.exit(1)
PY
    else
        warn "python3 not found; skipping ARM64 Image / FDT header magic check"
    fi
}

verify_binary_headers

# Auto-discover modules archive or tree if --modules was not supplied.
if [ -z "$MODULES_PATH" ]; then
    for cand in \
        "$BUILD_DIR/modules.tar.zst" \
        "$BUILD_DIR/modules.tar.xz" \
        "$BUILD_DIR/modules.tar.gz" \
        "$BUILD_DIR/modules.tgz" \
        "$BUILD_DIR/modules.tar" \
        "$BUILD_DIR/modules/usr/lib/modules" \
        "$BUILD_DIR/modules/lib/modules" \
        "$BUILD_DIR/usr/lib/modules" \
        "$BUILD_DIR/lib/modules"; do
        if [ -e "$cand" ]; then
            MODULES_PATH="$cand"
            break
        fi
    done
fi

if [ -n "$MODULES_PATH" ] && [ ! -e "$MODULES_PATH" ]; then
    die "Specified --modules path does not exist: $MODULES_PATH"
fi

if [ -n "$INITRD_PATH" ] && [ ! -f "$INITRD_PATH" ]; then
    die "Specified --initrd file does not exist: $INITRD_PATH"
fi

# Mainline block/early-lookup.c cannot resolve filesystem LABEL= or UUID= without an initramfs.
if [ -z "$INITRD_PATH" ]; then
    case "$ROOT_SPEC" in
        LABEL=*|UUID=*|label=*|uuid=*)
            die "root=${ROOT_SPEC} cannot resolve without an initramfs (block/early-lookup.c only supports PARTUUID=, PARTLABEL= [GPT only], /dev/..., and maj:min). Use --root PARTUUID=<disksig>-02 (from 'blkid'), --root PARTLABEL=<name> (GPT only), --root /dev/mmcblkXp2, or pass --initrd <path>."
            ;;
    esac
fi

if [ -n "$FIRMWARE_DIR" ] && [ ! -d "$FIRMWARE_DIR" ]; then
    die "Specified --firmware-dir does not exist: $FIRMWARE_DIR"
fi

# Detect ELF aarch64 binary safely before staging prebuilt tools.
is_arm64_elf() {
    local bin="$1"
    [ -f "$bin" ] || return 1
    if command -v python3 >/dev/null 2>&1; then
        python3 - "$bin" <<'PY'
import struct, sys
with open(sys.argv[1], "rb") as f:
    hdr = f.read(20)
if len(hdr) >= 20 and hdr[:4] == b"\x7fELF" and hdr[4] == 2 and hdr[5] == 1:
    e_machine = struct.unpack("<H", hdr[18:20])[0]
    sys.exit(0 if e_machine == 183 else 1)  # EM_AARCH64 = 183
sys.exit(1)
PY
        return $?
    fi
    if command -v file >/dev/null 2>&1; then
        file -b "$bin" | grep -qiE 'ELF 64-bit.*ARM aarch64'
        return $?
    fi
    return 1
}

# Build U-Boot legacy script image (IH_TYPE_SCRIPT) or ramdisk (IH_TYPE_RAMDISK).
# Uses mkimage if installed, otherwise pure Python 3 matching CoreELEC's observed
# U-Boot 2015.01 legacy header (magic=0x27051956, os=5, arch=22/ARM64, comp=0).
make_uboot_script() {
    local src_txt="$1"
    local out_scr="$2"
    local name="$3"

    if command -v mkimage >/dev/null 2>&1; then
        mkimage -A arm64 -O linux -T script -C none -n "$name" -d "$src_txt" "$out_scr" >/dev/null
        return 0
    fi

    command -v python3 >/dev/null 2>&1 || die "Need either 'mkimage' or 'python3' to build U-Boot legacy script $out_scr"
    python3 - "$src_txt" "$out_scr" "$name" <<'PY'
import os, struct, sys, zlib

src_path, out_path, name = sys.argv[1], sys.argv[2], sys.argv[3]
with open(src_path, "rb") as f:
    script = f.read()

# U-Boot IH_TYPE_SCRIPT payload: [uint32_be script_len][uint32_be 0][script_bytes]
payload = struct.pack(">II", len(script), 0) + script
dcrc = zlib.crc32(payload) & 0xFFFFFFFF
ts = int(os.environ.get("SOURCE_DATE_EPOCH", "0")) & 0xFFFFFFFF
name_bytes = name.encode("ascii", "replace")[:32].ljust(32, b"\x00")

# image_header_t: magic, hcrc, time, size, load, ep, dcrc, os(5=Linux), arch(22=ARM64), type(6=script), comp(0=none), name[32]
hdr_no_crc = struct.pack(
    ">IIIIIIIBBBB32s",
    0x27051956, 0, ts, len(payload), 0, 0, dcrc,
    5, 22, 6, 0, name_bytes,
)
hcrc = zlib.crc32(hdr_no_crc) & 0xFFFFFFFF
hdr = struct.pack(
    ">IIIIIIIBBBB32s",
    0x27051956, hcrc, ts, len(payload), 0, 0, dcrc,
    5, 22, 6, 0, name_bytes,
)
with open(out_path, "wb") as f:
    f.write(hdr)
    f.write(payload)
PY
}

make_uboot_initrd() {
    local src_rd="$1"
    local out_rd="$2"

    # If already a U-Boot legacy uImage (magic 0x27051956), copy verbatim.
    if command -v python3 >/dev/null 2>&1 && python3 - "$src_rd" <<'PY'
import sys
with open(sys.argv[1], "rb") as f:
    sys.exit(0 if f.read(4) == b"\x27\x05\x19\x56" else 1)
PY
    then
        cp -p -- "$src_rd" "$out_rd"
        return 0
    fi

    if command -v mkimage >/dev/null 2>&1; then
        mkimage -A arm64 -O linux -T ramdisk -C none -n "am6b-initrd" -d "$src_rd" "$out_rd" >/dev/null
        return 0
    fi

    command -v python3 >/dev/null 2>&1 || die "Need either 'mkimage' or 'python3' to wrap initrd into uInitrd"
    python3 - "$src_rd" "$out_rd" <<'PY'
import os, struct, sys, zlib

src_path, out_path = sys.argv[1], sys.argv[2]
with open(src_path, "rb") as f:
    payload = f.read()

dcrc = zlib.crc32(payload) & 0xFFFFFFFF
ts = int(os.environ.get("SOURCE_DATE_EPOCH", "0")) & 0xFFFFFFFF
name_bytes = b"am6b-initrd".ljust(32, b"\x00")
# IH_OS_LINUX=5, IH_ARCH_ARM64=22, IH_TYPE_RAMDISK=2, IH_COMP_NONE=0
hdr_no_crc = struct.pack(
    ">IIIIIIIBBBB32s",
    0x27051956, 0, ts, len(payload), 0, 0, dcrc,
    5, 22, 2, 0, name_bytes,
)
hcrc = zlib.crc32(hdr_no_crc) & 0xFFFFFFFF
hdr = struct.pack(
    ">IIIIIIIBBBB32s",
    0x27051956, hcrc, ts, len(payload), 0, 0, dcrc,
    5, 22, 2, 0, name_bytes,
)
with open(out_path, "wb") as f:
    f.write(hdr)
    f.write(payload)
PY
}

sha256_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$@"
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$@"
    else
        die "Neither sha256sum nor shasum is available"
    fi
}

# Compose clean mainline kernel bootargs (never appends vendor Android/CoreELEC ttyS0 args).
# DT ramoops@7400000 already registers the pstore RAM region; omit ramoops.* cmdline params
# to avoid duplicate registration, and set panic=10 so early panics warm-reboot and keep DRAM.
BASE_CMDLINE="console=ttyAML0,115200 console=tty0 earlycon=meson,0xff803000 no_console_suspend panic=10 root=${ROOT_SPEC} rootfstype=${ROOTFSTYPE} rootwait rw fsck.repair=yes pstore.backend=ramoops"
if [ -n "$EXTRA_CMDLINE" ]; then
    FULL_CMDLINE="${BASE_CMDLINE} ${EXTRA_CMDLINE}"
else
    FULL_CMDLINE="${BASE_CMDLINE}"
fi

# Dry-run summary before mutating STAGE_DIR.
info "Staging configuration:"
echo "  BUILD_DIR      : $BUILD_DIR"
echo "  STAGE_DIR      : $STAGE_DIR"
echo "  Image          : $IMAGE_SRC"
echo "  DTB            : $DTB_SRC"
echo "  Modules        : ${MODULES_PATH:-<none found; see warning below>}"
echo "  Initrd         : ${INITRD_PATH:-<none>}"
echo "  Firmware dir   : ${FIRMWARE_DIR:-<none>}"
echo "  Tools dir      : $TOOLS_DIR"
echo "  Kernel cmdline : $FULL_CMDLINE"

if [ "$DRY_RUN" -eq 1 ]; then
    echo "DRY-RUN: validation succeeded; no files written."
    exit 0
fi

BOOT_DIR="$STAGE_DIR/boot"
OVERLAY_DIR="$STAGE_DIR/rootfs-overlay"
mkdir -p -- "$BOOT_DIR" "$OVERLAY_DIR/usr/local/bin" "$OVERLAY_DIR/usr/local/src/am6b-tools"

# 1. Copy kernel Image, DTB, and optional uInitrd into boot/.
info "Staging boot/ kernel and DTB"
cp -p -- "$IMAGE_SRC" "$BOOT_DIR/Image"
cp -p -- "$DTB_SRC" "$BOOT_DIR/$DTB_NAME"

HAVE_INITRD=0
if [ -n "$INITRD_PATH" ]; then
    info "Staging boot/uInitrd from $INITRD_PATH"
    make_uboot_initrd "$INITRD_PATH" "$BOOT_DIR/uInitrd"
    HAVE_INITRD=1
fi

# 2. Generate U-Boot 2015.01 cfgload.txt, cfgload (legacy script), and cfgload_env fallback.
# Matches live AM6B+ saved env hooks:
#   cfgloadsd=if fatload mmc 0:1 ${loadaddr} cfgload; then setenv device mmc; setenv devnr 0; setenv partnr 1; source ${loadaddr}; autoscr ${loadaddr}; run cfgload_env; fi
#   cfgloadusb=if fatload usb 0:1 ${loadaddr} cfgload; then setenv device usb; setenv devnr 0; setenv partnr 1; source ${loadaddr}; autoscr ${loadaddr}; run cfgload_env; fi
#   cfgload_env=if fatload ${device} 0:1 ${loadaddr} cfgload_env; then env import -t ${loadaddr} ${filesize}; run ceboot; fi
info "Generating U-Boot cfgload and cfgload_env (non-persistent; no saveenv)"

if [ "$HAVE_INITRD" -eq 1 ]; then
    BOOT_LOAD_BLOCK=$(cat <<EOF
if fatload \${device} \${devnr}:\${partnr} \${kernel_addr_r} Image; then
  if fatload \${device} \${devnr}:\${partnr} \${fdt_addr_r} ${DTB_NAME}; then
    if fatload \${device} \${devnr}:\${partnr} \${ramdisk_addr_r} uInitrd; then
      echo "AM6B-BOOT: booting Image + uInitrd + ${DTB_NAME} via booti"
      booti \${kernel_addr_r} \${ramdisk_addr_r} \${fdt_addr_r}
    else
      echo "AM6B-BOOT: ERROR failed to load uInitrd from \${device} \${devnr}:\${partnr}"
    fi
  else
    echo "AM6B-BOOT: ERROR failed to load ${DTB_NAME} from \${device} \${devnr}:\${partnr}"
  fi
else
  echo "AM6B-BOOT: ERROR failed to load Image from \${device} \${devnr}:\${partnr}"
fi
EOF
)
    CEBOOT_LINE="if test \"\${device}\" = \"\"; then setenv device usb; fi; if test \"\${devnr}\" = \"\"; then setenv devnr 0; fi; if test \"\${partnr}\" = \"\"; then setenv partnr 1; fi; setenv kernel_addr_r ${KERNEL_ADDR_R}; setenv fdt_addr_r ${FDT_ADDR_R}; setenv ramdisk_addr_r ${RAMDISK_ADDR_R}; setenv bootargs \"${FULL_CMDLINE}\"; if fatload \${device} \${devnr}:\${partnr} \${kernel_addr_r} Image; then if fatload \${device} \${devnr}:\${partnr} \${fdt_addr_r} ${DTB_NAME}; then if fatload \${device} \${devnr}:\${partnr} \${ramdisk_addr_r} uInitrd; then booti \${kernel_addr_r} \${ramdisk_addr_r} \${fdt_addr_r}; fi; fi; fi; echo \"AM6B-BOOT: cfgload_env load/boot failed\""
else
    BOOT_LOAD_BLOCK=$(cat <<EOF
if fatload \${device} \${devnr}:\${partnr} \${kernel_addr_r} Image; then
  if fatload \${device} \${devnr}:\${partnr} \${fdt_addr_r} ${DTB_NAME}; then
    echo "AM6B-BOOT: booting Image + ${DTB_NAME} via booti"
    booti \${kernel_addr_r} - \${fdt_addr_r}
  else
    echo "AM6B-BOOT: ERROR failed to load ${DTB_NAME} from \${device} \${devnr}:\${partnr}"
  fi
else
  echo "AM6B-BOOT: ERROR failed to load Image from \${device} \${devnr}:\${partnr}"
fi
EOF
)
    CEBOOT_LINE="if test \"\${device}\" = \"\"; then setenv device usb; fi; if test \"\${devnr}\" = \"\"; then setenv devnr 0; fi; if test \"\${partnr}\" = \"\"; then setenv partnr 1; fi; setenv kernel_addr_r ${KERNEL_ADDR_R}; setenv fdt_addr_r ${FDT_ADDR_R}; setenv bootargs \"${FULL_CMDLINE}\"; if fatload \${device} \${devnr}:\${partnr} \${kernel_addr_r} Image; then if fatload \${device} \${devnr}:\${partnr} \${fdt_addr_r} ${DTB_NAME}; then booti \${kernel_addr_r} - \${fdt_addr_r}; fi; fi; echo \"AM6B-BOOT: cfgload_env load/boot failed\""
fi

cat > "$BOOT_DIR/cfgload.txt" <<EOF
# Ugoos AM6B+ mainline Linux boot script (non-persistent RAM-only boot)
if test "\${device}" = ""; then setenv device usb; fi
if test "\${devnr}" = ""; then setenv devnr 0; fi
if test "\${partnr}" = ""; then setenv partnr 1; fi

echo "AM6B-BOOT: device=\${device} devnr=\${devnr} partnr=\${partnr}"

setenv kernel_addr_r ${KERNEL_ADDR_R}
setenv fdt_addr_r ${FDT_ADDR_R}
setenv ramdisk_addr_r ${RAMDISK_ADDR_R}

setenv bootargs "${FULL_CMDLINE}"

${BOOT_LOAD_BLOCK}
EOF

make_uboot_script "$BOOT_DIR/cfgload.txt" "$BOOT_DIR/cfgload" "am6b-mainline-cfgload"
printf 'ceboot=%s\n' "$CEBOOT_LINE" > "$BOOT_DIR/cfgload_env"

# Explicitly guarantee no aml_autoscript exists in boot/.
rm -f -- "$BOOT_DIR/aml_autoscript"

# 3. Stage kernel modules into rootfs-overlay/usr/lib/modules/ (merged-/usr safe).
if [ -n "$MODULES_PATH" ]; then
    info "Staging kernel modules from $MODULES_PATH into rootfs-overlay/usr/lib/modules"
    mkdir -p -- "$OVERLAY_DIR/usr/lib/modules"
    if [ -d "$MODULES_PATH" ]; then
        if [ -d "$MODULES_PATH/usr/lib/modules" ]; then
            cp -a -- "$MODULES_PATH/usr/lib/modules/." "$OVERLAY_DIR/usr/lib/modules/"
        elif [ -d "$MODULES_PATH/lib/modules" ]; then
            cp -a -- "$MODULES_PATH/lib/modules/." "$OVERLAY_DIR/usr/lib/modules/"
        else
            cp -a -- "$MODULES_PATH/." "$OVERLAY_DIR/usr/lib/modules/"
        fi
    else
        MOD_TMP=$(mktemp -d "${TMPDIR:-/tmp}/am6b-modules.XXXXXX")
        trap 'rm -rf -- "${MOD_TMP:-}"' EXIT
        case "$MODULES_PATH" in
            *.tar.zst)
                tar --zstd -xf "$MODULES_PATH" -C "$MOD_TMP"
                ;;
            *.tar.xz|*.txz)
                tar -xJf "$MODULES_PATH" -C "$MOD_TMP"
                ;;
            *.tar.gz|*.tgz)
                tar -xzf "$MODULES_PATH" -C "$MOD_TMP"
                ;;
            *.tar)
                tar -xf "$MODULES_PATH" -C "$MOD_TMP"
                ;;
            *)
                die "Unsupported modules archive format: $MODULES_PATH"
                ;;
        esac
        if [ -d "$MOD_TMP/usr/lib/modules" ]; then
            cp -a -- "$MOD_TMP/usr/lib/modules/." "$OVERLAY_DIR/usr/lib/modules/"
        elif [ -d "$MOD_TMP/lib/modules" ]; then
            cp -a -- "$MOD_TMP/lib/modules/." "$OVERLAY_DIR/usr/lib/modules/"
        else
            cp -a -- "$MOD_TMP/." "$OVERLAY_DIR/usr/lib/modules/"
            warn "Modules tarball did not contain lib/modules/ or usr/lib/modules/; extracted top-level entries into usr/lib/modules/"
        fi
        rm -rf -- "$MOD_TMP"
        MOD_TMP=""
        trap - EXIT
    fi
else
    warn "No modules tree or tarball found in $BUILD_DIR."
    if [ -d "$BUILD_DIR/build" ] && [ -d "$BUILD_DIR/src" ]; then
        warn "To produce a modules tree from a build-am6b.sh output dir, run inside the ARM64 build container:"
        warn "  make -C $BUILD_DIR/src O=$BUILD_DIR/build INSTALL_MOD_PATH=$BUILD_DIR/modules modules_install"
        warn "Then re-run $SCRIPT_NAME with --modules $BUILD_DIR/modules"
    fi
fi

# 4. Stage optional firmware directory into rootfs-overlay/usr/lib/firmware/ (merged-/usr safe).
if [ -n "$FIRMWARE_DIR" ]; then
    info "Staging firmware from $FIRMWARE_DIR into rootfs-overlay/usr/lib/firmware"
    mkdir -p -- "$OVERLAY_DIR/usr/lib/firmware"
    cp -a -- "$FIRMWARE_DIR/." "$OVERLAY_DIR/usr/lib/firmware/"
fi

# 5. Stage userspace test tools (source + prebuilt ARM64 binaries if present).
info "Staging userspace Dolby Vision test tools"
if [ -d "$TOOLS_DIR" ]; then
    for src in dovi-drm-test.c dovi-fel-play.c README.md; do
        if [ -f "$TOOLS_DIR/$src" ]; then
            cp -p -- "$TOOLS_DIR/$src" "$OVERLAY_DIR/usr/local/src/am6b-tools/$src"
        fi
    done
else
    warn "Tools directory not found: $TOOLS_DIR"
fi

for bin_name in dovi-drm-test dovi-fel-play; do
    staged_bin=0
    for bin_cand in \
        "$BUILD_DIR/$bin_name" \
        "$BUILD_DIR/tools/$bin_name" \
        "$TOOLS_DIR/$bin_name"; do
        if is_arm64_elf "$bin_cand"; then
            cp -p -- "$bin_cand" "$OVERLAY_DIR/usr/local/bin/$bin_name"
            chmod 0755 "$OVERLAY_DIR/usr/local/bin/$bin_name"
            staged_bin=1
            break
        fi
    done
    if [ "$bin_name" = "dovi-drm-test" ] && [ "$staged_bin" -eq 0 ]; then
        warn "No prebuilt ARM64 dovi-drm-test binary found; source copied to /usr/local/src/am6b-tools/dovi-drm-test.c"
    fi
done

# 6. Write target-side am6b-firstboot-check.sh diagnostic script.
info "Generating target-side am6b-firstboot-check.sh"
cat > "$OVERLAY_DIR/usr/local/bin/am6b-firstboot-check.sh" <<'EOF'
#!/usr/bin/env bash
set -uo pipefail

# Target-side first-boot diagnostic collector for Ugoos AM6B+ mainline Linux.
# Captures hardware bring-up evidence into a report directory without modifying
# eMMC or persistent bootloader state.

TS=$(date -u '+%Y%m%dT%H%M%SZ' 2>/dev/null || echo 'unknown-time')
OUT_DIR="${1:-/tmp/am6b-firstboot-${TS}}"
mkdir -p -- "$OUT_DIR"

SUMMARY="$OUT_DIR/00-summary.txt"
: > "$SUMMARY"

log_summary() {
    printf '%s\n' "$*" | tee -a "$SUMMARY"
}

run_section() {
    local outfile="$1"
    local title="$2"
    shift 2
    {
        printf '=== %s ===\n' "$title"
        "$@" 2>&1 || printf '[exit=%d]\n' "$?"
        printf '\n'
    } >> "$outfile"
}

log_summary "Ugoos AM6B+ First-Boot Diagnostic Report"
log_summary "Timestamp (UTC): $TS"
log_summary "Output Dir     : $OUT_DIR"
log_summary ""

# 1. System, DT identity, memory, and CPU count
SYS_FILE="$OUT_DIR/01-system.txt"
: > "$SYS_FILE"
run_section "$SYS_FILE" "uname -a" uname -a
run_section "$SYS_FILE" "/proc/cmdline" cat /proc/cmdline
if [ -r /proc/device-tree/model ]; then
    MODEL=$(tr '\0' '\n' < /proc/device-tree/model | head -n 1)
    printf '=== DT model ===\n%s\n\n' "$MODEL" >> "$SYS_FILE"
    log_summary "[INFO] DT model      : $MODEL"
fi
if [ -r /proc/device-tree/compatible ]; then
    COMPAT=$(tr '\0' ' ' < /proc/device-tree/compatible)
    printf '=== DT compatible ===\n%s\n\n' "$COMPAT" >> "$SYS_FILE"
    log_summary "[INFO] DT compatible : $COMPAT"
fi
run_section "$SYS_FILE" "CPU online" cat /sys/devices/system/cpu/online
run_section "$SYS_FILE" "/proc/meminfo (top 20)" head -n 20 /proc/meminfo
run_section "$SYS_FILE" "/proc/iomem (System RAM & reserved)" grep -E 'System RAM|reserved|Kernel' /proc/iomem

# 2. Full dmesg + filtered bring-up highlights
DMESG_FILE="$OUT_DIR/02-dmesg.txt"
DMESG_FILT="$OUT_DIR/02-dmesg-filtered.txt"
if dmesg -T > "$DMESG_FILE" 2>/dev/null || dmesg > "$DMESG_FILE" 2>/dev/null; then
    grep -iE 'error|fail|warn|oops|bug|call trace|pstore|ramoops|meson|dovi|dw-hdmi|vdec|brcmfmac|bluetooth|hym8563|es8388|rtl8211|dwmac|pwm|thermal|firmware' "$DMESG_FILE" > "$DMESG_FILT" || true
    log_summary "[PASS] dmesg captured ($(wc -l < "$DMESG_FILE") lines)"
else
    log_summary "[WARN] Could not read dmesg (run as root)"
fi

# 3. pstore / ramoops check
PSTORE_FILE="$OUT_DIR/03-pstore-ramoops.txt"
: > "$PSTORE_FILE"
run_section "$PSTORE_FILE" "ls -la /sys/fs/pstore" ls -la /sys/fs/pstore
if [ -d /sys/module/ramoops/parameters ]; then
    {
        printf '=== /sys/module/ramoops/parameters ===\n'
        for p in /sys/module/ramoops/parameters/*; do
            [ -r "$p" ] && printf '%s=%s\n' "$(basename "$p")" "$(cat "$p" 2>/dev/null)"
        done
        printf '\n'
    } >> "$PSTORE_FILE"
fi
if [ -d /sys/fs/pstore ]; then
    PSTORE_COUNT=$(find /sys/fs/pstore -maxdepth 1 -type f 2>/dev/null | wc -l | tr -d ' ')
    if [ "$PSTORE_COUNT" -gt 0 ]; then
        mkdir -p -- "$OUT_DIR/pstore"
        cp -a -- /sys/fs/pstore/* "$OUT_DIR/pstore/" 2>/dev/null || true
        log_summary "[INFO] /sys/fs/pstore contains $PSTORE_COUNT file(s) (copied to $OUT_DIR/pstore/)"
    else
        log_summary "[INFO] /sys/fs/pstore mounted/present (0 files)"
    fi
else
    log_summary "[WARN] /sys/fs/pstore not present"
fi

# 4. DRM connectors, EDID, modes, and state
DRM_FILE="$OUT_DIR/04-drm-edid.txt"
: > "$DRM_FILE"
run_section "$DRM_FILE" "/sys/class/drm" ls -la /sys/class/drm
for conn in /sys/class/drm/card*-*; do
    [ -d "$conn" ] || continue
    cname=$(basename "$conn")
    cstatus=$(cat "$conn/status" 2>/dev/null || echo "unknown")
    log_summary "[INFO] DRM connector $cname: $cstatus"
    {
        printf '=== %s (status=%s) ===\n' "$cname" "$cstatus"
        [ -r "$conn/modes" ] && { printf 'modes:\n'; cat "$conn/modes"; }
        if [ -r "$conn/edid" ]; then
            edid_size=$(wc -c < "$conn/edid" 2>/dev/null || echo 0)
            printf 'edid (%s bytes):\n' "$edid_size"
            if [ "$edid_size" -gt 0 ]; then
                if command -v hexdump >/dev/null 2>&1; then
                    hexdump -C "$conn/edid"
                elif command -v od >/dev/null 2>&1; then
                    od -tx1 -An "$conn/edid"
                fi
            fi
        fi
        printf '\n'
    } >> "$DRM_FILE"
done
if command -v modetest >/dev/null 2>&1; then
    run_section "$DRM_FILE" "modetest -M meson" modetest -M meson
fi
if [ -r /sys/kernel/debug/dri/0/state ]; then
    run_section "$DRM_FILE" "debugfs dri/0/state" cat /sys/kernel/debug/dri/0/state
fi

# 5. Dolby Vision DRM properties check (dovi-drm-test --list)
DOVI_FILE="$OUT_DIR/05-dovi-drm-test.txt"
: > "$DOVI_FILE"
DOVI_BIN=""
if command -v dovi-drm-test >/dev/null 2>&1; then
    DOVI_BIN=$(command -v dovi-drm-test)
elif [ -x /usr/local/bin/dovi-drm-test ]; then
    DOVI_BIN=/usr/local/bin/dovi-drm-test
elif [ -f /usr/local/src/am6b-tools/dovi-drm-test.c ] && command -v cc >/dev/null 2>&1; then
    if cc -std=c11 -O2 -Wall -Wextra -Werror /usr/local/src/am6b-tools/dovi-drm-test.c -o /tmp/dovi-drm-test 2>>"$DOVI_FILE"; then
        DOVI_BIN=/tmp/dovi-drm-test
    fi
fi

if [ -n "$DOVI_BIN" ]; then
    if "$DOVI_BIN" --list > "$DOVI_FILE" 2>&1; then
        log_summary "[PASS] dovi-drm-test --list succeeded:"
        sed 's/^/       /' "$DOVI_FILE" | tee -a "$SUMMARY"
    else
        log_summary "[WARN] dovi-drm-test --list failed (see 05-dovi-drm-test.txt)"
    fi
else
    printf 'dovi-drm-test binary not found and no compiler available to build /usr/local/src/am6b-tools/dovi-drm-test.c\n' > "$DOVI_FILE"
    log_summary "[WARN] dovi-drm-test not available"
fi

# 6. ALSA audio (ES8388, HDMI I2S/S/PDIF, TOSLINK)
AUDIO_FILE="$OUT_DIR/06-audio.txt"
: > "$AUDIO_FILE"
run_section "$AUDIO_FILE" "/proc/asound/cards" cat /proc/asound/cards
run_section "$AUDIO_FILE" "/proc/asound/pcm" cat /proc/asound/pcm
if command -v aplay >/dev/null 2>&1; then
    run_section "$AUDIO_FILE" "aplay -l" aplay -l
    run_section "$AUDIO_FILE" "aplay -L" aplay -L
    log_summary "[PASS] aplay -l captured"
else
    log_summary "[WARN] aplay not installed (captured /proc/asound/* only)"
fi

# 7. V4L2 video decoder (meson-vdec)
V4L2_FILE="$OUT_DIR/07-v4l2-vdec.txt"
: > "$V4L2_FILE"
run_section "$V4L2_FILE" "/dev/video*" ls -la /dev/video*
if command -v v4l2-ctl >/dev/null 2>&1; then
    run_section "$V4L2_FILE" "v4l2-ctl --list-devices" v4l2-ctl --list-devices
    for vdev in /dev/video*; do
        [ -c "$vdev" ] || continue
        run_section "$V4L2_FILE" "v4l2-ctl -d $vdev --info --list-formats-ext --list-formats-out-ext" \
            v4l2-ctl -d "$vdev" --info --list-formats-ext --list-formats-out-ext
    done
    log_summary "[PASS] v4l2-ctl --list-formats-ext captured"
else
    log_summary "[WARN] v4l2-ctl not installed"
fi

# 8. Networking, Wi-Fi (BCM43752), Bluetooth, and firmware presence
NET_FILE="$OUT_DIR/08-network-radio.txt"
: > "$NET_FILE"
if command -v ip >/dev/null 2>&1; then
    run_section "$NET_FILE" "ip a" ip a
    run_section "$NET_FILE" "ip -s link" ip -s link
    log_summary "[PASS] ip a captured"
else
    run_section "$NET_FILE" "/sys/class/net" ls -la /sys/class/net
fi
if command -v ethtool >/dev/null 2>&1; then
    for iface in eth0 end0; do
        [ -d "/sys/class/net/$iface" ] && run_section "$NET_FILE" "ethtool $iface" ethtool "$iface"
    done
fi
command -v iw >/dev/null 2>&1 && run_section "$NET_FILE" "iw dev" iw dev
command -v rfkill >/dev/null 2>&1 && run_section "$NET_FILE" "rfkill list" rfkill list
command -v hciconfig >/dev/null 2>&1 && run_section "$NET_FILE" "hciconfig -a" hciconfig -a
run_section "$NET_FILE" "Installed brcm/meson firmware" sh -c 'ls -la /lib/firmware/brcm/*43752* /lib/firmware/brcm/*4362* /lib/firmware/meson/vdec/* 2>&1 || true'

# 9. Thermal sensors, CPU OPPs, and PWM regulator voltages (VDDCPU_A / VDDCPU_B)
THERM_FILE="$OUT_DIR/09-thermal-opp-voltage.txt"
: > "$THERM_FILE"
{
    printf '=== Thermal Zones ===\n'
    for tz in /sys/class/thermal/thermal_zone*; do
        [ -d "$tz" ] || continue
        printf '%s: type=%s temp=%s\n' \
            "$(basename "$tz")" \
            "$(cat "$tz/type" 2>/dev/null || echo '?')" \
            "$(cat "$tz/temp" 2>/dev/null || echo '?')"
    done
    printf '\n=== CPUFreq Policies ===\n'
    for pol in /sys/devices/system/cpu/cpufreq/policy*; do
        [ -d "$pol" ] || continue
        printf '%s: cpus=%s gov=%s cur=%s avail=%s\n' \
            "$(basename "$pol")" \
            "$(cat "$pol/related_cpus" 2>/dev/null || echo '?')" \
            "$(cat "$pol/scaling_governor" 2>/dev/null || echo '?')" \
            "$(cat "$pol/scaling_cur_freq" 2>/dev/null || echo '?')" \
            "$(cat "$pol/scaling_available_frequencies" 2>/dev/null || echo '?')"
    done
    printf '\n=== Regulators ===\n'
    for reg in /sys/class/regulator/regulator.*; do
        [ -d "$reg" ] || continue
        rname=$(cat "$reg/name" 2>/dev/null || echo '?')
        ruv=$(cat "$reg/microvolts" 2>/dev/null || echo 'n/a')
        rstate=$(cat "$reg/state" 2>/dev/null || echo '?')
        printf '%s: name=%s microvolts=%s state=%s\n' "$(basename "$reg")" "$rname" "$ruv" "$rstate"
        case "$rname" in
            VDDCPU_A|VDDCPU_B)
                log_summary "[INFO] Regulator $rname: ${ruv} uV (state=$rstate)"
                ;;
        esac
    done
} >> "$THERM_FILE"

# 10. Storage (confirm eMMC untouched), RTC (HYM8563), USB, LEDs
MISC_FILE="$OUT_DIR/10-storage-rtc-usb-leds.txt"
: > "$MISC_FILE"
command -v lsblk >/dev/null 2>&1 && run_section "$MISC_FILE" "lsblk" lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT
run_section "$MISC_FILE" "mount" mount
command -v lsusb >/dev/null 2>&1 && run_section "$MISC_FILE" "lsusb" lsusb
for rtc in /sys/class/rtc/rtc*; do
    [ -d "$rtc" ] || continue
    printf '=== %s ===\nname=%s\ndate=%s %s\n\n' \
        "$(basename "$rtc")" \
        "$(cat "$rtc/name" 2>/dev/null || echo '?')" \
        "$(cat "$rtc/date" 2>/dev/null || echo '?')" \
        "$(cat "$rtc/time" 2>/dev/null || echo '?')" >> "$MISC_FILE"
done
run_section "$MISC_FILE" "LEDs" ls -la /sys/class/leds

log_summary ""
log_summary "Done. Full report saved in: $OUT_DIR"
EOF
chmod 0755 "$OVERLAY_DIR/usr/local/bin/am6b-firstboot-check.sh"

# 7. Write SHA-256 manifest for boot/ files.
info "Writing boot/SHA256SUMS"
(
    cd -- "$BOOT_DIR"
    rm -f -- SHA256SUMS
    boot_files=(cfgload cfgload.txt cfgload_env Image "$DTB_NAME")
    if [ "$HAVE_INITRD" -eq 1 ]; then
        boot_files+=(uInitrd)
    fi
    sha256_file "${boot_files[@]}" > SHA256SUMS
)

info "Staging complete: $STAGE_DIR"
echo "Next steps (see docs/boot-test-guide.md):"
echo "  1. Copy contents of $BOOT_DIR/ onto FAT32 partition 1 of a dedicated microSD or test USB drive."
echo "  2. Overlay $OVERLAY_DIR/ onto your Linux rootfs on partition 2 ($ROOT_SPEC) with:"
echo "       sudo rsync -aK \"$OVERLAY_DIR/\" /mnt/AM6B_ROOT/"
echo "     (rootfs-overlay uses usr/lib/{modules,firmware} for merged-/usr compatibility)."
echo "  3. Keep your existing CoreELEC USB untouched; do NOT copy aml_autoscript."
