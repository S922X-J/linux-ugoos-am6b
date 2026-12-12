#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Build helper for patched Ubuntu Noble FFmpeg 6.1.1 with generic V4L2-M2M
# DRM_PRIME export and Amlogic FBC (AM21C / AM21C10) support on Ugoos AM6B+.
#
# Run natively on the Armbian Noble AM6B+ (or an arm64 Ubuntu Noble container):
#   bash patches/ffmpeg/build-ffmpeg-noble.sh --work-dir /var/tmp/ffmpeg-am6b
#   bash patches/ffmpeg/build-ffmpeg-noble.sh --work-dir /var/tmp/ffmpeg-am6b --install

set -euo pipefail

SCRIPT_DIR=$(cd -- "$(dirname -- "$0")" && pwd -P)
WORK_DIR=""
SOURCE_DIR=""
INSTALL_DEBS=0
INSTALL_APT_PIN=0
JOBS=$(nproc 2>/dev/null || echo 4)
DEB_SUFFIX="am6b2"

usage() {
    cat <<EOF
Usage:
  bash $(basename -- "$0") --work-dir DIR [OPTIONS]

Build Ubuntu Noble FFmpeg 6.1.1 Debian packages with patches/ffmpeg/series
applied at --fuzz=0 (generic V4L2-M2M DRM_PRIME + Amlogic AM21C/AM21C10).

Options:
  --work-dir DIR       Isolated build directory (required)
  --source-dir DIR     Optional unpacked Ubuntu ffmpeg 6.1.1 source directory
                       (default: fetch via 'apt-get source ffmpeg')
  --jobs N             Parallel build jobs (default: ${JOBS})
  --install            Install the resulting libav*/ffmpeg .deb packages via apt
                       and install /etc/apt/preferences.d/s922x-j-ffmpeg.pref
  --install-apt-pin    Install /etc/apt/preferences.d/s922x-j-ffmpeg.pref
                       (Pin-Priority: 1001 for Origin S922X-J) without building
  -h, --help           Show this help message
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
        --source-dir)
            [ "$#" -ge 2 ] || die "--source-dir requires an argument"
            SOURCE_DIR="$2"
            shift 2
            ;;
        --jobs)
            [ "$#" -ge 2 ] || die "--jobs requires an argument"
            JOBS="$2"
            shift 2
            ;;
        --install)
            INSTALL_DEBS=1
            INSTALL_APT_PIN=1
            shift
            ;;
        --install-apt-pin)
            INSTALL_APT_PIN=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "Unknown argument: $1 (use --help)"
            ;;
    esac
done

install_apt_pin() {
    local pref_src="${SCRIPT_DIR}/s922x-j-ffmpeg.pref"
    local pref_dst="/etc/apt/preferences.d/s922x-j-ffmpeg.pref"

    [ "$(id -u)" -eq 0 ] || die "Installing APT pin requires root"
    [ -f "${pref_src}" ] || die "Missing ${pref_src}"
    install -d -m 0755 /etc/apt/preferences.d
    install -m 0644 "${pref_src}" "${pref_dst}"
    info "Installed APT pin ${pref_dst} (Pin-Priority: 1001 for Origin S922X-J)"
}

if [ "${INSTALL_APT_PIN}" -eq 1 ] && [ -z "${WORK_DIR}" ]; then
    install_apt_pin
    exit 0
fi

[ -n "${WORK_DIR}" ] || { usage >&2; die "--work-dir is required"; }
[ -f "${SCRIPT_DIR}/series" ] || die "Missing ${SCRIPT_DIR}/series"

mkdir -p -- "${WORK_DIR}"
WORK_DIR=$(cd -- "${WORK_DIR}" && pwd -P)

