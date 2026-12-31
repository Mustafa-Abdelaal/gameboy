#!/usr/bin/env python3
"""Compare one of our moves with the game's own source clip, joint by joint (run through tools/anim/clip_diff.sh).

    tools/anim/clip_diff.sh <hero or skin id> <our clip> <source> [--time A-B=C-D[,...]] [--step 0.05] [--json out.json]

- <our clip>, <source>  a clip name ("Archer_Heavy_Shot", or "imported/Ani_Skill02" to name the library). <source> may
                        also be a raw exported Unity .anim file: it is converted into a scratch folder and deleted again.
- --time  our seconds A-B are matched with the source's seconds C-D, stretched evenly. Several pairs with commas.
          Without it the whole of our clip is matched with the whole source clip.
- --rig   the hero's rigged .glb (only for a .anim source). Default pipeline/<id>/work/<id>_rigged.glb, here or in the main folder.

Both clips are read on the same model. Angles are degrees; places are measured from the hips, along the way the hips
face, in percent of body height, so where the hero stands or looks does not matter ("body facing" lists that by itself).
Nothing in the game is written.
"""
import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# One "noticeable" difference of each unit: the table is sorted by how many of these a measure is apart.
NOTICEABLE = {"deg": 15.0, "%": 5.0}
AXES = (("to his right", "to his left"), ("higher", "lower"), ("in front", "behind"))


# ---- angle maths (tested by tools/anim/_test/test_clip_diff.py)

def sub(a, b):
    return [a[i] - b[i] for i in range(3)]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(a):
    n = math.sqrt(dot(a, a))
    return [x / n for x in a] if n > 1e-9 else [0.0, 0.0, 0.0]


def joint_angle(a, joint, b):
    """Degrees inside the joint between the bones to a and to b: 180 = straight."""
    return math.degrees(math.acos(max(-1.0, min(1.0, dot(unit(sub(a, joint)), unit(sub(b, joint)))))))


def wrap(deg):
    return (deg + 180.0) % 360.0 - 180.0


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz]


def turn_nod_tilt(q):
    """A rotation of a body facing +z as (turn to his left, chin down, top towards his right), degrees."""
    x, y, z, w = q
    m02 = 2 * (x * z + y * w)
    m22 = 1 - 2 * (x * x + y * y)
    m12 = 2 * (y * z - x * w)
    m10 = 2 * (x * y + z * w)
    m11 = 1 - 2 * (x * x + z * z)
    return (math.degrees(math.atan2(m02, m22)), math.degrees(math.asin(max(-1.0, min(1.0, -m12)))),
            math.degrees(math.atan2(m10, m11)))


def quat_angle(a, b):
    return math.degrees(2 * math.acos(min(1.0, abs(sum(x * y for x, y in zip(a, b))))))


def measure(frame, height):
    """One moment -> {name: (unit, value)}; value is a number, or [right, up, forward] for a place."""
    up = [0.0, 1.0, 0.0]
    across = sub(frame["RightUpperLeg"], frame["LeftUpperLeg"])
    right = unit([across[0], 0.0, across[2]])
    forward = cross(up, right)

    def local(v):
        return [dot(v, right), dot(v, up), dot(v, forward)]

    out = {}
    for side, s in (("left", "Left"), ("right", "Right")):
        out[side + " elbow angle"] = ("deg", joint_angle(frame[s + "UpperArm"], frame[s + "LowerArm"], frame[s + "Hand"]))
        out[side + " knee angle"] = ("deg", joint_angle(frame[s + "UpperLeg"], frame[s + "LowerLeg"], frame[s + "Foot"]))
    chest = frame["ChestTurn"]
    head = qmul([-chest[0], -chest[1], -chest[2], chest[3]], frame["HeadTurn"])    # the head as the neck turns it
    for name, v in zip(("head turn (+ his left)", "head nod (+ chin down)", "head tilt (+ his right)"), turn_nod_tilt(head)):
        out[name] = ("deg", v)
    spine = local(sub(frame["Neck"], frame["Hips"]))
    out["trunk lean forward"] = ("deg", math.degrees(math.atan2(spine[2], spine[1])))
    out["trunk lean to his right"] = ("deg", math.degrees(math.atan2(spine[0], spine[1])))
    out["body facing (+ his left)"] = ("deg", math.degrees(math.atan2(forward[0], forward[2])))
    for name, bone in (("head", "Head"), ("left elbow", "LeftLowerArm"), ("right elbow", "RightLowerArm"),
                       ("left hand", "LeftHand"), ("right hand", "RightHand"), ("left foot", "LeftFoot"), ("right foot", "RightFoot")):
        out[name + " place"] = ("%", [100.0 * x / height for x in local(sub(frame[bone], frame["Hips"]))])
    return out


