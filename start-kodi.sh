#!/bin/bash
# Show Kodi on its own console (tty9). The desktop keeps running behind it and comes back when Kodi quits or crashes.
#   Look only:  start-kodi.sh --check          Start:  sudo start-kodi.sh [file in the media folder]
#   Back by hand: Ctrl+Alt+F1 (or the number of your desktop's console).    MINUTES=30 ends Kodi after 30 minutes.
set -u
S=$(cd "$(dirname "$0")" && pwd); UNIT=kodi-bc250; U=$(stat -c %U "$S"); bad=0
ok(){ echo "ok    $*"; }; no(){ echo "NO    $*"; bad=1; }; hint(){ echo "note  $*"; }
[ -x "$S/root/usr/lib/kodi/kodi.bin" ] && ok "Kodi is there" || no "run setup.sh first"
[ "$(cat /sys/module/amdgpu/parameters/dv_pcon 2>/dev/null)" = Y ] && ok "kernel sends Dolby Vision through the adapter" \
  || hint "no Dolby Vision: this needs the kernel patch and amdgpu.dv_pcon=1 (see README). Everything else works."
dv=0; for c in /sys/class/drm/card*-*; do [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
  od -An -v -tx1 "$c/edid" | tr -d ' \n' | grep -q 0146d000 && dv=1; done
[ $dv = 1 ] && ok "a display offers Dolby Vision" || hint "no connected display offers Dolby Vision"
if pgrep -x 'kyty|kyty_emulator|gamescope|gamescope-wl|kodi.bin' >/dev/null; then no "a game, Gaming Mode or Kodi is running: close it first"; fi
[ "${1:-}" = --check ] && exit $bad
[ $bad = 0 ] || { echo "Not started."; exit 1; }
[ "$(id -u)" = 0 ] || { echo "Needs sudo (to switch the console)."; exit 1; }
args=(); [ -n "${1:-}" ] && { [ -f "$S/media/$1" ] || { echo "no such file: $S/media/$1"; exit 1; }; args=("/var/media/media/$1"); }
back=$(fgconsole); ev=(); for e in /dev/input/event*; do ev+=("$e"); done
# Controllers that connect while Kodi runs get access through this rule, which goes away with Kodi.
RULE=/run/udev/rules.d/99-kodi-bc250.rules; mkdir -p "${RULE%/*}"
echo "ACTION!=\"remove\", SUBSYSTEM==\"input\", KERNEL==\"event*\", RUN+=\"/usr/bin/setfacl -m u:$U:rw \$env{DEVNAME}\"" > "$RULE"; udevadm control --reload
lim=(); [ -n "${MINUTES:-}" ] && lim=(-p "RuntimeMaxSec=$((MINUTES*60))")
# Everything that must be undone is in the stop steps, so it also runs if this terminal goes away.
exec systemd-run --unit=$UNIT --collect -p User="$U" -p SupplementaryGroups="video render audio" \
  -p TTYPath=/dev/tty9 -p StandardInput=tty-force -p StandardOutput=append:"$S/last-run.log" -p StandardError=append:"$S/last-run.log" \
  "${lim[@]}" -p TimeoutStopSec=15 -p KillMode=mixed \
  -p ExecStartPre="+/usr/bin/chvt 9" -p ExecStartPre="+/usr/bin/sleep 1" -p ExecStartPre="+/usr/bin/setfacl -m u:$U:rw ${ev[*]}" \
  -p ExecStopPost="+-/usr/bin/rm -f $RULE" -p ExecStopPost="+-/usr/bin/udevadm control --reload" \
  -p ExecStopPost="+-/bin/sh -c '/usr/bin/setfacl -x u:$U /dev/input/event*'" -p ExecStopPost="+/usr/bin/chvt $back" \
  "$S/kodi-sandbox.sh" "${args[@]}"
