#!/usr/bin/env python3
"""Pictures out of a film of a move (tools/move_video.sh), to see her mouth while she speaks. A film mixes the sound picture by
picture, so the mouth is where the player sees it; the still-picture tools draw slower than the sound plays and miss it.
  tools/move_video.sh <film.avi> alice heavy 1 14
  mouth_film.py <film.avi> <out.png> --at 300,306,312 [--crop 0.3,0.1,0.7,0.9] [--cols 6] [--cellw 320]
Without --at it prints how many pictures the film has and saves 24 over its whole length."""
import argparse
import io
import re

from PIL import Image, ImageDraw


def pictures(path):
    """Godot's film is a row of JPEG pictures, each in a chunk named 00dc (or 00db)."""
    data = open(path, "rb").read()
    out = []
    for m in re.finditer(b"00d[bc]", data):
        size = int.from_bytes(data[m.end():m.end() + 4], "little")
        body = data[m.end() + 4:m.end() + 4 + size]
        if body[:2] == b"\xff\xd8":
            out.append(body)
    return out


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("film")
p.add_argument("out")
p.add_argument("--at")
p.add_argument("--crop", default="0,0,1,1")
p.add_argument("--cols", type=int, default=6)
p.add_argument("--cellw", type=int, default=320)
a = p.parse_args()
film = pictures(a.film)
at = [int(x) for x in a.at.split(",")] if a.at else [int(i * (len(film) - 1) / 23) for i in range(24)]
crop = [float(x) for x in a.crop.split(",")]
cells = []
for i in at:
    im = Image.open(io.BytesIO(film[i])).convert("RGB")
    im = im.crop((int(crop[0] * im.width), int(crop[1] * im.height), int(crop[2] * im.width), int(crop[3] * im.height)))
    im = im.resize((a.cellw, round(im.height * a.cellw / im.width)), Image.LANCZOS)
    ImageDraw.Draw(im).text((6, 4), "%d  %.2f s" % (i, i / 30), fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
    cells.append(im)
w, h = cells[0].size
sheet = Image.new("RGB", (a.cols * w, -(-len(cells) // a.cols) * h))
for k, im in enumerate(cells):
    sheet.paste(im, (k % a.cols * w, k // a.cols * h))
sheet.save(a.out)
print("SAVED %s, %d of %d pictures (30 a second)" % (a.out, len(cells), len(film)))
