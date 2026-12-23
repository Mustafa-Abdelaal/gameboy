"""Write C06_TwoHandCut.json: a two-handed sword basic attack. The left hand is always placed
GRIP_GAP metres behind the right hand along the blade, so both hands stay on the hilt at every key."""
import json, math, sys
GAP = 0.10   # metres between the two fists on the hilt (kendo: "a fist's distance"; Saber measured 0.07-0.14)
def unit(v):
    n = math.sqrt(sum(c*c for c in v)); return [round(c/n, 3) for c in v]
# time (s), right-fist offset from the chest anchor (x left, y up, z forward), blade direction, ease
def bd(deg):
    """Blade direction in the body's side view: 0 = straight forward, 90 = straight up, 180 = straight back."""
    a = math.radians(deg); return (0.0, math.sin(a), math.cos(a))
# time (s), right-fist offset from the chest anchor (x left, y up, z forward), blade angle, ease.
# A key every 45 degrees of blade turn or less, so the two fists stay a fist apart between keys.
K = [
    (0.15, (-0.02, -0.12, 0.30), bd(60), "out"),   # f9  guard (chudan): sword ahead, tip at throat height
    (0.20, (-0.02, -0.12, 0.30), bd(60), ""),      # f12 guard held
    (0.27, (-0.02, 0.10, 0.26), bd(100), ""),      # f16 lifting
    (0.32, (-0.02, 0.28, 0.18), bd(135), ""),      # f19
    (0.37, (-0.02, 0.38, 0.12), bd(156), "out"),   # f22 wind-up: fists over the forehead, blade back over the head
    (0.43, (-0.02, 0.40, 0.10), bd(158), ""),      # f26 small hold at the top
    (0.45, (-0.02, 0.36, 0.22), bd(118), "in"),    # f27 the cut starts
    (0.467, (-0.02, 0.26, 0.33), bd(76), ""),      # f28 blade passes straight up
    (0.483, (-0.02, 0.08, 0.41), bd(34), ""),      # f29
    (0.50, (-0.02, -0.08, 0.45), bd(-9), ""),      # f30 strike: arms out, blade a little below level, at the target
    (0.57, (-0.02, -0.20, 0.38), bd(-27), "out"),  # f34 follow-through: tip drops below the hands
    (0.85, (-0.02, -0.20, 0.38), bd(-27), ""),     # f51 held finish (zanshin, the watchful pause)
]
rh, lh, bl = [], [], []
for t, p, b, e in K:
    d = unit(b)
    l = [round(p[i] - GAP*d[i], 3) for i in range(3)]
    tail = [e] if e else []
    rh.append([t, "chest", *p] + tail); lh.append([t, "chest", *l] + tail); bl.append([t, *d] + tail)
r = {
 "name": "C06_TwoHandCut", "length": 1.2, "loop": False, "hold_end": False,
 "interp": "cubic", "side": "right", "base": "stance_relaxed",
 "keys": {
  "Hips_pos": [[0.15, 0.0, -0.04, 0.0], [0.37, 0.0, -0.05, -0.08, "out"], [0.43, 0.0, -0.05, -0.08], [0.5, 0.0, -0.12, 0.18, "in"], [0.57, 0.0, -0.14, 0.2], [0.85, 0.0, -0.14, 0.2]],
  "Hips": [[0.15, 0.0, -10.0, 0.0], [0.37, -6.0, -12.0, 0.0], [0.43, -6.0, -12.0, 0.0], [0.5, 8.0, -6.0, 0.0], [0.57, 10.0, -4.0, 0.0], [0.85, 10.0, -4.0, 0.0]],
  "Spine": [[0.15, 0.0, 6.0, 0.0], [0.37, -10.0, 6.0, 0.0], [0.43, -12.0, 6.0, 0.0], [0.5, 10.0, 4.0, 0.0], [0.57, 14.0, 4.0, 0.0], [0.85, 14.0, 4.0, 0.0]],
  "Chest": [[0.37, -6.0, 0.0, 0.0], [0.43, -6.0, 0.0, 0.0], [0.5, 6.0, 0.0, 0.0], [0.57, 8.0, 0.0, 0.0], [0.85, 8.0, 0.0, 0.0]],
  "Head": [[0.15, 6.0, 4.0, 0.0], [0.37, 4.0, 4.0, 0.0], [0.5, -6.0, 2.0, 0.0], [0.85, -8.0, 2.0, 0.0]],
  "R_curl": [[0.1, 1.0], [0.85, 1.0]],
  "L_curl": [[0.1, 1.0], [0.85, 1.0]],
  "R_HandPos": rh, "L_HandPos": lh, "R_Blade": bl,
  "L_FootPos": [[0.15, 0.0, 0.0, -0.18], [0.85, 0.0, 0.0, -0.18]],
  "R_FootPos": [[0.15, 0.0, 0.0, 0.08], [0.43, 0.0, 0.0, 0.08], [0.47, 0.0, 0.06, 0.2, "out"], [0.5, 0.0, 0.0, 0.3, "in"], [0.85, 0.0, 0.0, 0.3]]
 }
}
json.dump(r, open(sys.argv[1], "w"), indent=1)
