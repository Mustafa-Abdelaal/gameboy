#!/usr/bin/env python3
"""Paints the glowing lines ("circuits") of Shirou's right arm as pictures that fit his own dressed model.

Every texel of the arm's surface knows its place on the arm, so the lines are drawn in metres on the arm and never break at a
seam of the picture. Red = closeness to the middle of a line (1 on it, 0 at REACH metres), green = how far from the wrist (0 at the
wrist, 1 at the fingertips and at the shoulder), blue = 1 where the arm is. Read by game/battle/circuits.gdshader.
Run from the repo root:
    uv run --with numpy --with pillow python pipeline/shirou/paint_circuits.py
Writes assets/characters/shirou/toon/Skin_circuits.png and Shirt_circuits.png.
"""
import json
import struct

import numpy as np
from PIL import Image

MODEL = "assets/characters/shirou/shirou.glb"
OUT = "assets/characters/shirou/toon/%s_circuits.png"
SIZE = 2048
REACH = 0.010                       # metres
SHOULDER, ELBOW, WRIST = np.array([-0.151, 1.352, 0.002]), np.array([-0.326, 1.195, 0.002]), np.array([-0.518, 0.998, -0.005])
KNUCKLE, TIP = np.array([-0.594, 0.947, -0.006]), np.array([-0.655, 0.895, -0.015])
ROUND = 0.055                       # metres: half the sleeve's thickness, turns an angle into a way round the arm
ARM_BONES = ("Arm_R", "hand_R", "thumb", "index", "middle", "ring", "pinky", "arm right")
# Lines as corner points (metres from the wrist toward the fingertips, metres sideways toward the thumb). Every bend is 45 degrees.
HAND = [
    [(-0.05, 0.004), (0.012, 0.004), (0.030, 0.022), (0.150, 0.022)],                                # index finger
    [(-0.05, -0.004), (0.030, -0.004), (0.034, -0.008), (0.165, -0.012)],                            # middle finger
    [(-0.05, -0.012), (0.022, -0.012), (0.042, -0.032), (0.090, -0.034), (0.150, -0.046)],           # ring finger
    [(-0.05, -0.020), (0.012, -0.020), (0.040, -0.048), (0.090, -0.054), (0.130, -0.067)],           # little finger
    [(-0.05, 0.012), (0.002, 0.012), (0.018, 0.028), (0.034, 0.044), (0.080, 0.066)],                # thumb
    [(0.018, -0.004), (0.028, 0.006), (0.058, 0.006)], [(0.030, -0.020), (0.044, -0.020), (0.052, -0.020), (0.066, -0.020)],  # forks
]
# The same up the arm: metres from the wrist toward the shoulder, metres round the arm (0 = the outer side).
ARM = [
    [(-0.05, 0.000), (0.070, 0.000), (0.090, 0.020), (0.200, 0.020), (0.225, -0.005), (0.420, -0.005), (0.445, 0.020), (0.560, 0.020)],
    [(-0.05, 0.030), (0.050, 0.030), (0.080, 0.060), (0.240, 0.060), (0.260, 0.040), (0.380, 0.040), (0.400, 0.060), (0.560, 0.060)],
    [(-0.05, -0.030), (0.110, -0.030), (0.130, -0.050), (0.300, -0.050), (0.320, -0.030), (0.560, -0.030)],
    [(-0.05, 0.080), (0.120, 0.080), (0.140, 0.100), (0.330, 0.100), (0.350, 0.080), (0.560, 0.080)],
    [(-0.05, -0.075), (0.170, -0.075), (0.190, -0.095), (0.360, -0.095), (0.390, -0.065), (0.560, -0.065)],
    [(-0.05, 0.130), (0.200, 0.130), (0.215, 0.145), (0.560, 0.145)], [(-0.05, -0.130), (0.250, -0.130), (0.265, -0.145), (0.560, -0.145)],
    [(0.150, 0.020), (0.190, 0.060)], [(0.270, -0.005), (0.315, 0.040)], [(0.225, -0.050), (0.270, -0.095)],     # forks
    [(0.440, -0.030), (0.475, -0.065)], [(0.430, 0.005), (0.465, -0.030)], [(0.470, 0.020), (0.510, 0.060)],        # the ladder
    [(0.500, 0.020), (0.450, -0.030)], [(0.490, 0.060), (0.510, 0.080)], [(0.520, 0.020), (0.520, -0.030)],
]


