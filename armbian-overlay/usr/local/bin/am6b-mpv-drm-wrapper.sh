#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# DRM-master handoff wrapper for stock mpv on Ugoos AM6B+.
# Invoked by jellyfin-mpv-shim (mpv_ext_path) or directly from the shell:
#   1. Claims /run/am6b-jellyfin/mpv-active.lock and asks the kiosk supervisor
#      to pause cage so DRM master on /dev/dri/card* is released cleanly.
#   2. Runs stock mpv with /etc/mpv/mpv.conf (zero-copy DRM_PRIME overlay).
#   3. Releases the lock and wakes the supervisor to restore cage on exit.

set -euo pipefail

RUN_DIR="/run/am6b-jellyfin"
LOCK_FILE="${RUN_DIR}/mpv-active.lock"
SUPERVISOR_PID_FILE="${RUN_DIR}/supervisor.pid"
CAGE_PID_FILE="${RUN_DIR}/cage.pid"
MPV_IPC_SOCK="${RUN_DIR}/mpv.sock"

[ -f /etc/default/am6b-jellyfin-kiosk ] && . /etc/default/am6b-jellyfin-kiosk

mkdir -p -- "${RUN_DIR}"

cleanup() {
    rm -f -- "${LOCK_FILE}"
    if [ -f "${SUPERVISOR_PID_FILE}" ]; then
        sup_pid=$(cat "${SUPERVISOR_PID_FILE}" 2>/dev/null || true)
        if [ -n "${sup_pid}" ] && kill -0 "${sup_pid}" 2>/dev/null; then
            kill -USR2 "${sup_pid}" 2>/dev/null || true
        fi
    fi
}
trap cleanup EXIT INT TERM

# Signal the kiosk supervisor to stop cage and release DRM master.
printf '%s\n' "$$" > "${LOCK_FILE}"
if [ -f "${SUPERVISOR_PID_FILE}" ]; then
    sup_pid=$(cat "${SUPERVISOR_PID_FILE}" 2>/dev/null || true)
    if [ -n "${sup_pid}" ] && kill -0 "${sup_pid}" 2>/dev/null; then
        kill -USR1 "${sup_pid}" 2>/dev/null || true
    fi
fi

# Wait up to 3s for cage to exit cleanly so drmSetMaster cannot race.
for _ in $(seq 1 30); do
    if [ ! -f "${CAGE_PID_FILE}" ]; then
        break
    fi
    cage_pid=$(cat "${CAGE_PID_FILE}" 2>/dev/null || true)
    if [ -z "${cage_pid}" ] || ! kill -0 "${cage_pid}" 2>/dev/null; then
        break
    fi
    sleep 0.1
done

EXTRA_ARGS=(
    "--include=/etc/mpv/mpv.conf"
    "--input-ipc-server=${MPV_IPC_SOCK}"
)
if [ -n "${MPV_DRM_CONNECTOR:-}" ]; then
    EXTRA_ARGS+=("--drm-connector=${MPV_DRM_CONNECTOR}")
fi

# Note: do not use 'exec' so the EXIT trap always restores the cage kiosk UI.
mpv "${EXTRA_ARGS[@]}" "$@"
