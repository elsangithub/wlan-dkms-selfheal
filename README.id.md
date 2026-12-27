<p align="right">
  <a href="README.md">English</a> | <b>Bahasa Indonesia</b>
</p>

# `wlan-dkms-selfheal`

Utilitas systemd untuk otomatis membangun ulang modul DKMS `mt7663` / `mt7668` / `rtl8189fs` secara **offline** pada boot pertama setelah ganti kernel (mis. `armbian-update` Ophub).

> [!NOTE]
> Jika modul DKMS sudah terpasang untuk kernel aktif, skrip langsung keluar tanpa overhead. Jika kompilasi gagal untuk suatu kernel, sebuah *failure marker* dibuat agar tidak terjadi *reboot loop*.

## Prasyarat
- `dkms` terpasang
- Kernel headers tersedia di `/lib/modules/$(uname -r)/build/include`
- Modul `mt7663`, `mt7668`, dan/atau `rtl8189fs` sudah terdaftar di `/var/lib/dkms/`

## Pemasangan Cepat (tanpa `git`)
```bash
curl -fsSL https://github.com/elsangithub/wlan-dkms-selfheal/archive/refs/heads/main.tar.gz | tar -xz
sudo ./wlan-dkms-selfheal-main/install.sh
rm -rf wlan-dkms-selfheal-main
```
*(Untuk update ke versi terbaru, ulangi perintah yang sama.)*

## Pemasangan Manual / dari Clone Lokal
```bash
git clone https://github.com/elsangithub/wlan-dkms-selfheal.git
cd wlan-dkms-selfheal
chmod +x install.sh uninstall.sh
sudo ./install.sh
```

## Pencopotan
Dari folder repo:
```bash
sudo ./uninstall.sh
```
Atau langsung dari GitHub jika folder sudah dihapus:
```bash
curl -fsSL https://github.com/elsangithub/wlan-dkms-selfheal/archive/refs/heads/main.tar.gz | tar -xz
sudo ./wlan-dkms-selfheal-main/uninstall.sh
rm -rf wlan-dkms-selfheal-main
```

## Cek Status & Log
```bash
systemctl status wlan-dkms-selfheal.service
tail -n 50 /var/log/wlan-dkms-selfheal.log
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
Setelah `armbian-update` selesai & reboot, `wlan-dkms-selfheal.service` otomatis membangun ulang driver `mt7663`/`mt7668`/`rtl8189fs` secara offline di boot pertama kernel baru (~4–5 menit untuk 1 driver, ~9 menit untuk 2 driver), lalu auto-reboot 1×.

Log: `/var/log/wlan-dkms-selfheal.log`
