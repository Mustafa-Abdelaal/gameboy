#!/usr/bin/env python3
"""F02 test T3: can a two-key CameraMove leg (start key, end key, one of our eases) copy a Star Rail shot?

    python3 -I ease_fit.py track.tres [...]

For every shot with real travel (over 0.3 m) it samples the camera's distance-along-the-way (0..1) per
frame and compares it with each ease in game/content_types/camera_shot.gd, plus CUBIC_IN and QUAD_IN that
the game lacks. Prints the best ease and its worst error (share of the whole travel). Reads .tres text only.
"""
import math, re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shots import arr, vec3, sub, length

S = 5.8
EASES = {
    "LINEAR": lambda t: t,
    "QUAD_IN_OUT": lambda t: 2 * t * t if t < .5 else 1 - (-2 * t + 2) ** 2 / 2,
    "CUBIC_OUT": lambda t: 1 - (1 - t) ** 3,
    "EXPO_OUT": lambda t: 1 if t >= 1 else 1 - 2 ** (-10 * t),
    "SINE_IN_OUT": lambda t: -(math.cos(math.pi * t) - 1) / 2,
    "SPRING": lambda t: (1 - (1 + S * t) * math.exp(-S * t)) / (1 - (1 + S) * math.exp(-S)),
    "QUAD_IN (missing)": lambda t: t * t,
    "CUBIC_IN (missing)": lambda t: t ** 3,
}
for path in sys.argv[1:]:
    t = open(path).read()
    name = re.search(r'^id = &"(.*)"$', t, re.M).group(1)
    pos = vec3(arr(t, "positions")); cuts = [int(v) for v in arr(t, "cuts")]
    edges = [0] + cuts + [len(pos)]
    for s in range(len(edges) - 1):
        a, b = edges[s], edges[s + 1]
        steps = [length(sub(pos[i + 1], pos[i])) for i in range(a, b - 1)]
        tot = sum(steps)
        if tot < 0.3:
            continue
        prog = [0.0]
        for x in steps:
            prog.append(prog[-1] + x / tot)
        n = len(prog) - 1
        res = []
        for k, f in EASES.items():
            err = max(abs(prog[i] - f(i / n)) for i in range(n + 1))
            res.append((err, k))
        res.sort()
        print("%s shot %d (f%d-%d, %.1f m): best %s (worst miss %.0f%% of the travel), next %s %.0f%%, linear %.0f%%"
              % (name, s + 1, a, b - 1, tot, res[0][1], 100 * res[0][0], res[1][1], 100 * res[1][0], 100 * dict((k, e) for e, k in res)["LINEAR"]))
