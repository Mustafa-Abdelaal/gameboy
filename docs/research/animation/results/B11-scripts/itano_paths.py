#!/usr/bin/env python3
"""B11 test T1: missile paths seen through this game's attack camera.

Builds straight and "Itano style" missile paths from a hero's hand to the enemy, projects them
through the battle camera (content/presentation/battle_presentation.tres + camera/attack_track.tres,
read by hand on 2026-12-23) and measures what the player would see, 60 frames a second, 1920x1080.
Writes the paths to a JSON file that itano_render.gd draws in Godot.

Usage: python3 -I itano_paths.py <out.json>
Changes nothing in the repo. Random numbers use a fixed seed, so the run repeats exactly.
"""
import json
import math
import sys

import numpy as np

FPS = 60
W, H = 1920, 1080
# --- battle layout and attack shot (values copied from the .tres files) ---
PARTY_CENTER = np.array([-3.3, 0.0, -0.3])
ENEMY_CENTER = np.array([6.6, 0.0, -6.2])
ENEMY_SPACING = np.array([3.3, 0.0, 0.8])
SHOT = dict(back=4.2, height=3.4, side=3.6, look_share=0.4, look_height=-0.5, roll=3.0, fov=45.5)
UP = np.array([0.0, 1.0, 0.0])


def norm(v):
    return v / np.linalg.norm(v)


def camera(anchor, toward):
    d = toward - anchor
    d[1] = 0.0
    d = norm(d)
    right = norm(np.cross(d, UP))
    pos = anchor - d * SHOT["back"] + UP * SHOT["height"] + right * SHOT["side"]
    look = anchor + (toward - anchor) * SHOT["look_share"] + UP * SHOT["look_height"]
    z = norm(pos - look)               # Godot camera looks down -Z
    x = norm(np.cross(UP, z))
    y = np.cross(z, x)
    r = math.radians(-SHOT["roll"])    # transform_for: rotated(b.z, -roll)
    x, y = x * math.cos(r) + y * math.sin(r), -x * math.sin(r) + y * math.cos(r)
    return pos, look, np.stack([x, y, z])


def project(p, cam):
    pos, _, basis = cam
    rel = basis @ (p - pos)
    depth = -rel[2]
    if depth <= 0.05:
        return None, depth
    f = (H / 2) / math.tan(math.radians(SHOT["fov"]) / 2)   # vertical fov kept (Godot default)
    return np.array([W / 2 + rel[0] / depth * f, H / 2 - rel[1] / depth * f]), depth


def bezier(p0, p1, p2, p3, s):
    u = 1 - s
    return u**3 * p0 + 3 * u * u * s * p1 + 3 * u * s * s * p2 + s**3 * p3


def build_path(p0, p1, p2, p3, wobble, turns, phase, n=400):
    """Dense 3D samples of one path, with a spiral that dies out at the target."""
    s = np.linspace(0, 1, n)
    pts = np.array([bezier(p0, p1, p2, p3, t) for t in s])
    if wobble > 0:
        tang = np.gradient(pts, axis=0)
        out = []
        for i, t in enumerate(s):
            tg = norm(tang[i])
            a = norm(np.cross(tg, UP))
            b = np.cross(a, tg)
            r = wobble * math.sin(math.pi * t) * (1 - t) ** 0.5
            ang = phase + turns * 2 * math.pi * t
            out.append(pts[i] + r * (math.cos(ang) * a + math.sin(ang) * b))
        pts = np.array(out)
    return pts


def retime(pts, frames, cam, warp):
    """Positions on each frame. warp: None = even speed in metres; 'ease_in' = slow start;
    'itano' = Itano's depth rule (near 2x faster, far 4x slower than the middle of the picture);
    'near_only' = near 2x faster, far not slowed."""
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1)
    if warp in ("itano", "near_only"):
        depths = np.array([project(p, cam)[1] for p in pts[:-1]])
        d_near, d_mid, d_far = np.percentile(depths, [10, 50, 90])
        k = np.ones_like(depths)
        near = depths < d_mid
        k[near] = 2.0 ** np.clip((d_mid - depths[near]) / max(d_mid - d_near, 1e-6), 0, 1)
        if warp == "itano":
            far = depths > d_mid
            k[far] = 0.25 ** np.clip((depths[far] - d_mid) / max(d_far - d_mid, 1e-6), 0, 1)
        seg = seg / k                   # time spent on a piece = length / speed factor
    cum = np.concatenate([[0], np.cumsum(seg)])
    cum /= cum[-1]
    out = []
    for f in range(frames + 1):
        u = f / frames
        if warp == "ease_in":
            u = u * u
        elif warp == "ease_out":
            u = 1 - (1 - u) * (1 - u)
        i = np.searchsorted(cum, u)
        i = min(max(i, 1), len(pts) - 1)
        a = (u - cum[i - 1]) / max(cum[i] - cum[i - 1], 1e-9)
        out.append(pts[i - 1] + (pts[i] - pts[i - 1]) * a)
    return np.array(out)


