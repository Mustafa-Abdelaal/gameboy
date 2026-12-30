#!/usr/bin/env python3
"""Character pipeline: one command per step, from a static 3D model to a playable skin.

    python3 tools/pipeline/pipeline.py <command> <id> [...]      (or tools/pipeline.sh ...)
    tools/pipeline.sh character <model file> [--id <id>] [--from <step>] [--only <step>] [--answer key=value]   any humanoid model (not Star Rail) in one go
    tools/pipeline.sh hsr <name> [--id <id>] [--from <step>] [--only <step>] [--answer key=value]   one Star Rail hero in one go

Run `status <id>` any time: it shows what is done and the exact next command.
Walkthrough for humans: docs/pipeline/README.md. Python standard library only.
"""
import glob
import hashlib
import json
import math
import struct
import os
import re
import shutil
import subprocess
import sys
import time

START = time.time()
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
os.chdir(ROOT)  # every path below is relative to the repo root (Windows tools mangle long absolute paths)
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, os.path.join(ROOT, "tools", "pipeline"))
import cleanup  # moves files into inbox/ and trash/ (tools/cleanup.py)
import style_fit  # the style step (tools/pipeline/style_fit.py)

BLENDER = "tools/blender/run_blender.sh"
GODOT = "tools/godot.sh"
RECIPES_FOR_SHEETS = ["Idle", "Slash", "Shoot", "Defeat", "Block", "Shrug"]

# (step name, who does it, what it is). The order is the order they run in.
STEPS = [
    ("init", "auto", "make the manifest"),
    ("inspect", "auto", "check the model and take front/side pictures"),
    ("prep", "auto", "make the file Mixamo wants (one mesh, 1.8 m, T-pose file)"),
    ("mixamo", "manual", "you rig it at mixamo.com, then run mixamo-done"),
    ("attach", "auto", "put hair, wings and other dropped pieces back on the skeleton"),
    ("convert", "auto", "(already-rigged models) pack the model into one self-contained .glb"),
    ("bonemap", "auto", "(already-rigged models with their own bone names) check the bone map"),
    ("style", "auto", "(models not from Star Rail) make the look fit the Star Rail heroes: soft shading, calmer textures, ink line"),
    ("import", "auto", "copy into assets and let Godot import it with the humanoid bone map"),
    ("model", "auto", "build the model scene (the model plus an animation player)"),
    ("anims", "auto", "build the standard animations for this skeleton"),
    ("qa", "auto", "number checks on every animation"),
    ("sheets", "auto", "contact sheets so you can look at the animations"),
    ("wire", "auto", "write the character skin so the game can use it"),
    ("shared", "auto", "add the shared clips (dances in assets/animations/shared/) to the 'imported' library"),
    ("stock", "auto", "add every stock animation (content/animation_catalog/stock_clips.json) to the character's own 'stock' library"),
]
STEP_NAMES = [s[0] for s in STEPS]

# steps that do not apply to a model that already has a skeleton / to one that does not
SKIP_IF_RIGGED = ("prep", "mixamo", "attach")
SKIP_IF_NOT_RIGGED = ("convert", "bonemap")

HINTS = {
    "convert": "Is the file a .gltf/.glb/.fbx/.blend? A .gltf needs its .bin and texture files next to it.",
    "bonemap": "Open pipeline/<id>/bonemap.json, check every line against the model's bones, then set \"checked\" to true.",
    "inspect": "Is the file a .glb/.fbx/.blend that opens in Blender? Is Blender installed (see tools/blender/run_blender.sh)?",
    "prep": "Read the log above. Try body_only 'yes' in the manifest if the model has wings or a cloak.",
    "attach": "Is the Mixamo file the one for THIS model? Run mixamo-done again with the right path.",
    "import": "Check the log. Is GODOT_BIN set (docs/handoffs/START-HERE.md)? Run the same command once more: the first Godot run after new files sometimes fails.",
    "model": "Run import first.",
    "anims": "Run the command again once (first Godot run after new files can fail). Else read the log: bones missing?",
    "qa": "A FAIL means an animation is broken on this rig. A 'bends backwards' FAIL most often means the model was rigged facing away from the camera: look at pipeline/<id>/work/inspect_renders/front.png first (back of the character = set turn_y_degrees 180, see docs/pipeline/README.md). Else ask Claude with the author-animation skill, quoting the FAIL lines.",
    "sheets": "Sheets need a display (they open a Godot window). Run from a normal terminal, not an SSH session.",
    "wire": "Run import and model first.",
    "shared": "Run the command again once (first Godot run after new files can fail). Else read the log in pipeline/<id>/work/logs/.",
    "stock": "Run the command again once (first Godot run after new files can fail). Else read the log in pipeline/<id>/work/logs/stock_*.log.",
    "finish": "Read the message above. Nothing is ever deleted: look in inbox/ and trash/ (tools/cleanup.sh restore <path> puts a file back).",
}
SHARED_DIR = os.path.join("assets", "animations", "shared")
STOCK_CATALOG = os.path.join("content", "animation_catalog", "stock_clips.json")
STOCK_DIR = os.path.join("assets", "animations", "stock")
# a shared or stock clip is fitted again when its file or one of these tools changes
# (body_clearance.gd too: a better arm-out-of-the-body fix must reach every baked clip)
SHARED_TOOLS = ("tools/anim/import_clip.gd", "tools/anim/pose_lib.gd", "tools/anim/body_clearance.gd")


# ---------- small helpers ----------

def say(msg=""):
    print(msg, flush=True)


def die(msg, code=1):
    say("ERROR: " + msg)
    sys.exit(code)


def pdir(cid):
    return os.path.join("pipeline", cid)


def work(cid, *parts):
    return os.path.join("pipeline", cid, "work", *parts)


def adir(cid, *parts):
    return os.path.join("assets", "characters", cid, *parts)


def res(path):
    return "res://" + path.replace(os.sep, "/")


def read_json(path, default=None):
    if not os.path.exists(path):
        return default
    with open(path) as f:
        return json.load(f)


def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")


def load_manifest(cid):
    m = read_json(os.path.join(pdir(cid), "manifest.json"))
    if m is None:
        die("No manifest for '%s'. Start with:  tools/pipeline.sh init %s <model file>" % (cid, cid))
    return m


def load_status(cid):
    return read_json(os.path.join(pdir(cid), "status.json"), {"steps": {}})


def mark_done(cid, step, outputs, seconds):
    st = load_status(cid)
    st["steps"][step] = {
        "done_at": time.strftime("%Y-%m-%d %H:%M:%S"),
        "seconds": round(seconds or (time.time() - START), 1),
        "outputs": outputs,
    }
    write_json(os.path.join(pdir(cid), "status.json"), st)


def run(cmd, log_path):
    """Run a command, write its output to log_path, return the exit code."""
    os.makedirs(os.path.dirname(log_path), exist_ok=True)
    with open(log_path, "w") as log:
        p = subprocess.run(cmd, stdout=log, stderr=subprocess.STDOUT)
    return p.returncode


def tail(path, n=15):
    try:
        with open(path, errors="replace") as f:
            lines = f.read().splitlines()
    except OSError:
        return ""
    return "\n".join(lines[-n:])


def run_or_fail(step, cid, cmd, log_name, retry=False):
    """Run a command for a step; on failure print the log tail and a hint, then stop."""
    log = work(cid, "logs", log_name + ".log")
    code = run(cmd, log)
    if code != 0 and retry:
        say("  (first run failed with exit code %d; Godot often needs a second go after new files, trying once more)" % code)
        code = run(cmd, log)
    if code != 0:
        say("Step '%s' FAILED (exit code %d). Last lines of %s:" % (step, code, log))
        say(tail(log))
        say("What to try: " + HINTS.get(step, "read the log."))
        sys.exit(1)
    return log


def need(path, what, fix):
    if not os.path.exists(path):
        die("%s is missing (%s). %s" % (what, path, fix))


# ---------- commands ----------

def cmd_init(cid, args):
    if not args:
        die("usage: init <id> <source model file>")
    if not re.fullmatch(r"[a-z][a-z0-9_]*", cid):
        die("The id must be lowercase letters, digits and underscores, e.g. 'mira'.")
    src = args[0]
    need(src, "The source model", "Give the path to the .glb/.fbx/.blend/.obj.")
    if os.path.exists(os.path.join(pdir(cid), "manifest.json")):
        die("pipeline/%s/manifest.json already exists. Edit it by hand, or delete the folder to start over." % cid)
    absrc = os.path.abspath(src)
    if not absrc.startswith(ROOT + os.sep):  # outside the repo: copy it into inbox/<id>/ so the manifest stays valid
        dest = os.path.join("inbox", cid, os.path.basename(src))
        cleanup.ensure_folders()
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        shutil.copy(src, dest)
        if os.path.splitext(src)[1].lower() == ".gltf":  # a .gltf needs its .bin and picture files next to it
            for extra in glob.glob(os.path.join(os.path.dirname(absrc), "*")):
                if os.path.isfile(extra) and os.path.splitext(extra)[1].lower() in (".bin", ".png", ".jpg", ".jpeg", ".tga"):
                    shutil.copy(extra, os.path.join(os.path.dirname(dest), os.path.basename(extra)))
        src = dest
    else:
        src = os.path.relpath(absrc, ROOT)
    obj_note = ""
    if os.path.splitext(src)[1].lower() == ".obj":  # the pipeline can not read .obj: convert it, keeping the colors
        glb = os.path.join("inbox", cid, os.path.splitext(os.path.basename(src))[0] + ".glb")
        cleanup.ensure_folders()
        os.makedirs(os.path.dirname(glb), exist_ok=True)
        os.makedirs(work(cid, "logs"), exist_ok=True)
        run_or_fail("init", cid, [BLENDER, "tools/blender/obj_to_glb.py", src, glb], "init_obj")
        src = glb
        obj_note = " (converted from the .obj, textures included)"
    manifest = {
        "id": cid,
        "display_name": cid.replace("_", " ").title(),
        "source": src,
        "body_only": "auto",
        "model_scale": 1.0,
        "tint_model": False,
        "weapons": {
            "right": {"scene": "", "offset": [0, 0, 0], "rotation": [0, 0, 0]},
            "left": {"scene": "", "offset": [0, 0, 0], "rotation": [0, 0, 0]},
        },
        "effect_style": "",
        "clips": {},
        "overrides": {},
    }
    write_json(os.path.join(pdir(cid), "manifest.json"), manifest)
    mark_done(cid, "init", [os.path.join(pdir(cid), "manifest.json")], 0)
    say("Created pipeline/%s/manifest.json (source: %s%s)." % (cid, src, obj_note))
    say("Edit it if you want: display_name, weapons, model_scale, body_only (auto|yes|no).")
    say("(Tip: drop downloads into inbox/<id>/, not into assets/. When every step is done, 'finish' moves the original there for you.)")
    say("Next:  tools/pipeline.sh inspect %s" % cid)