def difference(unit_name, ours, theirs):
    if unit_name == "%":
        return math.dist(ours, theirs)
    return abs(wrap(ours - theirs))


def compare(ours, theirs, height, our_times, their_times):
    """Rows, biggest difference first."""
    a = [measure(f, height) for f in ours]
    b = [measure(f, height) for f in theirs]
    rows = []
    for name, (unit_name, _v) in a[0].items():
        diffs = [difference(unit_name, x[name][1], y[name][1]) for x, y in zip(a, b)]
        k = max(range(len(diffs)), key=diffs.__getitem__)
        mean = sum(diffs) / len(diffs)
        rows.append({"measure": name, "unit": unit_name, "mean": mean, "worst": diffs[k], "our_time": our_times[k],
                     "source_time": their_times[k], "ours": a[k][name][1], "source": b[k][name][1],
                     "score": mean / NOTICEABLE[unit_name]})
    rows.sort(key=lambda r: -r["score"])
    return rows


def words(r):
    """The worst moment of a row in words."""
    if r["unit"] == "deg":
        return "ours %.0f, source %.0f" % (r["ours"], r["source"])
    parts = []
    for i, d in enumerate(sub(r["ours"], r["source"])):
        if abs(d) >= NOTICEABLE["%"] / 2:
            parts.append("%.0f%% %s" % (abs(d), AXES[i][0 if d > 0 else 1]))
    return "ours is " + ", ".join(parts) if parts else "same place"


def sample_times(spec, step, our_length, their_length):
    """'A-B=C-D,...' (or None: all of both) -> matching lists of our and their times."""
    pairs = []
    if spec:
        for piece in spec.split(","):
            m = re.fullmatch(r"\s*([\d.]+)-([\d.]+)=([\d.]+)-([\d.]+)\s*", piece)
            if not m:
                sys.exit("clip_diff: --time wants A-B=C-D (our seconds = source seconds), got '%s'" % piece)
            pairs.append([float(x) for x in m.groups()])
    else:
        pairs.append([0.0, our_length, 0.0, their_length])
    ours, theirs = [], []
    for a, b, c, d in pairs:
        n = max(1, round(abs(b - a) / step))
        for k in range(n + 1):
            ours.append(round(a + (b - a) * k / n, 4))
            theirs.append(round(c + (d - c) * k / n, 4))
    return ours, theirs


# ---- running it

def hero_model(cid):
    """(hero id, res:// model scene) of a hero or skin id."""
    if os.path.isfile(os.path.join(ROOT, "assets/characters/%s/%s_model.tscn" % (cid, cid))):
        return cid, "res://assets/characters/%s/%s_model.tscn" % (cid, cid)
    skin = os.path.join(ROOT, "content/skins/%s.tres" % cid)
    if os.path.isfile(skin):
        with open(skin, encoding="utf-8") as f:
            m = re.search(r'type="PackedScene"[^\n]*path="(res://assets/characters/([^/"]+)/[^"]+)"', f.read())
        if m:
            return m.group(2), m.group(1)
    sys.exit("clip_diff: no hero or skin '%s'" % cid)


def find_clip(hero, name):
    """'clip' or 'library/clip' -> (the res:// libraries that may hold it, clip). The Godot half takes the first that does."""
    folder = os.path.join(ROOT, "assets/characters", hero)
    libs = ["%s_anims.res" % hero, "%s_imported.res" % hero]
    libs += sorted(f for f in os.listdir(folder) if f.startswith(hero + "_") and f.endswith(".res") and f not in libs)
    if "/" in name:
        lib, name = name.split("/", 1)
        libs = ["%s_%s.res" % (hero, lib)]
    found = ["res://assets/characters/%s/%s" % (hero, lib) for lib in libs if os.path.isfile(os.path.join(folder, lib))]
    if not found:
        sys.exit("clip_diff: no library for clip '%s' of %s" % (name, hero))
    return found, name


def res(path):
    return "res://" + os.path.relpath(path, ROOT)


def run(cmd):
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, errors="replace")
    out = p.stdout + p.stderr
    if p.returncode != 0 or "SCRIPT ERROR" in out or "Parse Error" in out:
        sys.exit("clip_diff: failed (%d): %s\n%s" % (p.returncode, " ".join(cmd), out[-4000:]))
    return out


def godot(args):
    return run(["tools/godot.sh", "headless", "--script"] + args)