def measure(frames_pts, cam):
    scr, depth = [], []
    for p in frames_pts:
        s, d = project(p, cam)
        scr.append(s)
        depth.append(d)
    ok = [s is not None and 0 <= s[0] <= W and 0 <= s[1] <= H for s in scr]
    steps, turns = [], []
    for i in range(1, len(scr)):
        if scr[i] is None or scr[i - 1] is None:
            continue
        steps.append(float(np.linalg.norm(scr[i] - scr[i - 1])))
    for i in range(2, len(scr)):
        if any(v is None for v in (scr[i], scr[i - 1], scr[i - 2])):
            continue
        a, b = scr[i - 1] - scr[i - 2], scr[i] - scr[i - 1]
        if np.linalg.norm(a) > 1 and np.linalg.norm(b) > 1:
            c = np.dot(a, b) / np.linalg.norm(a) / np.linalg.norm(b)
            turns.append(math.degrees(math.acos(max(-1, min(1, c)))))
    return dict(
        screen=[None if s is None else [round(float(s[0]), 1), round(float(s[1]), 1)] for s in scr],
        step_median=float(np.median(steps)), step_max=float(np.max(steps)),
        step_first5=float(np.mean(steps[:5])), step_last3=float(np.mean(steps[-3:])),
        turn_median=float(np.median(turns)) if turns else 0.0,
        min_depth=float(min(depth)), off_screen=int(len(ok) - sum(ok)),
    )


def main():
    out_path = sys.argv[1]
    rng = np.random.default_rng(11)
    anchor = PARTY_CENTER.copy()
    toward = ENEMY_CENTER.copy()
    cam = camera(anchor.copy(), toward.copy())
    d = norm(np.array([toward[0] - anchor[0], 0, toward[2] - anchor[2]]))
    right = norm(np.cross(d, UP))
    cam_side = -right if np.dot(cam[0] - anchor, right) < 0 else right   # the side the camera is on
    start = anchor + UP * 1.3 + d * 0.3
    target = toward + UP * 1.0
    dist = float(np.linalg.norm(target - start))

    variants = {}
    straight = build_path(start, start + (target - start) / 3, start + 2 * (target - start) / 3, target, 0, 0, 0)
    variants["A_straight_even"] = [retime(straight, 30, cam, None)]
    variants["B_straight_ease_in"] = [retime(straight, 30, cam, "ease_in")]
    back = build_path(target, target + (start - target) / 3, target + 2 * (start - target) / 3, start, 0, 0, 0)
    variants["G_enemy_to_hero_even"] = [retime(back, 30, cam, None)]
    variants["H_enemy_to_hero_ease_out"] = [retime(back, 30, cam, "ease_out")]
    for name, warp, spin in (("C_itano_full", "itano", True), ("D_itano_near_only", "near_only", True),
                             ("E_curves_even", None, False), ("F_curves_ease_in", "ease_in", True)):
        rng = np.random.default_rng(11)
        paths = []
        for i in range(8):
            frames = int(rng.integers(34, 51))           # some faster, some slower (Itano)
            lift = rng.uniform(1.0, 3.0)
            spread = rng.uniform(-3.0, 3.0)
            toward_cam = rng.uniform(0.5, 2.0)
            p1 = start + UP * lift * 1.5 + right * spread + cam_side * toward_cam - d * 0.5
            p2 = target + UP * rng.uniform(0.5, 2.5) + right * rng.uniform(-2.0, 2.0) - d * rng.uniform(1.0, 3.0)
            pts = build_path(start, p1, p2, target, rng.uniform(0.3, 0.8) if spin else 0.0,
                             rng.uniform(0.75, 1.5), rng.uniform(0, 2 * math.pi))
            paths.append(retime(pts, frames, cam, warp))
        variants[name] = paths

    report = {"camera_position": cam[0].round(3).tolist(), "camera_look": cam[1].round(3).tolist(),
              "fov": SHOT["fov"], "start": start.round(3).tolist(), "target": target.round(3).tolist(),
              "distance_m": round(dist, 2), "variants": {}}
    print("start-target distance %.2f m; camera at %s" % (dist, cam[0].round(2)))
    print("%-20s %5s %6s %6s %6s %6s %6s %6s %6s %5s" % ("variant", "n", "stepMd", "stepMx", "first5", "last3",
                                                          "turnMd", "minDep", "arrive", "off"))
    for name, paths in variants.items():
        ms = [measure(p, cam) for p in paths]
        arrive = [len(p) - 1 for p in paths]
        row = dict(
            n=len(paths),
            step_median=round(float(np.median([m["step_median"] for m in ms])), 1),
            step_max=round(float(max(m["step_max"] for m in ms)), 1),
            step_first5=round(float(np.median([m["step_first5"] for m in ms])), 1),
            step_last3=round(float(np.median([m["step_last3"] for m in ms])), 1),
            turn_median=round(float(np.median([m["turn_median"] for m in ms])), 1),
            min_depth=round(float(min(m["min_depth"] for m in ms)), 2),
            arrive_first=min(arrive), arrive_last=max(arrive),
            off_screen_frames=int(sum(m["off_screen"] for m in ms)),
        )
        xs = [s[0] for m in ms for s in m["screen"] if s]
        ys = [s[1] for m in ms for s in m["screen"] if s]
        row["cover_w"] = round((max(xs) - min(xs)) / W, 2)
        row["cover_h"] = round((max(ys) - min(ys)) / H, 2)
        print("%-20s %5d %6.1f %6.1f %6.1f %6.1f %6.1f %6.2f %3d-%-3d %4d  cover %.2f x %.2f" % (
            name, row["n"], row["step_median"], row["step_max"], row["step_first5"], row["step_last3"],
            row["turn_median"], row["min_depth"], row["arrive_first"], row["arrive_last"],
            row["off_screen_frames"], row["cover_w"], row["cover_h"]))
        report["variants"][name] = dict(summary=row, paths=[p.round(4).tolist() for p in paths],
                                        screen=[m["screen"] for m in ms])
    with open(out_path, "w") as fh:
        json.dump(report, fh)


if __name__ == "__main__":
    main()
