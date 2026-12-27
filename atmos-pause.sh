#!/bin/bash
# Height sound for games (the bc250-atmos package) and passthrough in Kodi both need the HDMI output for themselves. So height sound is
# stopped while Kodi runs. start-kodi.sh runs this as its own user service, whose last step brings height sound back however Kodi or that
# script ended. It is stopped, not turned off: after a crash of the whole PC it starts again with the next login.
#   atmos-pause.sh stop: free the output, now     atmos-pause.sh: wait until Kodi has ended     atmos-pause.sh back
A=bc250-atmos.service
hdmi(){ pactl list short sinks 2>/dev/null | grep -q 'alsa_output.*hdmi'; }
case ${1:-} in
stop) systemctl --user stop $A; for i in $(seq 25); do hdmi && exit 0; sleep 0.2; done
      bc250-atmos off >/dev/null; exit 0 ;;                                                 # brings back an output that was lost
back) for i in $(seq 25); do pgrep -u "$UID" -f 'pw-reserve.*Kodi BC-250' >/dev/null || break; sleep 0.2; done
      pkill -u "$UID" -f 'pw-reserve.*Kodi BC-250'                                          # start-kodi.sh was killed
      systemctl --user is-enabled -q $A && { systemctl --user start $A; exit 0; }
      for i in $(seq 10); do bc250-atmos on && exit 0; sleep 2; done; exit 0 ;;             # the receiver may still be waking up
esac
trap 'exit 0' TERM INT HUP
for i in $(seq 120); do systemctl is-active -q kodi-bc250.service && break; sleep 0.5; done      # Kodi may take a moment to start
while systemctl is-active -q kodi-bc250.service; do sleep 0.5; done
