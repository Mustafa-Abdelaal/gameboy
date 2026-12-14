#!/usr/bin/env python3
"""Whole-image SSIM plus the worst 32x32 tile (scratch tool from result 24).

usage: python3 -I ssim_tiles.py golden.png other.png [other2.png ...]
Needs scikit-image 0.26 (pip, in a venv), numpy, Pillow.
"""
import sys, time
import numpy as np
from PIL import Image
from skimage.metrics import structural_similarity as ssim

a = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float64)
for f in sys.argv[2:]:
    b = np.asarray(Image.open(f).convert("RGB")).astype(np.float64)
    t = time.time()
    s, full = ssim(a, b, channel_axis=2, data_range=255, full=True)
    ms = (time.time() - t) * 1000
    loc = full.mean(axis=2)
    h, w = loc.shape
    tiles = loc[: h // 32 * 32, : w // 32 * 32].reshape(h // 32, 32, w // 32, 32).mean(axis=(1, 3))
    d = np.abs(a - b).max(axis=2)
    print(f"{f:18s} ssim={s:.5f} worst_tile={tiles.min():.4f} px>8={int((d > 8).sum())} ({ms:.0f} ms)")
