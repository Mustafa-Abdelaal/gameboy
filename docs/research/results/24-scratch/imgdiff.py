#!/usr/bin/env python3
"""Exact pixel compare of two PNGs (scratch tool from result 24, not wired into tools/).

usage: python3 -I imgdiff.py golden.png new.png [mask_out.png] [--tol=N]
Prints how many pixels differ by more than N (default 0) in any colour channel, the largest
difference and the box around the changed pixels. Exit 0 = same, 1 = different, 2 = size differs.
Needs numpy and Pillow.
"""
import sys
import numpy as np
from PIL import Image

args = [a for a in sys.argv[1:] if not a.startswith("--")]
tol = int(next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--tol=")), 0))
a = np.asarray(Image.open(args[0]).convert("RGB")).astype(int)
b = np.asarray(Image.open(args[1]).convert("RGB")).astype(int)
if a.shape != b.shape:
    print(f"size differs: {a.shape[1]}x{a.shape[0]} vs {b.shape[1]}x{b.shape[0]}")
    sys.exit(2)
d = np.abs(a - b).max(axis=2)
m = d > tol
n = int(m.sum())
if n == 0:
    print(f"same (tolerance {tol})")
    sys.exit(0)
ys, xs = np.nonzero(m)
print(f"{n} px differ ({100 * m.mean():.3f}%), max diff {int(d.max())}, box x {xs.min()}..{xs.max()} y {ys.min()}..{ys.max()}")
if len(args) > 2:
    Image.fromarray((m * 255).astype("uint8")).save(args[2])
sys.exit(1)
