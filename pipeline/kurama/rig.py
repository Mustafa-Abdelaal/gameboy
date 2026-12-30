"""Kurama's skeleton, which skin follows which bone, and posing. Plain numpy, so it runs in Blender or without it.
Positions are metres: x = his left, y = behind him, z = up."""
import heapq

import numpy as np

# name, parent, head, tail, how thick the body is round it (0 = no skin is picked by distance)
BONES = []


def bone(name, parent, head, tail, radius):
    BONES.append((name, parent, np.array(head, float), np.array(tail, float), radius))


def chain(names, parent, points, radii):
    for name, a, b, r in zip(names, points, points[1:], radii):
        bone(name, parent, a, b, r)
        parent = name


chain(["Hips", "Spine", "Spine1", "Chest"], None, [(0, 0, 1.1), (0, 0, 1.26), (0, 0.02, 1.45), (0, 0.03, 1.62), (0, 0.04, 1.82)],
      [0.22, 0.18, 0.2, 0.24])
bone("Belly", "Spine", (0, 0, 1.42), (0, -0.2, 1.40), 0.13)
chain(["Neck", "Head"], "Chest", [(-0.055, 0, 1.82), (-0.055, -0.08, 2.02), (-0.055, -0.14, 2.48)], [0.15, 0.19])
bone("Jaw", "Head", (-0.055, -0.16, 2.0), (-0.055, -0.33, 1.91), 0)
chain(["Neck_L", "Head_L"], "Chest", [(0.1, 0, 1.84), (0.22, -0.1, 2.03), (0.46, -0.2, 2.06)], [0.09, 0.18])
chain(["Neck_R", "Head_R"], "Chest", [(-0.2, 0, 1.84), (-0.33, -0.1, 2.04), (-0.57, -0.2, 2.09)], [0.09, 0.18])

# the one pair of arms that moves fully
for side, p in (("L", [(0.1, 0.05, 1.8), (0.3, 0.08, 1.82), (0.63, 0.15, 1.51), (0.9, 0.11, 1.89), (0.97, 0.08, 1.98), (1.02, 0.09, 2.08)]),
                ("R", [(-0.14, 0.02, 1.85), (-0.33, 0.02, 1.88), (-0.63, -0.19, 1.69), (-0.85, -0.33, 1.99), (-0.9, -0.42, 2.07), (-0.93, -0.47, 2.15)])):
    chain([n + "_" + side for n in ("Shoulder", "Arm", "ForeArm", "Hand", "Fingers")], "Chest", p, [0.11, 0.11, 0.09, 0.07, 0.06])
    wrist, palm = np.array(p[3]), np.array(p[4])
    inward = np.array([-np.sign(wrist[0]) * 0.05, -0.04, 0.0])
    bone("Thumb_" + side, "Hand_" + side, (wrist + palm) / 2 + inward * 0.5, palm + inward * 1.6, 0.05)

# four simple arms: upper arm, forearm, hand
for tag, p in (("2_L", [(0.22, 0.22, 1.98), (0.37, 0.22, 2.17), (0.6, 0.19, 2.36), (0.72, 0.21, 2.55)]),
               ("3_L", [(0.3, 0.25, 1.78), (0.56, 0.28, 1.86), (0.8, 0.17, 2.05), (0.84, 0.1, 2.22)]),
               ("2_R", [(-0.22, 0.2, 1.98), (-0.36, 0.17, 2.17), (-0.46, 0.22, 2.42), (-0.43, 0.2, 2.6)]),
               ("3_R", [(-0.3, 0.3, 1.75), (-0.72, 0.35, 1.55), (-1.06, 0.25, 2.03), (-1.13, 0.23, 2.2)])):
    a, b = tag.split("_")
    chain([n + a + "_" + b for n in ("Arm", "ForeArm", "Hand")], "Chest", p, [0.09, 0.08, 0.09])

