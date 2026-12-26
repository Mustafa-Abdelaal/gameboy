#!/usr/bin/env python3
"""Finishes a splash card: paints the decorative shape behind (and a little in front of) a rendered hero.
Usage: paint.py <alice|gintoki|madara|shirou> <render.png> <out.png>
The render comes from tools/anim/render_splash.sh with tools/splash/<hero>.json. PIL only, fixed random seed.
The card (SplashCard) shows about the middle 69% of the picture's height, so the figure stays inside that."""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 2048
SS = 2                     # painted at twice the size, then shrunk, for crisp edges
W = SIZE * SS


def rgba(hexa, a=255):
    hexa = hexa.lstrip("#")
    return tuple(int(hexa[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def pt(p):
    return (p[0] * SS, p[1] * SS)


def layer():
    return Image.new("RGBA", (W, W), (0, 0, 0, 0))


def poly(img, pts, fill):
    over = layer()
    ImageDraw.Draw(over).polygon([pt(p) for p in pts], fill=fill)
    img.alpha_composite(over)


def line(img, pts, fill, width):
    over = layer()
    ImageDraw.Draw(over).line([pt(p) for p in pts], fill=fill, width=max(1, int(width * SS)), joint="curve")
    img.alpha_composite(over)


def turn(p, at, a):
    c, s = math.cos(a), math.sin(a)
    return (at[0] + p[0] * c - p[1] * s, at[1] + p[0] * s + p[1] * c)


def bezier(p, n=90):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append(tuple(u ** 3 * p[0][k] + 3 * u * u * t * p[1][k] + 3 * u * t * t * p[2][k] + t ** 3 * p[3][k] for k in (0, 1)))
    return out


def ribbon_shape(path, width, head=0.6, shift=0.0):
    """A tapered band along `path`: nothing at both ends, widest at `head` of the way."""
    left, right = [], []
    n = len(path) - 1
    for i, p in enumerate(path):
        t = i / n
        a, b = path[max(i - 1, 0)], path[min(i + 1, n)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / d, dx / d
        k = t / head * 0.5 if t < head else 0.5 + (t - head) / (1 - head) * 0.5
        w = width * max(math.sin(math.pi * k), 0.0) ** 0.8 * 0.5
        c = (p[0] + nx * shift * w * 2, p[1] + ny * shift * w * 2)
        left.append((c[0] + nx * w, c[1] + ny * w))
        right.append((c[0] - nx * w, c[1] - ny * w))
    return left + right[::-1]


def ribbon(img, ctrl, width, body, shine=None, edge=None, head=0.6):
    path = bezier(ctrl)
    if edge:
        poly(img, ribbon_shape(path, width * 1.25, head), edge)
    poly(img, ribbon_shape(path, width, head), body)
    if shine:
        poly(img, ribbon_shape(path, width * 0.34, head, shift=0.6), shine)


def brush_blob(img, centre, rx, ry, colour, rng, rough=0.07, spikes=26):
    """A painted patch: a ragged oval with a few dry-brush tails going round."""
    pts = []
    n = 180
    wob = [rng.uniform(-1, 1) for _ in range(n)]
    for i in range(n):
        a = i / n * math.tau
        k = 1 + rough * (wob[i] * 0.6 + 0.5 * math.sin(a * 5 + 1.3) + 0.3 * math.sin(a * 11))
        pts.append((centre[0] + math.cos(a) * rx * k, centre[1] + math.sin(a) * ry * k))
    poly(img, pts, colour)
    for _ in range(spikes):
        a = rng.uniform(0, math.tau)
        span = rng.uniform(0.25, 0.7)
        grow = rng.uniform(0.96, 1.1)
        arc = [(centre[0] + math.cos(a + span * t / 20) * rx * grow * (1 + 0.06 * t / 20),
                centre[1] + math.sin(a + span * t / 20) * ry * grow * (1 + 0.06 * t / 20)) for t in range(21)]
        poly(img, ribbon_shape(arc, rng.uniform(14, 55), 0.3), colour)


def gradient(mask, top, bottom, y0, y1):
    """The colours from `top` to `bottom` between the heights y0 and y1, cut by the mask's alpha."""
    strip = Image.new("RGBA", (1, W))
    for y in range(W):
        t = min(max((y / SS - y0) / (y1 - y0), 0), 1)
        strip.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(rgba(top), rgba(bottom))))
    out = strip.resize((W, W))
    out.putalpha(mask.getchannel("A"))
    return out


def inside(img, mask):
    img.putalpha(ImageChops.multiply(img.getchannel("A"), mask.getchannel("A")))
    return img


def star(img, c, r, colour, points=4, thin=0.18, a=0.0):
    pts = []
    for i in range(points * 2):
        k = r if i % 2 == 0 else r * thin
        ang = a + i * math.pi / points - math.pi / 2
        pts.append((c[0] + math.cos(ang) * k, c[1] + math.sin(ang) * k))
    poly(img, pts, colour)


def ring(img, c, r, width, colour, start=0, end=360):
    pts = [(c[0] + math.cos(math.radians(a)) * r, c[1] + math.sin(math.radians(a)) * r) for a in range(start, end + 1, 2)]
    line(img, pts, colour, width)


def gear(img, c, r, teeth, colour, hole, a=0.0):
    pts = []
    for i in range(teeth * 4):
        k = r if i % 4 in (1, 2) else r * 0.82
        ang = a + i / (teeth * 4) * math.tau
        pts.append((c[0] + math.cos(ang) * k, c[1] + math.sin(ang) * k))
    over = layer()
    d = ImageDraw.Draw(over)
    d.polygon([pt(p) for p in pts], fill=colour)
    d.ellipse([pt((c[0] - r * hole, c[1] - r * hole)), pt((c[0] + r * hole, c[1] + r * hole))], fill=(0, 0, 0, 0))
    for i in range(4):
        ang = a + i * math.pi / 4
        d.line([pt(turn((-r * hole, 0), c, ang)), pt(turn((r * hole, 0), c, ang))], fill=colour, width=int(r * 0.09 * SS))
    img.alpha_composite(over)


def clock(img, c, r, gold, pale):
    ring(img, c, r, 16, gold)
    ring(img, c, r * 0.9, 4, gold)
    ring(img, c, r * 0.55, 3, gold)
    for i in range(60):
        a = i / 60 * math.tau
        inner = 0.77 if i % 5 == 0 else 0.84
        line(img, [(c[0] + math.cos(a) * r * inner, c[1] + math.sin(a) * r * inner),
                   (c[0] + math.cos(a) * r * 0.88, c[1] + math.sin(a) * r * 0.88)], gold, 12 if i % 5 == 0 else 3)
    for ang, length, width in ((-2.25, 0.5, 30), (-0.62, 0.74, 20)):
        tip = (c[0] + math.cos(ang) * r * length, c[1] + math.sin(ang) * r * length)
        poly(img, ribbon_shape([c, ((c[0] + tip[0]) / 2, (c[1] + tip[1]) / 2), tip], width * 1.6, 0.35), pale)
        star(img, tip, 30, pale, 4, 0.3, ang + math.pi / 2)
    gear(img, c, r * 0.13, 10, pale, 0.4)


def suit(img, kind, c, s, colour):
    def heart(flip):
        pts = []
        for i in range(60):
            t = i / 60 * math.tau
            x = 16 * math.sin(t) ** 3
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((c[0] + x * s / 34, c[1] + y * s / 34 * flip))
        poly(img, pts, colour)
    if kind == "heart":
        heart(1)
    elif kind == "diamond":
        poly(img, [(c[0], c[1] - s * 0.55), (c[0] + s * 0.4, c[1]), (c[0], c[1] + s * 0.55), (c[0] - s * 0.4, c[1])], colour)
    else:
        if kind == "spade":
            heart(-1)
        else:
            for dx, dy in ((0, -0.24), (-0.25, 0.1), (0.25, 0.1)):
                r = s * 0.24
                x, y = c[0] + dx * s, c[1] + dy * s
                poly(img, [(x + math.cos(a / 30 * math.tau) * r, y + math.sin(a / 30 * math.tau) * r) for a in range(30)], colour)
        poly(img, [(c[0], c[1]), (c[0] + s * 0.18, c[1] + s * 0.55), (c[0] - s * 0.18, c[1] + s * 0.55)], colour)


def card(img, c, w, a, kind, ink):
    def box(k, dx=0, dy=0):
        hw, hh = w * k / 2, w * 1.45 * k / 2
        r = w * 0.09
        pts = []
        for cx, cy, a0 in ((hw - r, -hh + r, -90), (hw - r, hh - r, 0), (-hw + r, hh - r, 90), (-hw + r, -hh + r, 180)):
            for i in range(0, 91, 15):
                pts.append(turn((cx + math.cos(math.radians(a0 + i)) * r + dx, cy + math.sin(math.radians(a0 + i)) * r + dy), c, a))
        return pts
    poly(img, box(1.0, 14, 18), rgba("#04131c", 110))
    poly(img, box(1.0), rgba("#e8b95a"))
    poly(img, box(0.93), rgba("#fbf2dc"))
    line(img, box(0.8) + box(0.8)[:1], ink, 4)
    suit(img, kind, c, w * 0.55, ink)
    for sign in (-1, 1):
        suit(img, kind, turn((sign * w * 0.3, sign * w * 0.5), c, a), w * 0.17, ink)


def page(img, c, w, h, a, curl, rng):
    """A loose storybook page: bent paper with a margin, lines of writing and a big first letter."""
    def at(u, v):
        bend = math.sin(u * math.pi) * curl * h
        return turn(((u - 0.5) * w, (v - 0.5) * h - bend + (u - 0.5) * curl * h * 0.4), c, a)

    def quad(u0, v0, u1, v1):
        top = [at(u0 + (u1 - u0) * i / 20, v0) for i in range(21)]
        return top + [at(u1 - (u1 - u0) * i / 20, v1) for i in range(21)]
    poly(img, [(x + 16, y + 22) for x, y in quad(0, 0, 1, 1)], rgba("#04131c", 100))
    poly(img, quad(0, 0, 1, 1), rgba("#f6e8c6"))
    poly(img, quad(0.8, 0, 1, 1), rgba("#dcc596", 150))
    line(img, quad(0.06, 0.05, 0.94, 0.95) + [at(0.06, 0.05)], rgba("#b5873c"), 4)
    poly(img, quad(0.13, 0.13, 0.32, 0.34), rgba("#a3222f"))
    star(img, at(0.225, 0.235), w * 0.07, rgba("#f3c86a"), 6, 0.45)
    y = 0.15
    while y < 0.88:
        x0 = 0.38 if y < 0.36 else 0.13
        x = x0
        while x < 0.85:
            step = rng.uniform(0.04, 0.13)
            line(img, [at(x, y), at(min(x + step, 0.87), y)], rgba("#6d5233", 190), 6)
            x += step + 0.025
        y += 0.072


def alice_back(rng):
    art = layer()
    patch = layer()
    brush_blob(patch, (1024, 1000), 690, 640, rgba("#0d3f4a"), rng)
    # crimson under the teal, showing round the edge
    under = layer()
    brush_blob(under, (1060, 1040), 735, 665, rgba("#8c1c2e"), rng, 0.09, 34)
    art.alpha_composite(under)
    art.alpha_composite(gradient(patch, "#07222f", "#14747a", 380, 1650))
    # light behind her and rays
    glow = layer()
    for i in range(22):
        a = i / 22 * math.tau + 0.1
        poly(glow, [(1024, 900), (1024 + math.cos(a) * 1000, 900 + math.sin(a) * 1000),
                    (1024 + math.cos(a + 0.09) * 1000, 900 + math.sin(a + 0.09) * 1000)], rgba("#ffdf9a", 34))
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt((704, 560)), pt((1344, 1240))], fill=rgba("#ffe7b0", 130))
    glow.alpha_composite(soft.filter(ImageFilter.GaussianBlur(110 * SS)))
    art.alpha_composite(inside(glow, patch))
    clock(art, (1040, 850), 505, rgba("#e8b95a"), rgba("#fff0c4"))
    gear(art, (455, 1345), 180, 14, rgba("#c8953f"), 0.55, 0.2)
    gear(art, (650, 1500), 105, 10, rgba("#e8b95a"), 0.5, 0.0)
    gear(art, (1605, 560), 140, 12, rgba("#c8953f"), 0.55, 0.3)
    page(art, (445, 640), 290, 370, -0.42, 0.07, rng)
    page(art, (1610, 1250), 310, 390, 0.34, -0.08, rng)
    page(art, (1450, 385), 210, 270, 0.55, 0.1, rng)
    page(art, (505, 1100), 180, 235, 0.22, -0.11, rng)
    card(art, (735, 430), 165, -0.33, "heart", rgba("#a3222f"))
    card(art, (1640, 880), 185, 0.27, "spade", rgba("#0d3f4a"))
    card(art, (365, 925), 150, -0.12, "club", rgba("#0d3f4a"))
    card(art, (1385, 1590), 160, -0.4, "diamond", rgba("#a3222f"))
    return art


