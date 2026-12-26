#!/usr/bin/env python3
"""Add Kodi to the Steam library as a non-Steam game. Steam must be closed. Keeps a copy of the old shortcut file.
usage: add-to-steam.py [NAME]"""
import glob, os, struct, subprocess, sys, time, zlib
NAME = sys.argv[1] if sys.argv[1:] else 'Kodi BC-250'
D = os.environ.get('KODI_BC250_DIR') or os.path.expanduser('~/.local/share/kodi-bc250'); EXE = f'"{D}/start-kodi.sh"'
if subprocess.run(['pgrep', '-x', 'steam'], capture_output=True).returncode == 0: sys.exit('Close Steam first.')
if not os.path.exists(D + '/start-kodi.sh'): sys.exit('Run setup.sh first.')
def read(b, i):
    d = []
    while b[i] != 8:
        t = b[i]; e = b.index(0, i + 1); k = b[i + 1:e]; i = e + 1
        if t == 0: v, i = read(b, i)
        elif t == 1: e = b.index(0, i); v = b[i:e]; i = e + 1
        elif t == 2: v = struct.unpack('<I', b[i:i + 4])[0]; i += 4
        else: raise ValueError(f'unknown entry type {t}')
        d.append((t, k, v))
    return d, i + 1
def write(d):
    o = b''
    for t, k, v in d: o += bytes([t]) + k + b'\0' + (write(v) if t == 0 else v + b'\0' if t == 1 else struct.pack('<I', v))
    return o + b'\x08'
users = [u for u in glob.glob(os.path.expanduser('~/.local/share/Steam/userdata/[0-9]*/config')) if os.path.basename(os.path.dirname(u)) != '0']
if not users: sys.exit('No Steam user found.')
for u in users:
    f = u + '/shortcuts.vdf'; b = open(f, 'rb').read() if os.path.exists(f) else b'\0shortcuts\0\x08\x08'
    d, end = read(b, 0)
    if write(d) != b[:end] or end != len(b): sys.exit(f'{f}: not understood, left alone')
    L = next(v for t, k, v in d if k.lower() == b'shortcuts')
    if any(k.lower() == b'exe' and v == EXE.encode() for _, _, s in L for _, k, v in s): print(u, 'has it already'); continue
    appid = zlib.crc32((EXE + NAME).encode()) | 0x80000000
    s = [(2, b'appid', appid), (1, b'AppName', NAME.encode()), (1, b'Exe', EXE.encode()), (1, b'StartDir', f'"{D}"'.encode()), (1, b'icon', b''),
         (1, b'ShortcutPath', b''), (1, b'LaunchOptions', b''), (2, b'IsHidden', 0), (2, b'AllowDesktopConfig', 1), (2, b'AllowOverlay', 0),
         (2, b'OpenVR', 0), (2, b'Devkit', 0), (1, b'DevkitGameID', b''), (2, b'DevkitOverrideAppID', 0), (2, b'LastPlayTime', 0), (1, b'FlatpakAppID', b''), (0, b'tags', [])]
    n = max([int(k) for _, k, _ in L], default=-1) + 1; L.append((0, str(n).encode(), s))
    if os.path.exists(f): open(f + time.strftime('.before-kodi-%Y%m%d-%H%M%S'), 'wb').write(b)
    open(f + '.new', 'wb').write(write(d)); os.replace(f + '.new', f)
    print(f'{u}: added "{NAME}". Artwork: grid/{appid}p.png (600x900), {appid}.png (920x430), {appid}_hero.png (1920x620), {appid}_logo.png')
