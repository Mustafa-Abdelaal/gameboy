#!/usr/bin/env python3
"""C05: measure a recipe's beats with the recipe checker's own curve maths (no Godot, no model).
Usage: python3 -I measure.py <lint_recipe.py> <recipe.json> [...]
Prints, at 60 frames a second: length; top arm turn per frame; the frame the whole body is first
still for good ("pose reached"); how long the end stays still; the most any part drifts in that end
hold (degrees, over the whole hold); the frame every part is under 0.3 degrees a frame for good
(B01's moving-hold speed) and the drift after it; the longest still run before the end; and the change from
the base stance at the last frame (0 = it ends exactly on the idle stance)."""
import sys, json, importlib.util
spec = importlib.util.spec_from_file_location("lint", sys.argv[1])
L = importlib.util.module_from_spec(spec); spec.loader.exec_module(L)
ARMS = ("R_UpperArm", "R_LowerArm", "L_UpperArm", "L_LowerArm")
def run(path):
    r = json.load(open(path))
    base = L.load_stance(r.get("base", "stance_relaxed"))
    ch = L.channels_of(r, base)
    n = int(round(float(r["length"]) * 60))
    parts = [c for c in ch if not c.endswith("curl")]
    pose = {c: [L.evaluate(ch[c], min(i / 60.0, float(r["length"])), "eased") for i in range(n + 1)] for c in parts}
    sp = {c: [L.change(c, a, b) for a, b in zip(pose[c], pose[c][1:])] for c in parts}
    still = [all(sp[c][i] <= (L.STILL_FOOT_M if L.is_pos(c) else L.STILL_DEG) for c in parts) for i in range(n)]
    tail = 0
    while tail < n and still[n - 1 - tail]:
        tail += 1
    reached = n - tail
    drift = max(L.change(c, pose[c][reached], pose[c][n]) for c in parts if not L.is_pos(c)) if tail else None
    runs, cur = [], 0
    for i in range(reached):
        cur = cur + 1 if still[i] else 0
        runs.append(cur)
    slow = [all(sp[c][i] <= (L.STILL_FOOT_M / 3 if L.is_pos(c) else 0.3) for c in parts) for i in range(n)]
    t3 = 0
    while t3 < n and slow[n - 1 - t3]:
        t3 += 1
    settled = n - t3
    drift3 = max(L.change(c, pose[c][settled], pose[c][n]) for c in parts if not L.is_pos(c)) if t3 else None
    end_off = max(L.change(c, base[c], pose[c][n]) for c in parts if not L.is_pos(c))
    return dict(recipe=r["name"], frames=n, top_arm_deg_per_frame=round(max(max(sp[a]) for a in ARMS if a in sp), 1),
                pose_reached=reached, end_hold=tail, drift_in_end_hold_deg=None if drift is None else round(drift, 2),
                longest_mid_hold=max(runs or [0]), settled_under_0_3=settled,
                drift_after_settle_deg=None if drift3 is None else round(drift3, 2), end_vs_base_deg=round(end_off, 1))
for p in sys.argv[2:]:
    print(json.dumps(run(p)))
