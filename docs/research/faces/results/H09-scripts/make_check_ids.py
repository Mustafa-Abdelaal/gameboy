"""Flat colour picture for check_closeup.py, drawn from the scratch renderer (Alice)."""
import numpy as np
def ids(v):
    im = np.zeros(v.id.shape + (3,), np.uint8); q = v.at[..., 8:11]
    x, y = q[..., 0], q[..., 1]
    f = v.mask("Face"); mouth = f & (y > 1.530) & (y < 1.555) & (abs(x) < .028)
    im[f] = (255, 0, 0); im[mouth] = (0, 0, 255); im[v.mask("Pupil", "EyeStar")] = (0, 255, 0)
    im[v.mask("Brow")] = (255, 255, 0); im[v.mask("Face_Eye")] = (255, 0, 0)   # her eye part is mostly forehead and lid skin
    return im
