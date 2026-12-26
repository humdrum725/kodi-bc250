# kodi-bc250 (working name)

Kodi with Dolby Vision, HDR10, Atmos passthrough and Plex on the AMD BC-250, next to your desktop. It is the Kodi of
[LibreELEC Hades](https://github.com/hadesdevls/LibreELEC-Hades), started on its own console. Your Linux install stays as it is:
no USB drive, no second system.

**Status: first tests.** Tested on one setup: BC-250 -> UGREEN CH7218 adapter -> Denon AVR-S760H -> LG B4.

| | Result |
|---|---|
| Hades look and Plex | Starts and works; the Plex add-on starts, sign-in not tested yet |
| Dolby Vision, profile 8.1, 4K60 | Works. One 25 s clip: the TV switched to Dolby Vision, 5 of about 1,500 frames came late |
| Dolby Atmos (DD+) and TrueHD passthrough | DD+ Atmos works: the receiver shows "Dolby Atmos - DD+". TrueHD: not tested with this build |

## What you need

| For | You need |
|---|---|
| Kodi, HDR10, sound, Plex | CachyOS or another recent Linux, about 4 GB of free space, `squashfs-tools`, `unzip` and `bubblewrap` |
| Dolby Vision | [MastaG's BC-250 kernel](https://github.com/MastaG/linux-cachyos-bc250) with the Dolby Vision patch [KERNEL PR] and `amdgpu.dv_pcon=1` on the kernel command line |
| Dolby Vision through a UGREEN DP-to-HDMI 2.1 adapter | My adapter firmware [07.00.04](https://github.com/humdrum725/bc250-ugreen-ch7218-firmware). My older releases block the Dolby Vision label |

## Install

```bash
sudo pacman -S squashfs-tools unzip bubblewrap
git clone [REPO URL]
cd kodi-bc250
./setup.sh
```

It downloads LibreELEC Hades 3.0.1 and [PM4K, the Plex add-on](https://github.com/pannal/plex-for-kodi) 1.17.13 from their own release pages,
checks every file against a fixed checksum, and puts them in `~/.local/share/kodi-bc250`. It doesn't need root.

## Start

```bash
~/.local/share/kodi-bc250/start-kodi.sh --check     # looks only
sudo ~/.local/share/kodi-bc250/start-kodi.sh
```

- Your desktop keeps running and comes back when you leave Kodi. By hand: Ctrl+Alt+F1.
- Close games and Gaming Mode first.
- **Plex:** open the add-on and enter the code it shows at plex.tv/link.
- **Films:** put them in `~/.local/share/kodi-bc250/media`, or start with `sudo MEDIA=/path/to/films .../start-kodi.sh`.
- **Remove everything:** delete `~/.local/share/kodi-bc250`.

Kodi runs as your user in a sandbox. It sees its own folder, your media folder (read-only), graphics, sound, input devices and the network,
but not your home folder.

## Limits

- **The processor decodes the video.** A 4K60 test clip played without dropped frames;
  very high bit rates are not tested.
- **Dolby Vision with an enhancement layer (FEL):** only the base layer is used.
- **3D output and low-latency Dolby Vision** need parts of Hades' own kernel, which MastaG's kernel doesn't have.
- Hades' boot menu, updates and system protection belong to its own operating system and are not here.

## Credits

This repo only holds the scripts that put things together. The work is theirs:

- **[LibreELEC Hades](https://github.com/hadesdevls/LibreELEC-Hades):** the Kodi build, its look and its Dolby Vision features
- **[CroqueMr](https://github.com/CroqueMr/libreelec-CB1):** Dolby Vision output for Kodi on a PC, where all of this started
- **[Kodi](https://kodi.tv) and [LibreELEC](https://libreelec.tv)**
- **[pannal](https://github.com/pannal/plex-for-kodi):** PM4K for Plex
- **[MastaG](https://github.com/MastaG/linux-cachyos-bc250):** the BC-250 kernel
- **Bryan Hoban ([dangerouslaser](https://github.com/dangerouslaser/linux-ps5)):** the Dolby Vision kernel work ported to 7.3

Not made or supported by any of them, or by Dolby, Plex or AMD. Please report problems here, not to them.
My scripts are MIT licensed; everything they download keeps its own license.
