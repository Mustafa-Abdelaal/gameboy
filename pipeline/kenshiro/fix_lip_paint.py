"""Takes the "moustache" out of Kenshiro's drawn face colours.

The original face picture has a wide soft shadow painted across the mouth. The drawing-style step hardens it into a
thick black band that covers the visible upper lip, so an opening mouth lifts a black bar up under the nose. This
repaints that band as lips, with a dark line where the two lips really meet (every still of the game has it), and deepens
the shadow under the lower lip. The untouched original (kenshiro_mc_cm_ken_face_diout.png) stays as it is.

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
LIP_TOP = ([0, 20, 40, 66], [600, 601, 608, 621])  # the upper edge of the upper lip, same way
UPPER, LOWER, LINE = np.array([168, 106, 90.0]), np.array([212, 160, 144.0]), np.array([46, 20, 15.0])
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
    # the visible upper lip is a shade darker than the skin around it
    top = np.interp(away, *LIP_TOP)
    tint = np.clip((v - top) / 4, 0, 1) * (v < seam) * (away < CORNER) * 0.6
    px[..., :3] += tint[..., None] * (UPPER - px[..., :3])
    # the dark line of the shut mouth. The lips fold inwards where they meet, so the line has to reach out of that fold
    # on both sides or nobody sees it; it gets thinner towards the corners
    above = np.interp(away, [0, 40, 60, CORNER + 3], [5.2, 5.0, 3.4, 1.0])
    below = np.interp(away, [0, 40, 60, CORNER + 3], [9.4, 8.6, 4.6, 1.2])
    edge = np.where(v < seam, (seam - v) / above, (v - seam) / below)
    line = np.clip((1.25 - edge) / 0.5, 0, 1) * np.interp(away, [0, CORNER, CORNER + 4], [1, 1, 0])
    px[..., :3] += line[..., None] * (LINE - px[..., :3])
    # the shadow under the lower lip: deeper, as in the game
    shade = (away < 62) & (v >= 636) & (v < 668)
    px[..., :3] *= 1 - (np.clip((190 - light) / 60, 0, 1) * shade * 0.35)[..., None]
    Image.fromarray(np.clip(px + 0.5, 0, 255).astype("uint8"), img.mode).save(PICTURE)
    print("lips repainted:", PICTURE)


main()
