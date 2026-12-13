#!/usr/bin/env python3
"""Find the bone map (which bone is the knee, the wrist ...) of a rigged file by comparing it with the templates
in tools/anim/bonemaps/, so nobody has to confirm it by hand when the skeleton is a known one.

    python3 -I tools/anim/match_bonemap.py <file.glb|.gltf|.fbx> <id> [--out path.json] [--template NAME] [--anims-out list.json] [--quiet]

- One template matches (all its required bones exist in the file, plus two sanity checks: left and right arms
  on opposite sides, and each knee between hip and ankle in height) -> writes pipeline/<id>/bonemap.json with
  "checked": true and "source": "template:<name>". Exit code 0.
- Otherwise it writes the best guess with "checked": false, prints why, exit code 3. A person must look at it.
Fingers and toes are optional: the map contains the ones the file has.
.glb is read directly; .fbx and .gltf are read through headless Godot (tools/anim/list_bones.gd).
Standard library only. The file is untrusted data: it is only read, never run.
"""
import glob
import json
import math
import os
import re
import struct
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEMPLATE_DIR = os.path.join(ROOT, "tools", "anim", "bonemaps")
REQUIRED = ["Hips", "Spine", "Head"] + [s + b for s in ("Left", "Right") for b in
            ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]


def norm(n):
    """'mixamorig:LeftArm' / 'mixamorig_LeftArm' / 'Left Arm' -> 'leftarm'."""
    if ":" in n:
        n = n.rsplit(":", 1)[1]
    low = n.lower()
    if low.startswith("mixamorig"):
        low = low[9:]
    return re.sub(r"[^a-z0-9]", "", low)


# ---------------------------------------------------------------- reading skeletons

def _mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def _node_matrix(n):
    if "matrix" in n:
        m = n["matrix"]
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    sx, sy, sz = n.get("scale", [1, 1, 1])
    tx, ty, tz = n.get("translation", [0, 0, 0])
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[0][0] * sx, r[0][1] * sy, r[0][2] * sz, tx], [r[1][0] * sx, r[1][1] * sy, r[1][2] * sz, ty],
            [r[2][0] * sx, r[2][1] * sy, r[2][2] * sz, tz], [0, 0, 0, 1]]


def read_glb_json(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] == b"glTF":
        off = 12
        while off < len(data):
            ln, kind = struct.unpack("<II", data[off:off + 8])
            if kind == 0x4E4F534A:
                return json.loads(data[off + 8:off + 8 + ln])
            off += 8 + ln + (-ln % 4)
        raise ValueError("no JSON chunk in " + path)
    return json.loads(data.decode("utf-8"))


def skeleton_from_glb(path):
    j = read_glb_json(path)
    nodes = j.get("nodes", [])
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    skins = j.get("skins", [])
    if not skins:
        raise ValueError("the file has no skin (no skeleton)")
    joints = max(skins, key=lambda s: len(s["joints"]))["joints"]
    cache = {}

    def world(i):
        if i not in cache:
            m = _node_matrix(nodes[i])
            cache[i] = _mat_mul(world(parent[i]), m) if i in parent else m
        return cache[i]
    jset = set(joints)
    bones = []
    for i in joints:
        p = parent.get(i)
        while p is not None and p not in jset:
            p = parent.get(p)
        m = world(i)
        bones.append({"name": nodes[i].get("name", "node%d" % i), "parent": nodes[p].get("name", "") if p is not None else "",
                      "pos": [m[0][3], m[1][3], m[2][3]]})
    anims = [a.get("name", "") for a in j.get("animations", [])]
    return {"bones": bones, "animations": anims}


def skeleton_from_godot(path):
    rel = os.path.relpath(os.path.abspath(path), ROOT)
    tmp = None
    if rel.startswith(".."):  # Godot must be able to open it: copy into the project's scratch folder
        os.makedirs(os.path.join(ROOT, "pipeline", "_tmp_match"), exist_ok=True)
        tmp = os.path.join(ROOT, "pipeline", "_tmp_match", os.path.basename(path))
        subprocess.run(["cp", "-f", path, tmp], check=True)
        rel = os.path.relpath(tmp, ROOT)
    try:
        out = subprocess.run([os.path.join(ROOT, "tools", "godot.sh"), "headless", "--script", "res://tools/anim/list_bones.gd",
                              "--", "--file=res://" + rel.replace(os.sep, "/")], capture_output=True, text=True, timeout=300).stdout
    finally:
        if tmp:
            os.remove(tmp)
            try:
                os.rmdir(os.path.dirname(tmp))
            except OSError:
                pass
    for line in out.splitlines():
        if line.startswith("BONES_JSON "):
            return json.loads(line[len("BONES_JSON "):])
    raise ValueError("Godot could not read the skeleton of " + path)


def read_skeleton(path):
    ext = path.lower().rsplit(".", 1)[-1]
    if ext == "glb":
        return skeleton_from_glb(path)
    return skeleton_from_godot(path)


# ---------------------------------------------------------------- matching

def load_templates():
    out = []
    for p in sorted(glob.glob(os.path.join(TEMPLATE_DIR, "*.json"))):
        with open(p) as f:
            d = json.load(f)
        if "map" in d:
            d.setdefault("name", os.path.basename(p)[:-5])
            out.append(d)
    return out


