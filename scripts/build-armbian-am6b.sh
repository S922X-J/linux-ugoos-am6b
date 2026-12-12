#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Reproducible Armbian USB image build driver for Ugoos AM6B+ (S922X-J / G12B).
#
# Keeps the pinned armbian/ git submodule 100% clean by archiving it into an
# isolated work directory, applying patches/armbian/series with --fuzz=0,
# staging all 66 kernel patches (patches/linux/0001..0066) and overlay tools
# into userpatches/, and invoking Armbian's compile.sh.
#
# Safety invariants:
#   - NEVER touches raw block devices (/dev/*).
#   - NEVER dirties the armbian/ or linux/ git submodules.
#   - Default boot partition omits aml_autoscript so stock eMMC U-Boot env is untouched.

set -euo pipefail

SCRIPT_NAME=$(basename -- "$0")
REPO_ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)

ARMBIAN_PIN="efa044f70c17183b177423cc7a9a9b9c58c0e27c"
WORK_DIR=""
RELEASE="noble"
BUILD_DESKTOP="no"
BUILD_MINIMAL="no"
BRANCH="edge"
PREBUILT_KERNEL_DIR=""
LOCAL_LINUX_REPO=""
FIRMWARE_DIR=""
SSH_PUBKEY=""
INCLUDE_AML_AUTOSCRIPT="no"
STAGE_ONLY=0
USE_DOCKER="yes"
EXTRA_COMPILE_ARGS=()

usage() {
    cat <<EOF
Usage:
  bash scripts/${SCRIPT_NAME} --work-dir DIR [OPTIONS] [-- EXTRA_COMPILE_SH_ARGS...]

Build (or stage) a bootable Armbian USB image for the Ugoos AM6B+ running our
mainline v7.2.11 66-patch kernel without dirtying the armbian/ submodule.

Options:
  --work-dir DIR            Isolated output/work directory (required; must be outside armbian/)
  --release NAME            Armbian userspace release: noble | bookworm | trixie (default: ${RELEASE})
  --desktop yes|no          Build desktop image (default: ${BUILD_DESKTOP})
  --minimal yes|no          Build minimal CLI image (default: ${BUILD_MINIMAL})
  --prebuilt-kernel-dir DIR Fast mode: inject prebuilt Image + DTB + modules instead of building Linux
  --local-linux-repo DIR    Optional local Linux git repo (avoids cloning kernel.org)
  --firmware-dir DIR        Optional firmware dir copied into /usr/lib/firmware (e.g. meson/vdec/)
  --ssh-pubkey FILE         Optional SSH public key installed to /root/.ssh/authorized_keys
  --include-aml-autoscript  Opt-in: also include toothpick-recovery aml_autoscript on /boot
  --no-docker               Run compile.sh natively on an aarch64 Linux host (PREFER_DOCKER=no)
  --stage-only              Archive armbian/, apply patches/armbian/series, stage userpatches/, then exit
  -h, --help                Show this help message
EOF
}

die() {
    echo "ERROR: $*" >&2
    exit 1
}

info() {
    echo "==> $*"
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --work-dir)
            [ "$#" -ge 2 ] || die "--work-dir requires an argument"
            WORK_DIR="$2"
            shift 2
            ;;
        --release)
            [ "$#" -ge 2 ] || die "--release requires an argument"
            RELEASE="$2"
            shift 2
            ;;
        --desktop)
            [ "$#" -ge 2 ] || die "--desktop requires an argument"
            BUILD_DESKTOP="$2"
            shift 2
            ;;
        --minimal)
            [ "$#" -ge 2 ] || die "--minimal requires an argument"
            BUILD_MINIMAL="$2"
            shift 2
            ;;
        --prebuilt-kernel-dir)
            [ "$#" -ge 2 ] || die "--prebuilt-kernel-dir requires an argument"
            PREBUILT_KERNEL_DIR="$2"
            shift 2
            ;;
        --local-linux-repo)
            [ "$#" -ge 2 ] || die "--local-linux-repo requires an argument"
            LOCAL_LINUX_REPO="$2"
            shift 2
            ;;
        --firmware-dir)
            [ "$#" -ge 2 ] || die "--firmware-dir requires an argument"
            FIRMWARE_DIR="$2"
            shift 2
            ;;
        --ssh-pubkey)
            [ "$#" -ge 2 ] || die "--ssh-pubkey requires an argument"
            SSH_PUBKEY="$2"
            shift 2
            ;;
        --include-aml-autoscript)
            INCLUDE_AML_AUTOSCRIPT="yes"
            shift
            ;;
        --no-docker)
            USE_DOCKER="no"
            shift
            ;;
        --stage-only)
            STAGE_ONLY=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            while [ "$#" -gt 0 ]; do
                EXTRA_COMPILE_ARGS+=("$1")
                shift
            done
            ;;
        *)
            die "Unknown argument: $1 (use --help)"
            ;;
    esac