def alice_ribbons(rng):
    back, front = layer(), layer()
    gold = rgba("#f5c45c")
    cream = rgba("#fff3d0")
    red = rgba("#c22b3c")
    ribbon(back, [(1330, 300), (800, 170), (250, 620), (400, 1150)], 90, red, rgba("#ff7a72"), head=0.4)
    ribbon(back, [(1760, 640), (1900, 1080), (1530, 1520), (1020, 1650)], 120, gold, cream)
    ribbon(front, [(270, 1230), (380, 1760), (1150, 1870), (1800, 1300)], 72, gold, cream, rgba("#8c1c2e", 230), 0.55)
    ribbon(front, [(420, 1560), (800, 1790), (1350, 1730), (1700, 1520)], 36, cream)
    ribbon(front, [(1500, 300), (1800, 420), (1850, 720), (1720, 960)], 55, gold, cream, head=0.35)
    for _ in range(26):
        c = (rng.uniform(330, 1730), rng.uniform(360, 1650))
        if 700 < c[0] < 1350 and 500 < c[1] < 1500:
            continue
        star(front, c, rng.uniform(16, 46), rgba(rng.choice(["#fff6d8", "#ffd977", "#fff6d8"])), 4, 0.14)
    return back, front


def swirl(img, c, r, colour, width, a, sense=1):
    """One curl of the blue pattern on his kimono: a spiral that thins towards the middle."""
    pts = []
    for i in range(121):
        t = i / 120
        ang = a + sense * t * 3.6 * math.pi
        k = r * (1 - 0.78 * t)
        pts.append((c[0] + math.cos(ang) * k, c[1] + math.sin(ang) * k))
    poly(img, ribbon_shape(pts, width, 0.25), colour)