def cmd_inspect(cid, args):
    m = load_manifest(cid)
    need(m["source"], "The source model", "Fix 'source' in the manifest.")
    report = work(cid, "inspect.json")
    renders = work(cid, "inspect_renders")
    run_or_fail("inspect", cid, [BLENDER, "tools/blender/inspect_model.py", m["source"], report,
                                 "--render-dir", renders], "inspect")
    r = read_json(report)
    v = r["verdict"]
    meaning = {
        "already_rigged": "This model already has a skeleton. You can skip Mixamo.",
        "ok_for_mixamo": "Looks fine for Mixamo.",
        "needs_body_only": "Has parts that stick out (wings, cloak, long hair). Mixamo gets confused by these, so the prep step will leave them out and put them back later.",
        "risky": "Risky: Mixamo may fail on this model. Read the warnings.",
    }
    say("Verdict: %s. %s" % (v["status"], meaning.get(v["status"], "")))
    for w in v.get("warnings", []):
        say("  warning: " + w)
    say("What to do: " + v.get("next_step", ""))
    say("Pictures to look at: %s (front.png, side.png)" % renders)
    say("LOOK at %s now: a visible face = fine. Hair or back plates and no face = the model faces away: set \"turn_y_degrees\": 180 in the manifest, run 'tools/pipeline.sh prep %s --redo', and redo Mixamo." % (os.path.join(renders, "front.png"), cid))
    mark_done(cid, "inspect", [report, renders], 0)
    if v["status"] == "already_rigged":
        if r.get("bone_naming") in ("mixamo", "godot-humanoid"):
            say("Next:  tools/pipeline.sh convert %s   (already rigged, standard bone names: no Mixamo and no bone map needed)" % cid)
        else:
            say("This model has its OWN bone names (%s ...). A bone map is needed: the 'bonemap' step proposes one for you to check." % ", ".join(r.get("bone_names_sample", [])[:3]))
            say("Next:  tools/pipeline.sh convert %s   (then bonemap, then import)" % cid)
    else:
        say("Next:  tools/pipeline.sh prep %s" % cid)


def rig_source(cid, m):
    """The model file Mixamo rigs and attach reads: the manifest source, or (turn_y_degrees set) a turned copy in work/."""
    src = m["source"]
    turn = float(m.get("turn_y_degrees", 0))
    if not turn:
        return src
    out = work(cid, cid + "_turned.glb")
    if not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(src) \
            or os.path.exists(out + ".deg") and open(out + ".deg").read().strip() != str(turn):
        os.makedirs(os.path.dirname(out), exist_ok=True)
        run_or_fail("prep", cid, [BLENDER, "tools/blender/turn_model.py", src, out, str(turn)], "turn")
        open(out + ".deg", "w").write(str(turn))
    return out


def cmd_prep(cid, args):
    m = load_manifest(cid)
    need(m["source"], "The source model", "Fix 'source' in the manifest.")
    out = work(cid, cid + "_prep.fbx")
    flag = {"auto": ["--body-only", "auto"], "yes": ["--body-only"], "no": []}.get(m.get("body_only", "auto"))
    if flag is None:
        die("body_only in the manifest must be auto, yes or no.")
    run_or_fail("prep", cid, [BLENDER, "tools/blender/prep_for_mixamo.py", rig_source(cid, m), out] + flag, "prep")
    prep = out[:-4] + ".prep.json"
    p = read_json(prep, {})
    say("Made %s (height %.2f m)." % (out, p.get("final_height", 0)))
    if p.get("dropped"):
        say("Left out %d far-reaching pieces (wings, cloak, hair...): they come back in the 'attach' step." % len(p["dropped"]))
    mark_done(cid, "prep", [out, prep], 0)
    say("Next:  tools/pipeline.sh mixamo %s   (shows the manual steps)" % cid)


def cmd_mixamo(cid, args):
    load_manifest(cid)
    f = work(cid, cid + "_prep.fbx")
    need(f, "The prepared file", "Run: tools/pipeline.sh prep %s" % cid)
    say("MANUAL STEP: rig the model at Mixamo (about 5 minutes, free Adobe login)")
    say()
    say("File to upload:  " + os.path.abspath(f))
    say("  (in Windows Explorer: " + subprocess.run(["wslpath", "-w", os.path.abspath(f)], capture_output=True, text=True).stdout.strip() + ")")
    say()
    say("1. Open https://www.mixamo.com and sign in.")
    say("2. Click 'Upload Character' (top right of the character panel) and choose the .fbx above.")
    say("3. The Auto-Rigger window opens. Click 'Next' after the model shows.")
    say("4. Place the five markers by clicking on the model: chin, both wrists, both elbows, both knees, groin.")
    say("   Click 'Next' when all are placed.")
    say("   If it bounces back to this marker screen, the model confuses it: set body_only to 'yes' in the manifest and run prep again.")
    say("5. Skeleton LOD: choose 'Standard Skeleton' (65 bones). Click 'Next'.")
    say("6. Wait about a minute. Check the preview: the character should do a little dance, arms and legs bending without stretching.")
    say("   If it looks crumpled, the proportions confuse Mixamo; see docs/pipeline/README.md. Click 'Next'.")
    say("7. Click 'Download' (top right). Set: Format 'FBX Binary (.fbx)', Pose 'T-pose', and tick 'With Skin'. Click 'Download'.")
    say()
    say("When the file is in your Downloads folder, run:")
    say("   tools/pipeline.sh mixamo-done %s" % cid)
    say("(or give the path:  tools/pipeline.sh mixamo-done %s <short relative path to the .fbx>)" % cid)


def mixamo_path(cid):
    """The rigged Mixamo file: kept in inbox/<id>/ after 'finish' (it took 5 minutes of clicking, so it is an original), else in work/."""
    for p in (os.path.join("inbox", cid, cid + "_mixamo.fbx"), work(cid, cid + "_mixamo.fbx")):
        if os.path.exists(p):
            return p
    return work(cid, cid + "_mixamo.fbx")


def cmd_mixamo_done(cid, args):
    load_manifest(cid)
    if args:
        path = args[0]
    else:
        found = glob.glob("/mnt/c/Users/*/Downloads/*.fbx")
        if not found:
            die("No .fbx found in /mnt/c/Users/*/Downloads. Pass the path:  tools/pipeline.sh mixamo-done %s <file.fbx>" % cid)
        path = max(found, key=os.path.getmtime)
        say("Using the newest .fbx in Downloads: " + path)
    need(path, "The Mixamo file", "Check the path.")
    check = work(cid, "mixamo_check.json")
    run_or_fail("mixamo", cid, [BLENDER, "tools/blender/inspect_model.py", path, check], "mixamo_check")
    r = read_json(check)
    if not r.get("has_skeleton"):
        die("That file has no skeleton. Download again with 'With Skin' ticked and the character (not an animation) selected.")
    dest = work(cid, cid + "_mixamo.fbx")
    shutil.copy(path, dest)
    say("Skeleton found (%d bones, names: %s). Copied to %s." % (r["bone_count"], r.get("bone_naming"), dest))
    mark_done(cid, "mixamo", [dest], 0)
    say("Next:  tools/pipeline.sh attach %s   (or: tools/pipeline.sh all %s)" % (cid, cid))


def rigged_source(cid, m):
    """The rigged file to import: the attach result, or the source itself if it was already rigged."""
    f = work(cid, cid + "_rigged.glb")
    if os.path.exists(f):
        return f
    insp = read_json(work(cid, "inspect.json"), {})
    if insp.get("verdict", {}).get("status") == "already_rigged":
        return m["source"]
    return None


def is_rigged(cid):
    insp = read_json(work(cid, "inspect.json"), {})
    return insp.get("verdict", {}).get("status") == "already_rigged"


def naming(cid):
    return read_json(work(cid, "inspect.json"), {}).get("bone_naming", "")


def convert_file(cid, m, src, out, log_name="convert"):
    """Pack a rigged model (.gltf/.glb/.fbx/.blend) into one self-contained .glb at `out`, using the manifest's
    drop_nodes and turn_y_degrees."""
    drop = m.get("drop_nodes", [])
    turn = float(m.get("turn_y_degrees", 0))
    ext = os.path.splitext(src)[1].lower()
    os.makedirs(os.path.dirname(out), exist_ok=True)
    if ext == ".gltf":
        cmd = ["python3", "tools/pipeline/to_glb.py", src, out]
        for d in drop:
            cmd += ["--drop", d]
        if turn:
            cmd += ["--turn-y", str(turn)]
        run_or_fail("convert", cid, cmd, log_name)
    elif ext == ".glb" and not drop and not turn:
        shutil.copy(src, out)
    elif turn:
        die("turn_y_degrees only works for a .gltf source. Convert the model to .gltf or .glb first.")
    else:
        cmd = [BLENDER, "tools/blender/convert_to_glb.py", src, out]
        for d in drop:
            cmd += ["--drop", d]
        run_or_fail("convert", cid, cmd, log_name)


