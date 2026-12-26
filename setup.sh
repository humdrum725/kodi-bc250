#!/bin/bash
# Get everything and put it together in ~/.local/share/kodi-bc250. No root needed. Safe to run again: finished steps are skipped.
# Needs: curl, tar, unsquashfs (squashfs-tools), unzip, bwrap (bubblewrap), python3. About 4 GB of space while it runs, 2.2 GB after.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); D=${KODI_BC250_DIR:-$HOME/.local/share/kodi-bc250}
V=3.0.1; NEED=; [ "$(cat "$D/root.version" 2>/dev/null)" = $V ] || NEED=unsquashfs     # only to unpack
for t in curl tar $NEED unzip bwrap python3 sha256sum; do command -v $t >/dev/null || { echo "missing: $t   (CachyOS: sudo pacman -S squashfs-tools unzip bubblewrap)"; exit 1; }; done
mkdir -p "$D/download" "$D/storage/.kodi/addons" "$D/media"; cd "$D"
get(){ # URL SHA256
  local f="download/${1##*/}"
  echo "$2  $f" | sha256sum -c --status 2>/dev/null || { echo "download ${1##*/}"; curl -fL --retry 3 --progress-bar -o "$f.part" "$1"; mv "$f.part" "$f"; }
  echo "$2  $f" | sha256sum -c --quiet || { echo "wrong checksum: $f"; exit 1; }
}
T=LibreELEC-Hades-$V-Generic.x86_64.tar
if [ "$(cat root.version 2>/dev/null)" != $V ]; then
  get https://github.com/hadesdevls/LibreELEC-Hades/releases/download/v$V/$T ed401cd11dbd8aee7926f40b3f0fd831733ad3af6a314438ee4074347824dbd1
  echo "unpack LibreELEC Hades $V"; rm -rf root.new; S=$(tar tf download/$T | grep '/target/SYSTEM$'); tar xf download/$T -C download "$S"
  unsquashfs -q -n -no-xattrs -d root.new "download/$S" >/dev/null; rm -rf "download/${S%%/*}" root; mv root.new root; echo $V > root.version; rm -f download/$T
fi
addon(){ rm -rf "storage/.kodi/addons/$1"; unzip -qo "$2" -d storage/.kodi/addons; }
P=1.17.13
if ! grep -q "version=\"$P\"" storage/.kodi/addons/script.plexmod/addon.xml 2>/dev/null; then
  get https://github.com/pannal/plex-for-kodi/releases/download/v$P/script.plexmod.zip 29548ee375ccbab83b8d152f61668e9804dedb0c4e03cde3f115b42729ba47ef
  addon script.plexmod download/script.plexmod.zip; echo "Plex add-on $P"
fi
while read -r h f; do
  id=${f%%-[0-9]*}; [ -d "storage/.kodi/addons/$id" ] && continue
  get "https://mirrors.kodi.tv/addons/piers/$id/$f" "$h"; addon "$id" "download/$f"
done < "$HERE/modules.sha256"
python3 -I - "$D" <<'P'
import sys, pathlib
d = pathlib.Path(sys.argv[1]); m = (d / 'root/usr/share/kodi/system/addon-manifest.xml').read_text()
ids = ['script.module.' + x for x in 'certifi chardet idna urllib3 requests six kodi-six'.split()] + ['script.plexmod']
new = ''.join(f'  <addon optional="true">{a}</addon>\n' for a in ids if f'>{a}<' not in m)
import re; m = re.sub(r'\s*<addon[^>]*>service\.libreelec\.settings</addon>', '', m)
(d / 'addon-manifest.xml').write_text(m.replace('</addons>', new + '</addons>'))
P
mkdir -p artwork; cp -n "$HERE"/artwork/* artwork/ 2>/dev/null || true      # yours stay
python3 -I "$HERE/rebrand.py" "$D" "${KODI_BC250_NAME:-Kodi BC-250}"
G=storage/.kodi/userdata/guisettings.xml; mkdir -p "${G%/*}"      # first start only: Hades look, Dolby Vision through the adapter
[ -e "$G" ] || printf '%s\n' '<settings version="4">' '  <setting id="lookandfeel.skin">skin.hades</setting>' \
  '  <setting id="videoscreen.hadesdvconverter">1</setting>' '  <setting id="videoscreen.screenmode">0384002160060.00000pstd</setting>' '</settings>' > "$G"
A=${XDG_DATA_HOME:-$HOME/.local/share}/applications; mkdir -p "$A"      # the entry in the desktop's app menu
printf '%s\n' '[Desktop Entry]' 'Type=Application' "Name=${KODI_BC250_NAME:-Kodi BC-250}" 'Comment=Films with Dolby Vision and Atmos' \
  "Exec=$D/start-kodi.sh" "Icon=$D/artwork/icon.png" 'Terminal=false' 'Categories=AudioVideo;Video;Player;' > "$A/kodi-bc250.desktop"
install -m755 "$HERE/kodi-sandbox.sh" "$HERE/start-kodi.sh" "$D/"
if "$D/kodi-sandbox.sh" --probe /usr/lib/ld-linux-x86-64.so.2 --list /usr/lib/kodi/kodi.bin | grep 'not found'; then echo "Kodi misses the libraries above"; exit 1; fi
echo "Ready. Check:  $D/start-kodi.sh --check"; echo "Once:   sudo $HERE/install-system.sh"; echo "Start:  $D/start-kodi.sh"