def slash(img, ctrl, width, body, rng, core=None, head=0.68):
    """A brush stroke of a cut: a tapered crescent with dry bristles beside it."""
    path = bezier(ctrl)
    poly(img, ribbon_shape(path, width, head), body)
    for _ in range(11):
        shift = rng.choice([-1, 1]) * rng.uniform(0.45, 1.05)
        a = rng.randint(0, 35)
        b = rng.randint(60, 90)
        poly(img, ribbon_shape(path[a:b + 1], width * rng.uniform(0.04, 0.13), 0.7, shift=shift * 6), body)
    if core:
        poly(img, ribbon_shape(path, width * 0.3, head, shift=0.7), core)


def gintoki_back(rng):
    art = layer()
    patch = layer()
    brush_blob(patch, (1024, 1010), 690, 640, rgba("#101b3d"), rng, 0.11, 40)
    under = layer()
    brush_blob(under, (975, 985), 720, 660, rgba("#b9d4ee"), rng, 0.13, 40)
    art.alpha_composite(under)
    art.alpha_composite(gradient(patch, "#0b1230", "#2a55a8", 380, 1650))
    pattern = layer()
    for x, y, r, a, s in ((520, 640, 250, 0.3, 1), (1560, 700, 300, 2.4, -1), (470, 1330, 300, 4.0, -1), (1520, 1380, 260, 1.2, 1),
                          (1060, 420, 200, 5.1, 1), (980, 1620, 230, 2.0, -1), (760, 500, 120, 0.8, -1), (1720, 1030, 140, 3.3, 1), (370, 960, 130, 1.9, 1),
                          (1330, 560, 110, 4.4, 1)):
        swirl(pattern, (x, y), r, rgba("#4f8fe0"), r * 0.22, a, s)
        swirl(pattern, (x, y), r * 0.8, rgba("#dcecff"), r * 0.07, a + 0.5, s)
    art.alpha_composite(inside(pattern, patch))
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt((650, 540)), pt((1400, 1360))], fill=rgba("#cfe6ff", 190))
    art.alpha_composite(inside(soft.filter(ImageFilter.GaussianBlur(130 * SS)), patch))
    # the great cut behind him, red, with a silver edge
    slash(art, [(300, 1560), (650, 1150), (1250, 700), (1840, 330)], 185, rgba("#c4232f"), rng, rgba("#ff6a55"), 0.55)
    slash(art, [(330, 1480), (690, 1060), (1250, 640), (1760, 330)], 40, rgba("#f2f8ff"), rng, None, 0.6)
    return art