def _m_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]


def _m_local(n):
    """4x4 local matrix of a glTF node (translation, rotation quaternion x y z w, scale)."""
    x, y, z, w = n.get("rotation", [0, 0, 0, 1])
    sx, sy, sz = n.get("scale", [1, 1, 1])
    tx, ty, tz = n.get("translation", [0, 0, 0])
    r = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
         [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
         [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    return [[r[0][0] * sx, r[0][1] * sy, r[0][2] * sz, tx], [r[1][0] * sx, r[1][1] * sy, r[1][2] * sz, ty],
            [r[2][0] * sx, r[2][1] * sy, r[2][2] * sz, tz], [0, 0, 0, 1]]


def _m_inverse(m):
    """Inverse of a rigid-plus-scale 4x4 (rotation*scale in the upper 3x3)."""
    a = [row[:3] for row in m[:3]]
    det = (a[0][0] * (a[1][1] * a[2][2] - a[1][2] * a[2][1]) - a[0][1] * (a[1][0] * a[2][2] - a[1][2] * a[2][0])
           + a[0][2] * (a[1][0] * a[2][1] - a[1][1] * a[2][0]))
    inv = [[(a[(j + 1) % 3][(i + 1) % 3] * a[(j + 2) % 3][(i + 2) % 3] - a[(j + 1) % 3][(i + 2) % 3] * a[(j + 2) % 3][(i + 1) % 3]) / det
            for j in range(3)] for i in range(3)]
    t = [m[i][3] for i in range(3)]
    out = [inv[i] + [-sum(inv[i][k] * t[k] for k in range(3))] for i in range(3)]
    return out + [[0, 0, 0, 1]]


def _m_to_trs(m):
    sx, sy, sz = [math.sqrt(sum(m[i][j] ** 2 for i in range(3))) for j in range(3)]
    r = [[m[i][j] / s for j, s in enumerate((sx, sy, sz))] for i in range(3)]
    tr = r[0][0] + r[1][1] + r[2][2]
    if tr > 0:
        s = math.sqrt(tr + 1) * 2
        q = [(r[2][1] - r[1][2]) / s, (r[0][2] - r[2][0]) / s, (r[1][0] - r[0][1]) / s, s / 4]
    elif r[0][0] > r[1][1] and r[0][0] > r[2][2]:
        s = math.sqrt(1 + r[0][0] - r[1][1] - r[2][2]) * 2
        q = [s / 4, (r[0][1] + r[1][0]) / s, (r[0][2] + r[2][0]) / s, (r[2][1] - r[1][2]) / s]
    elif r[1][1] > r[2][2]:
        s = math.sqrt(1 + r[1][1] - r[0][0] - r[2][2]) * 2
        q = [(r[0][1] + r[1][0]) / s, s / 4, (r[1][2] + r[2][1]) / s, (r[0][2] - r[2][0]) / s]
    else:
        s = math.sqrt(1 + r[2][2] - r[0][0] - r[1][1]) * 2
        q = [(r[0][2] + r[2][0]) / s, (r[1][2] + r[2][1]) / s, s / 4, (r[1][0] - r[0][1]) / s]
    return [m[0][3], m[1][3], m[2][3]], q, [sx, sy, sz]


# Rigs from this family hang the skirt helper chain off "+PelvisTwist CF A01", which sits under the root bone
# instead of under the hips, so stock animations (which only move the mapped body bones) leave the skirt frozen.
SKIRT_ANCHOR = "+PelvisTwist CF A01"
HIPS_BONE = "Bip001 Pelvis"


def reparent_skirt_anchor(glb, log=say):
    """Move SKIRT_ANCHOR under HIPS_BONE, keeping its world transform. Does nothing unless both bones exist and
    the anchor is a direct child of the hips' own parent (the root). Edits the .glb JSON chunk only."""
    with open(glb, "rb") as f:
        data = f.read()
    jlen = struct.unpack("<I", data[12:16])[0]
    g = json.loads(data[20:20 + jlen])
    nodes = g["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    by_name = {n.get("name"): i for i, n in enumerate(nodes)}
    a, h = by_name.get(SKIRT_ANCHOR), by_name.get(HIPS_BONE)
    if a is None or h is None or a not in parent or h not in parent or parent[a] != parent[h] or parent[a] == h:
        return False

    def world(i):
        m = _m_local(nodes[i])
        while i in parent:
            i = parent[i]
            m = _m_mul(_m_local(nodes[i]), m)
        return m
    new_local = _m_mul(_m_inverse(world(h)), world(a))
    t, q, s = _m_to_trs(new_local)
    nodes[parent[a]]["children"].remove(a)
    nodes[h].setdefault("children", []).append(a)
    nodes[a]["translation"], nodes[a]["rotation"], nodes[a]["scale"] = t, q, s
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    rest = data[20 + jlen:]
    total = 12 + 8 + len(js) + len(rest)
    with open(glb, "wb") as f:
        f.write(data[:8] + struct.pack("<I", total) + struct.pack("<I", len(js)) + data[16:20] + js + rest)
    return True


def cmd_convert(cid, args):
    """Already-rigged model: make work/<id>_rigged.glb, one self-contained file (bones, weights, textures kept)."""
    m = load_manifest(cid)
    src = m["source"]
    need(src, "The source model", "Fix 'source' in the manifest.")
    out = work(cid, cid + "_rigged.glb")
    convert_file(cid, m, src, out)
    if reparent_skirt_anchor(out):
        say("Moved the skirt anchor bone '%s' under '%s' (same place, so the skirt follows the hips)." % (SKIRT_ANCHOR, HIPS_BONE))
    say(tail(work(cid, "logs", "convert.log"), 2) or "Copied %s." % out)
    say("Made %s (one self-contained file)." % out)
    mark_done(cid, "convert", [out], 0)
    say("Next:  tools/pipeline.sh bonemap %s" % cid)


def bonemap_path(cid):
    return os.path.join(pdir(cid), "bonemap.json")


def cmd_bonemap(cid, args):
    """Make sure a checked bone map exists when the model has its own bone names."""
    m = load_manifest(cid)
    kind = naming(cid)
    bm = bonemap_path(cid)
    if kind == "mixamo":
        say("Bone names are Mixamo's: the built-in humanoid map is used. Nothing to do.")
        mark_done(cid, "bonemap", [], 0)
        say("Next:  tools/pipeline.sh import %s" % cid)
        return
    src = work(cid, cid + "_rigged.glb")
    need(src, "The converted model", "Run: tools/pipeline.sh convert %s" % cid)
    if not os.path.exists(bm):
        run_or_fail("bonemap", cid, ["python3", "tools/pipeline/propose_bonemap.py", src, bm], "bonemap")
        say(tail(work(cid, "logs", "bonemap.log"), 1))
        say("STOP: I only guessed from the bone names. Open %s, check every line against the model" % bm)
        say("(left/right, which bone is the upper arm, the knee, the foot...), fix it, set \"checked\" to true, then run:")
        say("   tools/pipeline.sh all %s" % cid)
        sys.exit(0)
    data = read_json(bm)
    if not data.get("checked"):
        say("STOP: %s is still marked \"checked\": false. Check every line, set it to true, then run again." % bm)
        sys.exit(0)
    names = set(skin_bone_names(src))
    bad = [(h, b) for h, b in data["map"].items() if b not in names]
    if bad:
        die("These bone map entries name bones the model does not have: %s" % ", ".join("%s=%s" % x for x in bad))
    say("Bone map %s: %d humanoid bones mapped, checked by a person." % (bm, len(data["map"])))
    mark_done(cid, "bonemap", [bm], 0)
    say("Next:  tools/pipeline.sh import %s" % cid)


def read_glb_json(path):
    import struct
    with open(path, "rb") as f:
        f.read(12)
        n, _ = struct.unpack("<II", f.read(8))
        return json.loads(f.read(n))


def skin_bone_names(glb):
    g = read_glb_json(glb)
    return [g["nodes"][j]["name"] for j in g["skins"][0]["joints"]]


def skeleton_node_path(glb):
    """Where Godot puts the Skeleton3D in the imported scene, relative to the scene root (for the import options)."""
    g = read_glb_json(glb)
    nodes = g["nodes"]
    parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
    joints = set(g["skins"][0]["joints"])
    root = [j for j in g["skins"][0]["joints"] if parent.get(j) not in joints][0]
    chain = []
    cur = parent.get(root)
    while cur is not None:
        chain.append(nodes[cur]["name"])
        cur = parent.get(cur)
    chain.reverse()
    # Godot turns "." (and ":") in node names into "_" on import ("Alice.001" becomes "Alice_001"), so the path must too
    chain = [re.sub(r"[.:]", "_", c) for c in chain]
    return "/".join(chain + ["Skeleton3D"])


def cmd_attach(cid, args):
    m = load_manifest(cid)
    mix = mixamo_path(cid)
    need(mix, "The Mixamo file", "Do the manual step, then run: tools/pipeline.sh mixamo-done %s" % cid)
    out = work(cid, cid + "_rigged.glb")
    cmd = [BLENDER, "tools/blender/attach_extras_to_rig.py", rig_source(cid, m), mix, out,
           "--prep", work(cid, cid + "_prep.prep.json"), "--report", work(cid, "attach_report.json"),
           "--floating", "hips"]
    if m.get("overrides"):
        write_json(work(cid, "overrides.json"), m["overrides"])
        cmd += ["--overrides", work(cid, "overrides.json")]
    run_or_fail("attach", cid, cmd, "attach")
    say("Made %s (Mixamo skeleton plus the dropped pieces bound to the trunk bones)." % out)
    mark_done(cid, "attach", [out], 0)
    say("Next:  tools/pipeline.sh import %s" % cid)


def import_template(glb_path, bonemap=None, hips_in_metres=False):
    """The Godot .import text for a rigged glb: the Kiana template, with the uid, path and dest file removed.
    With a bone map (dict humanoid name -> bone name) the embedded BoneMap is filled from it instead of the Mixamo names,
    and the skeleton's node path is taken from the glb."""
    tpl = "assets/characters/kiana_rigged.glb.import"
    need(tpl, "The import template", "It is the working Kiana setup; do not delete it.")
    with open(tpl) as f:
        text = f.read()
    text = re.sub(r'^uid=.*\n', "", text, flags=re.M)
    text = re.sub(r'^path=.*\n', "", text, flags=re.M)
    text = re.sub(r'^dest_files=.*\n', "", text, flags=re.M)
    text = re.sub(r'^source_file=.*$', 'source_file="%s"' % res(glb_path), text, flags=re.M)
    if bonemap is not None:
        text = re.sub(r'^"bone_map/(\w+)": &"[^"]*",$',
                      lambda mo: '"bone_map/%s": &"%s",' % (mo.group(1), bonemap.get(mo.group(1), "")), text, flags=re.M)
        text = text.replace('"PATH:Armature/Skeleton3D"', '"PATH:%s"' % skeleton_node_path(glb_path))
    else:
        # a Mixamo-named rig that lacks some of the 65 bones (Meshy returns 51: no Spine1, no end bones):
        # leave those humanoid slots empty instead of pointing the bone map at bones that do not exist
        have = glb_bone_names(glb_path)
        if have and "mixamorig_Spine1" not in have and "mixamorig_Spine2" in have:
            # two spine bones only: Spine2 plays the Chest, UpperChest stays empty
            text = text.replace('"bone_map/Chest": &"mixamorig_Spine1",', '"bone_map/Chest": &"mixamorig_Spine2",')
            text = text.replace('"bone_map/UpperChest": &"mixamorig_Spine2",', '"bone_map/UpperChest": &"",')
        if have:
            text = re.sub(r'^"bone_map/(\w+)": &"([^"]*)",$',
                          lambda mo: mo.group(0) if (not mo.group(2) or mo.group(2) in have)
                          else '"bone_map/%s": &"",' % mo.group(1), text, flags=re.M)
    if hips_in_metres:
        # manifest "hips_in_metres": the clips store the hips in real metres. Without this Godot sets the
        # skeleton's motion_scale and multiplies them by it, so a tall body hangs far above the floor.
        text = text.replace('"retarget/bone_map":',
                            '"retarget/rest_fixer/normalize_position_tracks": false,\n"retarget/bone_map":', 1)
    return text


def glb_bone_names(glb_path):
    """Bone names of the first skin in a .glb, as Godot writes them (':' becomes '_'). Empty set if unreadable."""
    try:
        with open(glb_path, "rb") as f:
            f.read(12)
            n = struct.unpack("<II", f.read(8))[0]
            g = json.loads(f.read(n))
        return set(g["nodes"][j]["name"].replace(":", "_") for j in g["skins"][0]["joints"])
    except Exception:
        return set()


def ensure_rigged(cid):
    """'finish' moves the rigged file to trash/: make it again from the original."""
    if not os.path.exists(work(cid, cid + "_rigged.glb")):
        if is_rigged(cid):
            cmd_convert(cid, [])
        elif os.path.exists(mixamo_path(cid)):
            cmd_attach(cid, [])


def run_style(cid):
    """tools/pipeline/style_fit.py: writes the styled model and its pictures. Godot imports here only if the hero is in the game."""
    cmd = [sys.executable, "tools/pipeline/style_fit.py", cid]
    if not os.path.exists(adir(cid, cid + ".glb.import")):
        cmd.append("--no-import")
    run_or_fail("style", cid, cmd, "style")
    say(tail(work(cid, "logs", "style.log"), 12))


def cmd_style(cid, args, explicit=True):
    """Make an imported character fit the Star Rail look (docs/plans/style-fit.md)."""
    m = load_manifest(cid)
    reason = style_fit.skip_reason(cid, m, explicit)
    t0 = time.time()
    outputs = []
    if reason:
        say("style: skipped, %s." % reason)
        asset = adir(cid, cid + ".glb")
        if m.get("style", {}).get("enabled") is False and os.path.exists(asset) and style_fit.is_styled(asset):
            ensure_rigged(cid)
            run_style(cid)  # off: puts the original model back
    else:
        ensure_rigged(cid)
        if rigged_source(cid, m) is None:
            die("There is no rigged file yet. Run attach first (after the Mixamo step).")
        run_style(cid)
        outputs = [work(cid, cid + "_styled.glb")]
    mark_done(cid, "style", outputs, time.time() - t0)


def cmd_import(cid, args):
    m = load_manifest(cid)
    ensure_rigged(cid)
    src = rigged_source(cid, m)
    if src is None:
        die("There is no rigged file yet. Run attach first (after the Mixamo step).")
    t0 = time.time()
    os.makedirs(adir(cid), exist_ok=True)
    glb = adir(cid, cid + ".glb")
    if m.get("style", {}).get("enabled"):  # a styled hero: import the styled model, not the original
        if style_fit.stale(cid):
            run_style(cid)
        src = work(cid, cid + "_styled.glb")
    shutil.copy(src, glb)
    style_fit.add_hair_bones(cid)
    run_repair(cid, m, glb)
    for stale in glob.glob(".godot/imported/%s.glb-*" % cid):
        os.remove(stale)
    bonemap = None
    if is_rigged(cid) and naming(cid) != "mixamo":
        data = read_json(bonemap_path(cid))
        if data is None or not data.get("checked"):
            die("This model has its own bone names, so it needs a checked bone map. Run: tools/pipeline.sh bonemap %s" % cid)
        bonemap = data["map"]
    with open(glb + ".import", "w") as f:
        f.write(import_template(glb, bonemap, m.get("hips_in_metres", False)))
    # Godot imports the whole project; it only does new work for the new files.
    run_or_fail("import", cid, [GODOT, "import"], "import", retry=True)
    run_or_fail("import", cid, [GODOT, "headless", "--script", "res://tools/pipeline/check_import.gd", "--",
                                "--scene=" + res(glb)], "check_import", retry=True)
    say(tail(work(cid, "logs", "check_import.log"), 3))
    mark_done(cid, "import", [glb, glb + ".import"], time.time() - t0)
    ensure_hero_json(cid)
    say("Next:  tools/pipeline.sh model %s" % cid)


def run_repair(cid, m, glb):
    """Manifest "repair": the hero's own script that mends faults of the model file, on every import."""
    if m.get("repair"):
        run_or_fail("import", cid, ["python3", m["repair"], glb], "repair")


def splice_weapons(cid, text):
    """The model scene with the weapon props of tools/anim/weapons.sh put in (again)."""
    frag_path = os.path.join("pipeline", cid, "weapons_nodes.json")
    if not os.path.exists(frag_path):
        return text
    with open(frag_path) as f:
        frag = json.load(f)
    def ours(block):
        head = block.split("\n", 1)[0]
        return ('id="wpn_' in head or 'name="WeaponAt_' in head or "/WeaponAt_" in head
                or any('[node name="%s" ' % n in head for n in frag["hide"]))
    blocks = []
    for block in text.strip().split("\n\n"):
        if block.startswith("[ext_resource"):
            block = "\n".join(l for l in block.split("\n") if 'id="wpn_' not in l)
        if block and not ours(block):
            blocks.append(block)
    last_ext = max(i for i, b in enumerate(blocks) if b.startswith("[ext_resource"))
    blocks[last_ext] += "\n" + "\n".join(frag["ext"])
    return "\n\n".join(blocks + frag["nodes"]) + "\n"


def write_model_scene(cid, m):
    glb = adir(cid, cid + ".glb")
    lib = adir(cid, cid + "_anims.res")
    s = scale = m.get("model_scale", 1.0)
    has_lib = os.path.exists(lib)
    # clips imported from other files (tools/anim/import_clip.sh) live in their own library, kept across 'anims'
    imp = adir(cid, cid + "_imported.res")
    has_imp = os.path.exists(imp)
    stk = adir(cid, cid + "_stock.res")
    has_stk = os.path.exists(stk)
    # manifest "model_fixes": meshes to hide and materials to put on meshes, kept across re-imports
    fixes = m.get("model_fixes", {})
    mats = fixes.get("materials", {})
    # deterministic mode: every clip blends from the RESET pose (library made by tools/anim/make_reset.gd; manifest "deterministic": true)
    rst = adir(cid, cid + "_reset.res")
    has_rst = bool(m.get("deterministic")) and os.path.exists(rst)
    lines = ['[gd_scene format=3]', '',
             '[ext_resource type="PackedScene" path="%s" id="1_glb"]' % res(glb)]
    if has_lib:
        lines.append('[ext_resource type="AnimationLibrary" path="%s" id="2_lib"]' % res(lib))
    if has_imp:
        lines.append('[ext_resource type="AnimationLibrary" path="%s" id="3_imported"]' % res(imp))
    if has_rst:
        lines.append('[ext_resource type="AnimationLibrary" path="%s" id="9_reset"]' % res(rst))
    if has_stk:
        lines.append('[ext_resource type="AnimationLibrary" path="%s" id="4_stock"]' % res(stk))
    mat_files = list(dict.fromkeys(mats.values()))
    for i, name in enumerate(mat_files):
        lines.append('[ext_resource type="Material" path="%s" id="mat_%d"]' % (res(adir(cid, name)), i))
    lines += ['', '[node name="%sModel" type="Node3D"]' % m["display_name"].replace(" ", ""), '',
              '[node name="Wrap" type="Node3D" parent="."]',
              'transform = Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g, 0, 0, 0)' % (s, s, s), '',
              '[node name="Rig" parent="Wrap" instance=ExtResource("1_glb")]', '',
              '[node name="AnimationPlayer" type="AnimationPlayer" parent="Wrap/Rig"]']
    if has_rst:
        lines += ['libraries/ = ExtResource("9_reset")', 'deterministic = true']
    if has_lib:
        lines.append('libraries/custom = ExtResource("2_lib")')
    if has_imp:
        lines.append('libraries/imported = ExtResource("3_imported")')
    if has_stk:
        lines.append('libraries/stock = ExtResource("4_stock")')
    # a "materials" key is a mesh name, or "mesh:surface" for a mesh with more than one surface
    surfaces = {}
    for key, name in mats.items():
        mesh, _, surface = key.partition(":")
        surfaces.setdefault(mesh, {})[int(surface or 0)] = name
    for mesh in dict.fromkeys(list(surfaces) + fixes.get("hide", [])):
        lines += ['', '[node name="%s" parent="Wrap/Rig/%s"]' % (mesh, fixes["skeleton"])]
        if mesh in fixes.get("hide", []):
            lines.append('visible = false')
        for surface, name in sorted(surfaces.get(mesh, {}).items()):
            lines.append('surface_material_override/%d = ExtResource("mat_%d")' % (surface, mat_files.index(name)))
    path = adir(cid, cid + "_model.tscn")
    with open(path, "w") as f:
        f.write(splice_weapons(cid, "\n".join(lines) + "\n"))
    return path


def cmd_model(cid, args):
    m = load_manifest(cid)
    need(adir(cid, cid + ".glb"), "The imported model", "Run: tools/pipeline.sh import %s" % cid)
    path = write_model_scene(cid, m)
    say("Wrote %s%s." % (path, "" if os.path.exists(adir(cid, cid + "_anims.res")) else " (the animation library is added after 'anims')"))
    mark_done(cid, "model", [path], 0)
    say("Next:  tools/pipeline.sh anims %s" % cid)


def cmd_anims(cid, args):
    m = load_manifest(cid)
    model = adir(cid, cid + "_model.tscn")
    need(model, "The model scene", "Run: tools/pipeline.sh model %s" % cid)
    lib = adir(cid, cid + "_anims.res")
    t0 = time.time()
    # never delete the library: it holds the finished moves (custom/<Hero>_*); build_library.gd carries over what it does not build
    write_model_scene(cid, m)
    run_or_fail("anims", cid, [GODOT, "headless", "--script", "res://tools/anim/build_library.gd", "--",
                               "--model", res(model), "--out", res(lib), "--recipes", "all",
                               "--library-name", "custom"], "anims", retry=True)
    write_model_scene(cid, m)
    log = tail(work(cid, "logs", "anims.log"), 40)
    n = len([l for l in log.splitlines() if l.startswith("built ")])
    say("Built %d animations -> %s. The model scene now loads them as library 'custom'." % (n, lib))
    mark_done(cid, "anims", [lib, model], time.time() - t0)
    say("Next:  tools/pipeline.sh qa %s" % cid)


def cmd_qa(cid, args):
    load_manifest(cid)
    model = adir(cid, cid + "_model.tscn")
    lib = adir(cid, cid + "_anims.res")
    need(lib, "The animation library", "Run: tools/pipeline.sh anims %s" % cid)
    log = work(cid, "logs", "qa.log")
    code = run([GODOT, "headless", "--script", "res://tools/anim/qa_library.gd", "--",
                "--model", res(model), "--lib", res(lib)], log)
    text = open(log, errors="replace").read()
    warns = [l for l in text.splitlines() if re.match(r"\s*WARN\s", l)]
    fails = [l for l in text.splitlines() if re.match(r"\s*FAIL\s", l)]
    for l in warns:
        say("  " + l.strip())
    summary = [l.strip() for l in text.splitlines() if "SUMMARY" in l][-1:]
    if code != 0 or fails:
        for l in fails:
            say("  " + l.strip())
        say("Step 'qa' FAILED. Full log: " + log)
        say("What to try: " + HINTS["qa"])
        sys.exit(1)
    say("QA passed with %d warning(s). %s" % (len(warns), "".join(summary)))
    mark_done(cid, "qa", [log], 0)
    say("Next:  tools/pipeline.sh sheets %s" % cid)


def cmd_sheets(cid, args):
    load_manifest(cid)
    model = adir(cid, cid + "_model.tscn")
    lib = adir(cid, cid + "_anims.res")
    need(lib, "The animation library", "Run: tools/pipeline.sh anims %s" % cid)
    outs = []
    for clip in RECIPES_FOR_SHEETS:
        out = work(cid, "sheets", clip + ".png")
        run_or_fail("sheets", cid, ["tools/anim/sheet.sh", model, lib, clip, out, "8", "front,side"],
                    "sheet_" + clip)
        outs.append(out)
        say("  " + out)
    say("Look at these pictures: do the arms and legs bend naturally, is the body in one piece?")
    mark_done(cid, "sheets", outs, 0)
    say("Next:  tools/pipeline.sh wire %s" % cid)


def character_moves(cid):
    """Read content/characters/<id>.tres: {kind name: move id} for basic, light, heavy, ultimate."""
    path = os.path.join("content", "characters", cid + ".tres")
    if not os.path.exists(path):
        return None
    text = open(path).read()
    paths = dict((i, p) for p, i in re.findall(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"\]', text))
    out = {}
    for kind in ("basic", "light", "heavy", "ultimate"):
        mm = re.search(r'^%s = ExtResource\("([^"]+)"\)' % kind, text, flags=re.M)
        if mm and mm.group(1) in paths:
            mp = paths[mm.group(1)].replace("res://", "")
            if os.path.exists(mp):
                idm = re.search(r'^id = &"([^"]+)"', open(mp).read(), flags=re.M)
                if idm:
                    out[kind] = idm.group(1)
    return out


def vec(v):
    return "Vector3(%g, %g, %g)" % tuple(v)


def cmd_wire(cid, args):
    m = load_manifest(cid)
    model = adir(cid, cid + "_model.tscn")
    need(model, "The model scene", "Run: tools/pipeline.sh model %s" % cid)
    ext = [('PackedScene', model, "m")]
    props = []
    for side, prefix in (("right", "weapon"), ("left", "offhand_weapon")):
        w = m.get("weapons", {}).get(side, {})
        if w.get("scene"):
            ext.append(("PackedScene", w["scene"].replace("res://", ""), prefix))
            props.append("%s_scene = ExtResource(\"%s\")" % (prefix, prefix))
            props.append("%s_offset = %s" % (prefix, vec(w.get("offset", [0, 0, 0]))))
            props.append("%s_rotation_degrees = %s" % (prefix, vec(w.get("rotation", [0, 0, 0]))))
    if m.get("effect_style"):
        ext.append(("Resource", m["effect_style"].replace("res://", ""), "style"))
        props.append('effect_style = ExtResource("style")')
    moves = character_moves(cid)
    clips = {"basic": ["Slash"], "light": ["Shoot"], "heavy": ["HeavySlash", "HeavyHeadshot"]}
    clips.update(m.get("clips", {}))
    move_lines = []
    for kind, mid in (moves or {}).items():
        if kind in clips:
            names = ", ".join('&"%s"' % (c if "/" in c else "custom/" + c) for c in clips[kind])
            move_lines.append('&"%s": [%s]' % (mid, names))
    anim_lines = ['anim_idle = &"custom/Idle"', 'anim_attack = &"custom/Slash"',
                  'anim_hit = &"custom/Hit"', 'anim_defeat = &"custom/Defeat"']
    move_block = ("move_anims = {\n" + ",\n".join(move_lines) + "\n}") if move_lines else ""
    # Keep what is already in the skin: hand-set clips (anim_*), the per-move clips (move_anims) and the weapon
    # (weapon_*). Without this, running wire again would replace a hand-tuned character (Welt) with generic custom/* clips.
    path = os.path.join("content", "skins", cid + "_default.tres")
    new_skin = not os.path.exists(path)
    if not new_skin:
        old = open(path).read()
        kept = dict(re.findall(r"^(anim_\w+) = (.+)$", old, re.M))
        if kept:
            anim_lines = ["%s = %s" % (k, v) for k, v in kept.items()]
        mm = re.search(r"^move_anims = \{.*?^\}", old, re.M | re.S)
        if mm:
            move_block = mm.group(0)
        if not m.get("weapons", {}).get("right", {}).get("scene"):
            wm = re.search(r'^weapon_scene = ExtResource\("(\w+)"\)', old, re.M)
            em = re.search(r'^\[ext_resource type="PackedScene" path="res://([^"]+)" id="%s"\]' % wm.group(1), old, re.M) if wm else None
            if em:
                ext.append(("PackedScene", em.group(1), "weapon"))
                props.append('weapon_scene = ExtResource("weapon")')
                for k in ("weapon_offset", "weapon_rotation_degrees"):
                    km = re.search(r"^%s = .+$" % k, old, re.M)
                    if km:
                        props.append(km.group(0))
        say("Kept the clips, move clips and weapon already in %s." % path)
    out = ['[gd_resource type="Resource" script_class="SkinData" format=3]', '']
    out.append('[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="script"]')
    for typ, p, i in ext:
        out.append('[ext_resource type="%s" path="res://%s" id="%s"]' % (typ, p, i))
    out += ['', '[resource]', 'script = ExtResource("script")',
            'id = &"%s_default"' % cid, 'display_name = "%s (Default)"' % m["display_name"],
            'model_scene = ExtResource("m")',
            'tint_model = %s' % ("true" if m.get("tint_model") else "false")]
    out += props
    out += anim_lines
    if move_block:
        out.append(move_block)
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    say("Wrote %s." % path)
    if m.get("style", {}).get("enabled") and os.path.exists(os.path.join("content", "presentation", "toon", cid + "_toon.tres")):
        style_fit.set_skin(cid, True)  # the style step ran before there was a skin to hold its preset
    ensure_hero_json(cid)
    if new_skin:    # an existing skin keeps its idle; `idle <id>` changes it on request
        cmd_idle(cid, [])
    if moves is None:
        say("There is no content/characters/%s.tres yet, so the skin has no per-move clips. You still need to design" % cid)
        say("this character's stats and moves (that is your design, nothing is invented), then run wire again.")
    else:
        say("Bound clips for moves: %s." % ", ".join(moves.values()))
        say("Make sure content/characters/%s.tres uses this skin (default_skin)." % cid)
    mark_done(cid, "wire", [path], 0)
    say("Done. Run tools/verify.sh before you commit.")


# ---------- the per-hero choices for custom moves, and the idle the move tools need ----------

HERO_ABOUT = ('Choices for custom moves; describe-move reads them. temper: "" (from the form FEEL word), relaxed, cool, playful, fierce or frantic. '
              'acting_hand: right or left. face_can_show: true, false, or null (nobody looked yet); false when a helmet, mask or hair hides it. '
              'run_clips: male or female. sword_side: the hip a sword hangs at, only for a hero with a sword. '
              '_defaults: choices nobody looked at yet; take a name out of the list once you checked it.')
SWORD = re.compile(r"sword|blade|katana|bokuto|sabre|saber", re.I)
IDLE_CLIP = "Mix_Idle"    # the move tools accept an imported/ clip whose name ends in Idle (tools/anim/find_clip.py idle_clip)


def women():
    return (read_json(os.path.join("tools", "anim", "clip_sources.json"), {}) or {}).get("women", [])


def has_sword(cid):
    """Does the skin or the weapon list name a sword? Words only: a hero made without a weapon yet has none."""
    skin, weapons = os.path.join("content", "skins", cid + "_default.tres"), os.path.join(pdir(cid), "weapons.json")
    text = "".join(re.findall(r'^\[ext_resource[^\n]*path="[^"]*weapons?/([^"]*)"', open(skin).read(), re.M)) if os.path.exists(skin) else ""
    return bool(SWORD.search(text + (open(weapons).read() if os.path.exists(weapons) else "")))


def ensure_hero_json(cid):
    """pipeline/<id>/hero.json with the defaults; a file that is there is the hero's own and stays."""
    path = os.path.join(pdir(cid), "hero.json")
    if not os.path.exists(path):
        hero = {"_about": HERO_ABOUT, "temper": "", "acting_hand": "right", "face_can_show": None, "run_clips": "female" if cid in women() else "male"}
        hero.update({"sword_side": "left"} if has_sword(cid) else {})
        hero["_defaults"] = [k for k in ("acting_hand", "run_clips", "sword_side") if k in hero]
        write_json(path, hero)
        say("Wrote %s. These are only defaults, please check them: %s." % (path, ", ".join("%s %s" % (k, hero[k]) for k in hero["_defaults"])))
    return read_json(path)


def cmd_hero(cid, args):
    say(json.dumps(ensure_hero_json(cid), indent=1))


def cmd_idle(cid, args):
    """Puts the standard idle into the 'imported' library and makes the skin stand in it. -> it worked"""
    m = load_manifest(cid)
    skin = os.path.join("content", "skins", cid + "_default.tres")
    need(skin, "The skin", "Run: tools/pipeline.sh wire %s" % cid)
    female = ensure_hero_json(cid).get("run_clips") == "female"
    src = "assets/animations/stock/%sIdle.fbx" % ("female/" if female else "")
    log = work(cid, "logs", "idle.log")
    code = run(["tools/anim/import_clip.sh", cid, src, "--name", IDLE_CLIP, "--loop", "--in-place", "--fingers", "--fit-body"], log)
    if code != 0:
        say(tail(log))
        say("The idle was NOT added (exit code %d), the skin is unchanged. Custom moves need it: tools/pipeline.sh idle %s" % (code, cid))
        return False
    write_model_scene(cid, m)    # so the model scene loads the 'imported' library
    text = open(skin).read()
    text = re.sub(r"^anim_idle = .*$", 'anim_idle = &"imported/%s"' % IDLE_CLIP, text, flags=re.M)
    with open(skin, "w") as f:
        f.write(text)
    say("%s now stands in imported/%s (%s)." % (skin, IDLE_CLIP, src))
    return True


# ---------- extra looks (skins) of one character ----------

def skin_folder(cid, name):
    return adir(cid, "skins", name)


def skin_id(cid, name):
    return "%s_%s" % (cid, name)


def skin_display_name(base_display, name, given=""):
    return given or "%s (%s)" % (base_display, name.replace("_", " ").title())


def compare_bones(base_bones, skin_bones):
    """(missing, extra): base bones the skin lacks, skin bones the base lacks. Empty `missing` = the base's animations fit."""
    base, skin = set(base_bones), set(skin_bones)
    return sorted(base - skin), sorted(skin - base)


def skin_text(cid, name, display, base_skin, skin_model):
    """The SkinData text of an extra skin: its own id, name and model scene. Everything else comes from its base skin."""
    return """[gd_resource type="Resource" script_class="SkinData" format=3]

[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="script"]
[ext_resource type="Resource" path="%s" id="base"]
[ext_resource type="PackedScene" path="%s" id="model"]

[resource]
script = ExtResource("script")
id = &"%s"
display_name = "%s"
base = ExtResource("base")
model_scene = ExtResource("model")
""" % (base_skin, skin_model, skin_id(cid, name), display.replace("\\", "\\\\").replace('"', '\\"'))


def without_missing_hidden(scene, m, glb):
    """A skin that lacks one of the base's hidden meshes must not name it in its scene."""
    with open(glb, "rb") as f:
        data = f.read()
    for mesh in m.get("model_fixes", {}).get("hide", []):
        if ('"%s"' % mesh).encode() not in data:
            scene = re.sub(r'\n\[node name="%s" [^\n]*\nvisible = false\n' % mesh, "", scene)
    return scene


def cmd_add_skin(cid, args):
    """add-skin <id> <skin_name> <model file> [--display "Name"]: one more look for an existing character."""
    display = ""
    if "--display" in args:
        i = args.index("--display")
        display = args[i + 1] if i + 1 < len(args) else ""
        args = args[:i] + args[i + 2:]
    if len(args) < 2:
        die('usage: add-skin <id> <skin_name> <model file> [--display "Name"]')
    name, src = args[0], args[1]
    if not re.fullmatch(r"[a-z][a-z0-9_]*", name):
        die("The skin name must be lowercase letters, digits and underscores, e.g. 'super'.")
    if name == "default":
        die("'default' is the base look made by init and wire. Pick another skin name.")
    m = load_manifest(cid)
    need(src, "The skin's model file", "Give the path to the .glb/.fbx/.blend of this look.")
    base_glb = adir(cid, cid + ".glb")
    base_scene = adir(cid, cid + "_model.tscn")
    base_skin = os.path.join("content", "skins", cid + "_default.tres")
    need(base_glb, "The base model", "Finish the base character first (tools/pipeline.sh status %s)." % cid)
    need(base_scene, "The base model scene", "Run: tools/pipeline.sh model %s" % cid)
    need(base_skin, "The base skin", "Run: tools/pipeline.sh wire %s first (the new skin takes its settings from it)." % cid)
    absrc = os.path.abspath(src)
    if not absrc.startswith(ROOT + os.sep):  # outside the repo: keep an original in inbox/<id>/
        dest = os.path.join("inbox", cid, os.path.basename(src))
        cleanup.ensure_folders()
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        shutil.copy(src, dest)
        src = dest
    else:
        src = os.path.relpath(absrc, ROOT)
    folder = skin_folder(cid, name)
    glb = os.path.join(folder, skin_id(cid, name) + ".glb")
    os.makedirs(work(cid, "logs"), exist_ok=True)
    convert_file(cid, m, src, glb, "add_skin_" + name)
    run_repair(cid, m, glb)
    # the skin's bones must match the base skeleton, or the base animations will not play on it
    missing, extra = compare_bones(glb_bone_names(base_glb), glb_bone_names(glb))
    for stale in glob.glob(".godot/imported/%s.glb-*" % skin_id(cid, name)):
        os.remove(stale)
    bonemap = None
    if is_rigged(cid) and naming(cid) != "mixamo":
        data = read_json(bonemap_path(cid))
        if data and data.get("checked"):
            bonemap = data["map"]
    with open(glb + ".import", "w") as f:
        f.write(import_template(glb, bonemap, m.get("hips_in_metres", False)))
    run_or_fail("import", cid, [GODOT, "import"], "add_skin_import", retry=True)
    # the skin's model scene is the base scene with this skin's model swapped in (same animation libraries)
    scene = os.path.join(folder, skin_id(cid, name) + "_model.tscn")
    with open(scene, "w") as f:
        f.write(without_missing_hidden(open(base_scene).read().replace(res(base_glb), res(glb)), m, glb))
    # the skin resource: never overwritten if it exists (you may have edited it)
    path = os.path.join("content", "skins", skin_id(cid, name) + ".tres")
    disp = skin_display_name(m["display_name"], name, display)
    if os.path.exists(path):
        say("%s already exists: kept as it is." % path)
    else:
        with open(path, "w") as f:
            f.write(skin_text(cid, name, disp, res(base_skin), res(scene)))
        say("Wrote %s (display name: %s)." % (path, disp))
    skins = m.setdefault("skins", {})
    skins[name] = {"source": src, "model": glb}
    write_json(os.path.join(pdir(cid), "manifest.json"), m)
    say("Model: %s, scene: %s" % (glb, scene))
    if missing:
        say("WARNING: this look's skeleton does not match %s's. It lacks %d bone(s) the base animations use (e.g. %s)."
            % (cid, len(missing), ", ".join(missing[:4])))
        say("The base animations will not play correctly on it: this skin needs its own animation build (a separate character")
        say("run of the pipeline). It is registered anyway, so you can look at it in the viewer: tools/viewer.sh %s --skin=%s" % (cid, name))
    else:
        say("Bones match the base skeleton%s: the base animations are reused." % (" (the skin has %d extra bones, harmless)" % len(extra) if extra else ""))
    say("If you add stock or shared animations to %s later, run this command again to refresh the skin's scene." % cid)
    say("Look:  tools/viewer.sh %s --skin=%s" % (cid, name))


def shared_targets():
    """Every character with a model scene: assets/characters/<id>/<id>_model.tscn or assets/characters/<id>_model.tscn."""
    ids = set()
    for p in glob.glob(os.path.join("assets", "characters", "*", "*_model.tscn")):
        cid = os.path.basename(p)[:-len("_model.tscn")]
        if os.path.basename(os.path.dirname(p)) == cid:
            ids.add(cid)
    for p in glob.glob(os.path.join("assets", "characters", "*_model.tscn")):
        ids.add(os.path.basename(p)[:-len("_model.tscn")])
    return sorted(ids)


def model_scene(cid):
    for p in (adir(cid, cid + "_model.tscn"), os.path.join("assets", "characters", cid + "_model.tscn")):
        if os.path.exists(p):
            return p
    return None


def shared_one(cid):
    """Fit every shared clip onto one character. Skips clips already fitted from an unchanged file (cheap to rerun)."""
    model = model_scene(cid)
    if model is None:
        say("  %s: no model scene yet, skipped" % cid)
        return True
    files = sorted(glob.glob(os.path.join(SHARED_DIR, "*.json")))
    lib = os.path.join(os.path.dirname(model), cid + "_imported.res")
    lib_bytes = open(lib, "rb").read() if os.path.exists(lib) else b""
    stamps_path = work(cid, "shared_stamps.json")
    stamps = read_json(stamps_path, {})
    tools_hash = hashlib.sha1(b"".join(open(t, "rb").read() for t in SHARED_TOOLS)).hexdigest()
    ok = True
    for f in files:
        name = (read_json(f, {}) or {}).get("name") or os.path.splitext(os.path.basename(f))[0]
        rel = f.replace(os.sep, "/")
        stamp = hashlib.sha1(open(f, "rb").read()).hexdigest() + tools_hash
        if stamps.get(rel) == stamp and name.encode() in lib_bytes:
            say("  %s: %s already up to date" % (cid, name))
            continue
        log = work(cid, "logs", "shared_%s.log" % os.path.splitext(os.path.basename(f))[0])
        code = run(["tools/anim/import_vmd.sh", cid, rel, "--name", name], log)
        notes = [l.strip() for l in tail(log, 40).splitlines() if l.startswith("note:")]
        if code != 0:
            ok = False
            say("  %s: %s FAILED (exit code %d). Last lines of %s:" % (cid, name, code, log))
            say(tail(log))
        else:
            stamps[rel] = stamp
            write_json(stamps_path, stamps)
            say("  %s: %s added%s" % (cid, name, (" (" + "; ".join(n[6:] for n in notes) + ")") if notes else ""))
    return ok


def cmd_shared(cid, args):
    files = glob.glob(os.path.join(SHARED_DIR, "*.json"))
    if not files:
        say("No shared clips in %s (make one with tools/anim/import_vmd.sh <id> <dance.vmd>)." % SHARED_DIR)
        if cid != "all" and os.path.exists(os.path.join(pdir(cid), "manifest.json")):
            mark_done(cid, "shared", [], 0)
        return
    ids = shared_targets() if cid == "all" else [cid]
    say("Fitting %d shared clip(s) onto: %s" % (len(files), ", ".join(ids)))
    failed = [c for c in ids if not shared_one(c)]
    for c in ids:
        if c not in failed and os.path.exists(os.path.join(pdir(c), "manifest.json")):
            lib = os.path.join(os.path.dirname(model_scene(c) or adir(c, "x")), c + "_imported.res")
            mark_done(c, "shared", [lib.replace(os.sep, "/")], 0)
    if failed:
        say("Step 'shared' FAILED for: %s" % ", ".join(failed))
        say("What to try: " + HINTS["shared"])
        sys.exit(1)
    say("Done. Play them in the viewer: tools/viewer.sh <id>, library 'imported'.")


def stock_targets():
    """Characters that went through the pipeline (have a manifest) and have a model scene. Older hand-made ones (kiana) are left out."""
    return [c for c in shared_targets() if os.path.exists(os.path.join(pdir(c), "manifest.json"))]


def stock_one(cid):
    """Import every catalog clip into the character's own 'stock' library (<id>_stock.res), in place (no root motion).
    Skips clips already imported from an unchanged file, catalog entry and import tool (cheap to rerun)."""
    model = model_scene(cid)
    if model is None:
        say("  %s: no model scene yet, skipped" % cid)
        return True
    clips = (read_json(STOCK_CATALOG, {}) or {}).get("clips", [])
    lib = os.path.join(os.path.dirname(model), cid + "_stock.res")
    lib_bytes = open(lib, "rb").read() if os.path.exists(lib) else b""
    stamps_path = work(cid, "stock_stamps.json")
    stamps = read_json(stamps_path, {})
    tools_hash = hashlib.sha1(b"".join(open(t, "rb").read() for t in SHARED_TOOLS)).hexdigest()
    ok = True
    done = 0
    for c in clips:
        name, rel = c["id"], os.path.join(STOCK_DIR, c["file"]).replace(os.sep, "/")
        if not os.path.exists(rel):
            say("  %s: %s: file %s is missing, skipped" % (cid, name, rel))
            ok = False
            continue
        opts = c.get("import", {}) or {}
        stamp = hashlib.sha1(open(rel, "rb").read() + json.dumps([c.get("loop"), opts], sort_keys=True).encode()).hexdigest() + tools_hash
        if stamps.get(name) == stamp and name.encode() in lib_bytes:
            done += 1
            continue
        cmd = ["tools/anim/import_clip.sh", cid, rel, "--name", name, "--library", "stock", "--no-root-motion"]
        if c.get("loop"):
            cmd.append("--loop")
        if opts.get("in_place"):
            cmd.append("--in-place")
        if opts.get("trim"):
            cmd += ["--trim", str(opts["trim"])]
        if opts.get("source_turn_y"):
            cmd += ["--source-turn-y", str(opts["source_turn_y"])]
        log = work(cid, "logs", "stock_%s.log" % name)
        code = run(cmd, log)
        if code != 0:  # Godot sometimes trips on start-up (not on the clip): try once more
            code = run(cmd, log)
        if code != 0:
            ok = False
            say("  %s: %s FAILED (exit code %d). Last lines of %s:" % (cid, name, code, log))
            say(tail(log))
        else:
            stamps[name] = stamp
            write_json(stamps_path, stamps)
            done += 1
            say("  %s: %s added" % (cid, name))
        lib_bytes = open(lib, "rb").read() if os.path.exists(lib) else b""
    say("  %s: %d of %d stock clips in %s" % (cid, done, len(clips), lib))
    return ok


def cmd_stock(cid, args):
    clips = (read_json(STOCK_CATALOG, {}) or {}).get("clips", [])
    if not clips:
        say("No stock clips in %s." % STOCK_CATALOG)
        return
    ids = stock_targets() if cid == "all" else [cid]
    say("Importing %d stock clip(s) into the 'stock' library of: %s" % (len(clips), ", ".join(ids)))
    failed = [c for c in ids if not stock_one(c)]
    for c in ids:
        if c not in failed and os.path.exists(os.path.join(pdir(c), "manifest.json")):
            lib = os.path.join(os.path.dirname(model_scene(c) or adir(c, "x")), c + "_stock.res")
            mark_done(c, "stock", [lib.replace(os.sep, "/")], 0)
    if failed:
        say("Step 'stock' FAILED for: %s" % ", ".join(failed))
        say("What to try: " + HINTS["stock"])
        sys.exit(1)
    say("Done. Play them in the viewer: tools/viewer.sh <id>, clips shown as stock/<Name>.")


def source_family(cid, src):
    """What belongs to the source model when it sits in assets/. Returns (to_inbox, to_trash): lists of
    (repo path, path inside inbox/<id>/). Textures Godot extracted from a .glb are copies of what the .glb holds: trash."""
    d = os.path.dirname(src)
    stem = os.path.splitext(os.path.basename(src))[0]
    side = (".import", ".uid")
    to_inbox, to_trash = [], []
    own_files = [f for f in os.listdir(d) if os.path.isfile(os.path.join(d, f))]
    # a folder made for this one download (not assets/characters itself, not the character's own folder, no scenes in it)
    dedicated = (len(d.split("/")) >= 3 and d != "assets/characters/" + cid
                 and not any(f.endswith((".tscn", ".tres", ".res", ".gd")) for f in own_files))
    if dedicated:
        for f in cleanup.walk_files(d):
            if not f.endswith(side):
                to_inbox.append((f, f[len(d) + 1:]))
        return to_inbox, to_trash
    wanted = {os.path.basename(src)}
    if src.lower().endswith(".gltf"):
        g = read_json(src, {})
        from urllib.parse import unquote
        for item in g.get("buffers", []) + g.get("images", []):
            if item.get("uri") and not item["uri"].startswith("data:"):
                wanted.add(unquote(item["uri"]))
    for f in own_files:
        if f.endswith(side):
            continue
        base = os.path.splitext(f)[0]
        if f in wanted or base == stem:
            to_inbox.append((d + "/" + f, f))
        elif f.startswith(stem + "_") and os.path.splitext(f)[1].lower() in cleanup.IMAGE_EXT:
            to_trash.append((d + "/" + f, ""))
    return to_inbox, to_trash


def rewrite_paths(cid, pairs):
    """Replace old paths with new ones in the small json files of pipeline/<id>/ (not the logs)."""
    for dp, dn, fn in os.walk(pdir(cid)):
        dn[:] = [x for x in dn if x != "logs"]
        for f in fn:
            if not f.endswith(".json"):
                continue
            path = os.path.join(dp, f)
            text = open(path).read()
            new = text
            for old, to in pairs:
                new = new.replace(old, to)
            if new != text:
                open(path, "w").write(new)


def step_counts(st, name):
    """Done, or not needed any more: a hero imported before the style step existed is not restyled by itself."""
    return step_done(st, name) or (name == "style" and step_done(st, "import"))


def all_steps_done(cid):
    st = load_status(cid)
    already = is_rigged(cid)
    for name, who, what in STEPS:
        skipped = (already and name in SKIP_IF_RIGGED) or (not already and name in SKIP_IF_NOT_RIGGED)
        if not skipped and not step_counts(st, name):
            return False
    return True


def cmd_finish(cid, args):
    """Last step: keep only the game's own files in assets/. The original goes to inbox/<id>/, big in-between files go to trash/."""
    if cid == "all":
        for mp in sorted(glob.glob(os.path.join("pipeline", "*", "manifest.json"))):
            one = os.path.basename(os.path.dirname(mp))
            say("== %s" % one)
            cmd_finish(one, args)
        return
    m = load_manifest(cid)
    if not all_steps_done(cid):
        say("finish: '%s' still has steps to do (see status). Not tidying yet." % cid)
        return
    cleanup.ensure_folders()
    nfiles = nbytes = 0
    # (i) the original out of assets/
    src = m["source"].replace(os.sep, "/")
    if src.startswith("assets/") and os.path.exists(src):
        to_inbox, to_trash = source_family(cid, src)
        pairs = []
        for f, inner in to_inbox:
            for orig, dest, n, files in cleanup.move_to_inbox(f, cid, inner, "source of " + cid):
                nfiles += files
                nbytes += n
                pairs.append((orig, dest))
        for f, _ in to_trash:
            for _, _, n, files in cleanup.move_to_trash(f, "texture Godot extracted from the source of " + cid):
                nfiles += files
                nbytes += n
        new_src = next((d for o, d in pairs if o == src), None)
        if new_src:
            dirpairs = []
            d = os.path.dirname(src)
            if all(dest.startswith("inbox/%s/" % cid) for _, dest in pairs) and len(pairs) > 1 and pairs[0][0].startswith(d + "/"):
                dirpairs = [(d + "/", "inbox/%s/" % cid)]
            m["source"] = new_src
            write_json(os.path.join(pdir(cid), "manifest.json"), m)
            rewrite_paths(cid, dirpairs + pairs)
    # (ii) work/: keep logs, sheets, pictures and small json; the rest can be made again with --redo
    w = work(cid)
    if os.path.isdir(w):
        mix = work(cid, cid + "_mixamo.fbx")
        if os.path.exists(mix):  # the Mixamo result cost 5 minutes of clicking: an original
            for _, _, n, files in cleanup.move_to_inbox(mix, cid, cid + "_mixamo.fbx", "Mixamo result of " + cid):
                nfiles += files
                nbytes += n
        for name in sorted(os.listdir(w)):
            p = os.path.join(w, name)
            if os.path.isdir(p):
                if name != "imports":
                    continue
            elif os.path.splitext(name)[1].lower() in (".json", ".log", ".txt", ".md"):
                continue
            for _, _, n, files in cleanup.move_to_trash(p, "big in-between file of pipeline/%s (make it again with --redo)" % cid):
                nfiles += files
                nbytes += n
    trash_now = sum(cleanup.size_of(os.path.join("trash", x)) for x in os.listdir("trash") if x not in ("README.md", ".gdignore")) if os.path.isdir("trash") else 0
    say("Tidy: moved %d files (%.1f MB) to inbox/ and trash/. trash/ now holds %.1f MB: empty it with tools/cleanup.sh empty when you like."
        % (nfiles, nbytes / 1024 / 1024, trash_now / 1024 / 1024))


def step_done(st, name):
    return name in st["steps"]


def cmd_motion(cid, args):
    """Play one battle move and measure its motion faults (tools/anim/motion_meter.sh, docs/pipeline/motion-meter.md)."""
    move = args[0] if args else "basic"
    code = subprocess.run(["tools/anim/motion_meter.sh", cid, move] + args[1:]).returncode
    sys.exit(code)


def cmd_status(cid, args):
    m = load_manifest(cid)
    st = load_status(cid)
    insp = read_json(work(cid, "inspect.json"), {})
    already = insp.get("verdict", {}).get("status") == "already_rigged"
    say("Character '%s' (%s), source: %s" % (cid, m["display_name"], m["source"]))
    nxt = None
    for name, who, what in STEPS:
        skipped = (already and name in SKIP_IF_RIGGED) or (not already and name in SKIP_IF_NOT_RIGGED)
        if step_counts(st, name):
            mark = "[done]  "
        elif skipped:
            mark = "[skip]  "
        elif nxt is None:
            mark = "[NEXT]  "
            nxt = name
        else:
            mark = "[todo]  "
        tag = " (manual)" if who == "manual" else ""
        say("  %s%-8s %s%s" % (mark, name, what, tag))
    say()
    if nxt is None:
        say("Everything is done. Run tools/verify.sh, then look at the sheets in %s." % work(cid, "sheets"))
    elif nxt == "mixamo":
        say("Next is the manual Mixamo step:  tools/pipeline.sh mixamo %s   (prints exactly what to click)" % cid)
        say("Then:  tools/pipeline.sh mixamo-done %s" % cid)
    else:
        say("Next:  tools/pipeline.sh %s %s      (or run them all:  tools/pipeline.sh all %s)" % (nxt, cid, cid))


def cmd_all(cid, args):
    redo = "--redo" in args
    load_manifest(cid)
    for name in STEP_NAMES:
        if name == "init":
            continue
        st = load_status(cid)
        insp = read_json(work(cid, "inspect.json"), {})
        rigged = insp.get("verdict", {}).get("status") == "already_rigged"
        if (rigged and name in SKIP_IF_RIGGED) or (not rigged and name in SKIP_IF_NOT_RIGGED):
            continue
        if name == "mixamo":
            if not step_done(st, "mixamo"):
                say("\n=== Stopping at the manual step ===")
                cmd_mixamo(cid, [])
                return
            continue
        if step_counts(st, name) and not redo and name not in ("shared", "stock"):
            say("== %s: already done (use --redo to run again)" % name)
            continue
        say("\n== %s ==" % name)
        t0 = time.time()
        if name == "style":
            cmd_style(cid, [], explicit=False)
        else:
            COMMANDS[name](cid, [])
        st = load_status(cid)
        if name == "bonemap" and "bonemap" not in st["steps"]:
            return
        if name in st["steps"]:
            st["steps"][name]["seconds"] = round(time.time() - t0, 1)
            write_json(os.path.join(pdir(cid), "status.json"), st)
    say("\nAll steps done.")
    cmd_finish(cid, [])


COMMANDS = {
    "init": cmd_init, "status": cmd_status, "inspect": cmd_inspect, "prep": cmd_prep,
    "mixamo": cmd_mixamo, "mixamo-done": cmd_mixamo_done, "attach": cmd_attach, "convert": cmd_convert, "bonemap": cmd_bonemap, "style": cmd_style, "import": cmd_import,
    "model": cmd_model, "anims": cmd_anims, "qa": cmd_qa, "sheets": cmd_sheets, "wire": cmd_wire,
    "shared": cmd_shared, "stock": cmd_stock, "add-skin": cmd_add_skin, "finish": cmd_finish,
    "hero": cmd_hero, "idle": cmd_idle,
    "all": cmd_all, "board": None, "motion": cmd_motion, "hsr": None, "character": None,
}


def main():
    if len(sys.argv) >= 2 and sys.argv[1] == "board":  # one table for every skin, no <id> needed (tools/pipeline/board.py)
        import board
        board.cmd_board(sys.argv[2:])
        return
    if len(sys.argv) >= 2 and sys.argv[1] == "hsr":  # one command per Star Rail hero (tools/pipeline/hsr.py, docs/pipeline/hsr-one-command-design.md)
        import hsr
        sys.exit(hsr.main(sys.modules[__name__], sys.argv[2:]))
    if len(sys.argv) >= 2 and sys.argv[1] == "character":  # one command for any humanoid model (tools/pipeline/character.py, docs/pipeline/character-command.md)
        import character
        sys.exit(character.main(sys.modules[__name__], sys.argv[2:]))
    if len(sys.argv) < 3 or sys.argv[1] not in COMMANDS:
        say(__doc__)
        say("Commands: " + ", ".join(COMMANDS))
        sys.exit(2)
    COMMANDS[sys.argv[1]](sys.argv[2], sys.argv[3:])


if __name__ == "__main__":
    main()
