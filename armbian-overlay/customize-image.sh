#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Armbian customize-image.sh hook for Ugoos AM6B+ (S922X-J / G12B).
# Runs inside the target arm64 rootfs chroot with /tmp/overlay mounted from
# userpatches/overlay/.

set -euo pipefail

RELEASE="$1"
LINUXFAMILY="$2"
BOARD="$3"
BUILD_DESKTOP="$4"

echo "=== Ugoos AM6B+ customize-image.sh (release=${RELEASE} family=${LINUXFAMILY} board=${BOARD} desktop=${BUILD_DESKTOP}) ==="

export DEBIAN_FRONTEND=noninteractive

# 1. Install media, DRM/V4L2/ALSA/CEC verification, networking, and build packages.
apt-get update
apt-get install -y --no-install-recommends \
    ffmpeg \
    mpv \
    v4l-utils \
    libdrm-tests \
    alsa-utils \
    alsa-ucm-conf \
    cec-utils \
    python3 \
    git \
    build-essential \
    openssh-server \
    i2c-tools \
    ethtool \
    fio \
    iperf3 \
    ir-keytable \
    hdparm \
    u-boot-tools \
    linux-libc-dev

# 2. Build and install AM6B+ userspace Dolby Vision / VDEC / hardware probe tools.
mkdir -p /usr/local/bin /usr/local/src/am6b-tools
if [ -d /tmp/overlay/tools ]; then
    cp -a /tmp/overlay/tools/. /usr/local/src/am6b-tools/
    chown -R 0:0 /usr/local/src/am6b-tools
    for tool in dovi-fel-play dovi-drm-test vdec-test am6b-hw-probe; do
        src="/usr/local/src/am6b-tools/${tool}.c"
        if [ -f "${src}" ]; then
            echo "==> Building /usr/local/bin/${tool}"
            extra_flags=""
            if [ "${tool}" = "vdec-test" ]; then
                extra_flags="-pthread"
            fi
            gcc -std=c11 -O2 -Wall -Wextra ${extra_flags} "${src}" -o "/usr/local/bin/${tool}"
            chmod 0755 "/usr/local/bin/${tool}"
        fi
    done
fi

# 3. Install verification and register-oracle helper scripts if staged.
if [ -d /tmp/overlay/scripts ]; then
    for s in hw-reg-oracle.py hw-verify.sh; do
        if [ -f "/tmp/overlay/scripts/${s}" ]; then
            cp -p "/tmp/overlay/scripts/${s}" "/usr/local/bin/${s}"
            chown 0:0 "/usr/local/bin/${s}"
            chmod 0755 "/usr/local/bin/${s}"
        fi
    done
fi

# 3b. Install upstream-formatted ALSA UCM2 profiles for UGOOS-AM6B-PLUS.
if [ -d /tmp/overlay/usr/share/alsa/ucm2 ]; then
    echo "==> Installing ALSA UCM2 profiles into /usr/share/alsa/ucm2"
    mkdir -p /usr/share/alsa/ucm2
    cp -a /tmp/overlay/usr/share/alsa/ucm2/. /usr/share/alsa/ucm2/
    chown -hR 0:0 /usr/share/alsa/ucm2/Amlogic/ugoos-am6b-plus /usr/share/alsa/ucm2/conf.d/axg-sound-card 2>/dev/null || true
fi

# 3c. Stage opt-in Native Jellyfin kiosk scaffolding (mpv DRMPRIME config,
#     PipeWire/WirePlumber UCM2 rules, jellyfin-mpv-shim defaults, launcher
#     and DRM-master wrapper). The systemd unit is left DISABLED by default
#     so headless SSH first-boot is never affected.
if [ -d /tmp/overlay/etc ]; then
    echo "==> Installing AM6B+ mpv, WirePlumber, and opt-in kiosk configs into /etc"
    cp -a /tmp/overlay/etc/. /etc/
    chown -R 0:0 \
        /etc/mpv \
        /etc/wireplumber/main.lua.d/51-am6b-ucm2.lua \
        /etc/wireplumber/wireplumber.conf.d/51-am6b-ucm2.conf \
        /etc/jellyfin-mpv-shim \
        /etc/default/am6b-jellyfin-kiosk \
        /etc/systemd/system/am6b-boot-ssh-key.service \
        /etc/systemd/system/am6b-jellyfin-kiosk.service 2>/dev/null || true