def gintoki_ribbons(rng):
    back, front = layer(), layer()
    silver, white, red = rgba("#bcd3ee"), rgba("#ffffff"), rgba("#d22c34")
    slash(back, [(1800, 760), (1840, 1330), (1200, 1720), (400, 1430)], 120, silver, rng, white)
    slash(back, [(250, 920), (230, 500), (700, 250), (1300, 300)], 85, silver, rng, white)
    slash(front, [(270, 1300), (600, 1720), (1350, 1720), (1830, 1180)], 92, silver, rng, white)
    slash(front, [(520, 1640), (900, 1760), (1300, 1640), (1600, 1430)], 36, red, rng)
    for _ in range(70):
        c = (rng.uniform(280, 1780), rng.uniform(330, 1700))
        if 750 < c[0] < 1300 and 500 < c[1] < 1400 or math.dist(c, (560, 540)) < 220:    # his body and face
            continue
        a = math.atan2(c[1] - 1000, c[0] - 1024) + rng.uniform(-0.3, 0.3)
        length = rng.uniform(25, 110)
        colour = rgba(rng.choice(["#ffffff", "#ffd36a", "#ff7a4a", "#bfe0ff"]))
        poly(front, ribbon_shape([c, turn((length / 2, 0), c, a), turn((length, 0), c, a)], rng.uniform(6, 13), 0.7), colour)
    for c, r in (((1600, 520), 80), ((420, 1180), 55), ((1470, 1560), 46)):
        star(front, c, r, white, 4, 0.1, 0.2)
    return back, front


