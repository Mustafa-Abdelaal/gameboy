# ~/.cache/compare-venv/bin/python pipeline/joseph/paint_eyes.py   (needs Pillow)
# The pack has no iris picture: the game draws it with a shader of its own, so the eyes come out blank white. This
# paints one where both eyeballs read the colour picture, into a white picture of their own, and points the two eye
# surfaces of the toon look at it. Run again after the style step.
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EYES = 'assets/characters/joseph/toon/eyes.png'
PRESET = os.path.join(ROOT, 'content/presentation/toon/joseph_toon.tres')
SIZE = (2048, 1024)
# the part of the picture the eyeballs read (their UVs), and how large the iris is in it
U, V = (0.135, 0.179), (0.453, 0.540)
IRIS = [(0.27, (20, 40, 40)), (0.21, (70, 140, 125)), (0.10, (12, 16, 20))]

image = Image.new('RGB', SIZE, (239, 239, 239))
draw = ImageDraw.Draw(image)
x, y = (U[0] + U[1]) / 2 * SIZE[0], (V[0] + V[1]) / 2 * SIZE[1]
for share, colour in IRIS:
    rx, ry = share * (U[1] - U[0]) * SIZE[0], share * (V[1] - V[0]) * SIZE[1]
    draw.ellipse((x - rx, y - ry, x + rx, y + ry), fill=colour)
image.save(os.path.join(ROOT, EYES))

text = open(PRESET).read()
if EYES not in text:
    text = text.replace('\n\n[sub_resource', '\n[ext_resource type="Texture2D" path="res://%s" id="t_eyes"]\n\n[sub_resource' % EYES, 1)
blocks = text.split('[sub_resource')
blocks = [b.replace('base = ExtResource("t0")', 'base = ExtResource("t_eyes")') if 'mesh_name = "eye_' in b else b
          for b in blocks]
open(PRESET, 'w').write('[sub_resource'.join(blocks))
