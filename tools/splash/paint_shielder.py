#!/usr/bin/env python3
"""Mash's splash card: Lord Camelot as Fate/Grand Order shows it (white wall, blue round mark, the title band),
on top of paint.py's brushes and layout.
Usage: paint_shielder.py <render.png> <out.png> [japanese font]
The render comes from tools/anim/render_splash.sh with tools/splash/mash.json. The title needs a Japanese font;
the default is Windows' Yu Gothic."""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

from paint import (SIZE, SS, W, brush_blob, gradient, inside, layer, line, outline, poly, pt, rgba, ribbon,
                   ribbon_shape, ring, star)

FONT = "/mnt/c/Windows/Fonts/YuGothB.ttc"
WHITE, SHADE = rgba("#eef8ff"), rgba("#b9cfee")
ROYAL, GOLD = rgba("#32499a"), rgba("#e6c46a")
CENTRE = (1024, 880)


def glow(box, colour, blur):
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt(box[0]), pt(box[1])], fill=colour)
    return soft.filter(ImageFilter.GaussianBlur(blur * SS))


def banner(img, x, top, w, h):
    poly(img, [(x - w / 2, top), (x + w / 2, top), (x + w / 2, top + h - w), (x, top + h), (x - w / 2, top + h - w)], ROYAL)
    line(img, [(x, top + w * 0.3), (x, top + w * 1.9)], GOLD, w * 0.13)
    line(img, [(x - w * 0.32, top + w * 0.75), (x + w * 0.32, top + w * 0.75)], GOLD, w * 0.13)


def wall(img):
    """The rampart of the anime's wall: pointed teeth, blue panels, brackets, and pillars with blue banners."""
    top = 900
    poly(img, [(200, top + 70), (1850, top + 70), (1850, 1800), (200, 1800)], WHITE)
    for i in range(30):
        x = 220 + i * 56
        poly(img, [(x, top + 72), (x + 6, top + 10), (x + 25, top - 34), (x + 44, top + 10), (x + 50, top + 72)], WHITE)
    poly(img, [(200, top + 108), (1850, top + 108), (1850, top + 196), (200, top + 196)], ROYAL)
    for i in range(30):
        x = 245 + i * 56
        line(img, [(x, top + 120), (x, top + 184)], WHITE, 6)
        line(img, [(x - 15, top + 142), (x + 15, top + 142)], WHITE, 6)
    line(img, [(200, top + 214), (1850, top + 214)], GOLD, 9)
    for i in range(15):
        ring(img, (260 + i * 112, top + 300), 52, 14, SHADE, 180, 360)
    for x, high in ((420, 560), (690, 650), (1358, 650), (1628, 560)):
        w = 108
        poly(img, [(x - w / 2, 1800), (x - w / 2, high + 90), (x - w / 2 - 12, high), (x - 14, high + 55),
                   (x + 14, high + 55), (x + w / 2 + 12, high), (x + w / 2, high + 90), (x + w / 2, 1800)], WHITE)
        poly(img, [(x + w * 0.2, high + 90), (x + w / 2, high + 90), (x + w / 2, 1800), (x + w * 0.2, 1800)], SHADE)
        banner(img, x, high + 130, 62, 420)


def round_mark(c, r):
    """The shield's round middle grown into the eight-spoke blue circle of the game's Noble Phantasm."""
    art = layer()
    bright, soft = rgba("#9ff0ff", 245), rgba("#38b8ff", 150)
    for k, width, colour in ((1.0, 22, bright), (0.92, 6, soft), (0.66, 14, soft), (0.6, 5, bright), (0.26, 16, bright)):
        ring(art, c, r * k, width, colour)
    for i in range(8):
        a = i / 8 * math.tau - math.pi / 2
        u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))

        def at(d, s):
            return (c[0] + u[0] * d + v[0] * s, c[1] + u[1] * d + v[1] * s)

        poly(art, [at(r * 0.26, -26), at(r * 1.02, -46), at(r * 1.02, 46), at(r * 0.26, 26)], rgba("#4fd2ff", 105))
        poly(art, [at(r * 1.04, -62), at(r * 1.2, -62), at(r * 1.2, -22), at(r * 1.12, -22), at(r * 1.12, 22),
                   at(r * 1.2, 22), at(r * 1.2, 62), at(r * 1.04, 62)], bright)
        line(art, [at(r * 0.3, 0), at(r, 0)], bright, 7)
    for i in range(32):
        a = i / 32 * math.tau
        star(art, (c[0] + math.cos(a) * r * 0.79, c[1] + math.sin(a) * r * 0.79), 17, bright, 4, 0.3, a)
    halo = art.filter(ImageFilter.GaussianBlur(26 * SS))
    halo.alpha_composite(art)
    return halo


def backdrop(rng):
    art, patch = layer(), layer()
    brush_blob(patch, (1024, 1010), 700, 670, rgba("#0d1a55"), rng, 0.11, 40)
    under = layer()
    brush_blob(under, (1048, 990), 738, 700, rgba("#8fdcff"), rng, 0.12, 44)
    art.alpha_composite(under)
    art.alpha_composite(gradient(patch, "#081040", "#4f7fe0", 340, 1500))
    scene = layer()
    scene.alpha_composite(glow(((580, 440), (1470, 1330)), rgba("#7fd8ff", 205), 120))
    for i in range(24):
        a = i / 24 * math.tau + 0.1
        poly(scene, [CENTRE, (CENTRE[0] + math.cos(a) * 1100, CENTRE[1] + math.sin(a) * 1100),
                     (CENTRE[0] + math.cos(a + 0.07) * 1100, CENTRE[1] + math.sin(a + 0.07) * 1100)], rgba("#cfefff", 34))
    scene.alpha_composite(round_mark(CENTRE, 470))
    wall(scene)
    scene.alpha_composite(glow(((300, 1350), (1750, 1900)), rgba("#e8fbff", 170), 110))
    art.alpha_composite(inside(scene, patch))
    return art