def tomoe(img, c, r, colour, a):
    """One comma of the Uchiha eye: a round head with a curled tail."""
    poly(img, [(c[0] + math.cos(i / 40 * math.tau) * r, c[1] + math.sin(i / 40 * math.tau) * r) for i in range(40)], colour)
    tail = bezier([turn((0, -r * 0.55), c, a), turn((r * 1.5, -r * 0.8), c, a), turn((r * 2.2, r * 0.2), c, a), turn((r * 1.9, r * 1.6), c, a)])
    poly(img, ribbon_shape(tail, r * 1.15, 0.06), colour)


def rock(img, c, r, colour, rng, rough=0.13, n=26):
    pts = []
    for i in range(n):
        a = i / n * math.tau
        k = r * (1 + rng.uniform(-rough, rough))
        pts.append((c[0] + math.cos(a) * k, c[1] + math.sin(a) * k))
    poly(img, pts, colour)


def madara_back(rng):
    art = layer()
    under = layer()
    brush_blob(under, (1070, 985), 730, 665, rgba("#e2621f"), rng, 0.12, 40)
    art.alpha_composite(under)
    patch = layer()
    brush_blob(patch, (1024, 1010), 690, 640, rgba("#2a0a12"), rng, 0.1, 36)
    art.alpha_composite(gradient(patch, "#1c0610", "#8e1f1c", 380, 1650))
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt((640, 520)), pt((1420, 1330))], fill=rgba("#ff9a3c", 185))
    art.alpha_composite(inside(soft.filter(ImageFilter.GaussianBlur(140 * SS)), patch))
    # the meteor coming down behind his shoulder, its fire trailing to the upper corner
    for w, colour in ((330, "#c8321b"), (225, "#ff7a22"), (105, "#ffd56a")):
        poly(art, ribbon_shape(bezier([(1900, 250), (1780, 340), (1630, 450), (1420, 640)]), w, 0.86), rgba(colour))
    rock(art, (1425, 640), 215, rgba("#ff9b33"), rng)
    rock(art, (1415, 655), 190, rgba("#3a1a17"), rng)
    for _ in range(16):
        c = (rng.uniform(1310, 1530), rng.uniform(550, 760))
        rock(art, c, rng.uniform(14, 46), rgba(rng.choice(["#5a2a20", "#241012", "#ff7a22"])), rng, 0.25, 9)
    # the great ring of the eye, with its three commas
    ring(art, (1000, 950), 560, 18, rgba("#e8b95a"))
    ring(art, (1000, 950), 505, 6, rgba("#e8b95a", 200))
    for i in range(3):
        a = i / 3 * math.tau - 0.5
        tomoe(art, (1000 + math.cos(a) * 560, 950 + math.sin(a) * 560), 66, rgba("#160307"), a + math.pi / 2)
    return art


