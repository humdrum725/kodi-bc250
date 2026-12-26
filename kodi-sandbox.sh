#!/bin/bash
# Run the Kodi of LibreELEC Hades as the normal user, in a sandbox: it sees its own storage folder, the media folder (read-only),
# graphics, sound, input devices and the network, but not your home folder. Started by start-kodi.sh, which gives it the screen.
# "--probe CMD..." runs CMD in the sandbox instead of Kodi.
set -eu
S=$(cd "$(dirname "$0")" && pwd); ROOT=$S/root; MEDIA=${MEDIA:-$S/media}
if [ "${1:-}" = --args-file ]; then mapfile -t A < <(cat "$S/args" 2>/dev/null); set -- "${A[@]}"; rm -f "$S/args"; fi    # from start-kodi.sh
if [ "${1:-}" = --probe ]; then shift; CMD=("$@"); PROBE=1; else
  CMD=(/bin/sh -c '/usr/lib/kodi/kodi-config; exec /usr/lib/kodi/kodi.bin --standalone -fs --audio-backend=alsa --windowing=gbm "$@"' kodi "$@"); fi
BRAND=(); [ -d "$S/brand" ] && while IFS= read -r f; do BRAND+=(--ro-bind "$S/brand$f" "$f"); done < <(cd "$S/brand" && find . -type f | sed 's/^\.//')
# LibreELEC's own settings (network, updates, services) have nothing to work on here
HIDE=(--tmpfs /usr/share/kodi/addons/service.libreelec.settings)
SND=(); [ -d /dev/snd ] && SND=(--dev-bind /dev/snd /dev/snd)
box(){ exec bwrap --unshare-user --uid 0 --gid 0 --unshare-pid --unshare-ipc --unshare-uts --hostname kodi \
  --die-with-parent --cap-drop ALL \
  --ro-bind "$ROOT" / --ro-bind "$S/addon-manifest.xml" /usr/share/kodi/system/addon-manifest.xml \
  "${BRAND[@]}" "${HIDE[@]}" \
  --proc /proc --dev /dev --dev-bind /dev/dri /dev/dri "${SND[@]}" --dev-bind /dev/input /dev/input \
  --ro-bind /sys /sys --tmpfs /run --dir /run/libreelec --ro-bind /run/udev /run/udev \
  --ro-bind "$(readlink -f /etc/resolv.conf)" /run/libreelec/resolv.conf \
  --ro-bind /etc/hosts /run/libreelec/hosts --ro-bind "$ROOT/etc/ssl/cacert.pem.system" /run/libreelec/cacert.pem \
  --tmpfs /tmp --tmpfs /var --dir /var/log --dir /var/media/media --ro-bind "$MEDIA" /var/media/media \
  --bind "$S/storage" /storage \
  --clearenv --setenv HOME /storage --setenv KODI_TEMP /storage/.kodi/temp --setenv KODI_HOME /usr/share/kodi/ \
  --setenv MALLOC_MMAP_THRESHOLD_ 524288 --setenv PATH /usr/bin:/usr/sbin:/bin:/sbin --setenv LANG C.UTF-8 \
  --setenv TZ "$(readlink /etc/localtime | sed 's|.*/zoneinfo/||')" \
  --chdir /storage "${CMD[@]}"; }
[ "${PROBE:-}" = 1 ] && box
# In this Kodi, Quit and Restart in the menu only write down what is wanted: on LibreELEC the system does the rest. Here this script does.
# A normal end takes Kodi about 5 s; killing it instead leaves the Plex add-on thinking that it still runs.
LOG=$S/storage/.kodi/temp/kodi.log; W=$(mktemp -d); stop=0; set +e
end(){ pkill -TERM -u "$(id -u)" -x kodi.bin; }
trap 'stop=1; end' TERM INT HUP
while :; do
  rm -f "$W/what"; box <&0 & K=$!
  ( grep -m1 -oE --line-buffered 'Power: carried out: (quit|restart) Kodi' < <(exec tail -F -n0 --pid=$K "$LOG" 2>/dev/null) > "$W/what"; [ -s "$W/what" ] && { sleep 1; end; } ) & T=$!
  while kill -0 $K 2>/dev/null; do wait $K; rc=$?; done          # wait also returns when a signal comes in
  pkill -P $T 2>/dev/null; kill $T 2>/dev/null; wait $T 2>/dev/null
  [ $stop = 0 ] && grep -q restart "$W/what" 2>/dev/null || break
done
rm -rf "$W"; exit "${rc:-0}"
