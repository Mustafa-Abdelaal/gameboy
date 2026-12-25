#!/usr/bin/env python3
"""The splash cards of Phainon and Gilgamesh: their painted emblems, on top of paint.py's brushes and layout.
Usage: paint_gold.py <phainon|gilgamesh> <render.png> <out.png>
The render comes from tools/anim/render_splash.sh with tools/splash/<hero>.json."""
import math

from PIL import Image, ImageDraw, ImageFilter

import paint
from paint import SS, brush_blob, gradient, inside, layer, line, poly, pt, rgba, ribbon, ribbon_shape, ring, star, turn


def glow_spot(box, colour, blur):
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt(box[0]), pt(box[1])], fill=colour)
    return soft.filter(ImageFilter.GaussianBlur(blur * SS))


def rays(img, at, count, length, width, colour):
    for i in range(count):
        a = i / count * math.tau + 0.13
        poly(img, [at, (at[0] + math.cos(a) * length, at[1] + math.sin(a) * length),
                   (at[0] + math.cos(a + width) * length, at[1] + math.sin(a + width) * length)], colour)


def motes(img, rng, count, colours, keep_clear):
    for _ in range(count):
        c = (rng.uniform(300, 1750), rng.uniform(340, 1680))
        if keep_clear[0] < c[0] < keep_clear[1] and 480 < c[1] < 1500:
            continue
        star(img, c, rng.uniform(12, 44), rgba(rng.choice(colours)), 4, 0.13)


# ---- Phainon: a golden sun over deep blue, the Flame-Chaser who carries the dawn ----

def phainon_back(rng):
    art, patch = layer(), layer()
    brush_blob(patch, (1024, 1010), 690, 640, rgba("#0c1747"), rng, 0.1, 36)
    under = layer()
    brush_blob(under, (1052, 985), 728, 662, rgba("#d9a23e"), rng, 0.11, 40)
    art.alpha_composite(under)
    art.alpha_composite(gradient(patch, "#080f36", "#2c55b8", 380, 1650))
    light = layer()
    rays(light, (1024, 830), 28, 1100, 0.085, rgba("#ffe2a0", 40))
    light.alpha_composite(glow_spot(((660, 470), (1390, 1200)), rgba("#fff0c8", 190), 120))
    art.alpha_composite(inside(light, patch))
    gold, pale = rgba("#f0bf55"), rgba("#fff4d2")
    c = (1024, 850)
    ring(art, c, 505, 20, gold)
    ring(art, c, 468, 5, pale)
    ring(art, c, 330, 6, gold)
    for i in range(24):
        a = i / 24 * math.tau
        long = i % 3 == 0
        base, tip = 505, 700 if long else 590
        poly(art, [(c[0] + math.cos(a - 0.045) * base, c[1] + math.sin(a - 0.045) * base),
                   (c[0] + math.cos(a) * tip, c[1] + math.sin(a) * tip),
                   (c[0] + math.cos(a + 0.045) * base, c[1] + math.sin(a + 0.045) * base)], pale if long else gold)
    for i in range(12):
        a = i / 12 * math.tau + math.pi / 12
        star(art, (c[0] + math.cos(a) * 400, c[1] + math.sin(a) * 400), 34, pale, 4, 0.2, a)
    return art


def phainon_ribbons(rng):
    back, front = layer(), layer()
    gold, cream = rgba("#f5c45c"), rgba("#fff6dc")
    white, blue = rgba("#f4f8ff"), rgba("#3f6fd8")
    ribbon(back, [(1330, 290), (780, 160), (240, 640), (420, 1180)], 95, white, rgba("#ffffff"), rgba("#d9a23e"), 0.4)
    ribbon(back, [(1780, 660), (1900, 1120), (1520, 1560), (980, 1660)], 120, gold, cream)
    ribbon(front, [(260, 1220), (380, 1760), (1160, 1880), (1820, 1290)], 78, gold, cream, rgba("#0c1747", 230), 0.55)
    ribbon(front, [(430, 1570), (820, 1790), (1350, 1730), (1690, 1530)], 34, white)
    ribbon(front, [(1500, 310), (1800, 420), (1860, 730), (1720, 980)], 56, blue, white, gold, 0.35)
    motes(front, rng, 40, ["#ffffff", "#ffd977", "#fff0c0"], (700, 1350))
    return back, front


# ---- Gilgamesh: golden ripples with treasures coming out, on royal red ----

