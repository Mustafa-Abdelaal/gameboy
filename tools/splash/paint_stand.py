#!/usr/bin/env python3
"""Jotaro's three splash candidates for the owner to pick from, on top of paint.py's brushes and layout.
Usage: paint_stand.py point|stand|stop <out.png> <jotaro render> [star platinum render]
The renders come from tools/anim/render_splash.sh with tools/splash/jotaro_1.json, _2 and _3 (and
star_platinum_2.json). Japanese letters need a font; this uses Windows' Yu Gothic."""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

from paint import (SIZE, SS, W, brush_blob, figure, gradient, inside, layer, line, outline, poly, pt, rgba, ribbon,
                   ring, star)

FONT = "/mnt/c/Windows/Fonts/YuGothB.ttc"
BACKDROP = rgba("#0b0a14")   # behind the card, only so the file can be looked at on its own


def glow(box, colour, blur):
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt(box[0]), pt(box[1])], fill=colour)
    return soft.filter(ImageFilter.GaussianBlur(blur * SS))


def word(img, at, words, size, fill, edge, angle=0, stroke=8):
    """One painted word with a thick outline, turned by `angle` degrees round its middle."""
    face = ImageFont.truetype(FONT, int(size * SS))
    side = int(size * SS * (len(words) + 1))
    tile = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    ImageDraw.Draw(tile).text((side / 2, side / 2), words, font=face, fill=fill, anchor="mm",
                              stroke_width=stroke * SS, stroke_fill=edge)
    tile = tile.rotate(angle, resample=Image.BICUBIC)
    over = layer()
    over.paste(tile, (int(at[0] * SS - side / 2), int(at[1] * SS - side / 2)), tile)
    img.alpha_composite(over)


def patch(centre, rx, ry, rim, top, bottom, rng, shift=(26, -22)):
    """A ragged painted patch with a second colour peeking out behind it, and its mask."""
    art, mask, under = layer(), layer(), layer()
    brush_blob(mask, centre, rx, ry, rgba(top), rng, 0.11, 40)
    brush_blob(under, (centre[0] + shift[0], centre[1] + shift[1]), rx * 1.05, ry * 1.05, rgba(rim), rng, 0.12, 40)
    art.alpha_composite(under)
    art.alpha_composite(gradient(mask, top, bottom, centre[1] - ry, centre[1] + ry))
    return art, mask


def burst_lines(img, mask, at, rng, count, colour, inner):
    over = layer()
    for _ in range(count):
        a = rng.uniform(0, math.tau)
        near, width = rng.uniform(inner, inner * 1.5), rng.uniform(0.006, 0.022)
        poly(over, [(at[0] + math.cos(a) * near, at[1] + math.sin(a) * near),
                    (at[0] + math.cos(a - width) * 1200, at[1] + math.sin(a - width) * 1200),
                    (at[0] + math.cos(a + width) * 1200, at[1] + math.sin(a + width) * 1200)], colour)
    img.alpha_composite(inside(over, mask))


def place(img, fig, rim, halo, ink):
    img.alpha_composite(outline(fig, rgba(halo, 170), 20).filter(ImageFilter.GaussianBlur(28 * SS)))
    img.alpha_composite(outline(fig, rgba(rim), 9))
    img.alpha_composite(outline(fig, rgba(ink), 3))
    img.alpha_composite(fig)


def cut(path, box, height, centre):
    """A part of the render (`box` as shares of the hero's own frame), `height` pixels tall, middle at `centre`."""
    img = Image.open(path).convert("RGBA")
    img = img.crop(img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())
    img = img.crop((int(img.width * box[0]), int(img.height * box[1]), int(img.width * box[2]), int(img.height * box[3])))
    k = height * SS / img.height
    img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS)
    out = layer()
    out.paste(img, (int(centre[0] * SS - img.width / 2), int(centre[1] * SS - img.height / 2)))
    return out


def faded(fig, end, length):
    """The figure dissolving over `length` pixels above `end`, so a cut body has no hard edge."""
    fade = Image.new("L", (1, W))
    fade.putdata([int(255 * min(1.0, max(0.0, (end - y / SS) / length))) for y in range(W)])
    fig.putalpha(ImageChops.multiply(fig.getchannel("A"), fade.resize((W, W))))
    return fig


def point(rng, jotaro):
    """The pointing pose from below: violet and gold, the manga's menacing letters."""
    art, mask = patch((1024, 1010), 700, 670, "#f2c14e", "#1c0a3a", "#8a2a8e", rng)
    art.alpha_composite(inside(glow(((520, 380), (1530, 1330)), rgba("#ff7ad0", 180), 140), mask))
    burst_lines(art, mask, (1024, 880), rng, 90, rgba("#ffd977", 110), 420)
    ribbon(art, [(280, 1420), (700, 1200), (1300, 700), (1800, 380)], 130, rgba("#f2c14e"), rgba("#fff4d2"), head=0.5)
    for at, size, angle in (((520, 560), 230, 16), ((420, 880), 180, 8), ((500, 1150), 140, -4),
                            ((1540, 920), 170, -10), ((1590, 1190), 220, -16)):
        word(art, at, "ゴ", size, rgba("#2a0b45"), rgba("#f2c14e"), angle)
    fig = faded(figure(jotaro, 1450, (1040, 1070), 0.82), 1790, 250)
    place(art, fig, "#fff0c0", "#ff8ad8", "#12041f")
    ribbon(art, [(330, 1300), (560, 1780), (1300, 1800), (1780, 1330)], 90, rgba("#f2c14e"), rgba("#fff4d2"),
           rgba("#2a0b45", 230), 0.55)
    return art


