# Local OS Tools — `wlan-dkms-selfheal`

Draft skrip lokal (di-ignore Git via `.gitignore`) untuk otomatis membangun ulang modul DKMS `mt7663` / `mt7668` secara offline pada boot pertama setelah ganti kernel (mis. `armbian-update` Ophub).

## Pemasangan di STB / Image Armbian
```bash
chmod +x install.sh uninstall.sh
./install.sh
```

## Pencopotan
```bash
./uninstall.sh
```

## Reset jika gagal & sudah diperbaiki
```bash
rm -f /var/lib/wlan-dkms-selfheal.failed-$(uname -r)
systemctl start wlan-dkms-selfheal.service
```

## Update / Ganti Kernel (Armbian Ophub, Wi-Fi only)
```bash
# Contoh: update ke rilis stabil terbaru di seri 6.18
armbian-update -u stable -k 6.18
```
Setelah `armbian-update` selesai & reboot, `wlan-dkms-selfheal.service` otomatis membangun ulang driver `mt7663`/`mt7668` secara offline di boot pertama kernel baru (~4–5 menit untuk 1 driver, ~9 menit untuk 2 driver), lalu auto-reboot 1×.

Log: `/var/log/wlan-dkms-selfheal.log`
