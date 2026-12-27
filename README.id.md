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

## Cara Kerja & Penjelasan Fitur

### Skrip Otomatis saat Boot (`wlan-dkms-selfheal.sh`)
- **Keluar cepat di boot normal:** memeriksa `/var/lib/dkms/` untuk `mt7663`, `mt7668`, dan `rtl8189fs`. Jika semua modul yang ada sudah `: installed` untuk `$(uname -r)`, skrip langsung keluar tanpa overhead.
- **Anti *reboot loop*:** jika build gagal untuk suatu kernel, skrip membuat `/var/lib/wlan-dkms-selfheal.failed-$(uname -r)` dan melewati percobaan otomatis berikutnya untuk kernel tersebut.
- **Cek kernel headers:** memerlukan `/lib/modules/$(uname -r)/build/include`. Jika belum ada, mencatat pesan di log dan keluar tanpa reboot.
- **Self-heal `modpost`:** jika biner `scripts/mod/modpost` di kernel headers tidak cocok dengan glibc lokal, skrip mengompilasinya ulang secara otomatis sebelum menjalankan DKMS.
- **Rebuild offline & auto-reboot 1×:** menjalankan `dkms autoinstall -k $(uname -r)` dan `depmod -a`, lalu reboot otomatis 1× jika berhasil.

### Menu / Subcommand Pengelola (`manage.sh` → `wlan-dkms-selfheal`)
| Fitur | Mode | Penjelasan |
| :--- | :--- | :--- |
| **`install`** | Lokal | Memasang skrip worker (`/usr/local/sbin/wlan-dkms-selfheal.sh`), unit systemd (`/etc/systemd/system/wlan-dkms-selfheal.service`), dan dirinya sendiri (`/usr/local/sbin/wlan-dkms-selfheal`), lalu `daemon-reload` dan `enable`. |
| **`update`** | Online | Mengunduh tarball `main` terbaru dari GitHub ke direktori sementara (`mktemp -d`), memperbarui semua file terpasang, menjalankan `daemon-reload`, lalu membersihkan folder sementara otomatis. |
| **`status`** | Offline | Menampilkan status `enabled`, daftar `TARGETS` aktif, output `systemctl status`, dan 30 baris terakhir `/var/log/wlan-dkms-selfheal.log`. |
| **`reset`** | Offline | Menghapus `/var/lib/wlan-dkms-selfheal.failed-$(uname -r)` dan langsung menjalankan service tanpa perlu reboot. Dipakai setelah penyebab build gagal diperbaiki. Langsung keluar jika semua target sudah `: installed`; jika belum, mulai build offline dan auto-reboot 1× saat sukses. |
| **`uninstall`** | Offline | Menonaktifkan service, menghapus unit systemd, skrip worker, seluruh marker `failed-*`, serta `/usr/local/sbin/wlan-dkms-selfheal`, lalu `daemon-reload`. |

## Update / Ganti Kernel (Armbian Ophub, Wi-Fi only)
```bash
# Contoh: update ke rilis stabil terbaru di seri 6.18
armbian-update -u stable -k 6.18
```
Setelah `armbian-update` selesai & reboot, `wlan-dkms-selfheal.service` otomatis membangun ulang driver `mt7663`/`mt7668`/`rtl8189fs` secara offline di boot pertama kernel baru (~4–5 menit untuk 1 driver, ~9 menit untuk 2 driver), lalu auto-reboot 1×.

Log: `/var/log/wlan-dkms-selfheal.log`
