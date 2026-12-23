#!/usr/bin/env python3
"""B10 test: measure how fast a recipe comes to a stop after its strike.

Usage: python3 -I measure.py <lint_recipe.py> <recipe.json> [...]
Uses the lint script's own curve maths (no Godot, no model), 60 frames a second.
Prints: strike burst frames, top arm speed, the frame the body is first fully
still after the strike ("stopped at"), frames from contact to that stop, the
longest still run after it, the top speed of any move between the end of the strike burst and the
stop (the "after-move"), and the back+neck turn toward the camera side in the hold.
"""
import sys, json, importlib.util

spec = importlib.util.spec_from_file_location("lint", sys.argv[1])
L = importlib.util.module_from_spec(spec); spec.loader.exec_module(L)

def run(path):
    r = json.load(open(path))
    base = L.load_stance(r.get("base", "stance_relaxed"))
    chans = L.channels_of(r, base)
    n = int(round(float(r["length"]) * 60))
    moving = [c for c in chans if not c.endswith("curl")]
    pose = {c: [L.evaluate(chans[c], min(i / 60.0, float(r["length"])), "eased") for i in range(n + 1)] for c in moving}
    sp = {c: [L.change(c, a, b) for a, b in zip(pose[c], pose[c][1:])] for c in moving}
    arm = "R_UpperArm"
    peak = max(sp[arm]); pi = sp[arm].index(peak)
    s, e = L.burst_around(sp[arm], pi)
    def still(i):
        return all(sp[c][i] <= (L.STILL_FOOT_M if L.is_pos(c) else L.STILL_DEG) for c in moving)
    # the held pose = the longest run of fully still frames after the strike burst
    stop, run_len, i = e + 1, 0, e + 1
    while i < n:
        if still(i):
            j = i
            while j < n and still(j):
                j += 1
            if j - i > run_len:
                stop, run_len = i, j - i
            i = j
        else:
            i += 1
    # contact = the arm key at or just after the fastest frame
    times = [int(round(k[0] * 60)) for k in chans[arm]]
    contact = min((t for t in times if t >= pi), default=pi)
    after = [max(sp[c][i] for c in moving if not L.is_pos(c)) for i in range(e + 1, stop)] or [0]
    mid = stop + run_len // 2
    turn = sum(pose[c][mid][1] for c in ("Spine", "Chest", "UpperChest", "Neck", "Head"))
    print(f"{r['name']:14} frames {n:3} | burst {e-s+1} (frames {s}-{e}) top arm {peak:5.1f} deg/frame at {pi} | "
          f"contact {contact} | stopped at {stop} ({stop-contact} after contact) | still for {run_len} | "
          f"after-move top {max(after):4.1f} deg/frame ({100*max(after)/peak:.0f}% of strike) | back+neck y in hold {turn:+.1f}")

for p in sys.argv[2:]:
    run(p)
