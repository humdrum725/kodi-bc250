#!/bin/bash
# Steam reads the controller directly, also while Kodi has the screen: the buttons for Kodi would move around in Steam's hidden menu and
# can end Kodi there. So Steam is paused while Kodi runs (downloads too). start-kodi.sh runs this as its own user service, whose last
# step wakes Steam however Kodi or that script ended.      steam-pause.sh: pause and watch      steam-pause.sh wake
each(){ local p; for p in $(pgrep -u "$UID" -x steam); do kill "-$1" "$p" 2>/dev/null; done; }
[ "${1:-}" = wake ] && { each CONT; exit 0; }
trap 'each CONT' EXIT; trap 'exit 0' TERM INT HUP
each STOP
for i in $(seq 40); do systemctl is-active -q kodi-bc250.service && break; sleep 0.5; done       # Kodi may take a moment to start
while systemctl is-active -q kodi-bc250.service; do sleep 0.5; done