for side, p in (("L", [(0.13, 0, 1.12), (0.52, -0.2, 0.78), (0.45, 0.05, 0.4), (0.53, -0.05, 0.12), (0.62, -0.22, 0.03)]),
                ("R", [(-0.18, 0, 1.11), (-0.5, -0.2, 0.74), (-0.71, 0.18, 0.37), (-0.88, 0.04, 0.11), (-0.97, -0.13, 0.03)])):
    chain([n + "_" + side for n in ("Thigh", "Shin", "Hock", "Paw")], "Hips", p, [0.15, 0.12, 0.1, 0.1])

TAILS = [
    [(0.15, 0.25, 1.15), (0.6, 0.55, 1.25), (1.1, 0.8, 1.3), (1.52, 1.0, 1.52)],
    [(0.15, 0.25, 1.08), (0.6, 0.6, 0.95), (1.1, 0.85, 0.78), (1.52, 0.95, 0.75)],
    [(0.12, 0.25, 1.03), (0.55, 0.6, 0.7), (1.0, 0.85, 0.4), (1.5, 0.9, 0.38)],
    [(-0.15, 0.25, 1.18), (-0.6, 0.55, 1.4), (-1.05, 0.8, 1.6), (-1.48, 1.1, 1.9)],
    [(-0.15, 0.25, 1.12), (-0.65, 0.6, 1.12), (-1.1, 0.85, 1.2), (-1.5, 1.0, 1.35)],
    [(-0.12, 0.25, 1.05), (-0.6, 0.65, 0.85), (-1.05, 0.9, 0.65), (-1.5, 1.0, 0.72)],
    [(0.08, 0.25, 1.03), (0.35, 0.6, 0.75), (0.6, 0.9, 0.5), (0.75, 1.3, 0.6)],
    [(0, 0.25, 1.0), (-0.05, 0.55, 0.7), (-0.15, 0.9, 0.4), (-0.2, 1.3, 0.18)],
    [(-0.08, 0.25, 1.03), (-0.3, 0.6, 0.75), (-0.55, 0.9, 0.45), (-0.7, 1.35, 0.35)],
]
for i, p in enumerate(TAILS, 1):
    chain(["Tail%d_%d" % (i, k) for k in (1, 2, 3)], "Hips", p, [0.14, 0.22, 0.26])

NAMES = [b[0] for b in BONES]


