#!/usr/bin/env python3
"""B10 test: how the ease word on the finishing-pose key changes the stop.

Usage: python3 -I ease_compare.py <lint_recipe.py>
For finishing-pose keys at frames 38 and 40 (follow-through ends at 31) and five
ease words, prints the after-move's top speed (all rotating channels, degrees a
frame), the speed on its last moving frame and the frames from its peak to still.
"""
import sys, os, importlib.util
here = os.path.dirname(os.path.abspath(__file__))
def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
mk = load("mk", os.path.join(here, "make_recipes.py"))
L = load("L", sys.argv[1])
def speeds(r):
    ch = L.channels_of(r, L.load_stance("stance_relaxed")); n = int(round(r["length"] * 60))
    mv = [c for c in ch if not c.endswith("curl") and not L.is_pos(c)]
    po = {c: [L.evaluate(ch[c], min(i / 60, r["length"]), "eased") for i in range(n + 1)] for c in mv}
    return [max(L.change(c, po[c][i], po[c][i + 1]) for c in mv) for i in range(n)]
for kf in (38, 40):
    for ease in ("in", "linear", "inout", "out", "snap"):
        r = mk.build("x", dict(windup=16, wait=22, contact=26, follow=31, kime=kf, hold_end=58, home=84, end=90), True, ease)
        s = speeds(r); seg = s[31:kf + 2]; pk = max(seg); pi = 31 + seg.index(pk)
        last = max(i for i in range(31, kf + 2) if s[i] > L.STILL_DEG)
        print(f"pose key {kf} {ease:6} | top {pk:5.1f} deg/frame at {pi} | last moving frame {last} at {s[last]:4.1f} ({100*s[last]/pk:3.0f}% of top) | peak to still {last-pi+1} frames")
