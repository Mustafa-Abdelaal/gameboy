#!/usr/bin/env python3
"""Sonic's effect sounds, all taken from Sonic Adventure 2 (no generated tones). Re-run with the voice tools' "measure" environment:
    $VOICE_HOME/envs/measure/bin/python pipeline/sonic/sounds.py <sound effects zip>
The zip (46 MB) is "Sonic Adventure 2 COMPLETE SOUND PACKAGE (all sound effects) - Piplupfan77.zip" from
https://archive.org/details/sonic-adventure-2-complete-sound-package-all-sound-effects-english-voices-and-music-piplupfan-77
Writes assets/audio/sonic/sfx/*.wav. A file with a speed other than 1 is the same recording played faster (higher), the way
the games raise a spin dash with every rev. content/audio/sounds/sonic.tres is written by voice/build.py from SOUNDS.
"""
import io
import os
import sys
import zipfile

import librosa
import numpy as np
import soundfile as sf

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "audio", "sonic", "sfx")

# name: (end of the file name inside the zip, speed, loudness to play at (dB, as the sound check measures), extra entry lines)
SOUNDS = {
    "skid": ("_Skid to Stop.wav", 1.0, -22, {}),                                  # shoe squeak and shoe slide
    "jump": ("_Jump - Sonic.wav", 1.0, -20, {}),
    "land": ("_Land and Footstep.wav", 1.0, -20, {}),                             # landing, the thud into the ball
    "lockon": ("_beep ding alert.wav", 1.0, -20, {}),
    "rush": ("_Homing Attack Whoosh 1.wav", 1.0, -20, {}),                        # the basic's drop, the cross's four lines
    "rush_long": ("_Homing Attack Whoosh 2.wav", 1.0, -18, {}),                   # the bolt at the camera
    "homing": ("_Homing Attack.wav", 1.0, -20, {}),
    "hit_round": ("_punch impact deep.wav", 1.0, -17, {}),                        # the basic's hit
    "hit_short": ("011.Synth_MLT_se_ch_kn_punch.wav", 1.0, -18, {}),                                 # the light's hits 1 and 2
    "hit_heavy": ("_heavy impact 1.wav", 1.0, -15, {"layers": "sonic_hit_round"}),
    "ring": ("menu_Ring.wav", 1.0, -22, {}),
    "ring_crash": ("menu_DamageRingScatter.wav", 1.0, -19, {}),
    "cyan": ("menu_high pitch gong.wav", 1.0, -20, {}),                           # the one high note before the dash
    "stream": ("_mystical warp energy sound.wav", 1.0, -24, {}),                  # the lights stream into him
    "rev_1": ("_Spindash Charge without Ancient Light Begin.wav", 1.0, -20, {}),
    "rev_2": ("_Spindash Charge without Ancient Light Begin.wav", 1.12, -19, {}),
    "rev_3": ("_Spindash Charge without Ancient Light Begin.wav", 1.26, -18, {}),
    "launch": ("_Spindash Away.wav", 1.0, -17, {}),
    "emerald": ("_xylophone hit.wav", 1.0, -21, {}),
    "emeralds_spin": ("_Chaos Emeralds spinning loop.wav", 1.0, -23, {}),
    "super_burst": ("_transform into super form.wav", 1.0, -16, {}),
    "flames": ("_pc_Fire Loop.wav", 1.0, -24, {}),
    "crack": ("_shocking electric warp sound.wav", 1.0, -18, {}),
    "rising": ("_zooming while Super in cutscene ambience.wav", 1.0, -22, {}),
    "cross_hit": ("_impact explosion.wav", 1.0, -16, {}),
    "final_hit": ("_bassy explosion.wav", 1.0, -14, {"layers": "sonic_hit_heavy", "duck_seconds": 1.5}),
}


def main(path):
    zipped = zipfile.ZipFile(path)
    os.makedirs(OUT, exist_ok=True)
    for name, (tail, speed, _level, _extra) in SOUNDS.items():
        found = [n for n in zipped.namelist() if n.endswith(tail)]
        if not found:
            sys.exit("%s: nothing in the zip ends with %r" % (name, tail))
        data = zipped.read(sorted(found)[0])
        to = os.path.join(OUT, "sonic_%s.wav" % name)
        if speed == 1.0:
            open(to, "wb").write(data)
        else:
            x, rate = sf.read(io.BytesIO(data))
            x = librosa.resample(np.asarray(x.T, dtype=np.float32), orig_sr=int(round(rate * speed)), target_sr=rate)
            sf.write(to, np.clip(x.T, -1, 1), rate, subtype="PCM_16")
        print("%-28s %s" % (name, sorted(found)[0].split("/")[-1]))


if __name__ == "__main__":
    main(sys.argv[1])
