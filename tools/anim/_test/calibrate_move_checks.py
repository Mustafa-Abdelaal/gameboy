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
import move_look as ml  # noqa: E402

BONES = [b for b in cd.MAIN]
FINGERS = [s + p for s in ("Left", "Right") for p in ("MiddleIntermediate", "MiddleDistal")]


def motion_of(cid, rot, pos, n):
    _, P = cd.fk_fast(cid, rot, pos, n, BONES + [b for b in FINGERS if b in cd.char(cid).order])
    ch = cd.char(cid)
    ident = np.array([0, 0, 0, 1.0])
    rest = {b: np.tile(ch.rest_rot.get(b, ident), (1, 1)) for b in ch.order}
    _, R = cd.fk_fast(cid, rest, {}, 1, BONES)
    return {"fps": 60, "hip": float(R["Hips"][0][1]), "toe": float(min(R["LeftToes"][0][1], R["RightToes"][0][1])),
            "tips": {s: (2 * P[s + "MiddleDistal"] - P[s + "MiddleIntermediate"]).tolist() for s in ("Left", "Right") if s + "MiddleDistal" in P},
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


def look():
    """The look questions (move_look.py) on real attacks: how many each one would wrongly answer "no". A check may be in
    move_limits.json "look" / "fail" only when that is at most 1 in 20."""
    import json
    index = json.load(open(os.path.join(REPO, "tools/anim/index/star_rail_in_game.json"), encoding="utf-8"))
    kinds = r"/Ani_(Skill0[124]|Skill2[12]|MazeAttack01|MazeSkill01|Strike|Skill01toSkill02|Skill02toSkill01|Skill01_V2)$"
    clips = [(c, k) for m, c, k in cd.catalog() if m in ("basic", "light", "heavy", "followup")]
    clips += [tuple(x["id"].split("/")) for x in index if x["blows"] and re.search(kinds, x["id"])]
    hits = marks()
    hits.update({tuple(x["id"].split("/")): [x["blows"][0]["contact"]] for x in index if x["blows"] and tuple(x["id"].split("/")) not in hits})
    wrong, n_clips = collections.Counter(), 0
    for cid, clip in dict.fromkeys(clips):
        rot, pos, n = cd.sample(cid, clip)
        m = motion_of(cid, rot, pos, n)
        n_clips += 1
        wrong["first is not last"] += ml.ends_apart(m) > ml.L["ends_apart"]
        wrong["no pull back"] += bool(hits.get((cid, clip))) and not ml.pulled(ml.pull_back(m, round(hits[cid, clip][0] * 60)))
        wrong["face hidden"] += ml.face_covered(m)[0] > ml.L["face_s"]
        wrong["foot off the floor"] += abs(ml.off_floor(m, [(0, n)])[0]) > ml.L["floor_m"]
        wrong["arm inside"] += ml.longest([ml.in_body(m, i) for i in range(n)])[0] > ml.L["inside_s"]
    print("look questions, wrongly \"no\" on %d real attacks:" % n_clips, dict(wrong))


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
    look()