def weights(v, f, smooth=12):
    """(points, bones) share of each bone. Points close to a bone take it; the rest take what reaches them first over the skin."""
    n = len(v)
    near = np.full((n, len(BONES)), np.inf)
    for i, (_, _, a, b, r) in enumerate(BONES):
        if r:
            t = np.clip((v - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            near[:, i] = np.linalg.norm(v - a - t[:, None] * (b - a), axis=1) / r
    label = np.where(near.min(1) < 1.0, near.argmin(1), -1)

    e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)
    both = np.concatenate([e, e[:, ::-1]])
    both = both[np.argsort(both[:, 0], kind="stable")]
    start = np.searchsorted(both[:, 0], np.arange(n + 1))
    other, length = both[:, 1].tolist(), np.linalg.norm(v[both[:, 0]] - v[both[:, 1]], axis=1).tolist()
    best = [0.0 if l >= 0 else np.inf for l in label]
    heap = [(0.0, i) for i in np.nonzero(label >= 0)[0].tolist()]
    heapq.heapify(heap)
    while heap:
        d, p = heapq.heappop(heap)
        if d > best[p]:
            continue
        for k in range(start[p], start[p + 1]):
            q, new = other[k], d + length[k]
            if new < best[q]:
                best[q], label[q] = new, label[p]
                heapq.heappush(heap, (new, q))
    label = np.where(label < 0, near.argmin(1), label)  # loose bits nothing reaches

    w = np.zeros((n, len(BONES)), np.float32)
    w[np.arange(n), label] = 1
    count = np.bincount(both[:, 0], minlength=n)[:, None].astype(np.float32)
    for _ in range(smooth):
        total = np.zeros_like(w)
        total[count[:, 0] > 0] = np.add.reduceat(w[both[:, 1]], start[:-1][count[:, 0] > 0], axis=0)
        w = np.where(count > 0, (w + total / np.maximum(count, 1)) / 2, w)

    # the lower jaw of the middle head: everything under the mouth line
    x, y, z = v.T
    jaw = (np.abs(x + 0.055) < 0.09) & (y < -0.16) & (z > 1.85) & (z < 1.93 + (y + 0.34) * 0.47)
    head, lower = NAMES.index("Head"), NAMES.index("Jaw")
    w[jaw, lower] += w[jaw, head]
    w[jaw, head] = 0

    drop = np.argsort(w, axis=1)[:, :-4]
    np.put_along_axis(w, drop, 0, axis=1)
    return w / w.sum(1, keepdims=True)


def turn(a, b):
    """The shortest rotation that takes direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    k, c = np.cross(a, b), a @ b
    kx = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    return np.eye(3) + kx + kx @ kx / (1 + c + 1e-9)


def matrices(pose):
    """4x4 per bone, rest position to posed. pose: {bone: direction it should point, or ("scale", factor)}."""
    out = {}
    for name, parent, head, tail, _ in BONES:
        m = out[parent] if parent else np.eye(4)
        want = pose.get(name)
        local = np.eye(4)
        if want is not None:
            if isinstance(want[0], str):
                r = np.eye(3) * want[1]
            else:
                # the wanted direction is in the model's space; undo what the parents already turned
                u, _, vt = np.linalg.svd(m[:3, :3])
                r = turn(tail - head, (u @ vt).T @ np.array(want, float))
            local[:3, :3] = r
            local[:3, 3] = head - r @ head
        out[name] = m @ local
    return out


def skin(v, w, pose):
    m = matrices(pose)
    h = np.c_[v, np.ones(len(v))]
    out = np.zeros_like(v)
    for i, name in enumerate(NAMES):
        on = w[:, i] > 0
        out[on] += w[on, i, None] * (h[on] @ m[name].T)[:, :3]
    return out


def aim(name, delta=(0, 0, 0)):
    """The bone's resting direction, nudged."""
    b = BONES[NAMES.index(name)]
    d = b[3] - b[2]
    return tuple(d / np.linalg.norm(d) + np.array(delta, float))


ARMS_CROSSED = {"Arm_L": (0.25, -0.65, -0.72), "ForeArm_L": (-0.95, -0.3, 0.08), "Hand_L": (-1, 0, 0.1),
                "Arm_R": (-0.25, -0.75, -0.62), "ForeArm_R": (0.95, -0.25, 0.2), "Hand_R": (1, 0, 0.15)}
HEAD_HANGS = {"Neck_L": (0.6, -0.4, 0.2), "Head_L": (0.55, -0.3, -0.78),
              "Neck_R": (-0.6, -0.4, 0.2), "Head_R": (-0.55, -0.3, -0.78)}
TAILS_FOLDED = {}
for i, p in enumerate(TAILS, 1):
    spread = (p[-1][0]) * 0.22
    for k, d in enumerate([(spread, 0.75, 0.3), (spread, 0.35, 0.95), (spread * 0.6, -0.1, 1.0)], 1):
        TAILS_FOLDED["Tail%d_%d" % (i, k)] = d


IDLE_SECONDS = 4.0


def idle(t):
    """The waiting pose at time t: arms crossed, side heads hanging, tails folded behind; he breathes and the tails sway."""
    pose = dict(ARMS_CROSSED, **HEAD_HANGS)
    breath = np.sin(2 * np.pi * t / IDLE_SECONDS)
    pose["Chest"] = ("scale", 1.0 + 0.012 * breath)
    pose["Belly"] = ("scale", 1.0 + 0.04 * breath)
    for side in ("L", "R"):
        pose["Head_" + side] = tuple(np.array(HEAD_HANGS["Head_" + side]) + [0, 0, 0.03 * np.sin(2 * np.pi * t / IDLE_SECONDS - 1)])
    for i in range(1, 10):
        for k in (1, 2, 3):
            wave = np.sin(2 * np.pi * t / IDLE_SECONDS - 0.9 * k + 0.7 * i)
            pose["Tail%d_%d" % (i, k)] = tuple(np.array(TAILS_FOLDED["Tail%d_%d" % (i, k)]) + [0.05 * wave, 0.03 * wave, 0])
    return pose
