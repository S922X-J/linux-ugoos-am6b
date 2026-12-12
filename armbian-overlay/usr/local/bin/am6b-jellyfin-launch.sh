#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Ugoos AM6B+ Native Jellyfin Kiosk supervisor (cage Wayland UI +
# jellyfin-mpv-shim + clean VT/DRM-master handoff to stock mpv + IR/CEC).
#
# Zero Dolby Vision userspace logic; all HDR/DV/FEL signaling is handled
# transparently by the kernel meson-vdec + meson-drm pipeline.

set -euo pipefail

RUN_DIR="/run/am6b-jellyfin"
LOCK_FILE="${RUN_DIR}/mpv-active.lock"
SUPERVISOR_PID_FILE="${RUN_DIR}/supervisor.pid"
CAGE_PID_FILE="${RUN_DIR}/cage.pid"
MPV_IPC_SOCK="${RUN_DIR}/mpv.sock"

JELLYFIN_URL="http://127.0.0.1:8096/web/index.html#!/home.html"
KIOSK_VT="1"
KIOSK_BROWSER=""
ENABLE_MPV_SHIM="yes"
ENABLE_IR_REMOTE="yes"
ENABLE_CEC_BRIDGE="yes"

[ -f /etc/default/am6b-jellyfin-kiosk ] && . /etc/default/am6b-jellyfin-kiosk

mkdir -p -- "${RUN_DIR}"
printf '%s\n' "$$" > "${SUPERVISOR_PID_FILE}"

CAGE_PID=""
SHIM_PID=""
CEC_PID=""
STOP_REQUESTED=0
PAUSE_CAGE=0

stop_cage() {
    if [ -n "${CAGE_PID}" ] && kill -0 "${CAGE_PID}" 2>/dev/null; then
        kill -TERM "${CAGE_PID}" 2>/dev/null || true
        wait "${CAGE_PID}" 2>/dev/null || true
    fi
    CAGE_PID=""
    rm -f -- "${CAGE_PID_FILE}"
}

on_pause_cage() {
    PAUSE_CAGE=1
    stop_cage
}

on_resume_cage() {
    PAUSE_CAGE=0
}

cleanup() {
    STOP_REQUESTED=1
    stop_cage
    if [ -n "${SHIM_PID}" ] && kill -0 "${SHIM_PID}" 2>/dev/null; then
        kill -TERM "${SHIM_PID}" 2>/dev/null || true
        wait "${SHIM_PID}" 2>/dev/null || true
    fi
    if [ -n "${CEC_PID}" ] && kill -0 "${CEC_PID}" 2>/dev/null; then
        kill -TERM "${CEC_PID}" 2>/dev/null || true
        wait "${CEC_PID}" 2>/dev/null || true
    fi
    rm -f -- "${SUPERVISOR_PID_FILE}" "${CAGE_PID_FILE}"
}

trap on_pause_cage USR1
trap on_resume_cage USR2
trap cleanup EXIT INT TERM

detect_browser() {
    if [ -n "${KIOSK_BROWSER}" ] && command -v "${KIOSK_BROWSER}" >/dev/null 2>&1; then
        printf '%s\n' "${KIOSK_BROWSER}"
        return 0
    fi
    for b in chromium chromium-browser cog epiphany firefox; do
        if command -v "${b}" >/dev/null 2>&1; then
            printf '%s\n' "${b}"
            return 0
        fi
    done
    return 1
}

configure_ir_remote() {
    if [ "${ENABLE_IR_REMOTE}" != "yes" ]; then
        return 0
    fi
    if [ -d /sys/class/rc/rc0 ] && command -v ir-keytable >/dev/null 2>&1; then
        # Ugoos AM6B+ ships with meson-ir + rc-khadas NEC remote (UR-01).
        ir-keytable -s rc0 -p nec >/dev/null 2>&1 || true
    fi
}

send_mpv_ipc() {
    local json="$1"
    [ -S "${MPV_IPC_SOCK}" ] || return 0
    python3 -c '
import socket, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.settimeout(0.5)
try:
    s.connect(sys.argv[1])
    s.sendall((sys.argv[2] + "\n").encode("utf-8"))
except OSError:
    pass
finally:
    s.close()
' "${MPV_IPC_SOCK}" "${json}" 2>/dev/null || true
}

