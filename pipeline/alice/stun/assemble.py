"""Turns film.gd's frames into an mp4 and a strip of stills, and prints the biggest jumps in track.csv.
uv run --quiet --no-project --with av --with pillow python pipeline/alice/stun/assemble.py <frames> <out name without ending>"""
import math
import sys

import av
from PIL import Image, ImageDraw

frames, out = sys.argv[1], sys.argv[2]
rows = [line.strip().split(",") for line in open(f"{frames}/track.csv")]

with av.open(out + ".mp4", "w") as film:
    stream = film.add_stream("libx264", rate=30)
    stream.width, stream.height, stream.pix_fmt = 1280, 720, "yuv420p"
    stream.options = {"crf": "22"}
    for row in rows:
        picture = Image.open(f"{frames}/f{int(row[1]):04d}.jpg").resize((1280, 720))
        film.mux(stream.encode(av.VideoFrame.from_image(picture)))
    film.mux(stream.encode())

# one strip row per view: frames counted from the start of each pass (idle 30, stun 135, recover 105)
MOMENTS = [(15, "idle"), (38, "start"), (48, "start"), (63, "start"), (100, "loop"), (140, "loop"),
           (172, "recover"), (184, "recover"), (200, "recover"), (262, "idle again")]
cells = []
for name in ("three", "side"):
    part = [r for r in rows if r[0] == name]
    line = Image.new("RGB", (400 * len(MOMENTS), 600))
    for i, (at, label) in enumerate(MOMENTS):
        picture = Image.open(f"{frames}/f{int(part[at][1]):04d}.jpg")
        w, h = picture.size
        cell = picture.crop((int(w / 2 - h / 3), 0, int(w / 2 + h / 3), h)).resize((400, 600))
        ImageDraw.Draw(cell).text((8, 8), f"{name} {at / 30:.2f}s {label}", fill=(255, 255, 0))
        line.paste(cell, (400 * i, 0))
    cells.append(line)
strip = Image.new("RGB", (cells[0].width, 1200))
for i, line in enumerate(cells):
    strip.paste(line, (0, 600 * i))
strip.save(out + "_strip.png")

part = [r for r in rows if r[0] == "three"]
for b, bone in enumerate(("Hips", "Head", "LeftFoot", "RightFoot")):
    at = [[float(v) for v in r[4 + b].split(";")] for r in part]
    steps = sorted(((math.dist(at[i], at[i - 1]), i, part[i][2], part[i][3]) for i in range(1, len(at))), reverse=True)
    travel = max(math.dist(at[0], p) for p in at)
    print(bone, "lowest y %.2f, furthest from the idle spot %.2f m, biggest one-frame steps:" % (min(p[1] for p in at), travel),
          ["%.3f@%d %s %s" % s for s in steps[:3]])
