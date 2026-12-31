"""A small renderer in plain numpy (no Blender, no Godot queue) for trying poses. Set V (points) and T (picture) first."""
import struct
import zlib

import numpy as np

V = T = None


def png(path, a):
    h, w, _ = a.shape
    raw = b''.join(b'\0' + a[i].tobytes() for i in range(h))
    c = lambda t, b: struct.pack('>I', len(b)) + t + b + struct.pack('>I', zlib.crc32(t + b))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + c(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + c(b'IDAT', zlib.compress(raw, 6)) + c(b'IEND', b''))
def samples(F, UV, spacing):
    a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]
    L = np.maximum.reduce([np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1), np.linalg.norm(c - b, axis=1)])
    k = np.clip(np.ceil(L / spacing).astype(int), 1, 200)
    P, Q, N, I = [], [], [], []
    nr = np.cross(b - a, c - a); nr /= np.linalg.norm(nr, axis=1)[:, None] + 1e-12
    for n in np.unique(k):
        i = np.where(k == n)[0]
        g = np.array([(x, y) for x in range(n + 1) for y in range(n + 1 - x)], float) / n
        w = np.c_[1 - g.sum(1), g]
        tri = np.stack([a[i], b[i], c[i]], 1)
        P.append(np.einsum('sk,tkj->tsj', w, tri).reshape(-1, 3))
        Q.append(np.einsum('sk,tkj->tsj', w, UV[i]).reshape(-1, 2))
        N.append(np.repeat(nr[i], len(w), 0))
        I.append(np.repeat(i, len(w)))
    return np.concatenate(P), np.concatenate(Q), np.concatenate(N), np.concatenate(I)
def colour(uv):
    h, w, _ = T.shape
    x = (np.mod(uv[:, 0], 1) * (w - 1)).astype(int); y = (np.mod(uv[:, 1], 1) * (h - 1)).astype(int)
    return T[y, x]   # blender image rows run bottom-up, as v does
def render(S, centre, scale, az, el, size, grid=True):
    P, C, N = S
    a, e = np.radians(az), np.radians(el)
    off = np.array([np.sin(a) * np.cos(e), -np.cos(a) * np.cos(e), np.sin(e)])
    right = np.array([np.cos(a), np.sin(a), 0]); up = np.cross(off, right)
    q = P - centre
    u, v, depth = q @ right, q @ up, q @ off
    ppm = size / scale
    x = (u * ppm + size / 2).astype(int); y = (size / 2 - v * ppm).astype(int)
    ok = (x >= 0) & (x < size) & (y >= 0) & (y < size)
    x, y, depth, C, N = x[ok], y[ok], depth[ok], C[ok], N[ok]
    o = np.argsort(depth)
    img = np.full((size, size, 3), 150, np.uint8)
    shade = 0.55 + 0.45 * np.abs(N[o] @ (off * 0.8 + up * 0.5 + right * 0.3) / 0.99).clip(0, 1)
    img[y[o], x[o]] = (C[o] * shade[:, None]).clip(0, 255).astype(np.uint8)
    if grid:
        step = 0.1 if scale < 2.2 else 0.2
        cu, cv = centre @ right, centre @ up
        for k in range(-60, 61):
            t = k * step
            col = np.array([255, 0, 0] if k == 0 else ([0, 0, 0] if abs(t - round(t)) < 1e-6 else ([0,120,0] if abs(t*2 - round(t*2))<1e-6 else [70, 70, 200])))
            p = int(round((t - cu) * ppm + size / 2))
            if 0 <= p < size: img[:, p] = (img[:, p] * 0.65 + col * 0.35).astype(np.uint8)
            p = int(round(size / 2 - (t - cv) * ppm))
            if 0 <= p < size: img[p] = (img[p] * 0.65 + col * 0.35).astype(np.uint8)
    return img
def prep(F_=None, UV_=None, spacing=0.0022):
    F_ = F if F_ is None else F_; UV_ = UV if UV_ is None else UV_
    P, Q, N, I = samples(F_, UV_, spacing)
    return P, colour(Q), N
