#!/usr/bin/env python3
"""Character pipeline: one command per step, from a static 3D model to a playable skin.

    python3 tools/pipeline/pipeline.py <command> <id> [...]      (or tools/pipeline.sh ...)

Run `status <id>` any time: it shows what is done and the exact next command.
Walkthrough for humans: docs/pipeline/README.md. Python standard library only.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

START = time.time()
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
os.chdir(ROOT)  # every path below is relative to the repo root (Windows tools mangle long absolute paths)

BLENDER = "tools/blender/run_blender.sh"
GODOT = "tools/godot.sh"
RECIPES_FOR_SHEETS = ["Idle", "Slash", "Shoot", "Defeat"]

# (step name, who does it, what it is). The order is the order they run in.
STEPS = [
    ("init", "auto", "make the manifest"),
    ("inspect", "auto", "check the model and take front/side pictures"),
    ("prep", "auto", "make the file Mixamo wants (one mesh, 1.8 m, T-pose file)"),
    ("mixamo", "manual", "you rig it at mixamo.com, then run mixamo-done"),
    ("attach", "auto", "put hair, wings and other dropped pieces back on the skeleton"),
    ("import", "auto", "copy into assets and let Godot import it with the humanoid bone map"),
    ("model", "auto", "build the model scene (the model plus an animation player)"),
    ("anims", "auto", "build the standard animations for this skeleton"),
    ("qa", "auto", "number checks on every animation"),
    ("sheets", "auto", "contact sheets so you can look at the animations"),
    ("wire", "auto", "write the character skin so the game can use it"),
]
STEP_NAMES = [s[0] for s in STEPS]

HINTS = {
    "inspect": "Is the file a .glb/.fbx/.blend that opens in Blender? Is Blender installed (see tools/blender/run_blender.sh)?",
    "prep": "Read the log above. Try body_only 'yes' in the manifest if the model has wings or a cloak.",
    "attach": "Is the Mixamo file the one for THIS model? Run mixamo-done again with the right path.",
    "import": "Check the log. Is GODOT_BIN set (docs/handoffs/START-HERE.md)? Run the same command once more: the first Godot run after new files sometimes fails.",
    "model": "Run import first.",
    "anims": "Run the command again once (first Godot run after new files can fail). Else read the log: bones missing?",
    "qa": "A FAIL means an animation is broken on this rig. Ask Claude with the author-animation skill, quoting the FAIL lines.",
    "sheets": "Sheets need a display (they open a Godot window). Run from a normal terminal, not an SSH session.",
    "wire": "Run import and model first.",
}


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
    need(src, "The source model", "Give the path to the .glb/.fbx/.blend.")
    if os.path.exists(os.path.join(pdir(cid), "manifest.json")):
        die("pipeline/%s/manifest.json already exists. Edit it by hand, or delete the folder to start over." % cid)
    absrc = os.path.abspath(src)
    if not absrc.startswith(ROOT + os.sep):  # outside the repo: copy it in so the manifest stays valid
        dest = os.path.join(pdir(cid), "source", os.path.basename(src))
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        shutil.copy(src, dest)
        src = dest
    else:
        src = os.path.relpath(absrc, ROOT)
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
    say("Created pipeline/%s/manifest.json (source: %s)." % (cid, src))
    say("Edit it if you want: display_name, weapons, model_scale, body_only (auto|yes|no).")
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
        "already_rigged": "This model already has a skeleton. You can skip Mixamo and go straight to 'import'.",
        "ok_for_mixamo": "Looks fine for Mixamo.",
        "needs_body_only": "Has parts that stick out (wings, cloak, long hair). Mixamo gets confused by these, so the prep step will leave them out and put them back later.",
        "risky": "Risky: Mixamo may fail on this model. Read the warnings.",
    }
    say("Verdict: %s. %s" % (v["status"], meaning.get(v["status"], "")))
    for w in v.get("warnings", []):
        say("  warning: " + w)
    say("What to do: " + v.get("next_step", ""))
    say("Pictures to look at: %s (front.png, side.png)" % renders)
    mark_done(cid, "inspect", [report, renders], 0)
    if v["status"] == "already_rigged":
        say("Next:  tools/pipeline.sh import %s   (the model is already rigged; the source is used as it is)" % cid)
    else:
        say("Next:  tools/pipeline.sh prep %s" % cid)


def cmd_prep(cid, args):
    m = load_manifest(cid)
    need(m["source"], "The source model", "Fix 'source' in the manifest.")
    out = work(cid, cid + "_prep.fbx")
    flag = {"auto": ["--body-only", "auto"], "yes": ["--body-only"], "no": []}.get(m.get("body_only", "auto"))
    if flag is None:
        die("body_only in the manifest must be auto, yes or no.")
    run_or_fail("prep", cid, [BLENDER, "tools/blender/prep_for_mixamo.py", m["source"], out] + flag, "prep")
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


def cmd_attach(cid, args):
    m = load_manifest(cid)
    mix = work(cid, cid + "_mixamo.fbx")
    need(mix, "The Mixamo file", "Do the manual step, then run: tools/pipeline.sh mixamo-done %s" % cid)
    out = work(cid, cid + "_rigged.glb")
    cmd = [BLENDER, "tools/blender/attach_extras_to_rig.py", m["source"], mix, out,
           "--prep", work(cid, cid + "_prep.prep.json"), "--report", work(cid, "attach_report.json"),
           "--floating", "hips"]
    if m.get("overrides"):
        write_json(work(cid, "overrides.json"), m["overrides"])
        cmd += ["--overrides", work(cid, "overrides.json")]
    run_or_fail("attach", cid, cmd, "attach")
    say("Made %s (Mixamo skeleton plus the dropped pieces bound to the trunk bones)." % out)
    mark_done(cid, "attach", [out], 0)
    say("Next:  tools/pipeline.sh import %s" % cid)


def import_template(glb_path):
    """The Godot .import text for a rigged glb: the Kiana template, with the uid, path and dest file removed."""
    tpl = "assets/characters/kiana_rigged.glb.import"
    need(tpl, "The import template", "It is the working Kiana setup; do not delete it.")
    with open(tpl) as f:
        text = f.read()
    text = re.sub(r'^uid=.*\n', "", text, flags=re.M)
    text = re.sub(r'^path=.*\n', "", text, flags=re.M)
    text = re.sub(r'^dest_files=.*\n', "", text, flags=re.M)
    text = re.sub(r'^source_file=.*$', 'source_file="%s"' % res(glb_path), text, flags=re.M)
    return text


def cmd_import(cid, args):
    m = load_manifest(cid)
    src = rigged_source(cid, m)
    if src is None:
        die("There is no rigged file yet. Run attach first (after the Mixamo step).")
    t0 = time.time()
    os.makedirs(adir(cid), exist_ok=True)
    glb = adir(cid, cid + ".glb")
    shutil.copy(src, glb)
    with open(glb + ".import", "w") as f:
        f.write(import_template(glb))
    # Godot imports the whole project; it only does new work for the new files.
    run_or_fail("import", cid, [GODOT, "import"], "import", retry=True)
    run_or_fail("import", cid, [GODOT, "headless", "--script", "res://tools/pipeline/check_import.gd", "--",
                                "--scene=" + res(glb)], "check_import", retry=True)
    say(tail(work(cid, "logs", "check_import.log"), 3))
    mark_done(cid, "import", [glb, glb + ".import"], time.time() - t0)
    say("Next:  tools/pipeline.sh model %s" % cid)


def write_model_scene(cid, m):
    glb = adir(cid, cid + ".glb")
    lib = adir(cid, cid + "_anims.res")
    s = scale = m.get("model_scale", 1.0)
    has_lib = os.path.exists(lib)
    lines = ['[gd_scene format=3]', '',
             '[ext_resource type="PackedScene" path="%s" id="1_glb"]' % res(glb)]
    if has_lib:
        lines.append('[ext_resource type="AnimationLibrary" path="%s" id="2_lib"]' % res(lib))
    lines += ['', '[node name="%sModel" type="Node3D"]' % m["display_name"].replace(" ", ""), '',
              '[node name="Wrap" type="Node3D" parent="."]',
              'transform = Transform3D(%g, 0, 0, 0, %g, 0, 0, 0, %g, 0, 0, 0)' % (s, s, s), '',
              '[node name="Rig" parent="Wrap" instance=ExtResource("1_glb")]', '',
              '[node name="AnimationPlayer" type="AnimationPlayer" parent="Wrap/Rig"]']
    if has_lib:
        lines.append('libraries/custom = ExtResource("2_lib")')
    path = adir(cid, cid + "_model.tscn")
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")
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
    # build against a model without the library (it may be stale), then add the new library to the scene
    if os.path.exists(lib):
        os.remove(lib)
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
            names = ", ".join('&"custom/%s"' % c for c in clips[kind])
            move_lines.append('&"%s": [%s]' % (mid, names))
    out = ['[gd_resource type="Resource" script_class="SkinData" format=3]', '']
    out.append('[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="script"]')
    for typ, p, i in ext:
        out.append('[ext_resource type="%s" path="res://%s" id="%s"]' % (typ, p, i))
    out += ['', '[resource]', 'script = ExtResource("script")',
            'id = &"%s_default"' % cid, 'display_name = "%s (Default)"' % m["display_name"],
            'model_scene = ExtResource("m")',
            'tint_model = %s' % ("true" if m.get("tint_model") else "false")]
    out += props
    out += ['anim_idle = &"custom/Idle"', 'anim_attack = &"custom/Slash"',
            'anim_hit = &"custom/Hit"', 'anim_defeat = &"custom/Defeat"']
    if move_lines:
        out.append("move_anims = {\n" + ",\n".join(move_lines) + "\n}")
    path = os.path.join("content", "skins", cid + "_default.tres")
    with open(path, "w") as f:
        f.write("\n".join(out) + "\n")
    say("Wrote %s." % path)
    if moves is None:
        say("There is no content/characters/%s.tres yet, so the skin has no per-move clips. You still need to design" % cid)
        say("this character's stats and moves (that is your design, nothing is invented), then run wire again.")
    else:
        say("Bound clips for moves: %s." % ", ".join(moves.values()))
        say("Make sure content/characters/%s.tres uses this skin (default_skin)." % cid)
    mark_done(cid, "wire", [path], 0)
    say("Done. Run tools/verify.sh before you commit.")


def step_done(st, name):
    return name in st["steps"]


def cmd_status(cid, args):
    m = load_manifest(cid)
    st = load_status(cid)
    insp = read_json(work(cid, "inspect.json"), {})
    already = insp.get("verdict", {}).get("status") == "already_rigged"
    say("Character '%s' (%s), source: %s" % (cid, m["display_name"], m["source"]))
    nxt = None
    for name, who, what in STEPS:
        skipped = already and name in ("prep", "mixamo", "attach")
        if step_done(st, name):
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
        if insp.get("verdict", {}).get("status") == "already_rigged" and name in ("prep", "mixamo", "attach"):
            continue
        if name == "mixamo":
            if not step_done(st, "mixamo"):
                say("\n=== Stopping at the manual step ===")
                cmd_mixamo(cid, [])
                return
            continue
        if step_done(st, name) and not redo:
            say("== %s: already done (use --redo to run again)" % name)
            continue
        say("\n== %s ==" % name)
        t0 = time.time()
        COMMANDS[name](cid, [])
        st = load_status(cid)
        if name in st["steps"]:
            st["steps"][name]["seconds"] = round(time.time() - t0, 1)
            write_json(os.path.join(pdir(cid), "status.json"), st)
    say("\nAll steps done.")


COMMANDS = {
    "init": cmd_init, "status": cmd_status, "inspect": cmd_inspect, "prep": cmd_prep,
    "mixamo": cmd_mixamo, "mixamo-done": cmd_mixamo_done, "attach": cmd_attach, "import": cmd_import,
    "model": cmd_model, "anims": cmd_anims, "qa": cmd_qa, "sheets": cmd_sheets, "wire": cmd_wire,
    "all": cmd_all,
}


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in COMMANDS:
        say(__doc__)
        say("Commands: " + ", ".join(COMMANDS))
        sys.exit(2)
    COMMANDS[sys.argv[1]](sys.argv[2], sys.argv[3:])


if __name__ == "__main__":
    main()
