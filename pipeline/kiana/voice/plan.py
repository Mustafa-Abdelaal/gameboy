# Cuts for Kiana's voice: <folder with the demucs vocals> -> assets/audio/kiana/voice/. See lines.md.
# Folder: the NOTES.md cuts separated under their own names, ult_seg = flamescion_pv_jp.mp4 170.6-177.4 s,
# turn_seg = z4ALzM11qzs audio 46-58 s. Usage: python3 plan.py <vocals folder> <turn_seg folder> > plan.json
import json, os, sys
repo = os.path.dirname(os.path.abspath(__file__)) + "/../../../assets/audio/kiana/voice/"
a, b = sys.argv[1], sys.argv[2]
rows = [("turn_start", a, "carry_everyones_hope", None), ("break", b, "turn_seg", [4.55, 6.1]),
        ("ultimate_ready", a, "i_still_remember_that_flame", None), ("ult", b, "ult_seg", [0.95, 5.15]),
        ("battle_won", a, "you_are_watching_right", None), ("long_wait", a, "hungry_fridge", None),
        ("with_mei", a, "mei_best_partner", [0.0, 5.25])]
print(json.dumps([{"from": "%s/%s.wav" % (d, f), "to": os.path.normpath(repo + "kiana_%s.wav" % k), "cut": c, "longest": 99, "loud": -17.0} for k, d, f, c in rows]))
