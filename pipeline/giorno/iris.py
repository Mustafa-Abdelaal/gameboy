#!/usr/bin/env python3
"""Paints Giorno's irises into his pictures. Run after build.sh's style step (build.sh does).

    ~/.cache/compare-venv/bin/python -I pipeline/giorno/iris.py

The game draws his iris from its own picture (t_5grn01_iris), which the download does not hold: his eyes come out
plain white. Both eyes read the same white disc of the body picture, so one painted iris there gives him two.
"""
import glob
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, '..', '..', 'assets', 'characters', 'giorno')
U, V = 0.0270, 0.5156  # the middle of the eye, in the picture
RU, RV = 0.0072, 0.0175  # half the iris's width and height
RINGS = ((1.0, (20, 45, 55)), (0.82, (55, 140, 130)), (0.45, (12, 22, 30)))  # size, colour

# in toon/ only the _base picture: the small shading colour strips beside it share the name and must stay clean
for path in glob.glob(os.path.join(FOLDER, '*body01_d*.png')) + glob.glob(os.path.join(FOLDER, 'toon', '*body01_d*_base.png')):
    img = Image.open(path)
    mode = img.mode
    img = img.convert('RGBA')
    w, h = img.size
    cx, cy, rx, ry = U * w, V * h, RU * w, RV * h
    white = img.getpixel((int(cx), int(cy + ry * 1.5)))[:3]  # this copy's shade of the eye white
    big = 4
    box = (int(cx - rx) - 1, int(cy - ry) - 1, int(cx + rx) + 2, int(cy + ry) + 2)
    size = (box[2] - box[0], box[3] - box[1])
    layer = Image.new('RGBA', (size[0] * big, size[1] * big))
    draw = ImageDraw.Draw(layer)
    mx, my = (cx - box[0]) * big, (cy - box[1]) * big

    def oval(x, y, sx, sy, colour):
        draw.ellipse((x - sx, y - sy, x + sx, y + sy), fill=colour + (255,))

    for part, colour in RINGS:
        oval(mx, my, rx * big * part, ry * big * part, tuple(c * s // 255 for c, s in zip(colour, white)))
    oval(mx + rx * big * 0.3, my - ry * big * 0.35, rx * big * 0.2, ry * big * 0.18, white)
    img.alpha_composite(layer.resize(size, Image.LANCZOS), box[:2])
    img.convert(mode).save(path)
    print('IRIS', os.path.basename(path), w, h)
