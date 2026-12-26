#!/bin/bash
# Once, with sudo: the service that puts Kodi on its own console, and permission for you to start and stop it without a password.
#   sudo ./install-system.sh            sudo ./install-system.sh --remove
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "run it with sudo"; exit 1; }
F=(/usr/local/lib/kodi-bc250/kodi-bc250-screen /etc/systemd/system/kodi-bc250.service /etc/polkit-1/rules.d/49-kodi-bc250.rules /usr/local/lib/kodi-bc250/kodi-bc250-drm)
if [ "${1:-}" = --remove ]; then systemctl stop kodi-bc250 2>/dev/null || true; rm -f "${F[@]}"; rmdir /usr/local/lib/kodi-bc250 2>/dev/null || true; systemctl daemon-reload; echo removed; exit; fi
U=${SUDO_USER:?run it with sudo from your own user}; [ "$U" != root ] || { echo "run it with sudo from your own user"; exit 1; }
D=${KODI_BC250_DIR:-$(getent passwd "$U" | cut -d: -f6)/.local/share/kodi-bc250}; [ -x "$D/kodi-sandbox.sh" ] || { echo "run setup.sh first (nothing in $D)"; exit 1; }
[[ "$U$D" =~ ^[A-Za-z0-9_./-]+$ ]] || { echo "user name or folder has characters this script does not handle"; exit 1; }
H=$(cd "$(dirname "$0")" && pwd)/system; fill(){ sed "s|@USER@|$U|g; s|@DIR@|$D|g" "$H/$1"; }
install -d /usr/local/lib/kodi-bc250; install -m755 "$H/kodi-bc250-screen" "${F[0]}"; install -m755 "$H/kodi-bc250-drm" "${F[3]}"
fill kodi-bc250.service.in > "${F[1]}"; fill 49-kodi-bc250.rules.in > "${F[2]}"; chmod 644 "${F[1]}" "${F[2]}"
systemctl daemon-reload; systemd-analyze verify "${F[1]}"; echo "Done. Start Kodi with $D/start-kodi.sh (no sudo)."