def stand(rng, jotaro, spirit):
    """Jotaro calm in front, Star Platinum huge behind him mid-rush: teal and white, the battle cry."""
    art, mask = patch((1024, 1010), 705, 665, "#eafffb", "#04262e", "#12877f", rng, (-28, -18))
    art.alpha_composite(inside(glow(((420, 300), (1620, 1400)), rgba("#7a4dff", 190), 150), mask))
    burst_lines(art, mask, (1024, 760), rng, 130, rgba("#c8fff2", 130), 360)
    ghost = faded(figure(spirit, 1500, (900, 1040), 0.68), 1790, 250)
    place(art, ghost, "#e3d2ff", "#9a6bff", "#14063a")
    for at, size, angle in (((1560, 520), 190, -14), ((1640, 800), 150, -6), ((1570, 1040), 120, 4)):
        word(art, at, "オラ", size, rgba("#ffffff"), rgba("#0a3a44"), angle, 12)
    fig = faded(figure(jotaro, 1150, (1310, 1220), 0.78), 1795, 220)
    place(art, fig, "#f4fffd", "#4dffd8", "#03161a")
    ribbon(art, [(250, 1250), (480, 1760), (1200, 1820), (1820, 1200)], 80, rgba("#3fe0c4"), rgba("#eafffb"),
           rgba("#04262e", 230), 0.55)
    ribbon(art, [(290, 640), (500, 330), (900, 280), (1350, 320)], 50, rgba("#8f6fe8"), rgba("#e4d6ff"), head=0.4)
    return art


def stop(rng, jotaro):
    """Time stops: a close face under the cap, the world gone to cold grey, one gold clock."""
    art, mask = patch((1024, 1010), 700, 660, "#c8ff5a", "#05080d", "#1d3340", rng, (0, -30))
    face = layer()
    ring(face, (1024, 900), 560, 30, rgba("#e8c25a"))
    ring(face, (1024, 900), 505, 7, rgba("#e8c25a"))
    for i in range(60):
        a = i / 60 * math.tau
        near = 430 if i % 5 == 0 else 470
        line(face, [(1024 + math.cos(a) * near, 900 + math.sin(a) * near),
                    (1024 + math.cos(a) * 500, 900 + math.sin(a) * 500)], rgba("#e8c25a"), 18 if i % 5 == 0 else 6)
    for a, length, width in ((-math.pi / 2, 480, 24), (-math.pi / 2 - 0.55, 330, 38)):
        line(face, [(1024, 900), (1024 + math.cos(a) * length, 900 + math.sin(a) * length)], rgba("#fff0b8"), width)
    art.alpha_composite(inside(face, mask))
    for i in range(3):
        ripple = layer()
        ring(ripple, (1024, 1000), 600 + i * 120, 16 - i * 4, rgba("#9fe8d8", 150 - i * 35))
        art.alpha_composite(inside(ripple, mask))
    # his head and shoulders, filling the card
    fig = cut(jotaro, (0.0, 0.0, 1.0, 0.55), 1330, (1024, 1100))
    grey = ImageEnhance.Color(fig).enhance(0.28)
    cold = ImageOps.colorize(ImageOps.grayscale(fig), black="#04121a", white="#e6fff4", mid="#4d7f86").convert("RGBA")
    cold.putalpha(fig.getchannel("A"))
    fig = Image.blend(grey, cold, 0.45)
    fig = faded(fig, 1660, 200)
    art.alpha_composite(outline(fig, rgba("#9fffe0", 150), 16).filter(ImageFilter.GaussianBlur(26 * SS)))
    art.alpha_composite(fig)
    for _ in range(70):
        c = (rng.uniform(300, 1750), rng.uniform(340, 1650))
        if 620 < c[0] < 1430 and 560 < c[1] < 1400:    # his face
            continue
        star(art, c, rng.uniform(10, 40), rgba("#e6fff4", 220), 4, 0.12)
    band = layer()
    poly(band, [(230, 1530), (1830, 1470), (1800, 1700), (260, 1740)], rgba("#05080d", 235))
    line(band, [(230, 1530), (1830, 1470)], rgba("#e8c25a"), 8)
    line(band, [(260, 1740), (1800, 1700)], rgba("#e8c25a"), 8)
    art.alpha_composite(band)
    word(art, (1024, 1605), "時よ、止まれ", 150, rgba("#ffffff"), rgba("#1d3340"), 2)
    return art


def main():
    kind, out, renders = sys.argv[1], sys.argv[2], sys.argv[3:]
    rng = random.Random(17)
    art = {"point": point, "stand": stand, "stop": stop}[kind](rng, *renders)
    flat = Image.new("RGBA", (W, W), BACKDROP)
    flat.alpha_composite(art)
    flat.resize((SIZE, SIZE), Image.LANCZOS).save(out)
    print(out)


if __name__ == "__main__":
    main()
