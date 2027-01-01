#!/usr/bin/env python3
"""Cuts the run screens' Star Rail interface sounds into assets/audio/sfx/ui/ (mono .wav, silence trimmed, peak -3 dBFS).

  python3 -I tools/hsr_audio/cut_run_sounds.py <folder with the decoded .wav files>

Input: <event name>_01.wav as pull_sounds.py + vgmstream-cli make them (16-bit). Standard library only.
Loudness in the game is content/audio's job."""
import array
import os
import sys
import wave

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx", "ui")
# event name -> longest the cut may be, in seconds
PICKS = {
    "Ev_sfx_ui_feedback_activity_ChallengePeak_LevelUpStar_fadeIn": 1.0,
    "Ev_sfx_ui_menu_activity_BenefitReward_Confirm_fadeIn": 1.6,
    "Ev_sfx_ui_menu_mapPage_space_switch": 2.0,
    "Ev_sfx_ui_feedback_activity_treasuredungeon_hprecovery_s_get": 1.6,
    "Ev_sfx_ui_activity_ChenLingBattle_FinalResult_Win": 4.6,
    "Ev_sfx_ui_activity_ChenLingBattle_FinalResult_Lose": 4.6,
}


def cut(src, dst, cap):
    with wave.open(src) as w:
        channels, rate = w.getnchannels(), w.getframerate()
        data = array.array("h", w.readframes(w.getnframes()))
    mono = [sum(data[i:i + channels]) / channels for i in range(0, len(data), channels)]
    peak = max(map(abs, mono))
    loud = [i for i, v in enumerate(mono) if abs(v) > peak * 0.01]
    mono = mono[max(loud[0] - int(rate * 0.005), 0):loud[-1] + int(rate * 0.02)]
    if len(mono) > int(cap * rate):
        mono = mono[:int(cap * rate)]
        fade = int(rate * min(0.3, cap / 4))
        for i in range(fade):
            mono[-1 - i] *= i / fade
    gain = 32767 * 10 ** (-3 / 20) / max(map(abs, mono))
    with wave.open(dst, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(array.array("h", (round(v * gain) for v in mono)).tobytes())
    print(os.path.basename(dst), round(len(mono) / rate, 2), "s")


for name, cap in PICKS.items():
    cut(os.path.join(sys.argv[1], name + "_01.wav"), os.path.join(OUT, name + "_01.wav"), cap)