def madara_ribbons(rng):
    back, front = layer(), layer()
    red, orange, yellow = rgba("#c4231c"), rgba("#ff7a22"), rgba("#ffd56a")
    ribbon(back, [(300, 1500), (180, 950), (520, 700), (330, 330)], 150, red, orange, head=0.35)
    ribbon(back, [(1780, 800), (1900, 1180), (1500, 1400), (1760, 1640)], 110, orange, yellow, head=0.35)
    ribbon(front, [(260, 1220), (420, 1780), (1250, 1850), (1830, 1220)], 105, orange, yellow, rgba("#7c1210", 230), 0.55)
    ribbon(front, [(330, 1420), (700, 1760), (1300, 1760), (1720, 1500)], 45, red, orange)
    for tip in ((420, 1100), (1650, 1100), (560, 1560), (1500, 1620)):
        for _ in range(3):
            x, y = tip[0] + rng.uniform(-90, 90), tip[1] + rng.uniform(-60, 60)
            ribbon(front, [(x, y), (x - 70, y - 90), (x + 60, y - 170), (x - 10, y - rng.uniform(230, 330))],
                   rng.uniform(34, 70), orange, yellow, head=0.15)
    for _ in range(90):
        c = (rng.uniform(280, 1780), rng.uniform(330, 1700))
        if 750 < c[0] < 1300 and 460 < c[1] < 1400:    # his body and face
            continue
        length = rng.uniform(14, 60)
        a = -math.pi / 2 + rng.uniform(-0.5, 0.5)
        poly(front, ribbon_shape([c, turn((length / 2, 0), c, a), turn((length, 0), c, a)], rng.uniform(6, 14), 0.3),
             rgba(rng.choice(["#ffe9a8", "#ffb03a", "#ff6a22"])))
    return back, front