def model():
    data = open(MODEL, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    doc, blob = json.loads(data[20:20 + size]), data[28 + size:]

    def read(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        kind = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[acc["componentType"]]
        many = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
        start, step = view.get("byteOffset", 0) + acc.get("byteOffset", 0), np.dtype(kind).itemsize * many
        gap = view.get("byteStride", step)
        return np.stack([np.frombuffer(blob, kind, many, start + k * gap) for k in range(acc["count"])])

    for node in doc["nodes"]:
        if node.get("name") in ("Skin", "Shirt"):
            names = np.array([doc["nodes"][j]["name"] for j in doc["skins"][node["skin"]]["joints"]])
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                a = prim["attributes"]
                joints, weights = read(a["JOINTS_0"]), read(a["WEIGHTS_0"])
                bone = names[joints[np.arange(len(joints)), weights.argmax(1)]]
                yield node["name"], read(a["POSITION"]), read(a["NORMAL"]), read(a["TEXCOORD_0"]), bone, read(prim["indices"]).ravel().reshape(-1, 3)


def along(points, a, b):
    way = (b - a) / np.linalg.norm(b - a)
    return (points - a) @ way, way


def to_lines(s, w, lines):
    best = np.full(s.shape, 1.0)
    for line in lines:
        for (s0, w0), (s1, w1) in zip(line, line[1:]):
            ds, dw = s1 - s0, w1 - w0
            t = np.clip(((s - s0) * ds + (w - w0) * dw) / (ds * ds + dw * dw), 0, 1)
            best = np.minimum(best, np.hypot(s - s0 - t * ds, w - w0 - t * dw))
    return best


def paint(points, normals, on_thumb):
    """Closeness to a line and the way from the wrist, for places on the arm."""
    s_hand, way = along(points, WRIST, TIP)
    up = np.array([way[1], -way[0], 0.0])
    up *= np.sign(up[1])
    back = normals @ up
    hand = to_lines(s_hand, points[:, 2], HAND)
    hand = np.where((back > 0.15) | (on_thumb & (back > -0.45)), hand, 1.0)
    s_low, low = along(points, WRIST, ELBOW)
    s_high, high = along(points, ELBOW, SHOULDER)
    fore = np.linalg.norm(ELBOW - WRIST)
    s_arm = np.where(s_high > 0, fore + s_high, np.minimum(s_low, fore))
    axis = np.where((s_high > 0)[:, None], ELBOW + s_high[:, None] * high, WRIST + s_low[:, None] * low)
    rest = points - axis
    outer = np.array([-0.70, 0.71, 0.0])
    w = np.arctan2(rest[:, 2], rest @ outer) * ROUND
    far = np.where(s_hand > 0, s_hand / 0.165, s_arm / 0.50)
    near = np.where(s_hand > 0, hand, np.where(s_hand > -0.05, np.where(back > 0.15, hand, 1.0), 1.0))
    return near, to_lines(s_arm, w, ARM), np.clip(far, 0, 1)


def main():
    pictures = {}
    for name, points, normals, uvs, bone, faces in model():
        red, green, blue = pictures.setdefault(name, [np.zeros((SIZE, SIZE)) for _ in range(3)])
        for face in faces:
            if not all(any(k in bone[v] for k in ARM_BONES) for v in face) or points[face, 0].max() > -0.10 or any("_L" in bone[v] for v in face):
                continue
            uv = uvs[face] * SIZE - 0.5
            low, high = np.floor(uv.min(0)).astype(int) - 2, np.ceil(uv.max(0)).astype(int) + 3
            x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
            (ax, ay), (bx, by), (cx, cy) = uv
            area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
            if abs(area) < 1e-6:
                continue
            b1 = ((x - ax) * (cy - ay) - (y - ay) * (cx - ax)) / area
            b2 = ((bx - ax) * (y - ay) - (by - ay) * (x - ax)) / area
            share = np.stack([1 - b1 - b2, b1, b2], -1)
            edge = max(np.linalg.norm(uv[1] - uv[0]), np.linalg.norm(uv[2] - uv[1]), np.linalg.norm(uv[0] - uv[2]))
            slack = 1.5 * edge / abs(area)               # about 1.5 texels past the edge, so no seam shows
            inside = (share >= -min(slack, 1.0)).all(-1)
            x, y, share = x[inside] % SIZE, y[inside] % SIZE, share[inside]
            if len(x) == 0:
                continue
            on_thumb = np.full(len(x), any("thumb" in bone[v] for v in face))
            hand, arm, far = paint(share @ points[face], share @ normals[face], on_thumb)
            near = 1 - np.clip((hand if name == "Skin" else arm) / REACH, 0, 1)
            sure = (share >= 0).all(-1)
            fresh = sure | (blue[y, x] < 1)
            y, x, near, far = y[fresh], x[fresh], near[fresh], far[fresh]
            red[y, x], green[y, x], blue[y, x] = near, far, np.where(sure[fresh], 1.0, 0.99)
    for name, layers in pictures.items():
        layers[2] = (layers[2] > 0).astype(float)
        Image.fromarray((np.stack(layers, -1) * 255).round().astype(np.uint8)).save(OUT % name, optimize=True)
        print(name, "arm %.1f%% of the picture, lines on %.1f%% of the arm" % (layers[2].mean() * 100, (layers[0] > 0.8).sum() / layers[2].sum() * 100))


if __name__ == "__main__":
    main()
