# Passed-through Dolby or DTS sound (Atmos too) stayed silent after a pause on a Denon AVR-S760H, although it still showed the format.
# Kodi keeps the output open during a pause. Let go of it instead, and open it again on resume: the receiver gets a clean new start.
import json

import xbmc


def passed_through():
    ask = {'jsonrpc': '2.0', 'id': 1, 'method': 'Settings.GetSettingValue', 'params': {'setting': 'audiooutput.passthrough'}}
    return json.loads(xbmc.executeJSONRPC(json.dumps(ask))).get('result', {}).get('value') is True


class Player(xbmc.Player):
    let_go = False

    def onPlayBackPaused(self):
        codec = xbmc.getInfoLabel('VideoPlayer.AudioCodec').lower()
        if codec.startswith(('ac3', 'eac3', 'dts', 'dca', 'truehd')) and passed_through():
            self.let_go = True
            xbmc.audioSuspend()
            xbmc.log(f'service.kodi-bc250: paused ({codec}), sound output let go', xbmc.LOGINFO)

    def take_back(self):
        if self.let_go:
            self.let_go = False
            xbmc.audioResume()
            xbmc.log('service.kodi-bc250: sound output taken back', xbmc.LOGINFO)

    onPlayBackResumed = onPlayBackStopped = onPlayBackEnded = onPlayBackError = onAVStarted = take_back


player = Player()
xbmc.Monitor().waitForAbort()
player.take_back()
