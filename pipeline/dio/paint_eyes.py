#!/usr/bin/env python3
"""Paints DIO's irises into his body pictures. Run again after a style step has rewritten his pictures.

    ~/.cache/compare-venv/bin/python -I pipeline/dio/paint_eyes.py

The game draws his iris from its own picture (t_3dio01_iris), which the downloads name but do not hold: his eyes come
out plain white. Both eyes read the same white disc of the body picture, so one painted iris there gives him two.
"""
import glob
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
FOLDER = os.path.join(HERE, '..', '..', 'assets', 'characters', 'dio')
U, V = 0.04175, 0.17407  # the front middle of the eyeball, in the picture (where the game centres the iris)
DROP = 0.0085  # the iris sits this much lower, or his heavy lids hide the pupil
RU, RV = 0.0108, 0.0215  # half the iris's width and height
RINGS = ((1.0, (80, 20, 8)), (0.82, (200, 70, 15)), (0.58, (240, 150, 30)), (0.3, (25, 6, 4)))  # size, colour
BIG = 4  # painted this many times larger, then shrunk, so the edges are smooth

# in toon/ only the _base picture: the small shading colour strips beside it share the name and must stay clean
for path in glob.glob(os.path.join(FOLDER, '*body01_d*.png')) + glob.glob(os.path.join(FOLDER, 'toon', '*body01_d*_base.png')):
    img = Image.open(path)
    mode = img.mode
    img = img.convert('RGBA')
    w, h = img.size
    cx, cy, rx, ry = U * w, (V + DROP) * h, RU * w, RV * h
    white = img.getpixel((int(cx + rx * 1.8), int(V * h)))[:3]  # this copy's shade of the eye white
    # wiped first, so a run with new numbers leaves nothing of the last one
    ImageDraw.Draw(img).ellipse((cx - rx * 1.7, V * h - ry * 1.8, cx + rx * 1.7, V * h + ry * 1.8), fill=white + (255,))
    box = (int(cx - rx) - 1, int(cy - ry) - 1, int(cx + rx) + 2, int(cy + ry) + 2)
    size = (box[2] - box[0], box[3] - box[1])
    layer = Image.new('RGBA', (size[0] * BIG, size[1] * BIG))
    draw = ImageDraw.Draw(layer)
    mx, my = (cx - box[0]) * BIG, (cy - box[1]) * BIG

    def oval(x, y, sx, sy, colour):
        draw.ellipse((x - sx, y - sy, x + sx, y + sy), fill=colour + (255,))

    for part, colour in RINGS:
        oval(mx, my, rx * BIG * part, ry * BIG * part, tuple(c * s // 255 for c, s in zip(colour, white)))
    oval(mx + rx * BIG * 0.3, my - ry * BIG * 0.35, rx * BIG * 0.18, ry * BIG * 0.16, white)
    img.alpha_composite(layer.resize(size, Image.LANCZOS), box[:2])
    img.convert(mode).save(path)
    print('IRIS', os.path.basename(path), w, h, 'white', white)
