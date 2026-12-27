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
sudo ./wlan-dkms-selfheal-main/manage.sh install
rm -rf wlan-dkms-selfheal-main
```
Folder hasil ekstrak aman langsung dihapus — `manage.sh` ikut menyalin dirinya ke `/usr/local/sbin/wlan-dkms-selfheal`, sehingga nanti bisa dipakai kapan saja untuk cek status, reset, update, maupun uninstall (termasuk offline).

## Penggunaan (Setelah Terpasang)
Buka menu interaktif:
```bash
sudo wlan-dkms-selfheal
```
Atau jalankan subcommand langsung:
```bash
sudo wlan-dkms-selfheal status      # Cek status service, TARGETS, dan 30 baris log terakhir
sudo wlan-dkms-selfheal update      # Unduh dan pasang versi terbaru dari GitHub
sudo wlan-dkms-selfheal reset       # Hapus failure marker kernel aktif & jalankan build sekarang
sudo wlan-dkms-selfheal uninstall   # Copot service, skrip, marker, dan dirinya sendiri (bisa offline)
```

## Pemasangan Manual / dari Clone Lokal
```bash
git clone https://github.com/elsangithub/wlan-dkms-selfheal.git
cd wlan-dkms-selfheal
chmod +x manage.sh
sudo ./manage.sh install
```

## Update / Ganti Kernel (Armbian Ophub, Wi-Fi only)
```bash
# Contoh: update ke rilis stabil terbaru di seri 6.18
armbian-update -u stable -k 6.18
```
Setelah `armbian-update` selesai & reboot, `wlan-dkms-selfheal.service` otomatis membangun ulang driver `mt7663`/`mt7668`/`rtl8189fs` secara offline di boot pertama kernel baru (~4–5 menit untuk 1 driver, ~9 menit untuk 2 driver), lalu auto-reboot 1×.

Log: `/var/log/wlan-dkms-selfheal.log`