def ribbons(rng):
    back, front = layer(), layer()
    violet, pale = rgba("#8f6fe8"), rgba("#e4d6ff")
    ice, white = rgba("#7fd8ff"), rgba("#f6fdff")
    ribbon(back, [(300, 1500), (90, 800), (700, 230), (1420, 300)], 90, white, rgba("#ffffff"), rgba("#38b8ff"), 0.45)
    ribbon(back, [(1760, 560), (1960, 1150), (1560, 1500), (1050, 1540)], 105, violet, pale)
    ribbon(front, [(260, 1180), (330, 1640), (1150, 1760), (1800, 1240)], 72, ice, white, rgba("#0d1a55", 230), 0.55)
    ribbon(front, [(1500, 330), (1780, 460), (1850, 700), (1760, 940)], 46, violet, pale, head=0.4)
    for _ in range(90):
        c = (rng.uniform(280, 1780), rng.uniform(300, 1450))
        if 720 < c[0] < 1330 and 430 < c[1] < 1450:    # her face and body
            continue
        star(front, c, rng.uniform(10, 34), rgba(rng.choice(["#ffffff", "#bfeaff", "#d8c8ff"])), 4, 0.14)
    return back, front


def text(img, at, words, size, fill, font, stroke=0, stroke_fill=None, spacing=0):
    """`words` centred on `at`; `spacing` adds that many pixels between letters."""
    over = layer()
    d = ImageDraw.Draw(over)
    face = ImageFont.truetype(font, int(size * SS))
    widths = [d.textlength(ch, font=face) + spacing * SS for ch in words]
    x = at[0] * SS - (sum(widths) - spacing * SS) / 2
    for ch, w in zip(words, widths):
        d.text((x, at[1] * SS), ch, font=face, fill=fill, anchor="lm", stroke_width=int(stroke * SS),
               stroke_fill=stroke_fill)
        x += w
    img.alpha_composite(over)


def title(font):
    """The game's Noble Phantasm band: the tag, the reading in small letters over the name, the English name."""
    art = layer()
    band = layer()
    poly(band, [(150, 1480), (1900, 1480), (1900, 1790), (150, 1790)], rgba("#050a24", 232))
    fade = Image.new("L", (W, 1), 0)
    for x in range(W):
        fade.putpixel((x, 0), int(255 * min(1.0, max(0.0, min(x / SS - 180, 1870 - x / SS) / 340))))
    fade = fade.resize((W, W))
    for y in (1486, 1784):
        line(band, [(150, y), (1900, y)], GOLD, 7)
    band.putalpha(Image.composite(band.getchannel("A"), Image.new("L", (W, W), 0), fade))
    art.alpha_composite(band)
    poly(art, [(930, 1452), (1118, 1452), (1140, 1482), (1118, 1512), (930, 1512), (908, 1482)], rgba("#f3ecd8"))
    text(art, (1024, 1481), "宝具", 42, rgba("#1b1a2e"), font, spacing=14)
    text(art, (1024, 1551), "ロード・キャメロット", 46, rgba("#cfe6ff"), font, 3, rgba("#050a24"), 8)
    text(art, (1024, 1644), "いまは遥か理想の城", 116, rgba("#ffffff"), font, 5, rgba("#20308a"), 6)
    text(art, (1024, 1742), "LORD CAMELOT", 46, GOLD, font, 2, rgba("#050a24"), 22)
    return art


def bust(path):
    """The waist-up render, placed so everything from the belt down lies under the title band."""
    img = Image.open(path).convert("RGBA").resize((int(W * 1.33), int(W * 1.33)), Image.LANCZOS)
    out = layer()
    out.paste(img, (int(W * -0.266), int(W * -0.067)))
    fade = Image.new("L", (1, W))
    fade.putdata([int(255 * min(1.0, max(0.0, (1640 - y / SS) / 70))) for y in range(W)])
    out.putalpha(ImageChops.multiply(out.getchannel("A"), fade.resize((W, W))))
    return out


def main():
    render, out = sys.argv[1:3]
    font = sys.argv[3] if len(sys.argv) > 3 else FONT
    rng = random.Random(13)
    art = backdrop(rng)
    back, front = ribbons(rng)
    art.alpha_composite(back)
    # her legs run down behind the title band
    fig = bust(render)
    art.alpha_composite(outline(fig, rgba("#9ff0ff", 175), 20).filter(ImageFilter.GaussianBlur(28 * SS)))
    art.alpha_composite(outline(fig, rgba("#f4fbff"), 9))
    art.alpha_composite(outline(fig, rgba("#070c2a"), 3))
    art.alpha_composite(fig)
    art.alpha_composite(front)
    art.alpha_composite(title(font))
    art.resize((SIZE, SIZE), Image.LANCZOS).save(out)
    print(out)


if __name__ == "__main__":
    main()
