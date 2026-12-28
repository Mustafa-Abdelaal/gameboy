#!/usr/bin/env python3
"""Makes Shirou's plain metal pipe: a hollow tube with a screwed sleeve at the far end, and its worn grey picture.

Same placing as pack_weapon.py: grip at (0, 0, 0), far end up (+Y). Run from the repo root:
    uv run --with numpy --with pillow python tools/pipeline/make_pipe.py assets/weapons/shirou_pipe
Writes <folder>/shirou_pipe.glb and shirou_pipe_color.png.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack_weapon import write_glb  # noqa: E402

LOW, HIGH = -0.14, 0.76            # metres from the grip to both ends: 0.9 m long
OUTER, INNER, SLEEVE = 0.0165, 0.0135, 0.0205
SLEEVE_LOW, SLEEVE_HIGH = 0.685, 0.735
SIDES = 20
# The outline that is turned round the axis: (radius, height); a doubled point makes a hard edge.
OUTLINE = [(INNER, LOW + 0.12), (INNER, LOW), (OUTER - 0.001, LOW), (OUTER, LOW + 0.001), (OUTER, SLEEVE_LOW), (SLEEVE - 0.0015, SLEEVE_LOW),
           (SLEEVE, SLEEVE_LOW + 0.0015), (SLEEVE, SLEEVE_HIGH - 0.0015), (SLEEVE - 0.0015, SLEEVE_HIGH), (OUTER, SLEEVE_HIGH),
           (OUTER, HIGH - 0.001), (OUTER - 0.001, HIGH), (INNER, HIGH), (INNER, HIGH - 0.12)]


def tube():
    points, normals, uvs, faces = [], [], [], []
    for (r0, y0), (r1, y1) in zip(OUTLINE, OUTLINE[1:]):
        out = np.array([y1 - y0, r0 - r1]) / math.hypot(r1 - r0, y1 - y0)   # radial, up
        start = len(points)
        for i in range(SIDES + 1):
            turn = math.tau * i / SIDES
            for r, y in ((r0, y0), (r1, y1)):
                points.append((r * math.cos(turn), y, r * math.sin(turn)))
                normals.append((out[0] * math.cos(turn), out[1], out[0] * math.sin(turn)))
                uvs.append((i / SIDES, 1.0 - (y - LOW) / (HIGH - LOW)))
        for i in range(SIDES):
            a = start + i * 2
            faces += [(a, a + 1, a + 2), (a + 2, a + 1, a + 3)]
    return points, normals, uvs, faces


def paint(path):
    """Grey steel: long streaks, a few scratches, darker toward the sleeve and both ends."""
    rng = np.random.default_rng(7)
    wide, high = 256, 1024
    grey = np.full((high, wide), 150.0)
    streaks = Image.fromarray(rng.integers(0, 255, (high, wide), dtype=np.uint8)).resize((wide, high // 24)).resize((wide, high), Image.BICUBIC)
    grey += (np.asarray(streaks, float) - 127) * 0.10
    blots = Image.fromarray(rng.integers(0, 255, (20, 6), dtype=np.uint8)).resize((wide, high), Image.BICUBIC)
    grey += (np.asarray(blots, float) - 127) * 0.12
    for _ in range(26):
        y, x, n = rng.integers(0, high - 60), rng.integers(0, wide - 30), rng.integers(8, 28)
        for k in range(n):
            grey[y + k * 2, x + k] += 38
    heights = HIGH - (np.arange(high) + 0.5) / high * (HIGH - LOW)
    for edge, reach in ((SLEEVE_LOW, 0.012), (SLEEVE_HIGH, 0.008), (LOW, 0.02), (HIGH, 0.015)):
        grey -= (45 * np.clip(1 - np.abs(heights - edge) / reach, 0, 1))[:, None]
    tint = np.array([0.96, 1.0, 1.05])
    Image.fromarray(np.clip(grey[..., None] * tint, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)).save(path, optimize=True)


def main(args):
    if len(args) != 1:
        sys.exit(__doc__)
    os.makedirs(args[0], exist_ok=True)
    points, normals, uvs, faces = tube()
    write_glb(os.path.join(args[0], "shirou_pipe.glb"), "shirou_pipe", [
        ("VEC3", np.array(points, "<f4"), 34962), ("VEC3", np.array(normals, "<f4"), 34962), ("VEC2", np.array(uvs, "<f4"), 34962),
        ("SCALAR", np.array(faces, "<u2").ravel(), 34963)], "shirou_pipe_color.png")
    paint(os.path.join(args[0], "shirou_pipe_color.png"))
    print("shirou_pipe: %d triangles, %.2f m" % (len(faces), HIGH - LOW))


if __name__ == "__main__":
    main(sys.argv[1:])
