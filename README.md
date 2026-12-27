# kodi-bc250 (working name)

**Early alpha.** Kodi with Dolby Vision, HDR10 and Atmos passthrough on the AMD BC-250, next to your desktop. It is the Kodi of
[LibreELEC Hades](https://github.com/hadesdevls/LibreELEC-Hades), started on its own console. Your Linux install stays as it is:
no USB drive, no second system.

**Status: early alpha.** It works on my setup, and only there so far: BC-250 -> UGREEN CH7218 adapter -> Denon AVR-S760H -> LG B4. Expect
things to break or change, and please [report](../../issues) what you see. The name and pictures are not final.

| | Result |
|---|---|
| Hades look | Works |
| Dolby Vision, profile 8.1, 4K60 | Works. The TV switches to its Dolby Vision mode, with Atmos sound at the same time. In one 25 s clip, 5 of about 1,500 frames came late |
| TV remote (HDMI-CEC) through the adapter and receiver | Works with the LG remote |
| Dolby Atmos (DD+) and TrueHD passthrough | DD+ Atmos works: the receiver shows "Dolby Atmos - DD+". TrueHD Atmos works too: "Dolby Atmos - TrueHD". DTS-HD MA is sent as it is; what the receiver showed was not noted |

## What you need

| For | You need |
|---|---|
| Kodi, HDR10, sound | CachyOS or another recent Linux, about 4 GB of free space, `squashfs-tools` and `bubblewrap` |
| Dolby Vision | [MastaG's BC-250 kernel](https://github.com/MastaG/linux-cachyos-bc250) with the Dolby Vision patch ([pull request 52](https://github.com/MastaG/linux-cachyos-bc250/pull/52)) and `amdgpu.dv_pcon=1` on the kernel command line |
| Dolby Vision through a UGREEN DP-to-HDMI 2.1 adapter | My adapter firmware [07.00.04](https://github.com/humdrum725/bc250-ugreen-ch7218-firmware). My older releases block the Dolby Vision label |

## Install

```bash
sudo pacman -S squashfs-tools bubblewrap
git clone https://github.com/humdrum725/kodi-bc250.git
cd kodi-bc250
./setup.sh
```

It downloads LibreELEC Hades 3.0.1 from its own release page, checks it against a fixed checksum, and puts it in
`~/.local/share/kodi-bc250`. It doesn't need root.

## Start

```bash
sudo ./install-system.sh                            # once
~/.local/share/kodi-bc250/start-kodi.sh --check     # looks only
~/.local/share/kodi-bc250/start-kodi.sh             # no sudo
```

`install-system.sh` adds a service that gives Kodi its own console, and a rule that lets your user start and stop this one service without a
password. `sudo ./install-system.sh --remove` takes both away again.

**From the desktop:** Kodi is in the app menu.

**From Gaming Mode:** close Steam, run `./add-to-steam.py`, and start Steam again. Kodi is then in your library like a game. Starting it there
and leaving with "Quit to Desktop" works, also after a Dolby Vision film. "Exit game" in Steam should end Kodi and bring you back to Gaming Mode;
**that one is not tested yet.**

**Leaving Kodi:** the power menu has "Quit to Desktop" and "Quit to Steam Gaming Mode", wherever you started it from. Choosing the other one
switches the session, which closes the programs that are open there. The second entry is only there if your system has `steamos-session-select`
(run `rebrand.py` again if you install it later). Power off, reboot and sleep are not in this menu: use the PC's own.

- Your desktop or Gaming Mode keeps running behind Kodi. Back by hand: Ctrl+Alt+F1.
- Close Kyty games first.
- **Films:** put them in `~/.local/share/kodi-bc250/media`, or make `media` a link to your film folder.
- **Remove everything:** `sudo ./install-system.sh --remove`, then delete `~/.local/share/kodi-bc250` and `~/.local/share/applications/kodi-bc250.desktop`.

Kodi runs as your user in a sandbox. It sees its own folder, your media folder (read-only), graphics, sound, input devices and the network,
but not your home folder.

## Plans

- **Plex:** I want Plex to work well here, with Dolby Vision and Atmos. It isn't included yet. In my own tests I use
  [PM4K](https://github.com/pannal/plex-for-kodi), a separate add-on: it signed in and played films from my home server.
- A final name and pictures.

## Limits

- **Steam is paused while Kodi is open, and so are its downloads.** Steam reads the controller directly, so your buttons would also move
  around in its hidden menu and could close Kodi. Steam continues as soon as Kodi closes.
- **Height sound for games:** if the `bc250-atmos` package is switched on, it is stopped while Kodi is open, because Kodi needs the HDMI
  output for itself to pass Atmos through. It comes back when Kodi closes, also after a crash.
- **Atmos after a pause:** the sound comes back about a second after the picture. My Denon stayed silent after a pause until Kodi
  opened the sound output again, so a small helper (`addon/`) lets go of the output during a pause and opens it again on resume.
- **The TV goes black for a few seconds** when Kodi starts or ends, because Kodi takes over the screen and sets its own picture mode.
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
- **[MastaG](https://github.com/MastaG/linux-cachyos-bc250):** the BC-250 kernel
- **Bryan Hoban ([dangerouslaser](https://github.com/dangerouslaser/linux-ps5)):** the Dolby Vision kernel work ported to 7.3

Not made or supported by any of them, or by Dolby, Plex or AMD. Please report problems here, not to them.
My scripts are MIT licensed; everything they download keeps its own license.