fi
if [ -d /tmp/overlay/usr/local/sbin ]; then
    echo "==> Installing AM6B+ boot helpers into /usr/local/sbin"
    mkdir -p /usr/local/sbin
    cp -a /tmp/overlay/usr/local/sbin/. /usr/local/sbin/
    if [ -f /usr/local/sbin/am6b-import-boot-ssh-keys.sh ]; then
        chown 0:0 /usr/local/sbin/am6b-import-boot-ssh-keys.sh
        chmod 0755 /usr/local/sbin/am6b-import-boot-ssh-keys.sh
    fi
fi
if [ -d /tmp/overlay/usr/local/bin ]; then
    echo "==> Installing AM6B+ kiosk launch helpers into /usr/local/bin"
    mkdir -p /usr/local/bin
    cp -a /tmp/overlay/usr/local/bin/. /usr/local/bin/
    for helper in am6b-jellyfin-launch.sh am6b-mpv-drm-wrapper.sh; do
        if [ -f "/usr/local/bin/${helper}" ]; then
            chown 0:0 "/usr/local/bin/${helper}"
            chmod 0755 "/usr/local/bin/${helper}"
        fi
    done
fi
if [ -f /tmp/overlay/doc/README-JELLYFIN-KIOSK.md ]; then
    mkdir -p /usr/local/share/doc/am6b
    cp -p /tmp/overlay/doc/README-JELLYFIN-KIOSK.md /usr/local/share/doc/am6b/README-JELLYFIN-KIOSK.md
    chown -R 0:0 /usr/local/share/doc/am6b
fi
if [ -d /tmp/overlay/ffmpeg-patches ]; then
    echo "==> Staging FFmpeg 6.1.1 V4L2-DRMPRIME AM21C10 patch + build helper into /usr/local/src/am6b-ffmpeg"
    mkdir -p /usr/local/src/am6b-ffmpeg
    cp -a /tmp/overlay/ffmpeg-patches/. /usr/local/src/am6b-ffmpeg/
    chown -R 0:0 /usr/local/src/am6b-ffmpeg
    chmod 0755 /usr/local/src/am6b-ffmpeg/build-ffmpeg-noble.sh 2>/dev/null || true
fi

# 4. Stage optional firmware blobs (e.g. meson/vdec/g12a_hevc_mmu.bin, brcm/*).
if [ -d /tmp/overlay/firmware ]; then
    echo "==> Installing staged firmware into /usr/lib/firmware"
    mkdir -p /usr/lib/firmware
    cp -a /tmp/overlay/firmware/. /usr/lib/firmware/
    chown -R 0:0 /usr/lib/firmware
fi

# 5. Stage optional authorized SSH public key(s) for headless first-boot access.
if [ -f /tmp/overlay/authorized_keys ]; then
    echo "==> Installing /root/.ssh/authorized_keys"
    mkdir -p /root/.ssh
    chown 0:0 /root/.ssh
    chmod 0700 /root/.ssh
    cp -p /tmp/overlay/authorized_keys /root/.ssh/authorized_keys
    chown 0:0 /root/.ssh/authorized_keys
    chmod 0600 /root/.ssh/authorized_keys
    rm -f /root/.not_logged_in_yet
fi

# 6. Enable SSH daemon and FAT32 /boot/authorized_keys first-boot pickup.
if command -v systemctl >/dev/null 2>&1; then
    systemctl enable ssh || true
    if [ -f /etc/systemd/system/am6b-boot-ssh-key.service ]; then
        systemctl enable am6b-boot-ssh-key.service || true
    fi
fi

apt-get clean
echo "=== Ugoos AM6B+ customize-image.sh complete ==="