done

[ -n "${WORK_DIR}" ] || { usage >&2; die "--work-dir is required"; }

case "${WORK_DIR}" in
    /|/dev|/dev/*|/boot|/boot/*|/flash|/flash/*)
        die "Refusing unsafe --work-dir: ${WORK_DIR}"
        ;;
esac

ARMBIAN_SUBMOD="${REPO_ROOT}/armbian"
[ -d "${ARMBIAN_SUBMOD}/.git" ] || [ -f "${ARMBIAN_SUBMOD}/.git" ] || die "armbian/ submodule not initialized at ${ARMBIAN_SUBMOD}"

ACTUAL_PIN=$(git -C "${ARMBIAN_SUBMOD}" rev-parse HEAD)
if [ "${ACTUAL_PIN}" != "${ARMBIAN_PIN}" ]; then
    die "armbian/ submodule pin mismatch: expected ${ARMBIAN_PIN}, got ${ACTUAL_PIN}"
fi
if [ -n "$(git -C "${ARMBIAN_SUBMOD}" status --porcelain)" ]; then
    die "armbian/ submodule working tree is dirty; keep it clean and put changes in patches/armbian/"
fi

mkdir -p -- "${WORK_DIR}"
WORK_DIR=$(cd -- "${WORK_DIR}" && pwd -P)

case "${WORK_DIR}/" in
    "${ARMBIAN_SUBMOD}/"*)
        die "--work-dir must be outside ${ARMBIAN_SUBMOD}"
        ;;
esac

ARMBIAN_WORK="${WORK_DIR}/armbian"
USERPATCHES="${WORK_DIR}/userpatches"

info "Archiving pinned armbian submodule (${ARMBIAN_PIN:0:12}) -> ${ARMBIAN_WORK}"
rm -rf -- "${ARMBIAN_WORK}" "${USERPATCHES}"
mkdir -p -- "${ARMBIAN_WORK}" "${USERPATCHES}"
git -C "${ARMBIAN_SUBMOD}" archive "${ARMBIAN_PIN}" | tar -x -C "${ARMBIAN_WORK}"

# Initialize a minimal git repo in the archived worktree (Armbian compile.sh inspects git metadata).
git -C "${ARMBIAN_WORK}" init -q
git -C "${ARMBIAN_WORK}" config user.name "AM6B Builder"
git -C "${ARMBIAN_WORK}" config user.email "builder@local"
git -C "${ARMBIAN_WORK}" add -A
git -C "${ARMBIAN_WORK}" commit -q -m "armbian base ${ARMBIAN_PIN}"

info "Applying patches/armbian/series with --fuzz=0"
while IFS= read -r patch_name; do
    [ -n "${patch_name}" ] || continue
    case "${patch_name}" in
        \#*) continue ;;
    esac
    info "  applying ${patch_name}"
    patch --batch --fuzz=0 -p1 -d "${ARMBIAN_WORK}" -i "${REPO_ROOT}/patches/armbian/${patch_name}"
done < "${REPO_ROOT}/patches/armbian/series"

# Stage all 66 mainline v7.2.11 kernel patches into userpatches/kernel/am6b-v7.2.11/.
info "Staging patches/linux/series into ${USERPATCHES}/kernel/am6b-v7.2.11"
mkdir -p -- "${USERPATCHES}/kernel/am6b-v7.2.11"
PATCH_COUNT=0
while IFS= read -r patch_name; do
    [ -n "${patch_name}" ] || continue
    case "${patch_name}" in
        \#*) continue ;;
    esac
    cp -p -- "${REPO_ROOT}/patches/linux/${patch_name}" "${USERPATCHES}/kernel/am6b-v7.2.11/${patch_name}"
    PATCH_COUNT=$((PATCH_COUNT + 1))
done < "${REPO_ROOT}/patches/linux/series"
info "Staged ${PATCH_COUNT} Linux kernel patches"

# Stage customize-image.sh and overlay assets (tools, scripts, optional firmware & SSH key).
info "Staging armbian-overlay/customize-image.sh and tools overlay"
cp -p -- "${REPO_ROOT}/armbian-overlay/customize-image.sh" "${USERPATCHES}/customize-image.sh"
chmod 0755 "${USERPATCHES}/customize-image.sh"

mkdir -p -- "${USERPATCHES}/overlay/tools" "${USERPATCHES}/overlay/scripts"
for f in dovi-fel-play.c dovi-drm-test.c vdec-test.c am6b-hw-probe.c README.md; do
    if [ -f "${REPO_ROOT}/tools/${f}" ]; then
        cp -p -- "${REPO_ROOT}/tools/${f}" "${USERPATCHES}/overlay/tools/${f}"
    fi
done
for s in hw-reg-oracle.py hw-verify.sh; do
    if [ -f "${REPO_ROOT}/scripts/${s}" ]; then
        cp -p -- "${REPO_ROOT}/scripts/${s}" "${USERPATCHES}/overlay/scripts/${s}"
    fi
done
if [ -d "${REPO_ROOT}/armbian-overlay/usr/share/alsa/ucm2" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/usr/share/alsa/ucm2"
    cp -a -- "${REPO_ROOT}/armbian-overlay/usr/share/alsa/ucm2/." "${USERPATCHES}/overlay/usr/share/alsa/ucm2/"
fi
if [ -d "${REPO_ROOT}/armbian-overlay/etc" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/etc"
    cp -a -- "${REPO_ROOT}/armbian-overlay/etc/." "${USERPATCHES}/overlay/etc/"
fi
if [ -d "${REPO_ROOT}/armbian-overlay/usr/local/bin" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/usr/local/bin"
    cp -a -- "${REPO_ROOT}/armbian-overlay/usr/local/bin/." "${USERPATCHES}/overlay/usr/local/bin/"
fi
if [ -d "${REPO_ROOT}/armbian-overlay/usr/local/sbin" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/usr/local/sbin"
    cp -a -- "${REPO_ROOT}/armbian-overlay/usr/local/sbin/." "${USERPATCHES}/overlay/usr/local/sbin/"
fi
if [ -f "${REPO_ROOT}/armbian-overlay/README-JELLYFIN-KIOSK.md" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/doc"
    cp -p -- "${REPO_ROOT}/armbian-overlay/README-JELLYFIN-KIOSK.md" "${USERPATCHES}/overlay/doc/README-JELLYFIN-KIOSK.md"
fi
if [ -d "${REPO_ROOT}/patches/ffmpeg" ]; then
    mkdir -p -- "${USERPATCHES}/overlay/ffmpeg-patches"
    cp -a -- "${REPO_ROOT}/patches/ffmpeg/." "${USERPATCHES}/overlay/ffmpeg-patches/"
fi

if [ -n "${FIRMWARE_DIR}" ]; then
    [ -d "${FIRMWARE_DIR}" ] || die "--firmware-dir not found: ${FIRMWARE_DIR}"
    info "Staging firmware from ${FIRMWARE_DIR}"
    mkdir -p -- "${USERPATCHES}/overlay/firmware"
    cp -a -- "${FIRMWARE_DIR}/." "${USERPATCHES}/overlay/firmware/"
fi

if [ -n "${SSH_PUBKEY}" ]; then
    [ -f "${SSH_PUBKEY}" ] || die "--ssh-pubkey not found: ${SSH_PUBKEY}"
    info "Staging SSH authorized_keys from ${SSH_PUBKEY}"
    cp -p -- "${SSH_PUBKEY}" "${USERPATCHES}/overlay/authorized_keys"
fi

# Compose compile.sh invocation arguments.
COMPILE_ARGS=(
    build
    "BOARD=ugoos-am6b-plus"
    "BRANCH=${BRANCH}"
    "RELEASE=${RELEASE}"
    "BUILD_MINIMAL=${BUILD_MINIMAL}"
    "BUILD_DESKTOP=${BUILD_DESKTOP}"
    "KERNEL_CONFIGURE=no"
    "EXPERT=yes"
    "EXTRAWIFI=no"
    "USERPATCHES_PATH=${USERPATCHES}"
    "PREFER_DOCKER=${USE_DOCKER}"
    "AM6B_INCLUDE_AML_AUTOSCRIPT=${INCLUDE_AML_AUTOSCRIPT}"
)

if [ -n "${PREBUILT_KERNEL_DIR}" ]; then
    [ -d "${PREBUILT_KERNEL_DIR}" ] || die "--prebuilt-kernel-dir not found: ${PREBUILT_KERNEL_DIR}"
    PREBUILT_KERNEL_DIR=$(cd -- "${PREBUILT_KERNEL_DIR}" && pwd -P)
    # Stage inside userpatches/overlay so it is always visible inside Armbian's Docker bind mount.
    info "Staging prebuilt kernel artifacts into ${USERPATCHES}/overlay/prebuilt-kernel"
    mkdir -p -- "${USERPATCHES}/overlay/prebuilt-kernel"
    PB_IMG=""
    for c in "${PREBUILT_KERNEL_DIR}/build/arch/arm64/boot/Image" "${PREBUILT_KERNEL_DIR}/arch/arm64/boot/Image" "${PREBUILT_KERNEL_DIR}/Image"; do
        if [ -f "${c}" ]; then PB_IMG="${c}"; break; fi
    done
    [ -n "${PB_IMG}" ] || die "Prebuilt ARM64 Image not found in ${PREBUILT_KERNEL_DIR}"
    PB_DTB=""
    for c in "${PREBUILT_KERNEL_DIR}/build/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb" "${PREBUILT_KERNEL_DIR}/arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb" "${PREBUILT_KERNEL_DIR}/meson-g12b-ugoos-am6b-plus.dtb"; do
        if [ -f "${c}" ]; then PB_DTB="${c}"; break; fi
    done
    [ -n "${PB_DTB}" ] || die "Prebuilt meson-g12b-ugoos-am6b-plus.dtb not found in ${PREBUILT_KERNEL_DIR}"
    cp -p -- "${PB_IMG}" "${USERPATCHES}/overlay/prebuilt-kernel/Image"
    cp -p -- "${PB_DTB}" "${USERPATCHES}/overlay/prebuilt-kernel/meson-g12b-ugoos-am6b-plus.dtb"
    for m in "${PREBUILT_KERNEL_DIR}/modules/lib/modules" "${PREBUILT_KERNEL_DIR}/modules/usr/lib/modules" "${PREBUILT_KERNEL_DIR}/lib/modules" "${PREBUILT_KERNEL_DIR}/usr/lib/modules"; do
        if [ -d "${m}" ]; then
            mkdir -p -- "${USERPATCHES}/overlay/prebuilt-kernel/lib/modules"
            cp -a -- "${m}/." "${USERPATCHES}/overlay/prebuilt-kernel/lib/modules/"
            break
        fi
    done
    COMPILE_ARGS+=("AM6B_PREBUILT_KERNEL_DIR=userpatches/overlay/prebuilt-kernel")
fi

if [ -n "${LOCAL_LINUX_REPO}" ]; then
    [ -d "${LOCAL_LINUX_REPO}" ] || die "--local-linux-repo not found: ${LOCAL_LINUX_REPO}"
    LOCAL_LINUX_REPO=$(cd -- "${LOCAL_LINUX_REPO}" && pwd -P)
    # Create a self-contained bare mirror inside userpatches/overlay (no external .git/modules indirection)
    # so Armbian's Docker container can fetch the pinned commit directly without host bind-mount failures.
    LINUX_PIN="a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea"
    MIRROR_DIR="${USERPATCHES}/overlay/linux-mirror.git"
    info "Creating self-contained bare git mirror of ${LINUX_PIN:0:12} -> ${MIRROR_DIR}"
    git init -q --bare "${MIRROR_DIR}"
    git -C "${LOCAL_LINUX_REPO}" push -q "${MIRROR_DIR}" "${LINUX_PIN}:refs/heads/am6b-v7.2.11"
    COMPILE_ARGS+=("AM6B_KERNELSOURCE=userpatches/overlay/linux-mirror.git" "AM6B_KERNELBRANCH=commit:${LINUX_PIN}")
fi

if [ "${#EXTRA_COMPILE_ARGS[@]}" -gt 0 ]; then
    COMPILE_ARGS+=("${EXTRA_COMPILE_ARGS[@]}")
fi

if [ "${STAGE_ONLY}" -eq 1 ]; then
    info "STAGE-ONLY complete. armbian/ submodule remains untouched."
    echo
    echo "Ready-to-run build command:"
    printf '  (cd %q && ./compile.sh' "${ARMBIAN_WORK}"
    for a in "${COMPILE_ARGS[@]}"; do
        printf ' %q' "${a}"
    done
    printf ')\n'
    exit 0
fi

info "Invoking Armbian compile.sh in ${ARMBIAN_WORK}"
cd -- "${ARMBIAN_WORK}"
exec ./compile.sh "${COMPILE_ARGS[@]}"
