#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# Import SSH public keys placed at /boot/authorized_keys (FAT32 boot partition)
# into /root/.ssh/authorized_keys on boot, enabling headless SSH access on
# public CI images without baking any SSH keys into the distributed image.

set -euo pipefail

BOOT_KEYS="/boot/authorized_keys"
ROOT_SSH_DIR="/root/.ssh"
ROOT_KEYS="${ROOT_SSH_DIR}/authorized_keys"

[ -s "${BOOT_KEYS}" ] || exit 0

mkdir -p -- "${ROOT_SSH_DIR}"
chown 0:0 "${ROOT_SSH_DIR}"
chmod 0700 "${ROOT_SSH_DIR}"

touch -- "${ROOT_KEYS}"
chown 0:0 "${ROOT_KEYS}"
chmod 0600 "${ROOT_KEYS}"

ADDED=0
while IFS= read -r raw_line || [ -n "${raw_line}" ]; do
    line=$(printf '%s' "${raw_line}" | tr -d '\r')
    case "${line}" in
        ""|\#*) continue ;;
        ssh-*|ecdsa-*|sk-*) ;;
        *) continue ;;
    esac
    if ! grep -Fxq -- "${line}" "${ROOT_KEYS}"; then
        printf '%s\n' "${line}" >> "${ROOT_KEYS}"
        ADDED=$((ADDED + 1))
    fi
done < "${BOOT_KEYS}"

if [ -s "${ROOT_KEYS}" ]; then
    # Disable Armbian's interactive first-login wizard once key-based SSH is ready.
    rm -f /root/.not_logged_in_yet
fi

echo "am6b-import-boot-ssh-keys: imported ${ADDED} new key(s) from ${BOOT_KEYS}"
