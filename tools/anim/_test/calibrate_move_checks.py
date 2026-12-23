"""Runs move_checks.py on every real Star Rail move in the repo, clean and with planted faults, and prints how many fail.
The rule: at most 1 in 10 real moves may fail a check. Needs numpy and the clip reader of study E04. Reads files only.
Run: GAMEBOY_REPO=<repo> <python with numpy> tools/anim/_test/calibrate_move_checks.py
"""
import collections
import glob
import os
import re
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
os.environ.setdefault("GAMEBOY_REPO", REPO)
sys.path[:0] = [os.path.join(HERE, ".."), os.path.join(REPO, "docs/research/animation/results/E04-scripts")]
import numpy as np  # noqa: E402
import clipdata as cd  # noqa: E402
import move_checks as mc  # noqa: E402

BONES = [b for b in cd.MAIN]


def motion_of(cid, rot, pos, n):
    _, P = cd.fk_fast(cid, rot, pos, n, BONES)
    ch = cd.char(cid)
    ident = np.array([0, 0, 0, 1.0])
    rest = {b: np.tile(ch.rest_rot.get(b, ident), (1, 1)) for b in ch.order}
    _, R = cd.fk_fast(cid, rest, {}, 1, BONES)
    return {"fps": 60, "hip": float(R["Hips"][0][1]), "toe": float(min(R["LeftToes"][0][1], R["RightToes"][0][1])),
            "bones": {b: {"pos": P[b].tolist(), "rot": (rot[b] if b in rot else np.tile(ch.rest_rot.get(b, ident), (n, 1))).tolist()}
                      for b in BONES if b in P}}


def marks():
    out = {}
    for path in glob.glob(os.path.join(REPO, "content/clip_marks/*.tres")):
        cid = os.path.basename(path)[:-5]
        for clip, nums in re.findall(r'"imported/(\w+)": PackedFloat32Array\(([^)]*)\)', open(path, encoding="utf-8").read()):
            out[cid, clip] = [float(x) for x in nums.split(",") if x.strip()]
    return out


def spread(name, values):
    if values:
        print("%-34s n %3d  10%% %.2f  25%% %.2f  half %.2f  75%% %.2f  90%% %.2f" % ((name, len(values)) + tuple(np.percentile(values, (10, 25, 50, 75, 90)))))


def main():
    hits, table, seen = marks(), collections.defaultdict(collections.Counter), set()
    peaks, offs, slid, share, fails, body = [], [], [], [], [], []
    for moment, cid, clip in cd.catalog():
        if (cid, clip) in seen or moment == "ultimate":
            continue
        seen.add((cid, clip))
        rot0, pos0, n0 = cd.sample(cid, clip)
        group = "quiet" if moment in mc.C["quiet_moments"] else "attack" if moment in mc.C["strike_moments"] else "other"
        for fault in (None, "pop", "snap", "jitter", "twos"):
            rot, pos, n = rot0, pos0, n0
            if fault:
                rot, pos, n, _ = cd.fault(fault, rot0, pos0, n0, np.random.default_rng(zlib.crc32(("%s/%s/%s" % (cid, clip, fault)).encode())))
            m = motion_of(cid, rot, pos, n)
            lines, _ = mc.motion_checks(m, moment, mc.Where([]))
            c = table[group, fault or "clean"]
            c["clips"] += 1
            c["FAIL"] += any(x == "FAIL" for x, _ in lines)
            c["WARN"] += bool(lines) and not any(x == "FAIL" for x, _ in lines)
            if fault:
                continue
            fails += [(cid, clip, moment, t[:110]) for x, t in lines if x == "FAIL"]
            if group == "attack":
                body.append(mc.body_change(m)[0])
                sp = mc.limb_speeds(m)
                share.append(max(f for f, _, _ in mc.slides(m)))
                for hit in hits.get((cid, clip), [])[:1]:
                    f = round(hit * 60)
                    a = max(0, f - 8)
                    best = max(sp, key=lambda k: max(sp[k][a:f + 5], default=0))
                    w = sp[best][a:f + 5]
                    if w:
                        peaks.append(max(w))
                        top = a + w.index(max(w))
                        end = top
                        while end < len(sp[best]) - 1 and sp[best][end] > .35 * max(w):
                            end += 1
                        offs.append(0 if top - 1 <= f <= end + 1 else f - end if f > end else top - f)
            if group == "quiet":
                slid.append(max(f for f, _, _ in mc.slides(m)))
    for key in sorted(table):
        print("%-7s %-7s" % key, dict(table[key]))
    for x in fails:
        print("  clean clip fails:", *x)
    spread("strike speed (hip heights/s)", peaks)
    spread("frames hit is off the swing", offs)
    spread("foot slide in attacks (hip heights)", share)
    spread("body change (hip heights)", body)
    spread("foot slide in quiet clips", slid)


if __name__ == "__main__":
    main()
