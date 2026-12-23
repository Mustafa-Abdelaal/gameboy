#!/usr/bin/env python3
"""Turn one attack recipe into a personality variant with four dials (C08 section 2.5).
Usage: python3 persona_dials.py <in.json> <out.json> --beats 16,22,26,33,48,76 --windup F --hold N --recover F --extent F [--name N]
  --beats    frames of the arm's key beats: wind-up reached, end of wait, contact, follow-through, end of hold, home
  --windup   wind-up and wait time x F (speed class: 0.7 fast, 1.0 standard, 1.6 heavy-bodied; B09)
  --hold     frames added to (or, if negative, taken from) the held pose after the follow-through
  --recover  time from end of hold to home x F (lazy 1.3-1.5, brisk 0.8; B05)
  --extent   size of the body's turn, lean, sink and stance x F (bold 1.2, timid 0.8; Delsarte via Neff, Ishiguro)
The strike (end of wait to contact) and the follow-through are never changed (A03).
Arms and back twist keep their angles; only the hips' turn and tilt, the back's tilt, the hips' sink and the feet change size.
"""
import argparse, json
EXT_BACK = {"Spine", "Chest", "UpperChest"}   # z (tilt) only: a bigger back twist would pass A01's 35 degree limit
EXT_POS = {"Hips_pos", "L_FootPos", "R_FootPos"}
p = argparse.ArgumentParser()
p.add_argument("inp"); p.add_argument("out")
p.add_argument("--beats", required=True)
p.add_argument("--windup", type=float, default=1.0)
p.add_argument("--hold", type=int, default=0)
p.add_argument("--recover", type=float, default=1.0)
p.add_argument("--extent", type=float, default=1.0)
p.add_argument("--name")
a = p.parse_args()
r = json.load(open(a.inp)); fps = 60.0
B = [int(x) for x in a.beats.split(",")]
w, wait, con, fol, hold, home = B
def nb(b):
    if b <= wait: return round(b * a.windup)
    d = round(wait * a.windup) - wait
    if b <= fol: return b + d
    if b <= hold: return b + d + a.hold
    return round(hold + d + a.hold + (b - hold) * a.recover)
for ch, keys in r["keys"].items():
    for k in keys:
        t = round(k[0] * fps)
        b = min(B, key=lambda x: abs(x - t))
        k[0] = round((nb(b) + (t - b)) / fps, 4)
        if a.extent != 1.0:
            if ch == "Hips":   # turn (y) and tilt (z): big turns belong in the hips
                k[2] = round(k[2] * a.extent, 2); k[3] = round(k[3] * a.extent, 2)
            elif ch in EXT_BACK:
                k[3] = round(k[3] * a.extent, 2)
            elif ch in EXT_POS:
                k[1] = round(k[1] * a.extent, 3); k[2] = round(k[2] * a.extent, 3); k[3] = round(k[3] * a.extent, 3)
old_len = round(r["length"] * fps)
r["length"] = round((nb(home) + (old_len - home)) / fps, 4)
if a.name: r["name"] = a.name
json.dump(r, open(a.out, "w"), indent=1)
print(a.name or r["name"], "beats", B, "->", [nb(b) for b in B], "| length", old_len, "->", round(r["length"] * fps))
