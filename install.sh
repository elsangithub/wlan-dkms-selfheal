#!/bin/sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then
    echo "Harus dijalankan sebagai root (gunakan sudo ./install.sh)." >&2
    exit 1
fi

install -m 755 "${SCRIPT_DIR}/wlan-dkms-selfheal.sh" /usr/local/sbin/wlan-dkms-selfheal.sh
install -m 644 "${SCRIPT_DIR}/wlan-dkms-selfheal.service" /etc/systemd/system/wlan-dkms-selfheal.service
systemctl daemon-reload
systemctl enable wlan-dkms-selfheal.service

echo "Terpasang: wlan-dkms-selfheal.service ($(systemctl is-enabled wlan-dkms-selfheal.service))"
