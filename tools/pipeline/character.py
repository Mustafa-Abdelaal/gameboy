#!/usr/bin/env python3
"""One command for any humanoid model (not Star Rail):  tools/pipeline.sh character <file> [options]   (guide: docs/pipeline/character-command.md)

    tools/pipeline.sh character <model file | id> [--id <id>] [--from <step>] [--only <step>]
                                [--answer key=value ...] [--verbose]

Runs the steps in order and skips the ones already done (record: pipeline/<id>/character_state.json). When it needs a choice
it prints ONE question, saves where it stopped and exits with code 3; answer with --answer and run it again.
Exit codes: 0 done, 3 a question is waiting, 1 a step failed (a broken tool: the log tail and a hint are printed), 2 bad usage.

Steps: 1 inspect, 2 rig, 3 import, 4 textures, 5 anims, 6 stock, 7 body, 8 cloth, 9 moves, 10 marks, 11 data, 12 check.
Questions (key: what): drop (junk pieces), facing (does he face the camera), mixamo (the rigged file, models with no skeleton),
bonemap (own bone names: is the map right), textures (no pictures in the file), weapon (what he holds, when the names do not say),
set (a different shared move set than the weapon kind gives).

It reuses the pipeline's own commands (tools/pipeline/pipeline.py), the shared move library (tools/anim/apply_move_set.sh)
and the hit marks, cloth and body tools of the Star Rail runner (tools/pipeline/hsr.py). Choices live in
tools/pipeline/character_defaults.json. Standard library only; the plain helpers at the top need no other file
(tests: tools/pipeline/test_character.py).
"""
import json
import math
import os
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from glb_compare import glb_height, read_glb  # noqa: E402
DEFAULTS_PATH = os.path.join(HERE, "character_defaults.json")

STEPS = [
    ("inspect", "manifest, check the model, front picture, junk pieces"),
    ("rig", "skeleton: convert + bone map (own skeleton) or Mixamo + attach (none)"),
    ("style", "not from Star Rail: make the look fit (soft shading, calmer textures, ink line)"),
    ("import", "Godot import, model scene"),
    ("textures", "colour pictures present"),
    ("anims", "the nine standard clips, number checks, the skin"),
    ("stock", "the stock clip library"),
    ("body", "body profile"),
    ("cloth", "default cloth for loose hair / skirt bones found by name"),
    ("moves", "shared move set picked by weapon kind (fit to the body)"),
    ("marks", "hit marks of the attacks"),
    ("data", "character, placeholder moves (numbers from Archer's templates), pending_roster"),
    ("check", "ready check, board row, motion meter, sheets, report"),
]
STEP_NAMES = [s[0] for s in STEPS]
WEAPON_KINDS = ["sword", "two_handed_sword", "dual_blades", "staff", "spear", "bow", "gun", "none"]
ASK_KEYS = ("drop", "facing", "mixamo", "bonemap", "textures", "weapon", "set")
FINGER_BONE_KEYS = ("Hips", "Head")


def load_defaults(path=DEFAULTS_PATH):
    with open(path) as f:
        return json.load(f)


# ---------------------------------------------------------------- plain helpers (tested)

def slug_id(file_name):
    """A pipeline id from a model file name: 'Gintoki Gintama.gltf' -> 'gintoki_gintama'; starts with a letter."""
    stem = os.path.splitext(os.path.basename(file_name))[0].lower()
    s = re.sub(r"[^a-z0-9]+", "_", stem).strip("_")
    if not s:
        s = "character"
    if not s[0].isalpha():
        s = "c_" + s
    return s


def valid_id(s):
    return bool(re.fullmatch(r"[a-z][a-z0-9_]*", s or ""))


