"""F04: a rough photosensitivity check on a folder of PNG frames (60 per second), e.g. from Godot's
--write-movie. NOT a certified test (use the Harding test for that); it only finds the obvious problems.
Per frame pair it measures the share of the screen whose relative luminance changed by 0.1 or more while
the darker side is below 0.8 (WCAG general flash), and the share with a saturated-red change.
A 'flash' is a rise and a fall; we count luminance transitions over 20 % of the screen (Xbox XAG 118
uses about 20 %, ITU-R BT.1702 and WCAG 25 %) and report any 60-frame window with more than 6 of them
(more than 3 flashes), and transition leading edges closer than 20 frames (ITU: 334 ms at 60 Hz).
usage: python3 -I flash_check_frames.py <folder> [area_share=0.2]"""
import sys, glob, numpy as np
from PIL import Image
def lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
files = sorted(glob.glob(sys.argv[1] + '/*.png'))
AREA = float(sys.argv[2]) if len(sys.argv) > 2 else 0.2
prev = None; prev_red = None; rows = []
for i, f in enumerate(files):
    a = np.asarray(Image.open(f).convert('RGB')).astype(np.float64)
    L = lin(a)
    Y = 0.2126 * L[..., 0] + 0.7152 * L[..., 1] + 0.0722 * L[..., 2]
    s = a.sum(axis=2) + 1e-6
    red = (a[..., 0] / s) >= 0.8
    if prev is not None:
        d = Y - prev
        dark = np.minimum(Y, prev) < 0.8
        up = ((d >= 0.1) & dark).mean(); down = ((d <= -0.1) & dark).mean()
        redch = ((red != prev_red) & (np.abs(d) > 0.02)).mean()
        rows.append((i, float(Y.mean()), up, down, redch))
    prev, prev_red = Y, red
edges = []; last = None
for i, m, up, down, redch in rows:
    kind = 'up' if up >= AREA else ('down' if down >= AREA else None)
    if kind is None and redch >= AREA:
        kind = 'red%d' % i  # a saturated-red change counts as a transition whatever the luminance
    if kind and kind != last:
        edges.append((i, kind)); last = kind
    elif not kind and up < AREA / 4 and down < AREA / 4:
        pass
print('frame  mean_luma  rise_share  fall_share  red_change_share')
for r in rows:
    if r[2] > 0.01 or r[3] > 0.01 or r[4] > 0.01:
        print('%5d  %.3f      %.2f        %.2f        %.2f' % r)
print('big transitions (over %d %% of screen):' % (AREA * 100), edges)
bad = []
for k, (i, _) in enumerate(edges):
    n = sum(1 for j, _ in edges if i <= j < i + 60)
    if n > 6: bad.append(('more than 3 flashes in 1 s from frame', i))
rises = [i for i, kd in edges if kd == 'up'] or [i for i, kd in edges]
for a, b in zip(rises, rises[1:]):
    if b - a < 20: bad.append(('flash leading edges only %d frames apart' % (b - a), a))
print('FAIL' if bad else 'PASS (rough check)', bad)
