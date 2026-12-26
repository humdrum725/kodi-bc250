#!/bin/bash
# Show Kodi on its own console. The desktop or Gaming Mode keeps running behind it and comes back when Kodi quits or crashes.
#   start-kodi.sh [file in the media folder]     --check: look only      Works as a Steam shortcut: it stays open as long as Kodi does.
set -u
S=$(cd "$(dirname "$(readlink -f "$0")")" && pwd); UNIT=kodi-bc250.service; bad=0
ok(){ echo "ok    $*"; }; no(){ echo "NO    $*"; bad=1; }; hint(){ echo "note  $*"; }
[ -x "$S/root/usr/lib/kodi/kodi.bin" ] && ok "Kodi is there" || no "run setup.sh first"
[ -e /etc/systemd/system/$UNIT ] && ok "service installed" || no "run sudo ./install-system.sh first"
[ "$(cat /sys/module/amdgpu/parameters/dv_pcon 2>/dev/null)" = Y ] && ok "kernel sends Dolby Vision through the adapter" \
  || hint "no Dolby Vision: this needs the kernel patch and amdgpu.dv_pcon=1 (see README). Everything else works."
dv=0; for c in /sys/class/drm/card*-*; do [ "$(cat "$c/status" 2>/dev/null)" = connected ] || continue
  od -An -v -tx1 "$c/edid" | tr -d ' \n' | grep -q 0146d000 && dv=1; done
[ $dv = 1 ] && ok "a display offers Dolby Vision" || hint "no connected display offers Dolby Vision"
if pgrep -x 'kyty|kyty_emulator|kodi.bin' >/dev/null; then no "a Kyty game or Kodi is running: close it first"; fi
[ "${1:-}" = --check ] && exit $bad
[ $bad = 0 ] || { echo "Not started."; [ -t 1 ] || notify-send "Kodi was not started" "Close the Kyty game or the Kodi that is running, or run start-kodi.sh --check" 2>/dev/null; exit 1; }
: > "$S/args"; [ -n "${1:-}" ] && { [ -f "$S/media/$1" ] || { echo "no such file: $S/media/$1"; exit 1; }; echo "/var/media/media/$1" > "$S/args"; }
SINK=$(pactl list short sinks 2>/dev/null | awk '/hdmi/{print $2; exit}')
quit(){ trap - EXIT; systemctl stop $UNIT; [ -n "$SINK" ] && pactl suspend-sink "$SINK" 0; exit 0; }
trap quit EXIT INT TERM HUP                              # "Exit game" in Steam ends this script, and Kodi with it
[ -n "$SINK" ] && pactl suspend-sink "$SINK" 1           # the sound system lets go of HDMI, so Kodi can pass Atmos through
# Steam sets library paths for games that would confuse the system's own tools
unset LD_PRELOAD LD_LIBRARY_PATH
rm -f "$S"/storage/.quit-to-*
systemctl start $UNIT || { echo "Kodi did not start, see $S/last-run.log"; exit 1; }
while systemctl is-active -q $UNIT; do sleep 1 & wait $!; done
# "Quit to ..." in Kodi's power menu: the session that Kodi was started from is back now; switch if the other one was chosen
to=; for f in desktop gamemode; do [ -e "$S/storage/.quit-to-$f" ] && to=$f; done; rm -f "$S"/storage/.quit-to-*
here=desktop; systemctl --user is-active -q gamescope-session.target && here=gamemode
echo "Kodi ended; session: $here, wanted: ${to:-no choice}" | systemd-cat -t kodi-bc250
if [ -n "$to" ] && [ "$to" != "$here" ] && command -v steamos-session-select >/dev/null; then
  for i in $(seq 20); do [ "$(cat /sys/class/tty/tty0/active)" != tty9 ] && break; sleep 0.5; done; sleep 2
  [ $to = desktop ] && m=plasma || m=gamescope
  # its own unit: Steam ends this script when it shuts down
  systemd-run --user --collect -q -E DISPLAY="${DISPLAY:-}" -E WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}" -E XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" steamos-session-select $m \
    || notify-send "Could not switch" "Use the Steam or desktop menu instead" 2>/dev/null
fi
