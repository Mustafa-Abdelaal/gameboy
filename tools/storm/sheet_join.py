#!/usr/bin/env python3
"""~/.cache/compare-venv/bin/python -I (it needs Pillow) tools/storm/sheet_join.py <folder of sheet.py> <out.png> [rows per picture]: one row per clip, with its name."""
import os
import sys
from PIL import Image, ImageDraw
folder, out = sys.argv[1:3]
per = int(sys.argv[3]) if len(sys.argv) > 3 else 14
rows = [r.split("\t") for r in open(os.path.join(folder, "rows.tsv"), encoding="utf-8").read().splitlines()]
for page in range(0, len(rows), per):
    part = rows[page:page + per]
    sheet = Image.new("RGB", (8 * 180, len(part) * 194), "black")
    draw = ImageDraw.Draw(sheet)
    for y, row in enumerate(part):
        for k in range(8):
            sheet.paste(Image.open(os.path.join(folder, "%s-%d.png" % (row[0], k))).convert("RGB"), (k * 180, y * 194 + 14))
        draw.text((4, y * 194 + 1), "   ".join(row), fill="yellow")
    name = out.replace(".png", "_%d.png" % (page // per + 1))
    sheet.save(name)
    print(name)
