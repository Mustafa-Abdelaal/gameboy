#!/usr/bin/env python3
"""Paints the textures of the dirt_duel arena into assets/stages/dirt_duel/.

The sources are free CC0 photos from Poly Haven (see docs/assets/shared-arenas.md). A paint filter (Kuwahara: every pixel takes the
calmest neighbourhood beside it) turns photo grain into flat brush-like patches, and every colour comes from the
palettes below, so nothing looks like a photo beside the anime characters.

  python3 -I tools/stage/paint_dirt_duel.py <folder with the source jpgs> <repo folder> [all|sky|macro|detail|stone]

Needs numpy, scipy and pillow. The ground map paints a soft shadow under each prop of content/stages/dirt_duel.tres.
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.fft import irfft2, rfft2

Image.MAX_IMAGE_PIXELS = None
SRC, REPO = Path(sys.argv[1]), Path(sys.argv[2])
WHAT = sys.argv[3] if len(sys.argv) > 3 else "all"
OUT = REPO / "assets/stages/dirt_duel"
MACRO_METRES = 48.0             # the ground map covers this square, middle = arena middle
RING_AT = np.array([1.6, -3.2])  # middle between party and enemies
SUN = np.array([0.82, 0.57])    # the way the light travels over the ground (x, z), see the lighting preset


def rgb(*c):
    return np.array(c, np.float32)


def load(name, size, crop=None):
    im = Image.open(SRC / name).convert("RGB")
    if crop:
        im = im.crop(crop(im.width, im.height))
    return np.asarray(im.resize(size, Image.LANCZOS), np.float32) / 255.0


def save(name, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT / name, optimize=True)
    print("painted", name, a.shape)


def paint(a, radius, sharp=6.0):
    """Kuwahara filter with 8 soft sectors, wrapping at the edges."""
    h, w = a.shape[:2]
    y, x = np.mgrid[-radius:radius + 1, -radius:radius + 1].astype(np.float32)
    ang, dist = np.arctan2(y, x), np.hypot(x, y)
    disc = np.exp(-dist ** 2 / (2 * (radius * 0.5) ** 2)) * (dist <= radius)
    lum = a.mean(2)
    planes = [rfft2(a[..., c]) for c in range(3)] + [rfft2(lum), rfft2(lum * lum)]
    total, weight = np.zeros_like(a), np.zeros((h, w, 1), np.float32)
    for k in range(8):
        d = np.angle(np.exp(1j * (ang - k * np.pi / 4)))
        kern = disc * np.exp(-(d / 0.45) ** 2) + disc * (dist < 1) * 0.2
        kern /= kern.sum()
        big = np.zeros((h, w), np.float32)
        big[:2 * radius + 1, :2 * radius + 1] = kern
        fk = rfft2(np.roll(big, (-radius, -radius), (0, 1)))
        m = [irfft2(p * fk, (h, w)).astype(np.float32) for p in planes]
        dev = np.sqrt(np.maximum(m[4] - m[3] ** 2, 0)) * 255
        wt = (1.0 / (1.0 + dev ** sharp))[..., None] + 1e-9
        total += np.dstack(m[:3]) * wt
        weight += wt
    return total / weight


def noise(shape, cells, seed, octaves=4):
    """Tiling cloud noise 0..1."""
    rng = np.random.default_rng(seed)
    out, amp = np.zeros(shape, np.float32), 1.0
    for o in range(octaves):
        n = cells * 2 ** o
        g = rng.random((n, n), np.float32)
        g = np.pad(g, 3, mode="wrap")
        yy = np.linspace(3, n + 3, shape[0], endpoint=False)
        xx = np.linspace(3, n + 3, shape[1], endpoint=False)
        gy = nd.map_coordinates(g, np.meshgrid(yy, xx, indexing="ij"), order=3, prefilter=True, output=np.float32)
        out += gy * amp
        amp *= 0.5
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(t, stops):
    pos = [s[0] for s in stops]
    return np.dstack([np.interp(t, pos, [s[1][c] for s in stops]) for c in range(3)]).astype(np.float32)


# --- Sky ----------------------------------------------------------------------------------------
def sky():
    a = load("kloofendal_48d_partly_cloudy_puresky.jpg", (6144, 1536), lambda w, h: (0, 0, w, h // 2))
    a = paint(a, 9, 7.0)
    up = 1.0 - (np.arange(1536, dtype=np.float32) + 0.5)[:, None] / 1536.0  # 0 horizon, 1 straight up
    up = np.broadcast_to(up, (1536, 6144))
    lum = a.mean(2)
    blue = (a[..., 2] - a[..., 0]) / np.maximum(a[..., 2], 0.05)
    cloud = 1.0 - step(0.10, 0.36, blue)
    cloud = cloud * step(0.02, 0.10, up)                 # the photo's grey horizon band is not a cloud
    air = ramp(up, [(0.0, rgb(.70, .60, .57)), (0.06, rgb(.58, .60, .66)), (0.2, rgb(.37, .53, .70)),
                    (0.45, rgb(.20, .37, .61)), (1.0, rgb(.12, .22, .44))])
    # Light and shade inside the clouds, measured against the clouds around.
    near = nd.gaussian_filter(lum * cloud, 90, mode=("nearest", "wrap")) / (nd.gaussian_filter(cloud, 90, mode=("nearest", "wrap")) + 1e-3)
    tone = np.clip(0.5 + (lum - near) * 3.2, 0, 1)
    tone = 0.6 * tone + 0.4 * (np.floor(tone * 4) + 0.5) / 4  # clear steps, like brush tones
    body = ramp(tone, [(0.0, rgb(.44, .45, .60)), (0.35, rgb(.62, .58, .67)), (0.65, rgb(.88, .77, .72)), (1.0, rgb(1.0, .91, .79))])
    far = (1 - step(0.03, 0.22, up))[..., None] * 0.6      # low clouds sink into the haze
    body = body * (1 - far) + air * far
    out = air * (1 - cloud[..., None]) + body * cloud[..., None]
    save("sky.png", paint(out, 5, 6.0))


# --- Tiled close-up detail ------------------------------------------------------------------------
def detail_of(name, radius, calm, relief):
    a = load(name, (2048, 2048))
    lum = a.mean(2)
    low = nd.gaussian_filter(lum, 130, mode="wrap")
    v = np.dstack([lum / low * 0.5] * 3)
    v = paint(np.clip(v, 0, 1), radius, 6.0)[..., 0]
    v = 0.5 + (v - 0.5) * calm
    soft = nd.gaussian_filter(v, 2.0, mode="wrap")
    lit = nd.sobel(soft, 1, mode="wrap") * SUN[0] + nd.sobel(soft, 0, mode="wrap") * SUN[1]
    v = v + np.clip(lit, -.06, .06) * relief              # bumps get a bright side toward the sun
    q = np.clip(v, 0, 1)
    q = 0.55 * q + 0.45 * (np.floor(q * 9) + 0.5) / 9
    return np.clip(q, 0, 1)


def detail():
    packed = detail_of("dirt_floor.jpg", 8, 1.0, 1.4)
    loose = detail_of("red_dirt_mud_01.jpg", 9, 0.7, 1.4)
    cracks = detail_of("dry_mud_field_001.jpg", 6, 1.0, 1.2)
    save("ground_detail.png", np.dstack([packed, loose, cracks]))


def stone():
    a = detail_of("cliff_side.jpg", 9, 0.9, 1.5)
    save("stone_detail.png", a)


# --- The ground map -------------------------------------------------------------------------------
SHADE = {"gate": 3.6, "pillar_tall": 1.9, "pillar_stub": 1.9, "pillar_fallen": 2.4, "wall_long": 2.8, "wall_short": 1.8,
         "rocks": 1.9, "banner": 0.9}  # metres of shade round each mesh


def props():
    """(x, z, metres of shade) of every prop in the stage file; none when the stage does not exist yet."""
    stage = REPO / "content/stages/dirt_duel.tres"
    found = []
    for block in stage.read_text().split("\n[") if stage.exists() else []:
        mesh = re.search(r'mesh = ExtResource\("m_(\w+)"\)', block)
        if 'id="prop_' in block and mesh:
            p = [float(v) for v in re.search(r"position = Vector3\(([^)]*)\)", block).group(1).split(",")]
            found.append((p[0], p[2], SHADE.get(mesh.group(1), 1.6)))
    return found


def macro():
    n = 2048
    m = (np.arange(n, dtype=np.float32) + 0.5) / n * MACRO_METRES - MACRO_METRES / 2
    x, z = np.meshgrid(m, m)
    n1, n2, n3 = noise((n, n), 6, 1), noise((n, n), 14, 2), noise((n, n), 40, 3, 3)
    wx, wz = x + (n1 - .5) * 3.0 + (n3 - .5) * .5, z + (n2 - .5) * 3.0 + (n3 - .5) * .5
    r = np.hypot(wx - RING_AT[0], wz - RING_AT[1])
    true_r = np.hypot(x - RING_AT[0], z - RING_AT[1])
    ang = np.arctan2(z - RING_AT[1], x - RING_AT[0])
    # Trodden middle, looser edge.
    packed = 1 - step(9.5, 14.5, r + (n2 - .5) * 3)
    tone = 0.45 * n1 + 0.35 * n2 + 0.2 * n3
    tone = 0.45 * tone + 0.55 * nd.gaussian_filter((np.floor(tone * 5) + .5) / 5, 1.6)
    hard = ramp(tone, [(0.1, rgb(.40, .29, .245)), (0.45, rgb(.50, .372, .295)), (0.8, rgb(.605, .465, .355))])
    soil = ramp(tone, [(0.1, rgb(.285, .20, .19)), (0.45, rgb(.385, .262, .222)), (0.85, rgb(.49, .345, .27))])
    col = hard * packed[..., None] + soil * (1 - packed[..., None])

    def tint(mask, c, amount):
        nonlocal col
        k = np.clip(mask * amount, 0, 1)[..., None]
        col = col * (1 - k) + c * k

    # The worn ring: a trodden lane where fighters step, with sweeping foot marks.
    lane = np.exp(-((r - 7.4) / 1.5) ** 2)
    tint(lane * (0.45 + 0.55 * n2), rgb(.33, .235, .21), .55)
    sweep = noise((n, n), 4, 9, 2)
    arcs = np.sin((true_r + sweep * .8) * 11.0) * .5 + .5
    tint(lane * step(.74, .95, arcs) * step(.45, .75, n2), rgb(.66, .52, .40), .5)
    # A border of old flat stones, half buried and partly gone.
    seg = 46
    k = (ang / (2 * np.pi) * seg) % seg
    idx = np.floor(k).astype(int)
    rng = np.random.default_rng(5)
    gone, shade, push = rng.random(seg), rng.random(seg), (rng.random(seg) - .5) * .30
    f = np.abs(k - idx - .5)
    rr = true_r - 10.6 - push[idx]
    edge = np.maximum(np.abs(rr) - .46, (f - .455) * 2 * np.pi * 10.6 / seg) + (n3 - .5) * .22
    here = (gone[idx] > .22) & (np.abs(ang) < 9)
    slab = (1 - step(-.03, .03, edge)) * here * step(.18, .42, n1 * .5 + n3 * .5)
    rim = np.exp(-(edge / .07) ** 2) * here
    tint(rim, rgb(.20, .14, .15), .6)
    base = ramp(shade[idx] * .6 + n3 * .4, [(0, rgb(.52, .455, .43)), (1, rgb(.72, .635, .56))])
    col = col * (1 - slab[..., None] * .95) + base * slab[..., None] * .95
    lip = slab * step(-.16, -.05, edge) * (np.cos(ang - np.arctan2(-SUN[1], -SUN[0])) * np.sign(rr) > 0)
    tint(lip, rgb(.76, .64, .52), .6)
    # Wheel ruts: two carts crossed the ring long ago.
    for a0, off, bend, s in ((0.42, 5.2, .006, 21), (-1.05, -6.5, -.009, 22)):
        along = x * np.cos(a0) + z * np.sin(a0)
        side = -x * np.sin(a0) + z * np.cos(a0) - off - bend * along ** 2
        wear = step(.30, .62, noise((n, n), 7, s))
        for wheel in (-.85, .85):
            d = side - wheel + (n3 - .5) * .22
            tint(np.exp(-(d / .13) ** 2) * wear, rgb(.23, .16, .16), .75)
            tint(np.exp(-((d - .24) / .09) ** 2) * wear, rgb(.68, .53, .41), .5)
    # Pale dust and dry, yellowish patches out at the edge.
    tint((1 - packed) * step(.60, .80, n2), rgb(.56, .45, .29), .45)
    tint(step(.80, .97, n3 * .6 + n1 * .4), rgb(.70, .56, .43), .45)
    # Soft cool shade under every prop, thrown away from the sun.
    shade_map = np.zeros((n, n), np.float32)
    for px, pz, rad in props():
        for push_by, wide, strong in ((0.0, 1.0, .75), (1.3, 1.1, .45)):
            cx, cz = px + SUN[0] * rad * push_by, pz + SUN[1] * rad * push_by
            shade_map = np.maximum(shade_map, strong * (1 - step(.55, 1.45, np.hypot(x - cx, z - cz) / (rad * wide) + (n3 - .5) * .3)))
    tint(shade_map, rgb(.17, .13, .19), 1.0)
    col = paint(np.clip(col, 0, 1), 5, 6.0)
    rgba = np.dstack([col, packed * (1 - slab * .6)])
    save("ground_map.png", rgba)


for name, job in (("sky", sky), ("detail", detail), ("stone", stone), ("macro", macro)):
    if WHAT in ("all", name):
        job()
