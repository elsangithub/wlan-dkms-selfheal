#!/bin/sh
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Harus dijalankan sebagai root (gunakan sudo ./uninstall.sh)." >&2
    exit 1
fi

systemctl disable --now wlan-dkms-selfheal.service 2>/dev/null || true
rm -f /etc/systemd/system/wlan-dkms-selfheal.service \
      /usr/local/sbin/wlan-dkms-selfheal.sh \
      /var/lib/wlan-dkms-selfheal.failed-*
systemctl daemon-reload

echo "Dicopot: wlan-dkms-selfheal.service"
