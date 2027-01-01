#!/usr/bin/env python3
"""Lays Josuke's own iris picture on his eyes. Run again after a build's style step has rewritten his pictures.

    ~/.cache/compare-venv/bin/python -I pipeline/josuke/iris.py

The game draws an eye as a white disc with the iris picture on it, placed by the disc's second UV map (the table that
says which spot of a picture goes on which corner of the model). Our model keeps one map, so his eyes came out plain
white. This paints the iris into the white disc of the body pictures. Both eyes read that same disc, so one painting
gives him two. source/eye_iris.png and source/eye_uv.json come from iris_read.py.
"""
import glob
import json
import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, '..', '..', 'assets', 'characters', 'josuke')
BIG = 4  # painted this many times larger, then shrunk, so the edges are smooth

iris = Image.open(os.path.join(HERE, 'source', 'eye_iris.png')).convert('RGBA')
with open(os.path.join(HERE, 'source', 'eye_uv.json')) as f:
    triangles = json.load(f)  # triangle, corner, (u, v, iris u, iris v); v counts from the bottom

for path in glob.glob(os.path.join(FOLDER, '*body01_d*.png')) + glob.glob(os.path.join(FOLDER, 'toon', '*body01_d*_base.png')):
    img = Image.open(path)
    mode = img.mode
    img = img.convert('RGBA')
    w, h = img.size
    xs = [c[0] * w for t in triangles for c in t]
    ys = [(1 - c[1]) * h for t in triangles for c in t]
    left, top, right, bottom = int(min(xs)), int(min(ys)), int(max(xs)) + 1, int(max(ys)) + 1
    size = (right - left, bottom - top)
    # this copy's shade of the eye white (the shadow copies are darker): the iris is shaded by the same amount
    shade = max((img.getpixel((x, y)) for x in range(left, right) for y in range(top, bottom)), key=lambda p: sum(p[:3]))
    layer = Image.new('RGBA', (size[0] * BIG, size[1] * BIG))
    for t in triangles:
        (ax, ay), (bx, by), (cx, cy) = [((c[0] * w - left) * BIG, ((1 - c[1]) * h - top) * BIG) for c in t]
        area = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(area) < 1e-6:
            continue
        for y in range(int(min(ay, by, cy)), int(max(ay, by, cy)) + 1):
            for x in range(int(min(ax, bx, cx)), int(max(ax, bx, cx)) + 1):
                a = ((by - cy) * (x + 0.5 - cx) + (cx - bx) * (y + 0.5 - cy)) / area
                b = ((cy - ay) * (x + 0.5 - cx) + (ax - cx) * (y + 0.5 - cy)) / area
                weights = (a, b, 1 - a - b)
                if min(weights) < -1e-6 or x >= layer.width or y >= layer.height:
                    continue
                u = sum(k * c[2] for k, c in zip(weights, t))
                v = sum(k * c[3] for k, c in zip(weights, t))
                colour = iris.getpixel((int(u % 1.0 * iris.width) % iris.width, int((1 - v) % 1.0 * iris.height) % iris.height))
                layer.putpixel((x, y), tuple(c * s // 255 for c, s in zip(colour[:3], shade[:3])) + (colour[3],))
    img.alpha_composite(layer.resize(size, Image.LANCZOS), (left, top))
    img.convert(mode).save(path)
    print('IRIS', os.path.basename(path), w, h)
