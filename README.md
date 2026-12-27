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

## How It Works & Feature Details

### Boot-time Worker (`wlan-dkms-selfheal.sh`)
- **Fast exit on normal boots:** checks `/var/lib/dkms/` for `mt7663`, `mt7668`, and `rtl8189fs`. If all present modules are already `: installed` for `$(uname -r)`, it exits immediately with no overhead.
- **Reboot-loop protection:** if a build fails for a kernel, it creates `/var/lib/wlan-dkms-selfheal.failed-$(uname -r)` and skips future automatic retries for that kernel.
- **Kernel headers check:** requires `/lib/modules/$(uname -r)/build/include`. If missing, logs a warning and exits without rebooting.
- **`modpost` self-heal:** if the header's `scripts/mod/modpost` binary fails to run against local glibc, it recompiles `modpost` automatically before running DKMS.
- **Offline rebuild & single reboot:** runs `dkms autoinstall -k $(uname -r)` and `depmod -a`, then reboots once automatically on success.

### Manager Menu / Subcommands (`manage.sh` → `wlan-dkms-selfheal`)
| Feature | Mode | Description |
| :--- | :--- | :--- |
| **`install`** | Local | Installs the worker (`/usr/local/sbin/wlan-dkms-selfheal.sh`), systemd unit (`/etc/systemd/system/wlan-dkms-selfheal.service`), and itself (`/usr/local/sbin/wlan-dkms-selfheal`), then runs `daemon-reload` and `enable`. |
| **`update`** | Online | Downloads the latest `main` tarball from GitHub into a temporary directory (`mktemp -d`), updates all installed files, runs `daemon-reload`, and cleans up automatically. |
| **`status`** | Offline | Displays whether the service is `enabled`, the active `TARGETS`, `systemctl status`, and the last 30 lines of `/var/log/wlan-dkms-selfheal.log`. |
| **`reset`** | Offline | Removes `/var/lib/wlan-dkms-selfheal.failed-$(uname -r)` and runs the service immediately without rebooting. Use this after fixing a failed build. Exits immediately if all target modules are already `: installed`; otherwise builds offline and reboots once on success. |
| **`uninstall`** | Offline | Disables and stops the service, removes the systemd unit, worker script, all `failed-*` markers, and `/usr/local/sbin/wlan-dkms-selfheal`, then runs `daemon-reload`. |

## Kernel Update / Switch (Armbian Ophub, Wi-Fi only)
```bash
# Example: update to the latest stable release in the 6.18 series
armbian-update -u stable -k 6.18
```
After `armbian-update` completes and reboots, `wlan-dkms-selfheal.service` automatically rebuilds the `mt7663`/`mt7668`/`rtl8189fs` drivers offline on the first boot of the new kernel (~4–5 minutes for 1 driver, ~9 minutes for 2 drivers), then reboots once.

Log: `/var/log/wlan-dkms-selfheal.log`