def treasure(img, at, a, length, width, kind):
    """A sword or spear sliding out of a ripple, its point along angle `a`."""
    gold, pale, dark = rgba("#f2bd45"), rgba("#fff0b8"), rgba("#8a5a10")

    def p(u, v):
        return turn((u * length, v * width), at, a)
    if kind == "spear":
        poly(img, [p(0, -0.14), p(0.66, -0.14), p(0.66, 0.14), p(0, 0.14)], dark)
        poly(img, [p(0, -0.14), p(0.66, -0.14), p(0.66, 0.0), p(0, 0.0)], gold)
        poly(img, [p(0.6, 0), p(0.72, -0.55), p(1.0, 0), p(0.72, 0.55)], gold)
        poly(img, [p(0.6, 0), p(0.72, -0.55), p(1.0, 0)], pale)
    else:
        poly(img, [p(0.06, -0.12), p(0.34, -0.12), p(0.34, 0.12), p(0.06, 0.12)], dark)
        poly(img, [p(0.3, -0.75), p(0.38, -0.75), p(0.4, 0), p(0.38, 0.75), p(0.3, 0.75), p(0.34, 0)], gold)
        poly(img, [p(0.38, -0.3), p(0.84, -0.24), p(1.0, 0), p(0.84, 0.24), p(0.38, 0.3)], gold)
        poly(img, [p(0.38, -0.3), p(0.84, -0.24), p(1.0, 0), p(0.38, 0)], pale)


def ripple(img, at, r):
    img.alpha_composite(glow_spot(((at[0] - r, at[1] - r), (at[0] + r, at[1] + r)), rgba("#ffc440", 170), r * 0.3))
    for k, width, alpha in ((1.0, 11, 255), (0.76, 6, 220), (0.55, 9, 255), (0.34, 4, 200)):
        ring(img, at, r * k, width * max(r / 150, 0.6), rgba("#ffd873", alpha))
    img.alpha_composite(glow_spot(((at[0] - r * 0.3, at[1] - r * 0.3), (at[0] + r * 0.3, at[1] + r * 0.3)),
                                  rgba("#fffbe0", 235), r * 0.1))


def gilgamesh_back(rng):
    art, patch = layer(), layer()
    brush_blob(patch, (1024, 1010), 690, 640, rgba("#3b060c"), rng, 0.1, 36)
    under = layer()
    brush_blob(under, (990, 990), 726, 662, rgba("#e0a832"), rng, 0.11, 40)
    art.alpha_composite(under)
    art.alpha_composite(gradient(patch, "#23030a", "#9c1620", 380, 1650))
    light = layer()
    rays(light, (1024, 930), 20, 1100, 0.1, rgba("#ffcf6a", 36))
    light.alpha_composite(glow_spot(((700, 560), (1350, 1280)), rgba("#ffd27a", 150), 140))
    art.alpha_composite(inside(light, patch))
    # the gate: ripples round him, each treasure pointing out and down at the viewer's side
    for x, y, r, a, length, kind in ((560, 620, 165, 2.75, 300, "sword"), (1500, 560, 185, 0.38, 320, "spear"),
                                     (420, 1010, 130, 3.05, 260, "spear"), (1650, 940, 150, 0.1, 290, "sword"),
                                     (790, 390, 115, 4.3, 230, "spear"), (1230, 360, 100, 5.05, 210, "sword"),
                                     (540, 1390, 115, 2.55, 220, "sword"), (1540, 1340, 130, 0.62, 240, "spear")):
        ripple(art, (x, y), r)
        treasure(art, (x, y), a, length, r * 0.5, kind)
    return art


def gilgamesh_ribbons(rng):
    back, front = layer(), layer()
    gold, cream = rgba("#f5c04a"), rgba("#fff3c8")
    red = rgba("#c4202c")
    ribbon(back, [(1760, 700), (1880, 1140), (1500, 1560), (960, 1650)], 120, red, rgba("#ff6a55"), gold)
    ribbon(front, [(260, 1250), (400, 1760), (1180, 1870), (1810, 1300)], 80, gold, cream, rgba("#3b060c", 230), 0.55)
    ribbon(front, [(440, 1580), (820, 1800), (1360, 1740), (1700, 1530)], 32, cream)
    motes(front, rng, 55, ["#fff6d8", "#ffd35a", "#ffb02e"], (720, 1330))
    return back, front


paint.HEROES.update({
    "phainon": {"back": phainon_back, "ribbons": phainon_ribbons, "height": 1340, "centre": (1024, 1030),
                "ink": "#080d28", "rim": "#fff6da", "glow": "#ffd470", "seed": 5},
    "gilgamesh": {"back": gilgamesh_back, "ribbons": gilgamesh_ribbons, "height": 1330, "centre": (1024, 1030),
                  "ink": "#1c0306", "rim": "#fff0c0", "glow": "#ffc23a", "seed": 3},
})

if __name__ == "__main__":
    paint.main()
