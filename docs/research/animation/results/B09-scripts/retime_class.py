#!/usr/bin/env python3
"""Retime an attack recipe for a speed class (fast / standard / heavy-bodied), the Granblue way:
the same poses, a shorter or longer wind-up, the same strike, the same follow-through.

Usage: python3 retime_class.py <in.json> <out.json> --contact F --strike F --factor X [--trim-hold F] [--name N]
  --contact  frame (at 60 per second) where the hit lands in the input recipe
  --strike   frames of the strike (wind-up end to contact); kept unchanged (A03: 4 basic, 5 heavy)
  --factor   wind-up multiplier: 0.7 fast, 1.0 standard, 1.6 heavy-bodied (B09 section 3)
  --trim-hold frames taken out of the hold after the follow-through, to stay inside the turn budget
Every key is moved with the arm beat it belongs to, so the hips' 2-frame and the back's 1-frame
lead stay as they were. Frames are rounded to whole 60ths of a second.
"""
import argparse, json

def main():
    p = argparse.ArgumentParser()
    p.add_argument("inp"); p.add_argument("out")
    p.add_argument("--contact", type=int, required=True)
    p.add_argument("--strike", type=int, required=True)
    p.add_argument("--factor", type=float, required=True)
    p.add_argument("--trim-hold", type=int, default=0)
    p.add_argument("--ref", default="R_UpperArm")
    p.add_argument("--name")
    a = p.parse_args()
    r = json.load(open(a.inp))
    fps = 60.0
    ref = sorted({round(k[0] * fps) for k in r["keys"][a.ref]})
    tc, s = a.contact, a.strike
    wait = tc - s
    new_wait = round(wait * a.factor)
    delta = new_wait - wait
    after = [b for b in ref if b > tc]
    follow = after[0] if after else None   # first beat after contact = follow-through

    def beat_map(b):
        if b <= wait:
            return round(b * a.factor)
        if follow is None or b <= follow:
            return b + delta
        return b + delta - a.trim_hold

    def nearest(t):
        return min(ref, key=lambda b: abs(b - t))

    for ch, keys in r["keys"].items():
        for k in keys:
            t = round(k[0] * fps)
            b = nearest(t)
            k[0] = round((beat_map(b) + (t - b)) / fps, 4)
    old_len = round(r["length"] * fps)
    new_len = old_len + delta - (a.trim_hold if follow is not None else 0)
    r["length"] = round(new_len / fps, 4)
    if a.name:
        r["name"] = a.name
    json.dump(r, open(a.out, "w"), indent=1)
    beats = {b: beat_map(b) for b in ref}
    print("beats (frames) old -> new:", beats, "| contact", tc, "->", tc + delta, "| length", old_len, "->", new_len)

main()
