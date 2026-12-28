#!/bin/sh
# Unified manager for wlan-dkms-selfheal (interactive menu & CLI subcommands)
set -eu

REPO_TARBALL="https://github.com/elsangithub/wlan-dkms-selfheal/archive/refs/heads/main.tar.gz"
WORKER_BIN="/usr/local/sbin/wlan-dkms-selfheal.sh"
MANAGE_BIN="/usr/local/sbin/wlan-dkms-selfheal"
SERVICE_FILE="/etc/systemd/system/wlan-dkms-selfheal.service"
SERVICE_NAME="wlan-dkms-selfheal.service"
LOG_FILE="/var/log/wlan-dkms-selfheal.log"
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "Must be run as root (use sudo)." >&2
        exit 1
    fi
}

is_installed() {
    [ -f "$SERVICE_FILE" ] && [ -f "$WORKER_BIN" ]
}

install_from_dir() {
    src_dir="$1"
    for f in wlan-dkms-selfheal.sh wlan-dkms-selfheal.service manage.sh; do
        if [ ! -f "${src_dir}/${f}" ]; then
            echo "File not found: ${src_dir}/${f}" >&2
            exit 1
        fi
    done

    install -m 755 "${src_dir}/wlan-dkms-selfheal.sh" "$WORKER_BIN"
    install -m 644 "${src_dir}/wlan-dkms-selfheal.service" "$SERVICE_FILE"
    if [ "${src_dir}/manage.sh" != "$MANAGE_BIN" ]; then
        install -m 755 "${src_dir}/manage.sh" "$MANAGE_BIN"
    fi
    systemctl daemon-reload
    systemctl enable "$SERVICE_NAME"
}

do_install() {
    require_root
    if [ ! -f "${SCRIPT_DIR}/wlan-dkms-selfheal.sh" ] || [ ! -f "${SCRIPT_DIR}/wlan-dkms-selfheal.service" ]; then
        echo "Source files not found in ${SCRIPT_DIR}. Run 'wlan-dkms-selfheal update' to download from GitHub." >&2
        exit 1
    fi
    install_from_dir "$SCRIPT_DIR"
    echo "Installed: ${SERVICE_NAME} ($(systemctl is-enabled "$SERVICE_NAME"))"
    echo "Manager command: sudo wlan-dkms-selfheal"
}

do_update() {
    require_root
    command -v curl >/dev/null 2>&1 || { echo "curl not found." >&2; exit 1; }
    command -v tar >/dev/null 2>&1 || { echo "tar not found." >&2; exit 1; }

    tmp_dir="$(mktemp -d)"
    cleanup() {
        rm -rf "$tmp_dir"
    }
    trap cleanup EXIT

    echo "Downloading latest version from GitHub..."
    curl -fsSL "$REPO_TARBALL" | tar -xz -C "$tmp_dir"
    install_from_dir "${tmp_dir}/wlan-dkms-selfheal-main"
    echo "Updated: ${SERVICE_NAME} ($(systemctl is-enabled "$SERVICE_NAME"))"
}

do_status() {
    if ! is_installed; then
        echo "Status: Not installed."
        return 0
    fi
    echo "Enabled : $(systemctl is-enabled "$SERVICE_NAME" 2>/dev/null || echo unknown)"
    grep '^TARGETS=' "$WORKER_BIN" 2>/dev/null || true
    echo "--- systemctl status ---"
    systemctl status --no-pager "$SERVICE_NAME" 2>/dev/null || true
    echo "--- log (last 30 lines) ---"
    if [ -f "$LOG_FILE" ]; then
        tail -n 30 "$LOG_FILE"
    else
        echo "(no log yet at ${LOG_FILE})"
    fi
}

do_reset() {
    require_root
    if ! is_installed; then
        echo "Not installed." >&2
        exit 1
    fi
    kver="$(uname -r)"
    rm -f "/var/lib/wlan-dkms-selfheal.failed-${kver}"
    echo "Removed failure marker for ${kver}. Starting ${SERVICE_NAME}..."
    systemctl start "$SERVICE_NAME"
    echo "Done. Check log: ${LOG_FILE}"
}

do_uninstall() {
    require_root
    systemctl disable --now "$SERVICE_NAME" 2>/dev/null || true
    rm -f "$SERVICE_FILE" \
          "$WORKER_BIN" \
          "$MANAGE_BIN" \
          /var/lib/wlan-dkms-selfheal.failed-*
    systemctl daemon-reload
    echo "Removed: ${SERVICE_NAME}"
}

show_menu() {
    echo "=== wlan-dkms-selfheal ==="
    if is_installed; then
        state="$(systemctl is-enabled "$SERVICE_NAME" 2>/dev/null || echo unknown)"
        targets="$(grep '^TARGETS=' "$WORKER_BIN" 2>/dev/null | cut -d'"' -f2 || echo '-')"
        echo "Status: Installed (${state}) | Targets: ${targets}"
        echo "1) Update (download latest version from GitHub)"
        echo "2) Status & Logs"
        echo "3) Reset failure marker & run build now"
        echo "4) Uninstall"
        echo "0) Exit"
        printf "Select [0-4]: "
        read -r choice
        case "$choice" in
            1) do_update ;;
            2) do_status ;;
            3) do_reset ;;
            4) do_uninstall ;;
            0) exit 0 ;;
            *) echo "Invalid selection." >&2; exit 1 ;;
        esac
    else
        echo "Status: Not installed"
        echo "1) Install"
        echo "0) Exit"
        printf "Select [0-1]: "
        read -r choice
        case "$choice" in
            1) do_install ;;
            0) exit 0 ;;
            *) echo "Invalid selection." >&2; exit 1 ;;
        esac
    fi
}

case "${1:-}" in
    "")          show_menu ;;
    install)     do_install ;;
    update)      do_update ;;
    status)      do_status ;;
    reset)       do_reset ;;
    uninstall)   do_uninstall ;;
    -h|--help|help)
        echo "Usage: wlan-dkms-selfheal [install|update|status|reset|uninstall]"
        echo "Without arguments: opens the interactive menu."
        ;;
    *)
        echo "Unknown command: $1" >&2
        echo "Usage: wlan-dkms-selfheal [install|update|status|reset|uninstall]" >&2
        exit 1
        ;;
esac
