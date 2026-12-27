#!/bin/sh
# Self-healing DKMS auto-rebuild for Wi-Fi drivers (mt7663 / mt7668 / rtl8189fs)
# Runs at boot after kernel upgrades (e.g. Armbian Ophub armbian-update).
# Strictly offline: compiles from /usr/src/ and skips if already installed.
set -u

KVER="$(uname -r)"
LOG_FILE="/var/log/wlan-dkms-selfheal.log"
FAIL_MARKER="/var/lib/wlan-dkms-selfheal.failed-${KVER}"
BUILD_DIR="/lib/modules/${KVER}/build"
MOD_DIR="${BUILD_DIR}/scripts/mod"
MODPOST_BIN="${MOD_DIR}/modpost"
TARGETS="mt7663 mt7668 rtl8189fs"

log() {
    msg="[$(date '+%Y-%m-%d %H:%M:%S')] [wlan-dkms-selfheal] $*"
    echo "$msg" >> "$LOG_FILE" 2>/dev/null || true
    logger -t wlan-dkms-selfheal "$*" 2>/dev/null || true
}

command -v dkms >/dev/null 2>&1 || exit 0

# Check which target DKMS modules exist in /var/lib/dkms and are NOT yet installed for KVER
NEED_BUILD=""
for mod in $TARGETS; do
    [ -d "/var/lib/dkms/${mod}" ] || continue
    if dkms status -m "$mod" -k "$KVER" 2>/dev/null | grep -q ": installed"; then
        continue
    fi
    NEED_BUILD="${NEED_BUILD} ${mod}"
done

# Normal boot fast path: nothing missing, exit immediately
if [ -z "$NEED_BUILD" ]; then
    exit 0
fi

# Prevent reboot loops if a previous build for this kernel failed
if [ -f "$FAIL_MARKER" ]; then
    log "Skip rebuild for ${KVER}: previous failure marker exists (${FAIL_MARKER})."
    exit 0
fi

# Kernel headers are required (armbian-update treats header-*.tar.gz as optional)
if [ ! -d "${BUILD_DIR}/include" ]; then
    log "Missing kernel headers (${BUILD_DIR}/include). Cannot rebuild:${NEED_BUILD}."
    exit 0
fi

log "Missing DKMS modules for kernel ${KVER}:${NEED_BUILD}. Starting offline rebuild..."

# Self-heal kernel header modpost binary if mismatched with local glibc
if [ -d "$MOD_DIR" ] && [ -f "$MODPOST_BIN" ]; then
    if ! "$MODPOST_BIN" -h >/dev/null 2>&1; then
        log "Rebuilding kernel header modpost for local glibc..."
        EXTRA_SRCS=""
        [ -f "${MOD_DIR}/symsearch.c" ] && EXTRA_SRCS="${MOD_DIR}/symsearch.c"
        if ! gcc -O2 -std=gnu11 -I "${BUILD_DIR}/scripts/include" -o "$MODPOST_BIN" \
            "${MOD_DIR}/modpost.c" \
            "${MOD_DIR}/file2alias.c" \
            "${MOD_DIR}/sumversion.c" \
            $EXTRA_SRCS >> "$LOG_FILE" 2>&1; then
            log "WARNING: modpost rebuild returned non-zero; continuing to dkms autoinstall."
        fi
    fi
fi

# Run sequential DKMS autoinstall for the running kernel only
if dkms autoinstall -k "$KVER" >> "$LOG_FILE" 2>&1; then
    depmod -a "$KVER" >> "$LOG_FILE" 2>&1 || true
    rm -f "$FAIL_MARKER"
    log "SUCCESS: DKMS rebuild complete for ${KVER}. Syncing and rebooting once..."
    sync
    systemctl reboot
else
    touch "$FAIL_MARKER"
    log "ERROR: dkms autoinstall failed for ${KVER}. Created ${FAIL_MARKER} (no reboot)."
    exit 1
fi