start_cec_bridge() {
    if [ "${ENABLE_CEC_BRIDGE}" != "yes" ]; then
        return 0
    fi
    if [ ! -e /dev/cec0 ] || ! command -v cec-client >/dev/null 2>&1; then
        return 0
    fi
    (
        cec-client -t p -o "AM6B+ Jellyfin" -d 8 2>/dev/null | while IFS= read -r line; do
            case "${line}" in
                *"key pressed: play"*|*"key pressed: pause"*)
                    send_mpv_ipc '{"command":["cycle","pause"]}'
                    ;;
                *"key pressed: stop"*|*"key pressed: exit"*)
                    send_mpv_ipc '{"command":["quit"]}'
                    ;;
                *"key pressed: fast forward"*|*"key pressed: right"*)
                    send_mpv_ipc '{"command":["seek",30,"relative"]}'
                    ;;
                *"key pressed: rewind"*|*"key pressed: left"*)
                    send_mpv_ipc '{"command":["seek",-10,"relative"]}'
                    ;;
                *"key pressed: up"*)
                    send_mpv_ipc '{"command":["seek",60,"relative"]}'
                    ;;
                *"key pressed: down"*)
                    send_mpv_ipc '{"command":["seek",-60,"relative"]}'
                    ;;
                *"key pressed: select"*)
                    send_mpv_ipc '{"command":["show-progress"]}'
                    ;;
            esac
        done
    ) &
    CEC_PID=$!
}

start_mpv_shim() {
    if [ "${ENABLE_MPV_SHIM}" != "yes" ]; then
        return 0
    fi
    if ! command -v jellyfin-mpv-shim >/dev/null 2>&1; then
        echo "am6b-jellyfin-launch: jellyfin-mpv-shim not installed (skipping cast shim)" >&2
        return 0
    fi
    local cfg_dir="${XDG_CONFIG_HOME:-${HOME}/.config}/jellyfin-mpv-shim"
    mkdir -p -- "${cfg_dir}"
    if [ ! -f "${cfg_dir}/conf.json" ] && [ -f /etc/jellyfin-mpv-shim/conf.json ]; then
        cp -p /etc/jellyfin-mpv-shim/conf.json "${cfg_dir}/conf.json"
    fi
    jellyfin-mpv-shim --no-gui &
    SHIM_PID=$!
}

if ! command -v cage >/dev/null 2>&1; then
    echo "ERROR: 'cage' Wayland kiosk compositor is not installed. See /usr/local/share/doc/am6b/README-JELLYFIN-KIOSK.md" >&2
    exit 1
fi

BROWSER=$(detect_browser) || {
    echo "ERROR: No kiosk browser found (chromium, cog, epiphany, or firefox). Set KIOSK_BROWSER in /etc/default/am6b-jellyfin-kiosk." >&2
    exit 1
}

configure_ir_remote
start_cec_bridge
start_mpv_shim

if command -v chvt >/dev/null 2>&1; then
    chvt "${KIOSK_VT}" 2>/dev/null || true
fi

export WLR_LIBINPUT_NO_DEVICES=1
export MOZ_ENABLE_WAYLAND=1

build_browser_cmd() {
    case "$(basename -- "${BROWSER}")" in
        chromium|chromium-browser)
            BROWSER_CMD=(
                "${BROWSER}"
                --kiosk
                --ozone-platform=wayland
                --enable-features=UseOzonePlatform
                --no-first-run
                --disable-infobars
                --disable-session-crashed-bubble
                "${JELLYFIN_URL}"
            )
            ;;
        cog)
            BROWSER_CMD=("${BROWSER}" -P wl "${JELLYFIN_URL}")
            ;;
        firefox)
            BROWSER_CMD=("${BROWSER}" --kiosk "${JELLYFIN_URL}")
            ;;
        *)
            BROWSER_CMD=("${BROWSER}" "${JELLYFIN_URL}")
            ;;
    esac
}

build_browser_cmd

while [ "${STOP_REQUESTED}" -eq 0 ]; do
    if [ "${PAUSE_CAGE}" -eq 1 ] || [ -f "${LOCK_FILE}" ]; then
        sleep 0.25
        continue
    fi

    cage -s -- "${BROWSER_CMD[@]}" &
    CAGE_PID=$!
    printf '%s\n' "${CAGE_PID}" > "${CAGE_PID_FILE}"

    # Wait is interruptible by USR1 (mpv taking DRM master) or TERM.
    wait "${CAGE_PID}" 2>/dev/null || true
    CAGE_PID=""
    rm -f -- "${CAGE_PID_FILE}"

    if [ "${STOP_REQUESTED}" -eq 0 ] && [ "${PAUSE_CAGE}" -eq 0 ] && [ ! -f "${LOCK_FILE}" ]; then
        sleep 1
    fi
done