def parse_args(argv):
    o = {"target": None, "id": None, "from": None, "only": None, "answers": [], "verbose": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--id", "--from", "--only", "--answer"):
            if i + 1 >= len(argv):
                raise ValueError("%s needs a value" % a)
            v = argv[i + 1]
            if a == "--answer":
                if "=" not in v:
                    raise ValueError("--answer needs key=value, for example --answer weapon=sword")
                k, val = v.split("=", 1)
                if k not in ASK_KEYS:
                    raise ValueError("unknown answer key '%s'. Keys: %s" % (k, ", ".join(ASK_KEYS)))
                o["answers"].append((k, val))
            else:
                o[a[2:]] = v
            i += 2
        elif a == "--verbose":
            o["verbose"] = True
            i += 1
        elif a.startswith("-"):
            raise ValueError("unknown option " + a)
        elif o["target"] is None:
            o["target"] = a
            i += 1
        else:
            raise ValueError("one model file only (got '%s' and '%s')" % (o["target"], a))
    if o["target"] is None:
        raise ValueError("a model file (or the id of a character already started) is needed")
    if o["id"] is not None and not valid_id(o["id"]):
        raise ValueError("--id must be lowercase letters, digits and underscores")
    for k in ("from", "only"):
        if o[k] is not None and o[k] not in STEP_NAMES:
            raise ValueError("unknown step '%s'. Steps: %s" % (o[k], ", ".join(STEP_NAMES)))
    if o["from"] and o["only"]:
        raise ValueError("use --from or --only, not both")
    return o


def facing_turn(facing):
    """Degrees to turn the model, from inspect.json's `facing` text. Only an explicit back-to-camera text turns it;
    the picture check (front.png) is the real test and the `facing` answer fixes it."""
    f = (facing or "").lower()
    if f.startswith("+y") or "back toward the camera" in f or "faces away" in f:
        return 180
    return 0


def junk_candidates(insp, min_verts=1):
    """Pieces that may be junk (a scooter, a pile floating below the feet): the far-away and below-the-feet pieces of inspect.json.
    [{"name", "verts", "why"}], below-feet first. The owner decides which to drop (a weapon is a far piece too)."""
    out, seen = [], set()
    for key, why in (("below_feet_pieces", "floats below the feet"), ("far_pieces", "sticks out far from the body"), ("side_pieces", "sticks out to the side")):
        for p in insp.get(key, []) or []:
            n = p.get("name")
            if n and n not in seen and p.get("verts", 0) >= min_verts:
                seen.add(n)
                out.append({"name": n, "verts": p.get("verts", 0), "why": why, "low": p.get("low"), "high": p.get("high")})
    return out


def parse_drop_answer(value, candidates):
    """The node names an answer to the `drop` question means: 'none', 'all', or comma-separated name parts (a part that fits
    exactly one candidate, such as 'S_SKIN.017'; 'S_SKIN.017-022' is not understood: list them)."""
    v = (value or "").strip()
    if v.lower() in ("none", "", "no"):
        return []
    names = [c["name"] for c in candidates]
    if v.lower() == "all":
        return names
    out = []
    for part in [p.strip() for p in v.split(",") if p.strip()]:
        hits = [n for n in names if n == part] or [n for n in names if n.endswith(part)] or [n for n in names if part in n]
        if not hits:
            raise ValueError("'%s' matches none of the pieces (%s)" % (part, ", ".join(names)))
        for h in hits:
            if h not in out:
                out.append(h)
    return out


def detect_weapon_kind(names, patterns):
    """The weapon kind the node, mesh and bone names suggest, or None. names: list of strings. Patterns are tried in order and
    must start at the beginning of a word (not inside a longer one: 'elbow' is not a bow)."""
    low = [n.lower() for n in names]
    for pat, kind in patterns:
        rx = re.compile("(?<![a-z])(?:%s)" % pat)  # a word starts here: 'bow' is no hit in 'elbow'
        if any(rx.search(n) for n in low):
            return kind
    return None


def move_set_spec(kind, defaults, override=None):
    """The apply_move_set.sh spec for a weapon kind: '<set>,ultimate=<move>'. override replaces it whole."""
    if override:
        return override
    w = defaults["weapon_kinds"].get(kind)
    if not w:
        raise ValueError("no move set for weapon kind '%s'" % kind)
    return "%s,ultimate=%s" % (w["set"], w["ultimate"])


# ---- bones of a .glb (for the bone map check)

def _mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def _quat_mat(q):
    x, y, z, w = q
    return [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]


def glb_bones(gltf):
    """{bone name: (parent bone name or None, (x, y, z) in the model's space)} of the first skin, from the glTF json."""
    nodes = gltf["nodes"]
    joints = gltf["skins"][0]["joints"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    world = {}

    def local(n):
        t = n.get("translation", [0, 0, 0])
        r = _quat_mat(n.get("rotation", [0, 0, 0, 1]))
        s = n.get("scale", [1, 1, 1])
        return t, [[r[i][j] * s[j] for j in range(3)] for i in range(3)]

    def get(i):
        if i in world:
            return world[i]
        t, m = local(nodes[i])
        if i in parent:
            pt, pm_ = get(parent[i])
            pos = [pt[k] + sum(pm_[k][j] * t[j] for j in range(3)) for k in range(3)]
            mat = _mat_mul(pm_, m)
        else:
            pos, mat = list(t), m
        world[i] = (pos, mat)
        return world[i]

    js = set(joints)
    out = {}
    for j in joints:
        p = parent.get(j)
        while p is not None and p not in js:  # parent = the nearest ancestor that is a bone
            p = parent.get(p)
        out[nodes[j]["name"]] = (nodes[p]["name"] if p is not None else None, tuple(get(j)[0]))
    return out


def is_ancestor(bones, anc, name):
    cur = bones.get(name, (None,))[0]
    while cur is not None:
        if cur == anc:
            return True
        cur = bones.get(cur, (None,))[0]
    return False


def bonemap_report(bmap, bones, d):
    """(lines, problems): the key lines of a bone map with where each bone is, and what is wrong by the numbers.
    bmap: {humanoid name: model bone}; bones: glb_bones(); d: defaults."""
    lines, problems = [], []
    pos = {}
    for key in d["bonemap_key_bones"]:
        b = bmap.get(key)
        if b is None:
            lines.append("%-14s = (not mapped)" % key)
            problems.append("%s is not mapped" % key)
        elif b not in bones:
            lines.append("%-14s = %s (this bone is not in the model)" % (key, b))
            problems.append("%s -> %s: the model has no such bone" % (key, b))
        else:
            p = bones[b][1]
            pos[key] = p
            lines.append("%-14s = %-18s x %+.2f  y %+.2f  z %+.2f" % (key, b, p[0], p[1], p[2]))
    for part in ("UpperArm", "UpperLeg"):
        l, r = pos.get("Left" + part), pos.get("Right" + part)
        if l and r and (l[0] > 0) == (r[0] > 0):
            problems.append("Left%s and Right%s are on the same side of the body (x %+.2f and %+.2f)" % (part, part, l[0], r[0]))
    chains = (("LeftUpperLeg", "LeftLowerLeg", "LeftFoot"), ("LeftUpperArm", "LeftLowerArm", "LeftHand"))
    for chain in chains:
        names = [bmap.get(k) for k in chain]
        if all(n in bones for n in names):
            if not (is_ancestor(bones, names[0], names[1]) and is_ancestor(bones, names[1], names[2])):
                problems.append("%s is not above %s above %s in the bone hierarchy" % chain)
    ut, kn, ft = pos.get("LeftUpperLeg"), pos.get("LeftLowerLeg"), pos.get("LeftFoot")
    if ut and kn and ft:
        thigh, shin = math.dist(ut, kn), math.dist(kn, ft)
        if thigh > 0:
            ratio = shin / thigh
            if not d["bonemap_shin_over_thigh_min"] <= ratio <= d["bonemap_shin_over_thigh_max"]:
                problems.append("shin is %.2f times the thigh (a knee is about in the middle: this one may be an ankle or a helper bone)" % ratio)
        if not (ft[1] < kn[1] < ut[1]):
            problems.append("hip, knee and foot are not in height order (y %.2f, %.2f, %.2f)" % (ut[1], kn[1], ft[1]))
    h, hd = pos.get("Hips"), pos.get("Head")
    if h and hd and hd[1] <= h[1]:
        problems.append("the head is not above the hips")
    return lines, problems


# ---- cloth: bones found by name

def cloth_roots(bones, families, min_len=2):
    """{family name: [first bone of each chain]}. A chain starts at a bone whose name fits the family pattern and whose parent does not.
    A fitting bone with one child starts a chain itself; with several children each child does (the fitting bone stays keyed).
    A chain needs min_len bones in a row with one child each (as cloth_setup.py walks it). bones: {name: (parent, pos)}."""
    kids = {}
    for n, (p, _pos) in bones.items():
        kids.setdefault(p, []).append(n)

    def chain_len(b):
        n = 1
        while len(kids.get(b, [])) == 1 and n < 64:
            b = kids[b][0]
            n += 1
        return n

    out = {}
    taken = set()
    for fam in families:
        rx = re.compile(fam["pattern"], re.I)
        for n in bones:  # the file's order
            if not rx.search(n) or n in taken:
                continue
            p = bones[n][0]
            if p is not None and rx.search(p):
                continue
            starts = [n] if len(kids.get(n, [])) == 1 else list(kids.get(n, []))
            for s in starts:
                if chain_len(s) >= min_len and s not in taken:
                    out.setdefault(fam["name"], []).append(s)
                    taken.add(s)
    return out


def build_cloth_cfg(roots_by_family, height_m, lim):
    """pipeline/<id>/cloth.json content: the numbers of the Star Rail families, scaled by height (as tools/pipeline/cloth_propose.py)."""
    def num(x):
        return float("%.3g" % x)
    scale = height_m / lim["cloth_reference_height_m"]
    groups = []
    for fam in lim["cloth_families"]:
        roots = roots_by_family.get(fam["name"])
        if roots:
            groups.append({"name": fam["name"], "roots": "^(%s)$" % "|".join(re.escape(r) for r in roots),
                           "stiffness": fam["stiffness"], "drag": fam["drag"], "gravity": fam["gravity"], "radius": num(fam["radius"] * scale)})
    if not groups:
        return None
    colliders = [{"bone": c["bone"], "radius": num(c["radius"] * scale), "height": num(c["height"] * scale),
                  "offset": [num(v * scale) for v in c["offset"]]} for c in lim["cloth_colliders"]]
    return {"about": "Proposed by tools/pipeline/character.py: chains found by bone NAME (families of content/clip_marks/hsr_guess_limits.tres), "
                     "numbers scaled by height %.2f m. Read by tools/pipeline/cloth_setup.py. Edit freely: an existing file is never rewritten." % height_m,
            "shared": {"gravity_direction": [0, -1, 0], "end_bone_length": lim["cloth_end_bone_length"], "end_bone_direction": "from_parent", "center": "character"},
            "groups": groups, "colliders": colliders}


def patch_pending_roster(text):
    """Add `pending_roster = true` after the id line of a character .tres (once)."""
    if re.search(r"^pending_roster\s*=", text, re.M):
        return re.sub(r"^pending_roster\s*=.*$", "pending_roster = true", text, flags=re.M)
    return re.sub(r'^(id = &"[^"]*")$', r"\1\npending_roster = true", text, count=1, flags=re.M)


# ---------------------------------------------------------------- the runner (needs the pipeline)

H = None  # the hsr module (manifest helpers, Question, Failure), set by load_runner()
HL = None  # hsr_late


def load_runner():
    global H, HL
    import hsr as _h
    import hsr_late as _hl
    H, HL = _h, _hl
    return _h


class Ctx:
    def __init__(self, pm, opts, state, cid):
        self.pm, self.opts, self.state, self.id = pm, opts, state, cid
        self.say = pm.say
        self.defaults = load_defaults()

    @property
    def manifest_path(self):
        return os.path.join(self.pm.pdir(self.id), "manifest.json")

    @property
    def state_path(self):
        return os.path.join(self.pm.pdir(self.id), "character_state.json")

    @property
    def glb(self):
        return self.pm.work(self.id, self.id + "_rigged.glb")

    def manifest(self):
        return json.load(open(self.manifest_path))

    def save_manifest(self, m):
        self.pm.write_json(self.manifest_path, m)

    def command(self, extra=""):
        src = self.state["args"].get("file") or self.id
        s = "tools/pipeline.sh character %s" % ('"%s"' % src if " " in src else src)
        if self.id != slug_id(src):
            s += " --id " + self.id
        return s + (" " + extra if extra else "")


def rel(p):
    return p.replace(os.sep, "/")


def run_text(cmd, log=None, timeout=None):
    p = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=timeout)
    text = p.stdout + p.stderr
    if log:
        os.makedirs(os.path.dirname(log), exist_ok=True)
        with open(log, "w") as f:
            f.write("$ " + " ".join(cmd) + "\n" + text)
    return p.returncode, text


def qlog(ctx, name):
    return ctx.pm.work(ctx.id, "logs", "character_%s.log" % name)


def skin_path(ctx):
    return "content/skins/%s_default.tres" % ctx.id


def model_res(ctx):
    return "res://" + rel(ctx.pm.adir(ctx.id, ctx.id + "_model.tscn"))


def lib_res(ctx):
    return "res://" + rel(ctx.pm.adir(ctx.id, ctx.id + "_imported.res"))


def pm_quiet(ctx, fn, *a):
    return H.quiet(ctx, fn, *a)


# ---- step 1: inspect

def step_inspect(ctx):
    pm = ctx.pm
    notes = []
    if not os.path.exists(ctx.manifest_path):
        src = ctx.state["args"].get("file")
        if not src or not os.path.exists(src):
            raise H.Failure("the model file '%s' does not exist" % src, "Give the path of a .glb, .gltf, .fbx, .blend or .obj file, short, from the repo folder.")
        pm_quiet(ctx, pm.cmd_init, ctx.id, [src])
        notes.append("manifest made from " + src)
    m = ctx.manifest()
    pm_quiet(ctx, pm.cmd_inspect, ctx.id, [])
    insp = pm.read_json(pm.work(ctx.id, "inspect.json"), {})
    apply_early(ctx)
    m = ctx.manifest()
    v = insp.get("verdict", {})
    front = pm.work(ctx.id, "inspect_renders", "front.png")
    notes.append("verdict %s; %d bones, height %.2f m; textures: %s" % (v.get("status"), insp.get("bone_count", 0), insp.get("height", 0), insp.get("textures")))
    notes += ["warning: " + w for w in v.get("warnings", [])]
    # which way he faces: the text of inspect.json is the guess; a person looks at front.png (a face = fine) and answers `facing`
    H.set_auto(m, ["turn_y_degrees"], facing_turn(insp.get("facing")), "inspect.json says: %s" % insp.get("facing"))
    notes.append("LOOK at %s: a face means all is well; the back of the head means answer --answer facing=back" % front)
    # junk pieces
    found, _ = H.get_path(m, ["character", "drop"])
    cands = junk_candidates(insp, ctx.defaults["junk_min_vertices"])
    if cands and not found:
        ctx.save_manifest(m)
        lines = ["%s (%d vertices, %s%s)" % (c["name"], c["verts"], c["why"], ", y %.2f to %.2f" % (c["low"][1], c["high"][1]) if c.get("low") and c.get("high") else "") for c in cands]
        raise H.Question("inspect", "These pieces may be junk (a scooter, food, a stand) or the hero's own hair, cloak or weapon:\n    - " + "\n    - ".join(lines) +
                         "\n  Which to drop? Never drop body, hair, face, clothes or his weapon. Answer none, all, or part of the names, comma separated (e.g. S_SKIN.017,S_SKIN.018).",
                         ["none", "all"], ["character", "drop"], "drop", {"candidates": cands})
    if not cands:
        H.set_default(m, ["character", "drop"], "none")
    ctx.save_manifest(m)
    return {"outputs": [pm.work(ctx.id, "inspect.json"), front], "notes": notes}


# ---- step 2: rig

def bonemap_question(ctx, bm, data):
    gltf = read_glb(ctx.glb)[0]
    bones = glb_bones(gltf)
    lines, problems = bonemap_report(data["map"], bones, ctx.defaults)
    text = ("The model has its own bone names, so %s is a guess from the names. The key lines:\n    %s\n  Left and right: the two sides must be on opposite sides of the body "
            "(a _L bone at negative x is normal when the raw file faces away from the camera: check front.png). Knee is the middle leg bone, foot the ankle.\n" %
            (bm, "\n    ".join(lines)))
    text += "  Automatic checks: " + ("all fine" if not problems else "PROBLEMS: " + "; ".join(problems) + ". Fix the file by hand before answering yes.") + "\n  Is the map right?"
    return text, problems


def step_rig(ctx):
    pm = ctx.pm
    m = ctx.manifest()
    insp = pm.read_json(pm.work(ctx.id, "inspect.json"), {})
    status = insp.get("verdict", {}).get("status")
    notes = []
    if status == "already_rigged":
        pm_quiet(ctx, pm.cmd_convert, ctx.id, [])
        kind = pm.naming(ctx.id)
        bm = pm.bonemap_path(ctx.id)
        if kind != "mixamo":
            if not os.path.exists(bm):
                code = pm.run(["python3", "tools/pipeline/propose_bonemap.py", ctx.glb, bm], qlog(ctx, "bonemap"))
                if code != 0 or not os.path.exists(bm):
                    pm.say(pm.tail(qlog(ctx, "bonemap")))
                    raise H.Failure("propose_bonemap.py exit code %d" % code, "Is the model's skeleton a humanoid? Write pipeline/%s/bonemap.json by hand (see pipeline/gintoki/bonemap.json)." % ctx.id)
            apply_early(ctx)
            data = pm.read_json(bm)
            if not data.get("checked"):
                text, problems = bonemap_question(ctx, bm, data)
                raise H.Question("rig", text, ["yes"], ["character", "bonemap"], "bonemap", {"problems": problems})
        pm_quiet(ctx, pm.cmd_bonemap, ctx.id, [])
        notes.append("skeleton kept (%s bone names)%s" % (kind or "own", "" if kind == "mixamo" else "; bone map checked: " + bm))
        outputs = [ctx.glb]
    else:
        pm_quiet(ctx, pm.cmd_prep, ctx.id, [])
        mix = pm.mixamo_path(ctx.id)
        if not os.path.exists(mix):
            apply_early(ctx)
            given = H.get_path(ctx.manifest(), ["character", "mixamo"])[1]
            if not given or not os.path.exists(given):
                instr = pm_quiet(ctx, pm.cmd_mixamo, ctx.id, [])
                raise H.Question("rig", "The model has no skeleton (verdict %s). The rigging needs a person on mixamo.com (about 5 minutes). Exactly what to do:\n%s\n  When the rigged FBX is saved, give its path." %
                                 (status, instr or "run tools/pipeline.sh mixamo %s and follow it" % ctx.id), [], ["character", "mixamo"], "mixamo")
            pm_quiet(ctx, pm.cmd_mixamo_done, ctx.id, [given])
        pm_quiet(ctx, pm.cmd_attach, ctx.id, [])
        notes.append("rigged by Mixamo (%s), pieces put back (pipeline/%s/work/attach_report.json)" % (mix, ctx.id))
        outputs = [ctx.glb, pm.work(ctx.id, "attach_report.json")]
    gltf = read_glb(ctx.glb)[0]
    notes.append("%d bones, %d meshes" % (len(gltf["skins"][0]["joints"]), len(gltf.get("meshes", []))))
    return {"outputs": outputs, "notes": notes}


# ---- steps 3 and 4: import, textures

def step_style(ctx):
    pm = ctx.pm
    pm_quiet(ctx, pm.cmd_style, ctx.id, [], ctx.opts.get("only") == "style")
    preset = os.path.join("content", "presentation", "toon", ctx.id + "_toon.tres")
    if os.path.exists(preset) and ctx.manifest().get("style", {}).get("enabled"):
        return {"outputs": [preset], "notes": ["Star Rail look applied; compare with tools/pipeline/style_compare.sh %s compare" % ctx.id]}
    return {"outputs": [], "notes": ["no restyle (the line above says why, with --verbose)"]}


def step_import(ctx):
    pm = ctx.pm
    pm_quiet(ctx, pm.cmd_import, ctx.id, [])
    pm_quiet(ctx, pm.cmd_model, ctx.id, [])
    return {"outputs": [pm.adir(ctx.id, ctx.id + ".glb"), pm.adir(ctx.id, ctx.id + "_model.tscn")], "notes": ["imported into Godot with the humanoid bone map; model scene written"]}


def step_textures(ctx):
    gltf = read_glb(ctx.glb)[0]
    mats = gltf.get("materials", [])
    textured = [x for x in mats if x.get("pbrMetallicRoughness", {}).get("baseColorTexture")]
    m = ctx.manifest()
    notes = ["%d of %d materials have a colour picture" % (len(textured), len(mats))]
    if not textured and H.get_path(m, ["character", "textures"])[1] != "none":
        raise H.Question("textures", "The model has no colour pictures (%d materials, none textured): it will be flat colours. Accept it? (Finding the pictures is not automatic yet: "
                         "put them in the model file, or answer none to go on)" % len(mats), ["none"], ["character", "textures"], "choice")
    notes.append("toon look: from the style step" if ctx.manifest().get("style", {}).get("enabled")
                 else "no toon look: this model keeps its imported materials")
    return {"outputs": [], "notes": notes}


# ---- steps 5 and 6: anims, stock

def step_anims(ctx):
    pm = ctx.pm
    pm_quiet(ctx, pm.cmd_anims, ctx.id, [])
    pm_quiet(ctx, pm.cmd_qa, ctx.id, [])
    pm_quiet(ctx, pm.cmd_wire, ctx.id, [])
    return {"outputs": [skin_path(ctx)], "notes": ["nine standard clips built, number checks passed, skin written"]}


def step_stock(ctx):
    pm = ctx.pm
    pm_quiet(ctx, pm.cmd_stock, ctx.id, [])
    return {"outputs": [pm.adir(ctx.id, ctx.id + "_stock.res")], "notes": ["stock clips built into the 'stock' library"]}


# ---- step 7: body

def step_body(ctx):
    pm = ctx.pm
    code, text = run_text(["tools/anim/measure_bodies.sh", ctx.id], qlog(ctx, "body"))
    path = "content/body_profiles/%s.tres" % ctx.id
    if code != 0 or not os.path.exists(path):
        pm.say(pm.tail(qlog(ctx, "body")))
        raise H.Failure("measure_bodies.sh exit code %d" % code, "Read " + qlog(ctx, "body"))
    row = [l for l in text.splitlines() if l.startswith("| %s " % ctx.id)]
    return {"outputs": [path], "notes": ["body profile written" + (": " + row[0] if row else "")]}


# ---- step 8: cloth

def step_cloth(ctx):
    pm = ctx.pm
    import cloth_setup
    import tres_data
    cj = os.path.join(pm.pdir(ctx.id), "cloth.json")
    notes = []
    if not os.path.exists(cj):
        lim = tres_data.load_limits()
        bd = cloth_setup.bone_data(ctx.id, None)
        bones = {b["name"]: (b.get("parent") or None, (0, 0, 0)) for b in bd}
        roots = cloth_roots(bones, lim["cloth_families"], lim["cloth_min_chain_bones"])
        cfg = build_cloth_cfg(roots, glb_height(ctx.glb), lim)
        if cfg is None:
            return {"outputs": [], "notes": ["no hair, skirt, cape or ribbon bones found by name among %d bones: no cloth physics (a known gap for models whose bones are numbered like OPTION_12)" % len(bones)]}
        pm.write_json(cj, cfg)
        notes.append("cloth chains found by name: " + "; ".join("%s: %s" % (k, ", ".join(v)) for k, v in roots.items()))
    else:
        notes.append("kept the cloth.json that is already there")
    code, text = run_text(["python3", "-I", "tools/pipeline/cloth_setup.py", ctx.id], qlog(ctx, "cloth"))
    if code != 0:
        pm.say(pm.tail(qlog(ctx, "cloth")))
        raise H.Failure("cloth_setup.py exit code %d" % code, "Read " + qlog(ctx, "cloth") + ". cloth.json is pipeline/%s/cloth.json: edit the 'roots' patterns." % ctx.id)
    res = "content/presentation/%s_cloth.tres" % ctx.id
    notes.append("%s written and linked in the skin" % res)
    return {"outputs": [cj, res], "notes": notes}


# ---- step 9: moves

def weapon_names(ctx):
    """Every node, mesh and bone name of the model, for the weapon guess."""
    gltf = read_glb(ctx.glb)[0]
    return [n.get("name", "") for n in gltf.get("nodes", [])] + [x.get("name", "") for x in gltf.get("meshes", [])]


def step_moves(ctx):
    pm = ctx.pm
    m = ctx.manifest()
    d = ctx.defaults
    found, kind = H.get_path(m, ["character", "weapon"])
    by = H.decided(m, ["character", "weapon"])
    if not found or (by and by.startswith("auto")):  # an earlier guess is made again; a person's answer stays
        guess = detect_weapon_kind(weapon_names(ctx), d["weapon_name_patterns"])
        if guess is None:
            raise H.Question("moves", "No node or bone is named like a weapon, so I cannot tell what he holds. Which weapon kind? (the move set follows it: sword and dual_blades -> %s, staff and spear -> %s, none -> %s)" %
                             (d["weapon_kinds"]["sword"]["set"], d["weapon_kinds"]["staff"]["set"], d["weapon_kinds"]["none"]["set"]), WEAPON_KINDS, ["character", "weapon"], "weapon")
        H.set_auto(m, ["character", "weapon"], guess, "a node or bone name looks like a %s" % guess)
        ctx.save_manifest(m)
        kind = guess
    override = H.get_path(m, ["character", "set"])[1]
    spec = move_set_spec(kind, d, override)
    cmd = ["tools/anim/apply_move_set.sh", ctx.id, spec, "--write"]
    code, text = run_text(cmd, qlog(ctx, "moves"), timeout=1800)
    if code != 0:
        pm.say("\n".join(text.splitlines()[-25:]))
        raise H.Failure("apply_move_set.sh exit code %d" % code, "Read %s. Run it by hand: %s" % (qlog(ctx, "moves"), " ".join(cmd)))
    skipped = [l.strip() for l in text.splitlines() if "SKIPPED" in l]
    notes = ["weapon kind %s, move set '%s' written to %s" % (kind, spec, skin_path(ctx))]
    notes += [l.strip() for l in text.splitlines() if l.startswith("Notes:") or l.strip().startswith("- ")][:6]
    notes += ["skipped: " + s for s in skipped]
    return {"outputs": [skin_path(ctx), "assets/characters/%s/%s_imported.res" % (ctx.id, ctx.id)], "notes": notes}


# ---- steps 10 and 11: marks, data

def slot_clips(ctx):
    """{slot: clip name in the imported library} from the skin's move_anims block."""
    return HL.skin_move_clips(open(skin_path(ctx)).read(), ctx.id)


def tpl_manifest(ctx):
    return {"hsr": {"data_template": ctx.defaults["template_hero"]}}


def step_marks(ctx):
    pm = ctx.pm
    import tres_data
    lim = tres_data.load_limits()
    clips = slot_clips(ctx)
    marks_path = "content/clip_marks/%s.tres" % ctx.id
    if os.path.exists(marks_path) and ctx.state["args"].get("marks_file") != marks_path:
        return {"outputs": [marks_path], "notes": ["%s exists and was not made by this command: left alone" % marks_path]}
    if os.path.exists(marks_path):
        os.remove(marks_path)
    ctx.state["args"]["marks_file"] = marks_path
    tm = tpl_manifest(ctx)
    result, notes, guesses = {}, [], []
    for slot in HL.MARK_SLOTS:
        clip = clips.get(slot)
        if not clip:
            notes.append("no clip for the %s move: no marks" % slot)
            continue
        shape = HL.template_hits(tm, slot)
        cmd = ["tools/anim/detect_hits.sh", model_res(ctx), "imported/" + clip, "--lib=" + lib_res(ctx), "--write", "--character=" + ctx.id]
        if shape and shape["kind"] == 0 and shape["hits"] >= 1:
            cmd.append("--hits=%d" % shape["hits"])
        code, text = run_text(cmd, pm.work(ctx.id, "logs", "character_marks_%s.log" % slot))
        hits = HL.parse_hits(text)
        if shape and shape["kind"] == 0 and len(hits) < shape["hits"]:
            code, text = run_text(cmd + ["--min-score=%s" % lim["marks_retry_min_score"]], pm.work(ctx.id, "logs", "character_marks_%s_retry.log" % slot))
            hits = HL.parse_hits(text) or hits
        times, weak = HL.split_guesses(hits, lim["marks_guess_score"])
        result[slot] = {"clip": clip, "marks": times}
        if not times:
            notes.append("%s (%s): no blow found" % (slot, clip))
            continue
        notes.append("%s (%s): %d marks at %s" % (slot, clip, len(times), ", ".join("%.3f" % t for t in times)))
        guesses += ["%s (%s) at %.3f s scores %.2f: a guess" % (slot, clip, t, s) for t, s in weak]
    pm.write_json(pm.work(ctx.id, "character_marks.json"), {"slots": result, "guesses": guesses})
    return {"outputs": [marks_path], "notes": notes + ["guess: " + g for g in guesses]}


def step_data(ctx):
    pm = ctx.pm
    tpl = ctx.defaults["template_hero"]
    cpath = "content/characters/%s.tres" % tpl
    out_path = "content/characters/%s.tres" % ctx.id
    if os.path.exists(out_path) and ctx.state["args"].get("data_file") != out_path:
        return {"outputs": [out_path], "notes": ["%s exists and was not made by this command: left alone" % out_path]}
    if not os.path.exists(cpath):
        raise H.Failure("the template hero '%s' has no %s" % (tpl, cpath), "Set template_hero in tools/pipeline/character_defaults.json")
    ctext = open(cpath).read()
    stats = {}
    for field, flag in HL.STAT_FIELDS:
        mm = re.search(r"^%s = (\d+)$" % field, ctext, re.M)
        if not mm:
            raise H.Failure("%s has no %s" % (cpath, field))
        stats[flag] = mm.group(1)
    tm = tpl_manifest(ctx)
    templates = HL.template_shapes()
    chosen = {}
    for slot in HL.SLOTS:
        shape = HL.template_hits(tm, slot)
        if shape is not None:
            name = HL.pick_template(slot, shape, templates)
            if name:
                chosen[slot] = name
    for need in ("basic", "light", "heavy", "ultimate"):
        if need not in chosen:
            raise H.Failure("no move template found for the %s slot (template hero %s)" % (need, tpl))
    m = ctx.manifest()
    cmd = ["tools/make_character.sh", "--id=" + ctx.id, "--name=" + (m.get("display_name") or ctx.id.title()),
           "--hp=" + stats["hp"], "--attack=" + stats["attack"], "--defense=" + stats["defense"], "--speed=" + stats["speed"],
           "--energy=" + stats["energy"], "--seed=1", "--skin=%s_default" % ctx.id, "--force"]
    cmd += ["--%s=%s" % kv for kv in chosen.items()]
    code, text = run_text(cmd, qlog(ctx, "data"))
    if code != 0 or not os.path.exists(out_path):
        pm.say(pm.tail(qlog(ctx, "data")))
        raise H.Failure("make_character.sh exit code %d" % code, "Read " + qlog(ctx, "data"))
    ctx.state["args"]["data_file"] = out_path
    t = open(out_path).read()
    open(out_path, "w").write(patch_pending_roster(t))
    marks = (pm.read_json(pm.work(ctx.id, "character_marks.json")) or {}).get("slots", {})
    patched = []
    for slot in HL.MARK_SLOTS:
        n = len(marks.get(slot, {}).get("marks", []))
        mp = "content/moves/%s_%s.tres" % (ctx.id, slot)
        if n and os.path.exists(mp):
            t0 = open(mp).read()
            t1 = HL.patch_hits(t0, n)
            if t1 != t0:
                open(mp, "w").write(t1)
                patched.append("%s -> %d hits" % (slot, n))
    notes = ["stats copied from %s: %s" % (tpl, ", ".join("%s %s" % kv for kv in stats.items())),
             "moves from templates: " + ", ".join("%s=%s" % kv for kv in chosen.items()),
             "move numbers are placeholders rolled from those templates (tune them in content/moves/%s_*.tres)" % ctx.id,
             "pending_roster = true: he is not in the run roster yet"]
    if patched:
        notes.append("hit count set to the number of marks: " + ", ".join(patched))
    return {"outputs": [out_path] + ["content/moves/%s_%s.tres" % (ctx.id, s) for s in chosen], "notes": notes}


# ---- step 12: check

def step_check(ctx):
    pm = ctx.pm
    import tres_data
    lim = tres_data.load_limits()
    sp = skin_path(ctx)
    if not os.path.exists(sp):
        raise H.Failure("no skin %s" % sp, "Run: %s --from anims" % ctx.command())
    code, ready = run_text(["tools/anim/ready_check.sh", ctx.id, "--no-overview"], qlog(ctx, "ready"))
    rows = HL.parse_ready(ready)
    if not rows:
        raise H.Failure("ready_check.sh printed no checks", "Read " + qlog(ctx, "ready"))
    for status, check, detail in rows:
        if status == "FAIL" and check in ("model scene", "skin", "slot clips exist"):
            raise H.Failure("ready check: %s: %s" % (check, detail), "Read " + qlog(ctx, "ready"))
    code, board = run_text(["tools/pipeline.sh", "board"], qlog(ctx, "board"))
    row = HL.board_row(board, ctx.id + "_default")
    motion = {}
    for move in lim["check_motion_moves"]:
        c, t = run_text(["tools/anim/motion_meter.sh", ctx.id, move], pm.work(ctx.id, "logs", "character_motion_%s.log" % move))
        res = [l for l in t.splitlines() if l.startswith("motion_meter: RESULT")]
        motion[move] = {"code": c, "result": res[-1].replace("motion_meter: RESULT ", "") if res else "no result",
                        "faults": [l.strip() for l in t.splitlines() if re.match(r"^\S.*\s+FAULT\s", l)]}
    sheets = []
    clips = slot_clips(ctx)
    for slot in ("basic", "heavy", "ultimate"):
        clip = clips.get(slot)
        if not clip:
            continue
        out = os.path.join("pipeline", ctx.id, "work", "sheets", "%s.png" % slot)
        c, t = run_text(["tools/anim/sheet.sh", model_res(ctx), lib_res(ctx), "imported/" + clip, out, str(lim["check_sheet_frames"]), lim["check_sheet_views"], "--skin=res://" + sp],
                        pm.work(ctx.id, "logs", "character_sheet_%s.log" % slot))
        if c == 0 and os.path.exists(out):
            sheets.append(rel(out))
    fails = [(c, d) for s, c, d in rows if s == "FAIL"]
    warns = [(c, d) for s, c, d in rows if s == "WARN"]
    lines = ["# Character report: %s" % ctx.id, "", "Written by `tools/pipeline.sh character` (%s). Nothing here stops the import: these are the things to look at." % time.strftime("%Y-%m-%d %H:%M"), "",
             "## Ready check FAILs", ""] + (["- %s: %s" % f for f in fails] or ["- none"]) + ["", "## Ready check WARNs", ""] + (["- %s: %s" % w for w in warns] or ["- none"])
    lines += ["", "## Motion meter", ""]
    for mv, r in motion.items():
        lines.append("- %s: %s" % (mv, r["result"]))
        lines += ["    - " + f for f in r["faults"]]
    lines += ["", "## Board row", "", "`%s`" % (row or "no row"), "", "## Sheets", ""] + ["- " + s for s in sheets]
    lines += ["", "## Next", "", "- Watch him fight: tools/screenshot.sh /tmp/%s.png res://game/battle/battle.tscn 60 --autoplay=8 (rehearsal; no window)" % ctx.id,
              "- Run tools/verify.sh (it must say RESULT: PASSED)", "- Tune the placeholder numbers in content/moves/%s_*.tres; to make him a real roster hero set pending_roster = false and add the run row" % ctx.id,
              "", "## Steps", ""]
    for name, st in ctx.state["steps"].items():
        lines.append("- %s: %s (%ss)" % (name, st.get("status"), st.get("seconds")))
        lines += ["    - " + n for n in st.get("notes", [])]
    report = pm.work(ctx.id, "character_report.md")
    open(report, "w").write("\n".join(lines) + "\n")
    notes = ["ready check: %d FAIL, %d WARN, %d PASS" % (len(fails), len(warns), sum(1 for r in rows if r[0] == "PASS")),
             "motion meter: " + "; ".join("%s %s" % (k, v["result"]) for k, v in motion.items()),
             "board row: " + (row or "none"), "report: " + rel(report)]
    return {"outputs": [report] + sheets, "notes": notes}


STEP_FUNCS = {"inspect": step_inspect, "rig": step_rig, "style": step_style, "import": step_import, "textures": step_textures, "anims": step_anims, "stock": step_stock,
              "body": step_body, "cloth": step_cloth, "moves": step_moves, "marks": step_marks, "data": step_data, "check": step_check}


# ---------------------------------------------------------------- answers and main

def forget_from(st, name):
    for n in STEP_NAMES[STEP_NAMES.index(name):]:
        st["steps"].pop(n, None)
    st["waiting"] = None


def apply_early(ctx):
    """Apply the answers given before the thing they answer existed; one that cannot be applied yet stays in the list."""
    left = []
    for k, v in ctx.state["args"].pop("early_answers", []):
        try:
            ctx.say("answer: " + apply_answer(ctx, k, v))
        except ValueError:
            left.append([k, v])
    if left:
        ctx.state["args"]["early_answers"] = left


def apply_answer(ctx, key, value):
    """Write an answer into the manifest (decided_by: owner). Returns a line to print."""
    pm = ctx.pm
    if not os.path.exists(ctx.manifest_path):
        # answers given before the first run: keep them for after the manifest exists
        ctx.state["args"].setdefault("early_answers", []).append([key, value])
        return "%s=%s noted (applied when the manifest exists)" % (key, value)
    m = ctx.manifest()
    msg = "%s = %s" % (key, value)
    if key == "drop":
        insp = pm.read_json(pm.work(ctx.id, "inspect.json"), {})
        names = parse_drop_answer(value, junk_candidates(insp, ctx.defaults["junk_min_vertices"]))
        H.set_owner(m, ["character", "drop"], value)
        m["drop_nodes"] = names
        msg = "drop: %d pieces (%s)" % (len(names), ", ".join(names) or "none")
        forget_from(ctx.state, "rig")
    elif key == "facing":
        if value not in ("front", "back"):
            raise ValueError("facing is 'front' (a face shows in front.png) or 'back' (the back of the head shows)")
        H.set_owner(m, ["turn_y_degrees"], 180 if value == "back" else 0)
        msg = "turn_y_degrees = %d" % (180 if value == "back" else 0)
        forget_from(ctx.state, "rig")
    elif key == "mixamo":
        if not os.path.exists(value):
            raise ValueError("no file at '%s'" % value)
        H.set_owner(m, ["character", "mixamo"], value)
        if "rig" in ctx.state["steps"]:
            forget_from(ctx.state, "rig")
    elif key == "bonemap":
        bm = pm.bonemap_path(ctx.id)
        if value != "yes":
            raise ValueError("answer yes when the map is right; otherwise edit %s by hand first, then answer yes" % bm)
        data = pm.read_json(bm)
        if data is None:
            raise ValueError("%s does not exist yet: the rig step has not got there" % bm)
        data["checked"] = True
        pm.write_json(bm, data)
        H.set_owner(m, ["character", "bonemap"], "yes")
    elif key == "weapon":
        if value not in WEAPON_KINDS:
            raise ValueError("weapon is one of: " + ", ".join(WEAPON_KINDS))
        H.set_owner(m, ["character", "weapon"], value)
        ctx.state["steps"].pop("moves", None)
        for n in ("marks", "data", "check"):
            ctx.state["steps"].pop(n, None)
    elif key == "set":
        H.set_owner(m, ["character", "set"], value)
        for n in ("moves", "marks", "data", "check"):
            ctx.state["steps"].pop(n, None)
    elif key == "textures":
        H.set_owner(m, ["character", "textures"], value)
    ctx.save_manifest(m)
    w = ctx.state.get("waiting")
    if w and w["key"] == "character." + key:
        ctx.state["waiting"] = None
    return msg


def print_question(ctx, q):
    pm = ctx.pm
    short = q.path[-1]
    pm.say("")
    pm.say("QUESTION (step %d, %s): %s" % (STEP_NAMES.index(q.step) + 1, q.step, q.text))
    if q.options:
        pm.say("  options: " + " | ".join(q.options))
    pm.say("  answer:  %s" % ctx.command("--answer %s=<value>" % short))
    pm.say("  (progress is saved in %s)" % ctx.state_path)


def print_table(ctx):
    ctx.pm.say("")
    for i, (name, what) in enumerate(STEPS):
        st = ctx.state["steps"].get(name, {})
        ctx.pm.say("  %2d. %-9s %s" % (i + 1, name, ("done (%ss)" % st.get("seconds")) if st.get("status") == "done" else st.get("status", "todo")))


def main(pm, argv):
    try:
        opts = parse_args(argv)
    except ValueError as e:
        pm.say("character: " + str(e))
        pm.say("usage: tools/pipeline.sh character <model file | id> [--id <id>] [--from <step>] [--only <step>] [--answer key=value ...] [--verbose]")
        pm.say("steps: " + ", ".join(STEP_NAMES))
        pm.say("answer keys: " + ", ".join(ASK_KEYS))
        return 2
    load_runner()
    target = opts["target"]
    if os.path.exists(os.path.join(pm.pdir(target), "manifest.json")) and not os.path.exists(target):
        cid, src = target, None  # a character already started: resume by id
    else:
        cid, src = opts["id"] or slug_id(target), target
    if not valid_id(cid):
        pm.say("character: '%s' is not a usable id (lowercase letters, digits, underscores)" % cid)
        return 2
    sp = os.path.join(pm.pdir(cid), "character_state.json")
    state = H.load_state(sp)
    if src:
        state["args"]["file"] = src
    ctx = Ctx(pm, opts, state, cid)
    for key, value in opts["answers"]:
        try:
            pm.say("answer: " + apply_answer(ctx, key, value))
        except ValueError as e:
            pm.say("character: " + str(e))
            return 2
    H.save_state(sp, state)
    if opts["from"]:
        forget_from(state, opts["from"])
    selected = [opts["only"]] if opts["only"] else [n for n in STEP_NAMES if opts["from"] is None or STEP_NAMES.index(n) >= STEP_NAMES.index(opts["from"])]
    pm.say("character %s (id %s)" % (state["args"].get("file") or cid, cid))
    for name in selected:
        if H.step_done(state, name) and not opts["only"]:
            pm.say("== %d/%d %s: done already (--from %s redoes it)" % (STEP_NAMES.index(name) + 1, len(STEPS), name, name))
            continue
        pm.say("\n== %d/%d %s ==" % (STEP_NAMES.index(name) + 1, len(STEPS), name))
        t0 = time.time()
        try:
            if os.path.exists(ctx.manifest_path):
                apply_early(ctx)
            res = STEP_FUNCS[name](ctx) or {}
        except H.Question as q:
            state["waiting"] = {"step": q.step, "question": q.text, "options": q.options, "key": H.key_of(q.path), "path": q.path, "kind": q.kind, "extra": q.extra}
            H.save_state(sp, state)
            print_question(ctx, q)
            return 3
        except H.Failure as f:
            H.mark_step(state, name, "failed", time.time() - t0, error=f.text)
            H.save_state(sp, state)
            pm.say("")
            pm.say("Step '%s' FAILED: %s" % (name, f.text))
            if f.hint:
                pm.say("What to try: " + f.hint)
            return 1
        except Exception as e:
            H.mark_step(state, name, "failed", time.time() - t0, error="%s: %s" % (type(e).__name__, e))
            H.save_state(sp, state)
            raise
        H.mark_step(state, name, "done", time.time() - t0, res.get("outputs"), res.get("notes"))
        if state["waiting"] and state["waiting"]["step"] == name:
            state["waiting"] = None
        H.save_state(sp, state)
        for n in res.get("notes", []):
            pm.say("  " + n)
    print_table(ctx)
    return 0


if __name__ == "__main__":
    import pipeline  # noqa: E402  (changes into the repo root)
    sys.exit(main(pipeline, sys.argv[1:]))