ensure_deb_src() {
    if grep -RqsE '^[[:space:]]*deb-src[[:space:]]' /etc/apt/sources.list /etc/apt/sources.list.d/*.list 2>/dev/null; then
        return 0
    fi
    if grep -RqsE '^Types:.*deb-src' /etc/apt/sources.list.d/*.sources 2>/dev/null; then
        return 0
    fi

    info "Enabling Ubuntu Noble deb-src entries in /etc/apt/sources.list.d/ubuntu.sources"
    if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
        sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources
    else
        cat >/etc/apt/sources.list.d/am6b-ffmpeg-src.list <<'SRC'
deb-src http://ports.ubuntu.com/ubuntu-ports noble main universe
deb-src http://ports.ubuntu.com/ubuntu-ports noble-updates main universe
SRC
    fi
}

if [ -z "${SOURCE_DIR}" ]; then
    [ "$(id -u)" -eq 0 ] || die "Fetching build-deps via apt requires root (or pass --source-dir)"
    ensure_deb_src
    info "Installing FFmpeg build dependencies"
    apt-get update
    apt-get install -y --no-install-recommends dpkg-dev devscripts quilt fakeroot libdrm-dev
    apt-get build-dep -y ffmpeg

    info "Fetching Ubuntu Noble ffmpeg source package into ${WORK_DIR}"
    rm -rf -- "${WORK_DIR}/src"
    mkdir -p -- "${WORK_DIR}/src"
    (cd -- "${WORK_DIR}/src" && apt-get source ffmpeg)

    SOURCE_DIR=$(find "${WORK_DIR}/src" -mindepth 1 -maxdepth 1 -type d -name 'ffmpeg-*' | head -n 1)
    [ -n "${SOURCE_DIR}" ] || die "Failed to locate unpacked ffmpeg-* source directory"
else
    [ -d "${SOURCE_DIR}" ] || die "--source-dir not found: ${SOURCE_DIR}"
    SOURCE_DIR=$(cd -- "${SOURCE_DIR}" && pwd -P)
fi

info "Source tree: ${SOURCE_DIR}"
[ -d "${SOURCE_DIR}/debian/patches" ] || die "${SOURCE_DIR} is missing debian/patches (expected Debian/Ubuntu ffmpeg source)"

# Verify and register each patch in patches/ffmpeg/series cleanly with zero fuzz.
while IFS= read -r patch_name; do
    [ -n "${patch_name}" ] || continue
    case "${patch_name}" in
        \#*) continue ;;
    esac
    patch_file="${SCRIPT_DIR}/${patch_name}"
    [ -f "${patch_file}" ] || die "Missing patch: ${patch_file}"

    if grep -Fxq "${patch_name}" "${SOURCE_DIR}/debian/patches/series"; then
        info "Patch already registered in debian/patches/series: ${patch_name}"
        continue
    fi

    info "Applying ${patch_name} with --fuzz=0"
    patch --batch --fuzz=0 -p1 -d "${SOURCE_DIR}" -i "${patch_file}"
    cp -p -- "${patch_file}" "${SOURCE_DIR}/debian/patches/${patch_name}"
    printf '%s\n' "${patch_name}" >> "${SOURCE_DIR}/debian/patches/series"
done < "${SCRIPT_DIR}/series"

if ! head -n 1 "${SOURCE_DIR}/debian/changelog" | grep -q "${DEB_SUFFIX}"; then
    info "Recording local changelog suffix +${DEB_SUFFIX}"
    (
        cd -- "${SOURCE_DIR}"
        DEBFULLNAME="AM6B Builder" DEBEMAIL="builder@local" \
            dch --local "+${DEB_SUFFIX}" --distribution noble \
            "Add generic V4L2-M2M DRM_PRIME export and Amlogic AM21C/AM21C10 FBC support."
    )
fi

info "Building FFmpeg Debian binary packages (parallel=${JOBS}, nocheck)"
(
    cd -- "${SOURCE_DIR}"
    DEB_BUILD_OPTIONS="nocheck parallel=${JOBS}" \
        dpkg-buildpackage -b -uc -us
)

OUT_DIR=$(dirname -- "${SOURCE_DIR}")
info "Built packages in ${OUT_DIR}:"
ls -1 "${OUT_DIR}"/*ffmpeg*.deb "${OUT_DIR}"/libav*.deb "${OUT_DIR}"/libsw*.deb "${OUT_DIR}"/libpostproc*.deb 2>/dev/null || true

if [ "${INSTALL_DEBS}" -eq 1 ]; then
    [ "$(id -u)" -eq 0 ] || die "--install requires root"
    info "Installing built runtime FFmpeg/libav packages"
    RUNTIME_DEBS=()
    for pkg in "${OUT_DIR}"/*.deb; do
        case "$(basename -- "${pkg}")" in
            *-dbgsym_*|*-dev_*|*-doc_*|*-extra_*) continue ;;
            ffmpeg_*|libavcodec60_*|libavdevice60_*|libavfilter9_*|libavformat60_*|libavutil58_*|libpostproc57_*|libswresample4_*|libswscale7_*)
                RUNTIME_DEBS+=("${pkg}")
                ;;
        esac
    done
    [ "${#RUNTIME_DEBS[@]}" -gt 0 ] || die "No runtime FFmpeg .deb packages matched in ${OUT_DIR}"
    apt-get install -y --allow-downgrades "${RUNTIME_DEBS[@]}"
    if [ "${INSTALL_APT_PIN}" -eq 1 ]; then
        install_apt_pin
    fi
    info "Installed ${#RUNTIME_DEBS[@]} packages. Verify with: ffmpeg -decoders | grep v4l2m2m"
else
    echo
    echo "To install runtime packages on Armbian Noble:"
    echo "  sudo apt-get install -y --allow-downgrades \\"
    echo "    ${OUT_DIR}/ffmpeg_*.deb \\"
    echo "    ${OUT_DIR}/libavcodec60_*.deb \\"
    echo "    ${OUT_DIR}/libavdevice60_*.deb \\"
    echo "    ${OUT_DIR}/libavfilter9_*.deb \\"
    echo "    ${OUT_DIR}/libavformat60_*.deb \\"
    echo "    ${OUT_DIR}/libavutil58_*.deb \\"
    echo "    ${OUT_DIR}/libpostproc57_*.deb \\"
    echo "    ${OUT_DIR}/libswresample4_*.deb \\"
    echo "    ${OUT_DIR}/libswscale7_*.deb"
fi