def apply_template(t, skel):
    """Returns (map humanoid->real bone name, missing required humanoid names, extra missing optional count)."""
    by_exact = {b["name"] for b in skel["bones"]}
    by_norm = {}
    for b in skel["bones"]:
        by_norm.setdefault(norm(b["name"]), b["name"])
    m, optional_missing = {}, 0
    for h, bone in t["map"].items():
        real = bone if bone in by_exact else by_norm.get(norm(bone))
        if real:
            m[h] = real
        elif h not in REQUIRED:
            optional_missing += 1
    missing = [h for h in REQUIRED if h not in m or h not in t["map"]]
    return m, missing, optional_missing


def sanity(m, skel):
    """List of problems (empty = fine)."""
    pos = {b["name"]: b["pos"] for b in skel["bones"]}
    problems = []
    la, ra = pos[m["LeftUpperArm"]][0], pos[m["RightUpperArm"]][0]
    if la * ra >= 0 and abs(la - ra) > 1e-6 or abs(la - ra) < 1e-6:
        problems.append("left and right upper arm are on the same side (x %.3f and %.3f)" % (la, ra))
    elif abs(la) > 1e-6 and la < 0:
        problems.append("note: the left arm is at negative x (%.3f); the file faces the other way or is mirrored. Check the sheet" % la)
    # the up axis: the one where hips-to-head distance is the largest
    hp, hd = pos[m["Hips"]], pos[m["Head"]]
    axis = max(range(3), key=lambda a: abs(hd[a] - hp[a]))
    for s in ("Left", "Right"):
        hip, knee, ank = (pos[m[s + k]][axis] for k in ("UpperLeg", "LowerLeg", "Foot"))
        lo, hi = min(hip, ank), max(hip, ank)
        if not (lo <= knee <= hi):
            problems.append("%s knee (%s) is not between the hip and the ankle in height" % (s.lower(), m[s + "LowerLeg"]))
    return problems


def best_guess(skel, id_, path):
    """No template: use propose_bonemap.py (glb only), else the closest template with what it found."""
    if path.lower().endswith((".glb", ".gltf")):
        tmp = os.path.join(ROOT, "pipeline", "_tmp_match_guess.json")
        r = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools", "pipeline", "propose_bonemap.py"), path, tmp],
                           capture_output=True, text=True)
        if r.returncode == 0 and os.path.exists(tmp):
            with open(tmp) as f:
                d = json.load(f)
            os.remove(tmp)
            return d.get("map", {}), "propose_bonemap.py (name hints)"
    best, best_t = {}, None
    for t in load_templates():
        m, _, _ = apply_template(t, skel)
        if len(m) > len(best):
            best, best_t = m, t["name"]
    return best, "closest template " + str(best_t)


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opts = {}
    for i, a in enumerate(argv):
        if a in ("--out", "--template", "--anims-out") and i + 1 < len(argv):
            opts[a[2:]] = argv[i + 1]
            args.remove(argv[i + 1])
    if len(args) < 2:
        print(__doc__)
        return 2
    path, id_ = args[0], args[1]
    out = opts.get("out", os.path.join(ROOT, "pipeline", id_, "bonemap.json"))
    try:
        skel = read_skeleton(path)
    except (ValueError, OSError) as e:
        print("Cannot read a skeleton from %s: %s" % (path, e))
        return 4
    if "anims-out" in opts:
        with open(opts["anims-out"], "w") as f:
            json.dump(skel.get("animations", []), f)
    say = (lambda *a: None) if "--quiet" in argv else print
    say("skeleton: %d bones" % len(skel["bones"]))
    results = []
    for t in load_templates():
        if "template" in opts and t["name"] != opts["template"]:
            continue
        m, missing, opt_missing = apply_template(t, skel)
        if missing:
            say("  template %-14s no: missing %s" % (t["name"], ", ".join(missing[:6]) + (" ..." if len(missing) > 6 else "")))
            results.append((len(missing), t, m, missing, []))
            continue
        probs = [p for p in sanity(m, skel)]
        hard = [p for p in probs if not p.startswith("note:")]
        say("  template %-14s %s (%d bones mapped%s)" % (t["name"], "YES" if not hard else "no: " + "; ".join(hard), len(m),
                                                       "" if not opt_missing else ", %d optional ones not in the file" % opt_missing))
        for p in probs:
            if p.startswith("note:"):
                say("    " + p)
        results.append((0 if not hard else 1, t, m, [], hard))
    good = [r for r in results if r[0] == 0]
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    if good:
        good.sort(key=lambda r: -len(r[2]))
        _, t, m, _, _ = good[0]
        data = {"name": id_, "checked": True, "source": "template:" + t["name"],
                "about": "Matched automatically by tools/anim/match_bonemap.py against the template '%s'." % t["name"], "map": m}
        with open(out, "w") as f:
            json.dump(data, f, indent=1)
            f.write("\n")
        say("MATCHED template '%s' (%d bones). Wrote %s (checked: true)" % (t["name"], len(m), out))
        return 0
    guess, how = best_guess(skel, id_, path)
    data = {"name": id_, "checked": False, "source": "guess:" + how,
            "about": "NO template matched. Best guess from " + how + ". Check every line, then set checked to true.", "map": guess}
    with open(out, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    results.sort(key=lambda r: (r[0], len(r[3])))
    if results:
        r = results[0]
        say("NO TEMPLATE MATCHED. Closest: '%s' (%s)" % (r[1]["name"], ("missing " + ", ".join(r[3])) if r[3] else "; ".join(r[4])))
    say("Wrote a GUESS to %s (checked: false, %d bones, from %s). Look at it, fix it, set checked to true." % (out, len(guess), how))
    say("To make it automatic next time, copy the checked file into tools/anim/bonemaps/<name>.json.")
    return 3


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
