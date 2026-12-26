#!/usr/bin/env python3
"""Builds swords from flat pictures: the picture is turned upright and becomes the texture, the outline below becomes the shape.

For a weapon that is only there as a picture. The blade gets a ridge, the guard is a bent plate, the grip is round; both sides
show the same picture. Same placing as pack_weapon.py: grip at (0, 0, 0), tip up (+Y), edges to +Z and -Z.

Run (from the repo root; needs numpy and pillow):
    uv run --offline --with numpy --with pillow python tools/pipeline/picture_sword.py <picture folder> <weapons folder> [name ...]
Writes <weapons folder>/<name>/<name>.glb and <name>_color.png. A new sword needs its row in SWORDS: `tip` and `end` = where the
point and the pommel are in the picture; the outlines are pixels of the upright picture (400 wide, 1060 high, point at (200, 30)).
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack_weapon import write_glb  # noqa: E402

WIDE, HIGH, MARGIN, LONG = 400, 1060, 30, 1000
BLADE_THICK, GUARD_THICK = 0.011, 0.015    # metres from the middle to the face
# name: (start of the picture's file name, point, pommel, metres long, blade [(y, left, right)], guard [(x, top, bottom)], grip [(y, left, right)])
SWORDS = {
    "caliburn": ("66", (361, 102), (1681, 1090), 1.1,
                 [(30, 200, 200), (42, 191, 208), (60, 184, 212), (80, 182, 214), (300, 180, 216), (550, 176, 220), (660, 175, 223), (730, 172, 226), (765, 166, 234), (800, 160, 240)],
                 [(77, 780, 797), (90, 768, 804), (120, 780, 815), (165, 793, 825), (200, 795, 828), (235, 793, 825), (280, 780, 812), (311, 768, 799), (322, 780, 793)],
                 [(800, 184, 216), (826, 183, 219), (870, 182, 218), (990, 186, 213), (1005, 183, 217), (1018, 181, 217), (1030, 190, 209)]),
    "gram": ("67", (396, 125), (1649, 1072), 1.15,
             [(30, 200, 200), (45, 190, 208), (70, 185, 212), (120, 185, 213), (350, 184, 216), (600, 182, 218), (740, 180, 221), (810, 180, 221)],
             [(84, 798, 803), (99, 773, 810), (140, 790, 823), (180, 801, 829), (200, 803, 830), (220, 801, 829), (260, 790, 822), (303, 773, 809), (318, 797, 802)],
             [(815, 186, 216), (850, 186, 216), (980, 188, 214), (992, 184, 220), (1005, 185, 220), (1027, 192, 208)]),
    "excalibur": ("63", (382, 120), (1670, 1102), 1.15,
                  [(30, 200, 200), (50, 190, 210), (80, 181, 219), (110, 177, 223), (400, 175, 227), (700, 172, 234), (810, 171, 235)],
                  [(92, 799, 802), (108, 768, 809), (150, 786, 824), (175, 795, 829), (204, 797, 831), (235, 795, 829), (265, 786, 824), (302, 767, 810), (316, 800, 803)],
                  [(826, 190, 218), (843, 187, 221), (846, 190, 220), (930, 193, 216), (1010, 191, 218), (1026, 191, 218)]),
}


def upright(path, tip, end):
    """The picture turned so that the sword stands, LONG pixels from point to pommel."""
    size = math.dist(tip, end)
    scale = size / LONG
    down = ((end[0] - tip[0]) / size, (end[1] - tip[1]) / size)
    right = (down[1], -down[0])
    a, b, d, e = right[0] * scale, down[0] * scale, right[1] * scale, down[1] * scale
    return Image.open(path).convert("RGB").transform(
        (WIDE, HIGH), Image.AFFINE, (a, b, tip[0] - a * WIDE / 2 - b * MARGIN, d, e, tip[1] - d * WIDE / 2 - e * MARGIN), Image.BICUBIC)


class Shape:
    """Flat faces; a corner is (x of the picture, y of the picture, metres out of the picture)."""

    def __init__(self):
        self.corners, self.normals, self.uvs, self.done = [], [], [], 0

    def face(self, points, place):
        spots = [place(*p) for p in points]
        for k in range(1, len(points) - 1):
            three = [0, k, k + 1]
            normal = np.cross(spots[k] - spots[0], spots[k + 1] - spots[0])
            size = np.linalg.norm(normal)
            if size < 1e-10:
                continue
            for i in three:
                self.corners.append(spots[i])
                self.normals.append(normal / size)
                self.uvs.append((points[i][0] / WIDE, points[i][1] / HIGH))

    def look_out(self):
        """The faces added since the last call are one part: all of them turned over when they look inwards."""
        if volume(np.array(self.corners[self.done:])) < 0:
            for i in range(self.done, len(self.corners), 3):
                for part in (self.corners, self.uvs):
                    part[i + 1], part[i + 2] = part[i + 2], part[i + 1]
            self.normals[self.done:] = [-n for n in self.normals[self.done:]]
        self.done = len(self.corners)


def rounded(rows, sides, depth):
    """Rings around the rows (y, left, right), one corner each `sides`."""
    out = []
    for y, left, right in rows:
        middle, half = (left + right) / 2, (right - left) / 2
        out.append([(middle + half * math.cos(math.tau * k / sides), y, depth(half) * math.sin(math.tau * k / sides)) for k in range(sides)])
    return out


def build(name, row, picture):
    _, _, _, metres, blade, guard, grip = row
    unit = metres / LONG
    grip_y = (grip[0][0] + grip[-1][0]) / 2

    def place(x, y, out):
        return np.array([out, (grip_y - y) * unit, (x - WIDE / 2) * unit])

    shape = Shape()

    def skin(rings, close):
        for one, two in zip(rings, rings[1:]):
            count = len(one)
            for k in range(count):
                shape.face([one[k], one[(k + 1) % count], two[(k + 1) % count], two[k]], place)
        if close:
            shape.face(rings[0][::-1], place)
            shape.face(rings[-1], place)
        shape.look_out()

    skin([[(right, y, 0.0), ((left + right) / 2, y, BLADE_THICK if y > MARGIN else 0.0), (left, y, 0.0), ((left + right) / 2, y, -BLADE_THICK if y > MARGIN else 0.0)]
          for y, left, right in blade], False)
    skin([[(x, bottom, GUARD_THICK), (x, top, GUARD_THICK), (x, top, -GUARD_THICK), (x, bottom, -GUARD_THICK)] for x, top, bottom in guard], True)
    skin(rounded(grip, 8, lambda half: half * unit * 0.9), True)
    corners, normals = np.array(shape.corners), np.array(shape.normals)
    folder = os.path.join(picture, name)
    os.makedirs(folder, exist_ok=True)
    write_glb(os.path.join(folder, name + ".glb"), name, [
        ("VEC3", corners.astype("<f4"), 34962), ("VEC3", normals.astype("<f4"), 34962), ("VEC2", np.array(shape.uvs).astype("<f4"), 34962),
        ("SCALAR", np.arange(len(corners)).astype("<u2"), 34963)], name + "_color.png")
    print("PICTURE_SWORD %s: %d triangles, %s m, point at %.3f" % (
        name, len(corners) // 3, (corners.max(0) - corners.min(0)).round(3).tolist(), corners[:, 1].max()))


def volume(corners):
    a, b, c = corners[0::3], corners[1::3], corners[2::3]
    return float((a * np.cross(b, c)).sum() / 6)


def main(args):
    if len(args) < 2:
        sys.exit(__doc__)
    for name in args[2:] or SWORDS:
        start, tip, end = SWORDS[name][:3]
        found = [f for f in sorted(os.listdir(args[0])) if f.startswith(start) and f.endswith(".png")]
        if not found:
            sys.exit("ERROR: no picture %s*.png in %s" % (start, args[0]))
        os.makedirs(os.path.join(args[1], name), exist_ok=True)
        upright(os.path.join(args[0], found[0]), tip, end).save(os.path.join(args[1], name, name + "_color.png"))
        build(name, SWORDS[name], args[1])


if __name__ == "__main__":
    main(sys.argv[1:])
