#!/usr/bin/env python3
"""B11 test T3: turn A06's tested slash into a heavy slash with anime ("sakuga") timing.

Only key TIMES change, never angles, so A06's overlap and arcs stay as they were tested:
- every key at or after frame 24 (the first "end of wait" key) moves 12 frames later, so the
  wind-up is held longer ("tame", the anime word for holding back before a burst);
- every key at or after frame 64 (the "end of hold" and "home" keys) moves 12 frames more, so the
  pose after the hit is held longer ("kime", the finishing pose).
Usage: python3 -I sakuga_retime.py <A06_example_slash.json> <out.json>
"""
import json
import sys

FPS = 60.0
TAME_FROM, TAME_ADD = 24, 12      # frames
KIME_FROM, KIME_ADD = 64, 12


def shift(t):
    f = t * FPS
    add = 0
    if f >= TAME_FROM - 0.01:
        add += TAME_ADD
    if f >= KIME_FROM - 0.01:
        add += KIME_ADD
    return round((f + add) / FPS, 4)


def main():
    src, out = sys.argv[1], sys.argv[2]
    r = json.load(open(src))
    r["name"] = "B11SakugaHeavy"
    r["length"] = round(r["length"] + (TAME_ADD + KIME_ADD) / FPS, 4)
    for chan, keys in r["keys"].items():
        for k in keys:
            k[0] = shift(k[0])
    json.dump(r, open(out, "w"), indent=1)
    for chan in ("Hips", "Chest", "R_UpperArm", "R_LowerArm", "Head"):
        print(chan, [round(k[0] * FPS) for k in r["keys"][chan]])


if __name__ == "__main__":
    main()
