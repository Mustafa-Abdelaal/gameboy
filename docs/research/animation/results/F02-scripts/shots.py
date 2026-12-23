#!/usr/bin/env python3
"""F02: measure every shot of the Star Rail ultimate camera tracks baked into this repo.

    python3 -I shots.py content/presentation/camera/tracks/archer_ultimate.tres [...more] [--hero-height 1.7] [--json out.json]

Reads a CameraTrack .tres (text) only; runs nothing from it. Space: the hero's own model space,
feet at the origin, +Z the way the hero faces, +Y up (see game/content_types/camera_track.gd).
Per shot (frames between cuts, 60 per second) it prints:
  frames, seconds, vertical field of view (start, end), camera distance to the hero's chest point,
  camera height, which side of the hero the camera is on (0 = in front, 180 = behind),
  pitch (negative = looking down), how far the camera travels and turns, peak speeds,
  roll, and how much of the screen height a 1.7 m hero would fill if centred.
The "chest point" is (0, 1.2, 0): a fixed guess at a standing hero's chest, so distances and
the screen share are rough wherever the hero has moved (Star Rail moves the hero in some shots).
"""
import json
import math
import re
import sys

CHEST = (0.0, 1.2, 0.0)


def arr(text, key):
    m = re.search(r"^%s = Packed\w+\((.*)\)$" % key, text, re.M)
    if not m or not m.group(1).strip():
        return []
    return [float(v) for v in m.group(1).split(",")]


def vec3(flat):
    return [tuple(flat[i:i + 3]) for i in range(0, len(flat), 3)]


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def length(a):
    return math.sqrt(a[0] ** 2 + a[1] ** 2 + a[2] ** 2)


def norm(a):
    n = length(a) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def angle(a, b):
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(norm(a), norm(b))))))


def side_angle(p):
    """0 = camera in front of the hero (+Z), 90 = to a side, 180 = behind."""
    return math.degrees(math.atan2(abs(p[0]), p[2])) if (p[0] or p[2]) else 0.0