def stuck_sword(img, tip, length, a, colour, edge):
    """A sword standing in the ground: `tip` is where it goes in, `a` leans it (0 = upright)."""
    def at(x, y):
        return turn((x * length, y * length), tip, a)
    for grow, ink in ((1.5, edge), (1.0, colour)):
        w = 0.042 * grow
        poly(img, [at(0, 0.02), at(-w, -0.09), at(-w, -0.74), at(w, -0.74), at(w, -0.09)], ink)
        poly(img, [at(-0.15, -0.72 + 0.014 * grow), at(-0.02, -0.78), at(0.02, -0.78), at(0.15, -0.72 + 0.014 * grow),
                   at(0, -0.735 + 0.02 * grow)], ink)
        poly(img, [at(-w * 0.55, -0.75), at(-w * 0.55, -0.95), at(w * 0.55, -0.95), at(w * 0.55, -0.75)], ink)
        poly(img, [at(0, -1.02), at(-w, -0.97), at(0, -0.93), at(w, -0.97)], ink)


def shirou_back(rng):
    art = layer()
    under = layer()
    brush_blob(under, (1055, 990), 730, 665, rgba("#f0963a"), rng, 0.12, 40)
    art.alpha_composite(under)
    patch = layer()
    brush_blob(patch, (1024, 1010), 690, 640, rgba("#2c1650"), rng, 0.1, 36)
    sky = gradient(patch, "#2a1452", "#8a3a78", 380, 1100)
    low = gradient(patch, "#8a3a78", "#ffa03c", 1100, 1500)
    sky.paste(low.crop((0, 1100 * SS, W, W)), (0, 1100 * SS))
    art.alpha_composite(sky)
    soft = layer()
    ImageDraw.Draw(soft).ellipse([pt((600, 820)), pt((1450, 1640))], fill=rgba("#ffd27a", 210))
    art.alpha_composite(inside(soft.filter(ImageFilter.GaussianBlur(130 * SS)), patch))
    # the two great gears of his sky
    gear(art, (1500, 610), 330, 18, rgba("#1b0c30", 235), 0.56, 0.15)
    gear(art, (500, 800), 230, 14, rgba("#1b0c30", 215), 0.54, 0.4)
    # the hill and the swords standing on it
    hill = layer()
    poly(hill, [(250, 1470), (520, 1390), (800, 1470), (1150, 1520), (1480, 1410), (1820, 1460), (1820, 1800), (250, 1800)],
         rgba("#2a0f22"))
    art.alpha_composite(inside(hill, patch))
    for tip, length, a in (((420, 1440), 470, -0.16), ((575, 1425), 330, 0.1), ((700, 1480), 240, -0.05),
                           ((1420, 1450), 300, -0.12), ((1575, 1440), 500, 0.14), ((1720, 1470), 330, 0.28),
                           ((330, 1500), 260, -0.3)):
        stuck_sword(art, tip, length, a, rgba("#1a0a1e"), rgba("#ffb45a", 210))
    return art