def find_rig(hero, given):
    if given:
        return os.path.abspath(given)
    rel = "pipeline/%s/work/%s_rigged.glb" % (hero, hero)
    common = run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"]).strip()
    for base in (ROOT, os.path.dirname(common)):    # work/ is not in git: a helper's folder may not have it
        if os.path.isfile(os.path.join(base, rel)):
            return os.path.join(base, rel)
    sys.exit("clip_diff: no rigged model %s (tools/pipeline.sh convert %s, or --rig=<file.glb>)" % (rel, hero))


def convert(hero, anim_file, rig, scratch):
    """A raw Unity .anim -> ([res:// scratch library], clip name), the way the game's clips were imported."""
    if not os.path.isfile(anim_file):
        sys.exit("clip_diff: no such file " + anim_file)
    glb = os.path.join(scratch, "source.glb")
    run(["python3", "-I", "tools/anim/unity_anim_to_glb.py", find_rig(hero, rig), glb, os.path.abspath(anim_file), "--fps", "60"])
    lib = os.path.join(scratch, "source.res")
    run(["tools/anim/import_clip.sh", hero, glb, "--name", "Source", "--bonemap", "pipeline/%s/bonemap.json" % hero,
         "--fps", "60", "--fingers", "--no-root-motion", "--no-clearance", "--no-attach", "--no-record", "--out-lib", res(lib)])
    return [res(lib)], "Source"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("hero")
    ap.add_argument("ours")
    ap.add_argument("source")
    ap.add_argument("--time")
    ap.add_argument("--step", type=float, default=0.05)
    ap.add_argument("--json")
    ap.add_argument("--rig")
    a = ap.parse_args()
    hero, model = hero_model(a.hero)
    scratch = os.path.join(ROOT, ".godot", "clip_diff", str(os.getpid()))    # git and the editor skip .godot
    os.makedirs(scratch, exist_ok=True)
    try:
        ours = find_clip(hero, a.ours)
        if a.source.endswith(".anim"):
            source = convert(hero, a.source, a.rig, scratch)
        else:
            source = find_clip(hero, a.source)
        job = os.path.join(scratch, "job.json")
        out = os.path.join(scratch, "out.json")

        def dump(our_times, their_times):
            with open(job, "w", encoding="utf-8") as f:
                json.dump({"model": model, "out": res(out), "ours": {"libs": ours[0], "clip": ours[1], "times": our_times},
                           "source": {"libs": source[0], "clip": source[1], "times": their_times}}, f)
            if os.path.exists(out):
                os.remove(out)
            godot(["res://tools/anim/clip_diff.gd", "--", res(job)])
            with open(out, encoding="utf-8") as f:
                return json.load(f)

        if a.time:
            our_times, their_times = sample_times(a.time, a.step, 0, 0)
        else:    # the lengths are only known to Godot
            d = dump([], [])
            our_times, their_times = sample_times(None, a.step, d["ours"]["length"], d["source"]["length"])
        d = dump(our_times, their_times)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)

    lengths = d["ours"]["length"], d["source"]["length"]
    for label, times, length in (("our", our_times, lengths[0]), ("source", their_times, lengths[1])):
        if max(times) > length + 0.001:
            print("WARNING: the %s clip is only %.2f s long; later times hold its last pose." % (label, length))
    rows = compare(d["ours"]["frames"], d["source"]["frames"], d["height"], our_times, their_times)
    name = os.path.splitext(os.path.basename(a.source))[0]
    print("\nOURS %s (%.2f s)  vs  SOURCE %s (%.2f s), %d moments. Angles in degrees (elbow and knee: 180 = straight), "
          "places in %% of body height from the hips." % (a.ours, lengths[0], name, lengths[1], len(our_times)))
    print("%-26s %9s %9s  %-13s %s" % ("measure (biggest first)", "mean off", "worst off", "at ours/src s", "at the worst moment"))
    for r in rows:
        u = "deg" if r["unit"] == "deg" else "%"
        print("%-26s %5.0f %-3s %5.0f %-3s  %5.2f / %-5.2f %s" %
              (r["measure"], r["mean"], u, r["worst"], u, r["our_time"], r["source_time"], words(r)))
    big = [r for r in rows if r["score"] >= 1]
    summary = "%d of %d measures differ noticeably on average (%.0f degrees or %.0f%% of height)" % (
        len(big), len(rows), NOTICEABLE["deg"], NOTICEABLE["%"])
    if big:
        summary += "; biggest: " + ", ".join("%s %.0f %s" % (r["measure"], r["mean"], r["unit"]) for r in big[:3])
    print("\nSUMMARY: " + summary + ".")
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump({"ours": a.ours, "source": name, "lengths": lengths, "summary": summary, "rows": rows}, f, indent=1)


if __name__ == "__main__":
    main()
