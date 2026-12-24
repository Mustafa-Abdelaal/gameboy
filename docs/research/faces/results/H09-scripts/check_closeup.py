"""Picture check for a face close-up. Needs two or three pictures of the same frame from the engine:

  check_closeup.py SHOT.png --ids IDS.png [--neutral NEUTRAL.png] [--bare BARE.png] [--beat battle|reaction|dialogue|cutin|eyes]

SHOT.png    the finished frame, after tone mapping, glow and effects
IDS.png     the same camera, flat unlit colours, no glow, no blending, nearest filtering, everything else black:
              skin (255,0,0)  iris (0,255,0)  mouth (0,0,255)  brows (255,255,0)  eye white (0,255,255)
              hair, hats, hands, weapons and effects that can cover the face: black
BARE.png    the same picture with only the face drawn. Without it "hidden" is not checked.
NEUTRAL.png the same frame with the neutral face. Without it "signal" is not checked.
Prints one line per check: value, limit, PASS / WARN / FAIL. Exit code 1 on any FAIL.
Limits come from the H09 report's safe ranges table.
"""
import argparse, sys
import numpy as np
from PIL import Image

KEYS = {"skin": (255, 0, 0), "iris": (0, 255, 0), "mouth": (0, 0, 255), "brow": (255, 255, 0), "white": (0, 255, 255)}
FACE = {"battle": (0.0, 1.0), "reaction": (0.07, 0.20), "dialogue": (0.20, 0.40), "cutin": (0.35, 0.70), "eyes": (0.70, 1.10)}


def load(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(np.int32)


def parts(im):
    return {k: (np.abs(im - np.array(c)).max(-1) < 40) for k, c in KEYS.items()}


def lightness(im):
    c = im / 255.0
    l = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4) @ np.array([.2126, .7152, .0722])
    return np.where(l > .008856, 116 * np.cbrt(l) - 16, 903.3 * l)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("shot"); ap.add_argument("--ids", required=True); ap.add_argument("--bare"); ap.add_argument("--neutral")
    ap.add_argument("--beat", default="cutin", choices=sorted(FACE))
    a = ap.parse_args()
    shot = load(a.shot); m = parts(load(a.ids)); L = lightness(shot)
    if shot.shape[:2] != m["skin"].shape:
        sys.exit("the two pictures differ in size")
    face = np.any(list(m.values()), 0)
    if face.sum() < 50:
        sys.exit("no face in the ids picture")
    rows = []

    def add(name, value, fmt, ok, warn, limit):
        rows.append((name, fmt % value, "PASS" if ok else "WARN" if warn else "FAIL", limit))

    ys = np.where(face.any(1))[0]; H = shot.shape[0]
    h = (ys[-1] - ys[0] + 1); lo, hi = FACE[a.beat]
    add("face height, share of the frame", h / H, "%.2f", lo <= h / H <= hi, lo * .8 <= h / H <= hi * 1.2, "%.2f to %.2f for %s" % (lo, hi, a.beat))
    add("face height, pixels at 1080p", h * 1080 / H, "%.0f", h * 1080 / H >= 120, h * 1080 / H >= 70, "120 or more to act with the brows")
    skin = np.median(L[m["skin"]])
    if m["mouth"].sum() > 20:
        line = np.percentile(L[m["mouth"]], 1); g = skin - line
        add("mouth line darker than skin, L*", g, "%.0f", g >= 8, g >= 5, "8 or more")
    if m["brow"].sum() > 20:
        g = abs(skin - np.median(L[m["brow"]])); add("brow against skin, L*", g, "%.0f", g >= 12, g >= 8, "12 or more")
    if m["iris"].sum() > 20:
        i = L[m["iris"]]; g = max(abs(skin - np.median(i)), np.percentile(i, 98) - skin)
        need = 25 if skin < 45 else 15
        add("iris (middle or its light) against skin, L*", g, "%.0f", g >= need, g >= need * .6, "%d or more%s" % (need, ", dark-face shot" if skin < 45 else ""))
    c = (shot[m["skin"]] >= 254).any(-1).mean()
    add("skin with a burnt-out channel", c, "%.3f", c <= .02, c <= .10, "0.02 or less")
    add("skin lightness, L*", skin, "%.0f", 45 <= skin <= 90, 28 <= skin <= 94, "45 to 90; 28 to 45 only for a shot carried by the eyes")
    if a.bare:
        b = parts(load(a.bare))
        half = np.where(np.any(list(b.values()), 0).any(0))[0].mean()
        x = np.arange(shot.shape[1])[None, :] * np.ones((H, 1))
        for part, name in (("iris", "eye"), ("brow", "brow"), ("mouth", "mouth")):
            for side, s in (("screen left", x < half), ("screen right", x >= half)):
                n = (b[part] & s).sum()
                if n < 20:
                    continue
                hid = 1 - (m[part] & s).sum() / n
                lim = {"iris": .25, "brow": .5, "mouth": .1}[part]
                add("%s hidden, %s" % (name, side), hid, "%.2f", hid <= lim, hid <= min(1, lim * 1.5), "%.2f or less" % lim)
    if a.neutral:
        d = (np.abs(shot - load(a.neutral)).max(-1) > 25) & face
        s = d.sum() / face.sum()
        add("face pixels the expression changes", s, "%.3f", s >= .02, s >= .01, "0.02 or more (a guess, tune on your own shots)")
    w = max(len(r[0]) for r in rows)
    for r in rows:
        print("%-4s  %-*s  %7s   want %s" % (r[2], w, r[0], r[1], r[3]))
    sys.exit(any(r[2] == "FAIL" for r in rows))


if __name__ == "__main__":
    main()
