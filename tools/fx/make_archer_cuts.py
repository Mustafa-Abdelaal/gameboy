#!/usr/bin/env python3
"""Draws the hit pictures of Archer's basic attack out of the game's own splash and glow pictures. Needs Pillow.
The light behind his blades is not drawn here: that is the ready-made effect `blade_afterimage`, made from the real swing.

    python3 -I tools/fx/make_archer_cuts.py assets/effects/archer/textures [name ...]     (no names = all)

Every PNG is data, not a colour picture, in the channel layout of make_textures.py:
    R = how solid it is    G = tone (0 dark, 0.5 body, 1 hot)    B = order (0 appears and dies first, 1 last)
The middle of a picture is the spot on the enemy that is hit; shards and rays are drawn SPAN units wide.
"""
import math, os, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SPAN = 640.0
SIZE = 1024
BIG = SIZE * 2  # drawn twice as large, then shrunk: smooth edges
HERE = sys.argv[1] if len(sys.argv) > 1 else "."


def source(name, channel):
    return Image.open(os.path.join(HERE, name + ".png")).convert("RGBA").split()[channel]


def smooth(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a)))
    return x * x * (3 - 2 * x)


def place(x, y):
    return (x / SPAN + 0.5) * BIG, (y / SPAN + 0.5) * BIG


def shard(d, at, angle, inner, outer, width, tone, order_out=True):
    """One splinter of glass flying out of the middle: sharp at both ends, widest near its foot."""
    ca, sa = math.cos(angle), math.sin(angle)
    cuts = 14
    prev = None
    for i in range(cuts + 1):
        f = i / cuts
        r = inner + (outer - inner) * f
        w = width * (f / 0.22 if f < 0.22 else (1.0 - f) / 0.78)
        a = place(at[0] + ca * r - sa * w, at[1] + sa * r + ca * w)
        b = place(at[0] + ca * r + sa * w, at[1] + sa * r - ca * w)
        if prev:
            o = min(1.0, r / 330.0) if order_out else 1.0 - min(1.0, r / 330.0)
            see = 1.0 - 0.55 * f
            d.polygon([prev[0], a, b, prev[1]], fill=(int(255 * see), int(255 * tone), int(255 * o)))
        prev = (a, b)


def fan(hot):
    """After the first cut: long splinters up to the left, and a hairline running on to the lower right."""
    rnd = random.Random(7)
    im = Image.new("RGB", (BIG, BIG))
    d = ImageDraw.Draw(im)
    way = math.radians(218)
    for i in range(34):
        angle = way + rnd.gauss(0.0, 0.3)
        outer = rnd.uniform(190, 385) * (1.0 - 0.45 * min(1.0, abs(angle - way) / 0.6))
        width = rnd.uniform(4.0, 19.0) * (0.32 if hot else 1.0)
        shard(d, (0, 0), angle, rnd.uniform(2, 50), outer * (0.7 if hot else 1.0), width,
              0.5 if hot or rnd.random() < 0.7 else 0.1)
    for lean, reach, width in ((52, 300, 2.6), (47, 170, 1.8), (57, 210, 1.5)):
        shard(d, (0, 0), math.radians(lean), 0, reach, width * (0.6 if hot else 1.3), 0.5)
    return im.resize((SIZE, SIZE), Image.LANCZOS)


def rays(hot):
    """After the second cut: rays out of the target on every side, the longest to the upper right."""
    rnd = random.Random(11)
    im = Image.new("RGB", (BIG, BIG))
    d = ImageDraw.Draw(im)
    for i in range(84):
        angle = rnd.uniform(0.0, math.tau)
        near = max(0.0, math.cos(angle - math.radians(-27))) ** 3 + 0.75 * max(0.0, math.cos(angle - math.radians(205))) ** 6
        outer = (95 + 215 * near) * rnd.uniform(0.6, 1.05)
        width = rnd.uniform(2.0, 8.0) * (0.4 if hot else 1.0) * (0.7 + 0.6 * near)
        shard(d, (0, 0), angle, rnd.uniform(4, 45), outer * (0.75 if hot else 1.0), width,
              0.5 if hot or rnd.random() < 0.8 else 0.1)
    return im.resize((SIZE, SIZE), Image.LANCZOS)


def by_distance(size, start=0.0, end=1.0):
    grey = Image.radial_gradient("L").resize((size, size))
    return grey.point(lambda p: int(255 * smooth(start, end, p / 255.0)))


def merge(r, g, b, size=512):
    return Image.merge("RGB", [c.convert("L").resize((size, size), Image.LANCZOS) for c in (r, g, b)])


def flat_tone(value, size=512):
    return Image.new("L", (size, size), int(255 * value))


def blob():
    """The white-hot splash on the target, with its spikes: the game's spiky star, thorns around it."""
    star, thorns = source("Eff_Splash_16", 1), source("Eff_Splash_16", 0).point(lambda p: min(255, int(p * 1.7)))
    size = star.size
    solid = ImageChops.lighter(star, thorns)
    tone = Image.composite(Image.new("L", size, 255), Image.new("L", size, 128), star.filter(ImageFilter.MaxFilter(5)))
    return merge(solid, tone, by_distance(size[0]))


def needle():
    """One thin line of light: the game's glow line, sharpened, brightest in the middle, tapered to nothing."""
    line = source("Eff_Glow_310", 1)
    w, h = line.size
    middle = line.crop((0, h // 2 - h // 12, w, h // 2 + h // 12)).resize((512, 64), Image.LANCZOS)
    fade = Image.new("L", (512, 64))
    for x in range(512):
        f = abs(x / 511.0 - 0.5) * 2
        for y in range(64):
            v = abs(y / 63.0 - 0.5) * 2
            half = 0.12 + 0.75 * (1.0 - f) ** 0.8
            fade.putpixel((x, y), int(255 * (1.0 - smooth(half * 0.35, half, v)) * (1.0 - smooth(0.82, 1.0, f))))
    top = middle.point(lambda p: min(255, int(p * 2.2) + 110))
    order = Image.new("L", (512, 64))
    for x in range(512):
        order.paste(int(255 * (1.0 - abs(x / 511.0 - 0.5) * 2)), (x, 0, x + 1, 64))
    return Image.merge("RGB", [ImageChops.multiply(fade, top), Image.new("L", (512, 64), 128), order])


MAKES = {
    "basic_fan": lambda: fan(False),
    "basic_fan_core": lambda: fan(True),
    "basic_rays": lambda: rays(False),
    "basic_rays_core": lambda: rays(True),
    "basic_blob": blob,
    "basic_needle": needle,
    "basic_glow": lambda: merge(source("Eff_Glow_61", 0), flat_tone(0.5), by_distance(512)),
    "basic_star": lambda: merge(source("Eff_Glow_52", 0), flat_tone(0.5), by_distance(512)),
    "basic_wisp": lambda: merge(source("Eff_Splash_306", 0), flat_tone(0.5), by_distance(512)),
}

if __name__ == "__main__":
    for name in sys.argv[2:] or MAKES:
        MAKES[name]().save(os.path.join(HERE, name + ".png"), optimize=True)
        print(name)
