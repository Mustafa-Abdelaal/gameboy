#!/usr/bin/env python3
"""F02: what changes across each cut, and per-shot speed shape, for the baked Star Rail ultimate cameras.

    python3 -I cuts.py track.tres [...]

Reads the .tres text only. Prints, per cut: the side of the hero-to-enemy line (x sign; the line is the
model's Z axis, enemies are in front at +Z), the change of view direction, of field of view and of
distance to the hero's chest (0, 1.2, 0). Per shot: how much of its travel happens in its first quarter,
whether it ends nearly still, frames with a view turn above 6 degrees, and the zoom speed.
"""
import math, re, sys
sys.path.insert(0, __import__("os").path.dirname(__file__))
from shots import arr, vec3, sub, length, angle

CHEST = (0.0, 1.2, 0.0)
for path in sys.argv[1:]:
    t = open(path).read()
    name = re.search(r'^id = &"(.*)"$', t, re.M).group(1)
    pos = vec3(arr(t, "positions")); look = vec3(arr(t, "looks")); fov = arr(t, "fovs"); roll = arr(t, "rolls")
    body = vec3(arr(t, "body_offsets"))
    cuts = [int(v) for v in arr(t, "cuts")]
    n = len(pos)
    print("==", name, "body offset max %.2f m" % max([length(b) for b in body] or [0]))
    for c in cuts:
        a, b = c - 1, c
        side = lambda p: "on line" if abs(p[0]) < 0.15 * max(abs(p[2]), 0.3) else ("x+" if p[0] > 0 else "x-")
        d0, d1 = length(sub(pos[a], CHEST)), length(sub(pos[b], CHEST))
        print("  cut at f%d (%.2f s): side %s -> %s, view turns %d deg, fov %.1f -> %.1f (x%.2f), dist %.1f -> %.1f m, pos jump %.1f m, roll %.1f -> %.1f"
              % (c, c / 60, side(pos[a]), side(pos[b]), angle(look[a], look[b]), fov[a], fov[b], fov[b] / fov[a], d0, d1, length(sub(pos[b], pos[a])), roll[a], roll[b]))
    edges = [0] + cuts + [n]
    for s in range(len(edges) - 1):
        a, b = edges[s], edges[s + 1]
        steps = [length(sub(pos[i + 1], pos[i])) for i in range(a, b - 1)]
        tot = sum(steps) or 1e-9
        q = max(1, len(steps) // 4)
        first_q = sum(steps[:q]) / tot
        last_q = sum(steps[-q:]) / tot
        tail = steps[-10:]
        still_end = max(tail) * 60 < 0.3 if tail else True
        spikes = [(i, round(angle(look[i], look[i + 1]), 1)) for i in range(a, b - 1) if angle(look[i], look[i + 1]) > 6]
        zoom = [abs(fov[i + 1] - fov[i]) for i in range(a, b - 1)]
        zf = [i for i in range(a, b - 1) if abs(fov[i + 1] - fov[i]) > 0.05]
        zr = (min(zf) - a, max(zf) - a) if zf else None
        print("  shot %d f%d-%d: travel %.2f m, first quarter %.0f%%, last quarter %.0f%%, ends still %s, zoom peak %.2f deg/f over frames %s, turn spikes>6 %s"
              % (s + 1, a, b - 1, tot, 100 * first_q, 100 * last_q, still_end, max(zoom or [0]), zr, spikes[:6]))
