#!/usr/bin/env python3
"""Scratch tool (research 27): build a face shadow threshold map ("SDF face map") from a few painted masks.
Each mask is a black/white picture of the face lit from one light angle (white = lit), ordered from light in
front (mask 0, almost all lit) to light from the side (last mask, little lit). For every pixel the output
stores, as 0..1, the light angle at which it turns dark, interpolated between masks by signed distance, so
the shadow edge moves smoothly instead of jumping between the painted steps.
    python3 -I face_sdf_from_masks.py out.png mask0.png mask1.png ... (or --selftest)
Masks must be the same size and nested (each lit area inside the one before). Needs numpy (Pillow for PNG files)."""
import sys
import numpy as np

def edt_1d_rows(f):
    # squared distance transform along the last axis, brute force with numpy (fine up to about 1024 px)
    n = f.shape[-1]; q = np.arange(n)
    D = (q[:, None] - q[None, :]) ** 2.0          # D[out, site]
    return np.stack([np.min(D[None, :, :] + f[r:r + 32, None, :], axis=2) for r in range(0, f.shape[0], 32)]).reshape(f.shape) if False else \
        np.concatenate([np.min(D[None, :, :] + f[r:r + 32, None, :], axis=2) for r in range(0, f.shape[0], 32)])

def edt(mask):
    big = 1e12
    f = np.where(mask, 0.0, big)
    f = edt_1d_rows(f)
    f = edt_1d_rows(f.T).T
    return np.sqrt(f)

def signed(mask):
    # > 0 inside the lit area, < 0 outside, in pixels
    return edt(~mask) - edt(mask)

def build(masks):
    k = len(masks) - 1
    sd = [signed(m) for m in masks]
    out = np.zeros(masks[0].shape)
    # value 1 = dark only at the last angle (stays lit longest); 0 = dark already at mask 0
    for i in range(k):
        a, b = sd[i], sd[i + 1]
        lit_a, lit_b = masks[i], masks[i + 1]
        sel = lit_a & ~lit_b                 # this pixel turns dark between angle i and i+1
        t = np.clip(a / np.maximum(a - b, 1e-6), 0, 1)
        out[sel] = ((i + t) / k)[sel]
    out[masks[-1]] = 1.0
    return out

def selftest():
    # synthetic face: shadow edge is a vertical line that moves from x=0.95 (light in front) to x=0.05 (light from the side)
    H = W = 128; xs = np.linspace(0, 1, W)[None, :].repeat(H, 0)
    edges = np.linspace(0.95, 0.05, 5)
    masks = [xs < e for e in edges]
    m = build(masks)
    expect = np.clip((0.95 - xs) / 0.9, 0, 1)      # where a continuous edge would put the threshold
    inside = (xs > 0.06) & (xs < 0.94)
    err = np.abs(m - expect)[inside]
    print("selftest: 5 masks, %dx%d, mean error %.4f, max error %.4f (0..1 scale)" % (H, W, err.mean(), err.max()))

if __name__ == "__main__":
    if sys.argv[1:2] == ["--selftest"]:
        selftest(); sys.exit()
    from PIL import Image
    masks = [np.array(Image.open(p).convert("L")) > 127 for p in sys.argv[2:]]
    Image.fromarray((build(masks) * 255).round().astype(np.uint8)).save(sys.argv[1])
