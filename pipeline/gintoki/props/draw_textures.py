"""Copies the scooter and parfait pictures out of the source model's folder and draws the magazine's atlas.
Run: ~/.cache/compare-venv/bin/python pipeline/gintoki/props/draw_textures.py <inbox/gintoki folder>
Atlas (2048x512), used by build_props.py: front cover x 0-354, back 360-714, inside left 720-1074,
inside right 1080-1434, spine 1440-1500, paper edge 1520-1776; all 0-512 high."""
import math
import random
import shutil
import sys

from PIL import Image, ImageDraw, ImageFont

SRC = sys.argv[1]
OUT = "assets/props/gintoki"
FONTS = "/mnt/c/Windows/Fonts"
W, H = 354, 512
INK = (28, 22, 30)
PAPER = (236, 228, 205)


def font(name, size):
    return ImageFont.truetype("%s/%s" % (FONTS, name), size)


def text(d, xy, s, f, fill, stroke=0, edge=INK, anchor="mm"):
    d.text(xy, s, font=f, fill=fill, stroke_width=stroke, stroke_fill=edge, anchor=anchor)


def burst(d, cx, cy, rays, fill):
    for i in range(rays):
        a = i * math.tau / rays
        b = a + math.tau / rays * 0.5
        d.polygon([(cx, cy), (cx + 600 * math.cos(a), cy + 600 * math.sin(a)),
                   (cx + 600 * math.cos(b), cy + 600 * math.sin(b))], fill=fill)


def front():
    page = Image.new("RGB", (W, H), (250, 205, 40))
    d = ImageDraw.Draw(page)
    burst(d, W // 2, 300, 22, (255, 232, 110))
    # A Jump hero on the cover: the game's own portrait of Kenshiro (Fist of the North Star ran in Jump).
    hero = Image.open("assets/icons/kenshiro.png").convert("RGBA").resize((390, 390))
    page.paste(hero, (-18, 122), hero)
    d = ImageDraw.Draw(page)
    text(d, (W // 2, 26), "週刊少年", font("YuGothB.ttc", 34), (255, 255, 255), 5)
    text(d, (W // 2, 92), "ジャンプ", font("YuGothB.ttc", 84), (215, 30, 30), 8, (255, 255, 255))
    text(d, (W // 2, 148), "JUMP", font("impact.ttf", 46), INK, 4, (255, 255, 255))
    d.rectangle([0, 438, W, H], fill=(215, 30, 30))
    text(d, (W // 2, 462), "巻頭カラー大増ページ!!", font("YuGothB.ttc", 27), (255, 255, 255), 3)
    text(d, (W // 2, 494), "新連載  友情・努力・勝利", font("YuGothB.ttc", 22), (255, 235, 90), 2)
    d.ellipse([262, 150, 344, 232], fill=(255, 255, 255), outline=INK, width=4)
    text(d, (303, 191), "No.1", font("impact.ttf", 30), (215, 30, 30))
    return page


def back():
    page = Image.new("RGB", (W, H), (40, 90, 170))
    d = ImageDraw.Draw(page)
    burst(d, W // 2, H // 2, 16, (60, 118, 200))
    text(d, (W // 2, 90), "いちご牛乳", font("YuGothB.ttc", 52), (255, 255, 255), 5)
    d.polygon([(122, 180), (232, 180), (232, 400), (122, 400)], fill=(245, 150, 170), outline=INK, width=5)
    d.polygon([(122, 180), (150, 140), (204, 140), (232, 180)], fill=(255, 255, 255), outline=INK, width=5)
    text(d, (177, 285), "苺", font("YuGothB.ttc", 70), (200, 30, 60))
    text(d, (W // 2, 456), "糖分は裏切らない", font("YuGothB.ttc", 30), (255, 235, 90), 3)
    return page


def manga(seed):
    rng = random.Random(seed)
    page = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(page)
    y = 24
    for tall in (140, 190, 130):
        split = rng.choice((None, 150, 200))
        cells = [(20, W - 20)] if split is None else [(20, split - 5), (split + 5, W - 20)]
        for left, right in cells:
            d.rectangle([left, y, right, y + tall], outline=INK, width=4)
            cx, cy = rng.randint(left + 30, right - 30), y + tall * 0.62
            for i in range(26):
                a = i * math.tau / 26 + rng.random() * 0.1
                d.line([(min(max(cx + 45 * math.cos(a), left), right), min(max(cy + 45 * math.sin(a), y), y + tall)),
                        (min(max(cx + 220 * math.cos(a), left), right), min(max(cy + 220 * math.sin(a), y), y + tall))],
                       fill=(120, 112, 105), width=1)
            d.ellipse([cx - 22, cy - 30, cx + 22, cy + 16], fill=PAPER, outline=INK, width=3)
            d.polygon([(cx - 34, y + tall), (cx - 16, cy + 12), (cx + 16, cy + 12), (cx + 34, y + tall)], fill=INK)
            bx = left + 12 if cx > (left + right) / 2 else right - 58
            d.ellipse([bx, y + 10, bx + 46, y + 74], fill=(250, 248, 240), outline=INK, width=2)
            for k in range(3):
                d.line([(bx + 13 + k * 10, y + 24), (bx + 13 + k * 10, y + 58)], fill=INK, width=3)
        y += tall + 12
    return page


def main():
    shutil.copyfile(SRC + "/028_gintoki_bike_cout.png", OUT + "/scooter_base.png")
    shutil.copyfile(SRC + "/028_gintoki_parfait_cout.png", OUT + "/parfait_base.png")
    atlas = Image.new("RGB", (2048, H), PAPER)
    for x, page in ((0, front()), (360, back()), (720, manga(3)), (1080, manga(8))):
        atlas.paste(page, (x, 0))
    d = ImageDraw.Draw(atlas)
    d.rectangle([1440, 0, 1500, H], fill=(215, 30, 30))
    spine = Image.new("RGBA", (H, 60), (0, 0, 0, 0))
    text(ImageDraw.Draw(spine), (H // 2, 30), "週刊少年ジャンプ  No.1", font("YuGothB.ttc", 32), (255, 255, 255))
    spine = spine.rotate(-90, expand=True)
    atlas.paste(spine, (1440, 0), spine)
    # Paper edge: thin lines running along the sheets (down the picture), between two cover colours.
    rng = random.Random(1)
    for x in range(1520, 1776):
        tone = rng.randint(-18, 8)
        d.line([(x, 0), (x, H)], fill=(PAPER[0] + tone, PAPER[1] + tone, PAPER[2] + tone - 8))
    atlas.save(OUT + "/jump_atlas.png")


main()
