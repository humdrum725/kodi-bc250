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
# Steam sets library paths for games that would confuse the system's own tools
unset LD_PRELOAD LD_LIBRARY_PATH
# Kodi needs the HDMI sound output for itself, to pass Atmos through. Steam's or the desktop's sound can hold it or take it back
# (also while a film is paused), so reserve the card: the sound system lets go of it until Kodi has ended, or this script is gone.
atmos_back(){ systemctl --user stop kodi-bc250-atmos.service 2>/dev/null; }
if systemctl --user is-active -q bc250-atmos.service; then       # height sound for games: back when Kodi has ended, also after a crash
  systemd-run --user --collect -q --unit=kodi-bc250-atmos -p "ExecStopPost=$S/atmos-pause.sh back" "$S/atmos-pause.sh" && "$S/atmos-pause.sh" stop
fi
SINK=$(pactl list short sinks 2>/dev/null | awk '/hdmi/{print $2; exit}'); HOLD=
CARD=$(LC_ALL=C pactl list sinks 2>/dev/null | awk -v s="$SINK" '$1=="Name:"{f=($2==s)} f&&$1=="alsa.card"{gsub(/"/,"",$3); print $3; exit}')
steam_wakes(){ systemctl --user stop kodi-bc250-steam.service 2>/dev/null; }
sound_back(){ if [ -n "$HOLD" ]; then kill "$HOLD" 2>/dev/null; elif [ -n "$SINK" ]; then pactl suspend-sink "$SINK" 0; fi; HOLD=; SINK=; }
quit(){ trap - EXIT; systemctl stop $UNIT; steam_wakes; sound_back; atmos_back; exit 0; }
trap quit EXIT INT TERM HUP                              # "Exit game" in Steam ends this script, and Kodi with it
if [ -n "$CARD" ] && command -v pw-reserve >/dev/null; then
  pw-reserve -n "Audio$CARD" -a "Kodi BC-250" -r -p 1000 >/dev/null 2>&1 & HOLD=$!
  for i in $(seq 25); do sleep 0.2; pactl list short sinks 2>/dev/null | grep -qF "$SINK" || break; done
  kill -0 "$HOLD" 2>/dev/null || HOLD=
fi
[ -z "$HOLD" ] && [ -n "$SINK" ] && pactl suspend-sink "$SINK" 1
rm -f "$S"/storage/.quit-to-*
pgrep -u "$UID" -x steam >/dev/null && systemd-run --user --collect -q --unit=kodi-bc250-steam \
  -p "ExecStopPost=$S/steam-pause.sh wake" "$S/steam-pause.sh"      # else the controller works Steam's menu behind Kodi, too
systemctl start $UNIT || { echo "Kodi did not start, see $S/last-run.log"; exit 1; }
while systemctl is-active -q $UNIT; do sleep 1 & wait $!; done
steam_wakes; sound_back; atmos_back
# "Quit to ..." in Kodi's power menu: the session that Kodi was started from is back now; switch if the other one was chosen
to=; for f in desktop gamemode; do [ -e "$S/storage/.quit-to-$f" ] && to=$f; done; rm -f "$S"/storage/.quit-to-*
here=desktop; systemctl --user is-active -q gamescope-session.target && here=gamemode
echo "Kodi ended; session: $here, wanted: ${to:-no choice}" | systemd-cat -t kodi-bc250
if [ -n "$to" ] && [ "$to" != "$here" ] && command -v steamos-session-select >/dev/null; then
  [ -e /run/kodi-bc250.hold ] || for i in $(seq 20); do [ "$(cat /sys/class/tty/tty0/active)" != tty9 ] && break; sleep 0.5; done; [ -e /run/kodi-bc250.hold ] || sleep 2      # held: the old session stays hidden
  [ $to = desktop ] && m=plasma || m=gamescope
  # its own unit: Steam ends this script when it shuts down
  systemd-run --user --collect -q -E DISPLAY="${DISPLAY:-}" -E WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-}" -E XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR" steamos-session-select $m \
    || notify-send "Could not switch" "Use the Steam or desktop menu instead" 2>/dev/null
fi
