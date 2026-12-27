"""Takes the "moustache" out of Kenshiro's drawn face colours.

The original face picture has a wide soft shadow painted across the mouth. The drawing-style step hardens it into a
thick black band that covers the visible upper lip, so an opening mouth lifts a black bar up under the nose. This
repaints that band as lips, with a thin dark line where the two lips really meet, and lightens the shadow under the
lower lip. The untouched original (kenshiro_mc_cm_ken_face_diout.png) stays as it is.

Run after every `tools/pipeline.sh style kenshiro` or `character` (they write the picture new), then import:
  uv run --no-project --with numpy,pillow python -s pipeline/kenshiro/fix_lip_paint.py
"""
import pathlib

import numpy as np
from PIL import Image

PICTURE = pathlib.Path(__file__).resolve().parents[2] / "assets/characters/kenshiro/toon/mc_cm_ken_face_diout_base.png"
MIDDLE = 512  # the column of the middle of the mouth
# where the lips meet, measured on the model: columns from the middle, picture row
SEAM = ([0, 34, 40, 48, 55, 66, 76], [615.5, 615.5, 616, 617.5, 621, 623, 625])
UPPER, LOWER, LINE = np.array([205, 148, 132.0]), np.array([214, 164, 149.0]), np.array([62, 28, 20.0])
CHIN_SHADE = np.array([206, 158, 142.0])
CORNER = 66


def main() -> None:
    img = Image.open(PICTURE)
    px = np.asarray(img).astype(float).copy()
    v, u = np.mgrid[0:px.shape[0], 0:px.shape[1]]
    away = np.abs(u - MIDDLE)
    seam = np.interp(away, *SEAM)
    light = px[..., :3] @ [0.3, 0.59, 0.11]
    band = (away < CORNER) & (v > 602) & (v < 636)
    if not (band & (light < 90)).sum() > 1000:
        raise SystemExit("the black band is not there: already repainted?")
    # the band becomes lip colour
    amount = np.clip((178 - light) / 40, 0, 1) * band
    lips = np.where((v < seam)[..., None], UPPER, LOWER)
    px[..., :3] += amount[..., None] * (lips - px[..., :3])
    # a thin line where the lips meet, thinner towards the corners
    width = np.interp(away, [0, 40, 60, CORNER], [1.7, 1.6, 1.2, 0.8])
    line = np.exp(-(((v - seam) / width) ** 2)) * np.interp(away, [0, 58, CORNER], [1, 0.9, 0])
    px[..., :3] += line[..., None] * (LINE - px[..., :3])
    # the shadow under the lower lip: softer
    shade = (away < 62) & (v >= 636) & (v < 668)
    amount = np.clip((190 - light) / 60, 0, 1) * shade * 0.6
    px[..., :3] += amount[..., None] * (CHIN_SHADE - px[..., :3])
    Image.fromarray(np.clip(px + 0.5, 0, 255).astype("uint8"), img.mode).save(PICTURE)
    print("lips repainted:", PICTURE)


main()