def measure(path, hero_h):
    text = open(path).read()
    name = re.search(r'^id = &"(.*)"$', text, re.M).group(1)
    end = int((re.search(r"^end_frame = (\d+)", text, re.M) or [0, 0])[1]) if re.search(r"^end_frame", text, re.M) else 0
    pos = vec3(arr(text, "positions"))
    look = vec3(arr(text, "looks"))
    roll = arr(text, "rolls")
    fov = arr(text, "fovs")
    cuts = [int(v) for v in arr(text, "cuts")]
    skips = [int(v) for v in arr(text, "skips")]
    n = len(pos)
    edges = [0] + cuts + [n]
    shots = []
    for s in range(len(edges) - 1):
        a, b = edges[s], edges[s + 1]  # frames a .. b-1
        idx = range(a, b)
        speeds = [length(sub(pos[i + 1], pos[i])) * 60 for i in range(a, b - 1)]
        turns = [angle(look[i], look[i + 1]) for i in range(a, b - 1)]
        travel = sum(length(sub(pos[i + 1], pos[i])) for i in range(a, b - 1))
        dists = [length(sub(pos[i], CHEST)) for i in idx]
        # screen share of a hero_h tall hero at the chest distance (vertical fov)
        share = [hero_h / (2 * dists[k] * math.tan(math.radians(fov[i]) / 2)) for k, i in enumerate(idx)]
        # is the camera looking at the hero? angle between view and the line to the chest
        aim = [angle(look[i], sub(CHEST, pos[i])) for i in idx]
        pitch = [math.degrees(math.asin(max(-1, min(1, look[i][1])))) for i in idx]
        # ease: mean speed in first, middle and last third
        third = max(1, len(speeds) // 3)
        ease = [round(sum(x) / max(len(x), 1), 2) for x in (speeds[:third], speeds[third:-third] or speeds, speeds[-third:])]
        shot = {
            "track": name, "shot": s + 1, "from": a, "to": b - 1, "frames": b - a, "seconds": round((b - a) / 60, 2),
            "plays": "yes" if (end == 0 or a <= end) and not any(sk_a <= a < sk_b for sk_a, sk_b in zip(skips[0::2], skips[1::2])) else "no",
            "fov_start": round(fov[a], 1), "fov_end": round(fov[b - 1], 1), "fov_min": round(min(fov[a:b]), 1), "fov_max": round(max(fov[a:b]), 1),
            "dist_start": round(dists[0], 2), "dist_end": round(dists[-1], 2),
            "height_start": round(pos[a][1], 2), "height_end": round(pos[b - 1][1], 2),
            "side_start": round(side_angle(pos[a]), 0), "side_end": round(side_angle(pos[b - 1]), 0),
            "orbit_deg": round(abs(math.degrees(math.atan2(pos[b - 1][0], pos[b - 1][2]) - math.atan2(pos[a][0], pos[a][2]))) % 360, 0),
            "pitch_start": round(pitch[0], 0), "pitch_end": round(pitch[-1], 0),
            "aim_off_start": round(aim[0], 0), "aim_off_end": round(aim[-1], 0),
            "travel_m": round(travel, 2), "peak_speed_ms": round(max(speeds) if speeds else 0, 2),
            "turn_total_deg": round(angle(look[a], look[b - 1]), 0), "peak_turn_deg_per_frame": round(max(turns) if turns else 0, 2),
            "roll_start": round(roll[a], 1), "roll_end": round(roll[b - 1], 1), "roll_max_abs": round(max(abs(r) for r in roll[a:b]), 1),
            "hero_share_start": round(share[0], 2), "hero_share_end": round(share[-1], 2),
            "speed_thirds_ms": ease,
        }
        shots.append(shot)
    return {"track": name, "frames": n, "end_frame": end, "cuts": cuts, "skips": skips}, shots


def main():
    args = sys.argv[1:]
    hero_h = 1.7
    out = None
    if "--hero-height" in args:
        i = args.index("--hero-height"); hero_h = float(args[i + 1]); del args[i:i + 2]
    if "--json" in args:
        i = args.index("--json"); out = args[i + 1]; del args[i:i + 2]
    allshots, heads = [], []
    for p in args:
        h, s = measure(p, hero_h)
        heads.append(h)
        allshots += s
        print("== %s: %d frames (%.2f s), cuts %s, plays to %s, skips %s" % (h["track"], h["frames"], h["frames"] / 60, h["cuts"], h["end_frame"] or "end", h["skips"]))
        for x in s:
            print("  shot %d  f%d-%d (%d f, %.2f s, plays %s)  fov %.1f->%.1f  dist %.1f->%.1f m  height %.1f->%.1f  side %d->%d  pitch %d->%d  aimoff %d->%d"
                  % (x["shot"], x["from"], x["to"], x["frames"], x["seconds"], x["plays"], x["fov_start"], x["fov_end"], x["dist_start"], x["dist_end"],
                     x["height_start"], x["height_end"], x["side_start"], x["side_end"], x["pitch_start"], x["pitch_end"], x["aim_off_start"], x["aim_off_end"]))
            print("          travel %.2f m, peak %.2f m/s, speed thirds %s, turn %d deg (peak %.2f/f), orbit %d deg, roll %.1f->%.1f (max %.1f), hero share %.2f->%.2f"
                  % (x["travel_m"], x["peak_speed_ms"], x["speed_thirds_ms"], x["turn_total_deg"], x["peak_turn_deg_per_frame"], x["orbit_deg"],
                     x["roll_start"], x["roll_end"], x["roll_max_abs"], x["hero_share_start"], x["hero_share_end"]))
    if out:
        json.dump({"tracks": heads, "shots": allshots}, open(out, "w"), indent=1)


if __name__ == "__main__":
    main()
