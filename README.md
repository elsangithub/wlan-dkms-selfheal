<p align="right">
  <b>English</b> | <a href="README.id.md">Bahasa Indonesia</a>
</p>

# `wlan-dkms-selfheal`

A systemd utility to automatically rebuild `mt7663` / `mt7668` / `rtl8189fs` DKMS modules **offline** on the first boot after a kernel upgrade (e.g. Ophub `armbian-update`).

> [!NOTE]
> On normal boots where target DKMS modules are already installed for the running kernel, the script exits immediately with no overhead. If a build fails for a given kernel, a failure marker is created to prevent reboot loops.

## Prerequisites
- `dkms` installed
- Kernel headers available at `/lib/modules/$(uname -r)/build/include`
- `mt7663`, `mt7668`, and/or `rtl8189fs` already registered under `/var/lib/dkms/`

## Quick Install (without `git`)
```bash
curl -fsSL https://github.com/elsangithub/wlan-dkms-selfheal/archive/refs/heads/main.tar.gz | tar -xz
sudo ./wlan-dkms-selfheal-main/manage.sh install
rm -rf wlan-dkms-selfheal-main
```
You can safely delete the extracted folder — `manage.sh` installs itself as `/usr/local/sbin/wlan-dkms-selfheal` so you can manage, inspect, reset, update, or uninstall it anytime.

## Usage (After Install)
Open the interactive menu:
```bash
sudo wlan-dkms-selfheal
```
Or run subcommands directly:
```bash
sudo wlan-dkms-selfheal status      # Service status, TARGETS, and last 30 log lines
sudo wlan-dkms-selfheal update      # Download and install the latest version from GitHub
sudo wlan-dkms-selfheal reset       # Remove failure marker for current kernel and run now
sudo wlan-dkms-selfheal uninstall   # Remove service, scripts, markers, and itself (works offline)
```

## Manual Install / from Local Clone
```bash
git clone https://github.com/elsangithub/wlan-dkms-selfheal.git
cd wlan-dkms-selfheal
chmod +x manage.sh
sudo ./manage.sh install
```

## Kernel Update / Switch (Armbian Ophub, Wi-Fi only)
```bash
# Example: update to the latest stable release in the 6.18 series
armbian-update -u stable -k 6.18
```
After `armbian-update` completes and reboots, `wlan-dkms-selfheal.service` automatically rebuilds the `mt7663`/`mt7668`/`rtl8189fs` drivers offline on the first boot of the new kernel (~4–5 minutes for 1 driver, ~9 minutes for 2 drivers), then reboots once.

Log: `/var/log/wlan-dkms-selfheal.log`