def shirou_ribbons(rng):
    back, front = layer(), layer()
    violet, orange, yellow = rgba("#6a2c94"), rgba("#ff7a22"), rgba("#ffd56a")
    ribbon(back, [(260, 1520), (560, 1200), (1400, 800), (1850, 330)], 120, orange, yellow, head=0.55)
    ribbon(back, [(300, 640), (420, 330), (900, 250), (1350, 330)], 70, violet, rgba("#c58cff"), head=0.4)
    ribbon(front, [(270, 1300), (560, 1800), (1350, 1800), (1820, 1220)], 95, orange, yellow, rgba("#3a1250", 230), 0.55)
    ribbon(front, [(420, 1580), (820, 1760), (1320, 1720), (1700, 1500)], 34, violet, rgba("#c58cff"))
    for _ in range(130):
        c = (rng.uniform(280, 1780), rng.uniform(330, 1720))
        if 750 < c[0] < 1300 and 460 < c[1] < 1400:    # his body and face
            continue
        length = rng.uniform(12, 55)
        a = -math.pi / 2 + rng.uniform(-0.2, 0.8)
        poly(front, ribbon_shape([c, turn((length / 2, 0), c, a), turn((length, 0), c, a)], rng.uniform(6, 14), 0.3),
             rgba(rng.choice(["#ffe9a8", "#ffb03a", "#ff6a22"])))
    return back, front


def figure(path, height, centre, keep=1.0):
    """The render, cropped to the hero and placed: `height` pixels tall at most, its middle at `centre`.
    `keep` is the share of the hero's height that stays, from the top (under 1 = cut at the knees or so)."""
    img = Image.open(path).convert("RGBA")
    img = img.crop(img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())
    img = img.crop((0, 0, img.width, int(img.height * keep)))
    k = min(height * SS / img.height, 1560 * SS / img.width)
    img = img.resize((int(img.width * k), int(img.height * k)), Image.LANCZOS)
    out = layer()
    out.paste(img, (int(centre[0] * SS - img.width / 2), int(centre[1] * SS - img.height / 2)))
    return out


def outline(fig, colour, width):
    """The figure's shape grown by `width` pixels, flat in `colour`."""
    a = fig.getchannel("A")
    small = a.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.MaxFilter(int(width) * 2 + 1))
    out = Image.new("RGBA", (W, W), colour)
    out.putalpha(small.resize((W, W), Image.BICUBIC).point(lambda v: v * colour[3] // 255))
    return out


HEROES = {
    "alice": {"back": alice_back, "ribbons": alice_ribbons, "height": 1380, "centre": (1024, 1030),
              "ink": "#1a0a14", "rim": "#fff1c6", "glow": "#ffd470", "seed": 7},
    "gintoki": {"back": gintoki_back, "ribbons": gintoki_ribbons, "height": 1290, "centre": (1024, 1030),
                "ink": "#070b1c", "rim": "#eef6ff", "glow": "#8cc4ff", "seed": 11},
    "madara": {"back": madara_back, "ribbons": madara_ribbons, "height": 1330, "centre": (1024, 1050),
               "ink": "#140306", "rim": "#ffe2b0", "glow": "#ff8a2a", "seed": 5},
    "shirou": {"back": shirou_back, "ribbons": shirou_ribbons, "height": 1270, "centre": (1024, 1030), "keep": 0.72,
               "ink": "#14061c", "rim": "#fff0cc", "glow": "#ffb04a", "seed": 9},
}


def main():
    hero, render, out = sys.argv[1:4]
    h = HEROES[hero]
    rng = random.Random(h["seed"])
    art = h["back"](rng)
    back, front = h["ribbons"](rng)
    art.alpha_composite(back)
    fig = figure(render, h["height"], h["centre"], h.get("keep", 1.0))
    art.alpha_composite(outline(fig, rgba(h["glow"], 165), 20).filter(ImageFilter.GaussianBlur(28 * SS)))
    art.alpha_composite(outline(fig, rgba(h["rim"]), 9))
    art.alpha_composite(outline(fig, rgba(h["ink"]), 3))
    art.alpha_composite(fig)
    art.alpha_composite(front)
    art.resize((SIZE, SIZE), Image.LANCZOS).save(out)
    print(out)


if __name__ == "__main__":
    main()
