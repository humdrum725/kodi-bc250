#!/usr/bin/env python3
"""Put one name in Kodi's menus. The unpacked files stay as they are: changed copies go to DIR/brand, and kodi-sandbox.sh lays them over.
usage: rebrand.py DIR [NAME]        own pictures: DIR/artwork/{splash.jpg,about.png,vendor.png,icon.png}
The About text that says what this build is made from, the licenses and the add-on ids are left alone."""
import os, re, shutil, sys
D = os.path.abspath(sys.argv[1]); NAME = sys.argv[2] if sys.argv[2:] else 'Kodi BC-250'
ROOT, OUT, ART, K = D + '/root', D + '/brand.new', D + '/artwork', '/usr/share/kodi'
if not re.fullmatch(r'[\w .+-]{1,40}', NAME): sys.exit('name: letters, digits, space, . + - only')
KEEP = re.compile(r'modified build of|libreelec\.tv|Team LibreELEC|github\.com|https?://', re.I)      # credits and addresses
WORD = re.compile(r'LibreELEC[ -]Hades|\bLibreELEC\b|\bHades\b')
shutil.rmtree(OUT, ignore_errors=True); n = 0
def put(rel, data):
    p = OUT + rel; os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(data)
def po(text):                                              # only the texts, not comments or ids; a text can span lines
    out, block = [], []
    def flush():
        global n
        s = ''.join(block); new = s if KEEP.search(s) else WORD.sub(NAME, re.sub(r"\bHades'(?=[ \"])", NAME + "'s", s)); n += s != new; out.append(new); block.clear()
    for l in text.splitlines(True):
        if l.startswith(('msgid', 'msgstr', '"')): block.append(l)
        else: flush(); out.append(l)
    flush(); return ''.join(out)
for base in (K + '/addons/resource.language.en_gb', K + '/addons/skin.hades', K + '/addons/skin.estuary', K + '/system/language-overlay'):
    for d, _, files in os.walk(ROOT + base):
        for f in files:
            if f == 'strings.po':
                s = open(f'{d}/{f}', encoding='utf-8', newline='').read(); t = po(s)
                if t != s: put(f'{d}/{f}'[len(ROOT):], t.encode())
def edit(rel, *subs):
    s = open(ROOT + rel, encoding='utf-8').read()
    for a, b in subs:
        s, c = re.subn(a, lambda m: b, s, flags=re.M)
        if not c: sys.exit(f'{rel}: "{a}" not found; made for another version?')
    put(rel, s.encode())
edit(K + '/addons/skin.hades/addon.xml', (r'name="Hades"', f'name="{NAME}"'), (r'>Hades</summary>', f'>{NAME}</summary>'))
edit(K + '/system/advancedsettings.xml', (r'<showexitbutton>false', '<showexitbutton>true'))          # Quit in the power menu
edit('/etc/os-release', (r'^PRETTY_NAME=.*', f'PRETTY_NAME="{NAME}"'))                                # shown under System information
X = K + '/addons/skin.hades/xml'                          # names written into the skin itself, not taken from the language files
for f in sorted(os.listdir(ROOT + X)):
    s = open(f'{ROOT}{X}/{f}', encoding='utf-8').read()
    t = re.sub(r'(<label2?>)([^<$]*)(</label2?>)', lambda m: m[1] + WORD.sub(NAME, m[2]) + m[3], s)
    if t != s: put(f'{X}/{f}', t.encode()); n += 1
# power off, reboot and sleep belong to the PC's own menu: Kodi can't do them from its sandbox, so they are not offered
rel = X + '/DialogButtonMenu.xml'; s = open((OUT if os.path.exists(OUT + rel) else ROOT) + rel, encoding='utf-8').read()
for c in ('Powerdown()', 'AlarmClock(shutdowntimer,Shutdown())', 'Suspend()', 'Hibernate()', 'Reset()', 'RebootToWindows'):
    if s.count(f'<onclick>{c}</onclick>') != 1: sys.exit(f'power menu: {c} not found; made for another version?')
    s = s.replace(f'<onclick>{c}</onclick>', f'<onclick>{c}</onclick>\n\t\t\t\t\t\t<visible>false</visible>')
# Exit becomes a choice; start-kodi.sh reads the note after Kodi has ended. No Gaming Mode on this PC: only the first one
old = re.search(r'[ \t]*<item>\s*<label>\$LOCALIZE\[13012\]</label>\s*<onclick>Quit\(\)</onclick>\s*<visible>System.ShowExitButton</visible>\s*</item>\n', s)
if not old: sys.exit('power menu: Exit not found; made for another version?')
T = '\t' * 5
item = lambda label, to: f'{T}<item>\n{T}\t<label>{label}</label>\n{T}\t<onclick>RunScript(/storage/.quit-to.py,{to})</onclick>\n{T}</item>\n'
s = s.replace(old[0], item('Quit to desktop', 'desktop') + (item('Quit to Steam Gaming Mode', 'gamemode') if shutil.which('steamos-session-select') else ''))
put(rel, s.encode())
os.makedirs(D + '/storage', exist_ok=True)      # Kodi's own System.Exec leaves nothing behind here, so a script writes the note and then ends Kodi
open(D + '/storage/.quit-to.py', 'w').write("import sys, xbmc\nopen('/storage/.quit-to-' + sys.argv[1], 'w').close()\nxbmc.executebuiltin('Quit()')\n")
for f, rel in (('splash.jpg', '/media/splash.jpg'), ('about.png', '/media/about/hades.png'), ('vendor.png', '/media/vendor_logo.png'), ('icon.png', '/addons/skin.hades/resources/hades.png')):
    if os.path.exists(f'{ART}/{f}'): put(K + rel, open(f'{ART}/{f}', 'rb').read())
shutil.rmtree(D + '/brand', ignore_errors=True); os.rename(OUT, D + '/brand')
print(f'"{NAME}": {n} texts changed')
