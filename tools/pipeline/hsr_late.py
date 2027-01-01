"""Steps 9, 10, 12, 13, 14 and 15 of `tools/pipeline.sh hsr` (session S3): weapon, toon, marks, data, body, check.

tools/pipeline/hsr.py loads this and calls register(hsr_module); the steps use hsr.py's own Question, Failure, manifest
helpers and Ctx, so a question or a failure here behaves like one from steps 1 to 8. The design is
docs/pipeline/hsr-one-command-design.md section 1 (steps 9 to 15). Every number is in content/clip_marks/hsr_guess_limits.tres.

Pure helpers (tested in test_hsr.py): pick_face_map, parse_move_shape, pick_template, patch_hits, ultimate_window,
parse_hits, split_guesses, skin_clips, parse_ready, board_row.
"""
import glob
import json
import os
import re
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import skin_text  # noqa: E402
import tres_data  # noqa: E402
import weapon_setup as ws  # noqa: E402
from glb_compare import glb_height  # noqa: E402

H = None  # the hsr module, set by register()
SLOTS = ("basic", "light", "heavy", "ultimate", "support")
MARK_SLOTS = ("basic", "light", "heavy", "ultimate")  # the slots that play a clip with blows
SLOT_INDEX = {"basic": 0, "light": 1, "heavy": 2, "ultimate": 3, "support": 5}  # MoveData.Kind; 4 is the retired assist
STAT_FIELDS = (("max_hp", "hp"), ("attack", "attack"), ("defense", "defense"), ("speed", "speed"), ("max_energy", "energy"))


def register(h):
    """Called by hsr.py: add the steps to its table."""
    global H
    H = h
    h.STEP_FUNCS.update({"weapon": step_weapon, "toon": step_toon, "marks": step_marks, "data": step_data,
                         "body": step_body, "check": step_check})


# ---------------------------------------------------------------- pure helpers

def pick_face_map(height_m, face_map, lim):
    """What the toon step does about the face shadow map: ("default", None), ("file", file name) or ("ask", None).

    A hero 1.75 m or taller gets the adult male map; a shorter one the map named in hsr.face_map; an unset (default)
    short hero is a question. face_map may also be a ready file name."""
    if face_map in ("default", "", None):
        if height_m >= lim["toon_adult_face_map_min_height_m"]:
            return "default", None
        return "ask", None
    if face_map in ("adult_male", "adult"):
        return "default", None
    if face_map in lim["toon_face_maps"]:
        return "file", lim["toon_face_maps"][face_map]
    return "file", face_map


def parse_move_shape(text):
    """Shape of a hero's move .tres (or a move template): {"kind", "hits", "target"} of its first effect.

    kind is the effect kind of effect_template.gd (0 damage, 1 heal, 2 skill points, 3 support buff)."""
    kind, hits, target = 0, 1, 0
    first = None
    for block in re.split(r"\n(?=\[)", text):
        if not block.startswith("[sub_resource"):
            continue
        first = block
        break
    if first is not None:
        if "support_buff_effect" in first:
            kind = 3
        elif re.search(r"heal_effect|heal_from_damage|heal_over_time", first):
            kind = 1
        elif "skill_points_effect" in first:
            kind = 2
        for key in ("kind", "hits", "target"):
            m = re.search(r"^%s = (-?\d+)$" % key, first, re.M)
            if m:
                if key == "kind":
                    kind = int(m.group(1))
                elif key == "hits":
                    hits = int(m.group(1))
                else:
                    target = int(m.group(1))
    return {"kind": kind, "hits": hits, "target": target}


def template_shapes(folder="content/move_templates"):
    """{template name: {"slot", "kind", "hits", "target"}} for every move template."""
    out = {}
    for path in sorted(glob.glob(os.path.join(folder, "*.tres"))):
        with open(path) as f:
            text = f.read()
        slot = re.search(r"^slot = (\d+)$", text, re.M)
        shape = parse_move_shape(text)
        shape["slot"] = int(slot.group(1)) if slot else 0
        out[os.path.splitext(os.path.basename(path))[0]] = shape
    return out


def pick_template(slot, shape, templates):
    """The template of that slot closest to a hero's move shape: same kind and target first, then nearest hit count."""
    cands = {n: t for n, t in templates.items() if t["slot"] == SLOT_INDEX[slot]}
    if not cands:
        return None
    return sorted(cands, key=lambda n: (cands[n]["kind"] != shape["kind"], cands[n]["target"] != shape["target"],
                                        abs(cands[n]["hits"] - shape["hits"]), n))[0]


def patch_hits(text, hits):
    """Set the hit count of the first damage effect of a move .tres. A hit_weights list of another length goes away
    (the move then splits the damage evenly). Returns the new text."""
    if hits < 1:
        return text
    m = re.search(r"^hits = (\d+)$", text, re.M)
    if not m or int(m.group(1)) == hits:
        return text
    text = text[:m.start()] + "hits = %d" % hits + text[m.end():]
    w = re.search(r"^hit_weights = Array\[float\]\(\[(.*)\]\)\n", text, re.M)
    if w and len([x for x in w.group(1).split(",") if x.strip()]) != hits:
        text = text[:w.start()] + text[w.end():]
    return text


def parse_hits(output):
    """[(seconds, score)] from detect_hits.gd's 'hit at 0.783 s  score 0.91' lines."""
    return [(float(a), float(b)) for a, b in re.findall(r"hit at ([\d.]+) s\s+score ([\d.]+)", output)]


def split_guesses(hits, limit):
    """(marks in time order, the ones whose score is under limit)."""
    ordered = sorted(hits)
    return [t for t, _ in ordered], [(t, s) for t, s in ordered if s < limit]


def ultimate_window(marks, lim):
    """True when the first blow of the ultimate lands inside the window (seconds into the trimmed clip)."""
    return bool(marks) and lim["marks_ultimate_min_seconds"] <= min(marks) <= lim["marks_ultimate_max_seconds"]


def skin_clips(text):
    """Every library clip name a skin text uses: {field or key: clip name}, for the missing-clip check."""
    out = {}
    for m in re.finditer(r'^(anim_\w+) = &"imported/([^"]+)"', text, re.M):
        out[m.group(1)] = m.group(2)
    for m in re.finditer(r'&"([a-z_0-9]+)": (?:&|\[&)"imported/([^"]+)"', text):
        out[m.group(1)] = m.group(2)
    return out


def skin_move_clips(text, cid):
    """{slot: first clip} from the skin's move_anims block (keys are '<id>_<slot>')."""
    out = {}
    m = re.search(r"^move_anims = \{(.*?)^\}", text, re.M | re.S)
    if not m:
        return out
    for key, clip in re.findall(r'&"%s_(\w+)": \[&"imported/([^"]+)"' % re.escape(cid), m.group(1)):
        out[key] = clip
    return out


def parse_ready(text):
    """[(status, check, detail)] from ready_check.sh output."""
    out = []
    for line in text.splitlines():
        m = re.match(r"^(PASS|WARN|FAIL)\s+(.*?)\s{2,}(.*)$", line)
        if m:
            out.append((m.group(1), m.group(2), m.group(3)))
    return out


def board_row(text, skin_id):
    """The columns of the skin's row of `tools/pipeline.sh board`, without the skin name; None when it has no row."""
    for line in text.splitlines():
        if line.startswith(skin_id + " ") or line.startswith(skin_id + "\t"):
            return " ".join(line[len(skin_id):].split())
    return None


# ---------------------------------------------------------------- small shared things

def rel(path):
    return path.replace(os.sep, "/")


def run_text(cmd, log=None, timeout=None):
    p = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=timeout)
    text = p.stdout + p.stderr
    if log:
        os.makedirs(os.path.dirname(log), exist_ok=True)
        with open(log, "w") as f:
            f.write("$ " + " ".join(cmd) + "\n" + text)
    return p.returncode, text


def skin_path(ctx):
    return "content/skins/%s_default.tres" % ctx.id


def model_res(ctx):
    return "res://" + rel(ctx.pm.adir(ctx.id, ctx.id + "_model.tscn"))


def template_id(m):
    return (H.get_path(m, ["hsr", "data_template"])[1] or "archer")


# ---------------------------------------------------------------- step 9: weapon

def step_weapon(ctx):
    pm = ctx.pm
    m = H.ensure_manifest(ctx)
    lim = tres_data.load_limits()
    if not os.path.exists(skin_path(ctx)):
        raise H.Failure("no skin %s: the moments step has not run" % skin_path(ctx), "Run: %s --from moments" % ctx.command())
    found, choice = H.get_path(m, ["hsr", "weapon_mesh"])
    if not found:
        meshes = ws.list_meshes(ctx.id)
        names = [n for n, _v, _d in meshes]
        if not names:
            H.set_auto(m, ["hsr", "weapon_mesh"], "none", "the Others file has no mesh (or there is none): no weapon")
        elif names == [lim["weapon_mesh_name"]]:
            H.set_auto(m, ["hsr", "weapon_mesh"], names[0], "the Others file holds one mesh named %s" % names[0])
        else:
            ctx.save_manifest(m)
            raise H.Question("weapon", "The extra file holds %s. Which does he hold, or none?" % ", ".join(names), names + ["none"],
                             ["hsr", "weapon_mesh"], "choice")
        ctx.save_manifest(m)
        choice = H.get_path(m, ["hsr", "weapon_mesh"])[1]
    if choice in ("none", "", None):
        return {"outputs": [], "notes": ["no weapon (hsr.weapon_mesh = none)"]}
    log = pm.work(ctx.id, "logs", "hsr_weapon.log")
    code, text = run_text(["python3", "-I", "tools/pipeline/weapon_setup.py", "build", ctx.id, choice], log)
    line = [l for l in text.splitlines() if l.startswith("WEAPON_RESULT ")]
    if code != 0 or not line:
        pm.say(pm.tail(log))
        raise H.Failure("weapon_setup.py exit code %d" % code, "Read " + log)
    r = json.loads(line[0][len("WEAPON_RESULT "):])
    m = ctx.manifest()
    m.setdefault("weapons", {}).setdefault("right", {}).update(
        {"scene": "res://" + r["scene"], "offset": [round(x, 4) for x in r["offset"]], "rotation": [round(x, 2) for x in r["rotation"]]})
    ctx.save_manifest(m)
    notes = ["weapon %s: %.2f m long (axis %s), tip out at the thumb side" % (choice, r["length_m"], r["axis"]),
             "grip: offset %s, rotation %s (a first guess: look at the sheets)" % ([round(x, 3) for x in r["offset"]], [round(x, 1) for x in r["rotation"]])]
    notes += ["sheet: " + s for s in r["sheets"]]
    return {"outputs": [r["scene"], r["skin"]] + r["sheets"], "notes": notes}


# ---------------------------------------------------------------- step 10: toon

def find_face_map(ctx, name):
    pats = [os.path.join(ctx.export_dir, "face_maps", name), os.path.join("inbox", "*", "hsr_export", "face_maps", name),
            os.path.join("inbox", "*", "hsr_export", "*", "face_maps", name)]
    for p in pats:
        hits = sorted(glob.glob(p))
        if hits:
            return hits[0]
    return None


def step_toon(ctx):
    pm = ctx.pm
    m = H.ensure_manifest(ctx)
    lim = tres_data.load_limits()
    if not os.path.exists(ctx.glb) or not os.path.exists(pm.adir(ctx.id, ctx.id + ".glb")):
        raise H.Failure("the model files are missing", "Run: %s --from model" % ctx.command())
    if not os.path.exists(skin_path(ctx)):
        raise H.Failure("no skin %s: the moments step has not run" % skin_path(ctx), "Run: %s --from moments" % ctx.command())
    height = glb_height(ctx.glb)
    fm = H.get_path(m, ["hsr", "face_map"])[1]
    how, fname = pick_face_map(height, fm, lim)
    if how == "ask":
        raise H.Question("toon", "He is %.2f m tall, under the adult height of %.2f m. Which face shadow map: short woman, tall woman, girl, boy?" %
                         (height, lim["toon_adult_face_map_min_height_m"]), sorted(lim["toon_face_maps"]), ["hsr", "face_map"], "choice")
    cmd = ["python3", "-I", "tools/pipeline/toon_setup.py", ctx.id, ctx.tex_dir]
    notes = []
    if how == "file":
        path = fname if os.path.isfile(fname) else find_face_map(ctx, fname)
        if not path:
            raise H.Failure("face map %s not found in any inbox/*/hsr_export/face_maps" % fname,
                            "Export it with the hsr-export skill (characters/avatar/00_common/textures/face_maps) or set hsr.face_map to a file path")
        cmd += ["--face-map", path]
        notes.append("face shadow map: %s" % os.path.basename(path))
    else:
        notes.append("face shadow map: the adult male one (%.2f m)" % height)
    if H.get_path(m, ["weapons", "right", "scene"])[1]:
        cmd += ["--weapon", lim["weapon_mesh_name"]]
    preset = "content/presentation/toon/%s_toon.tres" % ctx.id
    ours = ctx.state["args"].get("toon_preset") == preset
    if os.path.exists(preset) and ours:
        cmd.append("--force")  # our own earlier file: rebuild it
    ctx.state["args"]["toon_preset"] = preset
    log = pm.work(ctx.id, "logs", "hsr_toon.log")
    code, text = run_text(cmd, log)
    if code != 0:
        pm.say(pm.tail(log))
        raise H.Failure("toon_setup.py exit code %d" % code, "Read " + log)
    notes += [l.strip() for l in text.splitlines() if "has no rule" in l or "left out" in l or "kept the existing" in l]
    # link the preset in the skin (only when the skin has none)
    sp = skin_path(ctx)
    t = open(sp).read()
    cur = skin_text.get_field(t, "toon_preset")
    if cur in (None, "null", ""):
        t = skin_text.add_ext(t, "Resource", "res://" + preset, "toon")
        t = skin_text.set_field(t, "toon_preset", 'ExtResource("toon")')
        open(sp, "w").write(t)
        notes.append("linked toon_preset in " + sp)
    else:
        notes.append("the skin already has a toon_preset: left alone")
    return {"outputs": [preset, sp], "notes": notes}


# ---------------------------------------------------------------- step 12: marks

def template_hits(m, slot):
    """The hit count of the template hero's move for a slot (the blows the clip should show), or None."""
    tpl = template_id(m)
    cpath = "content/characters/%s.tres" % tpl
    if not os.path.exists(cpath):
        return None
    ctext = open(cpath).read()
    key = "support_skill" if slot == "support" else slot
    mm = re.search(r'^%s = ExtResource\("(\w+)"\)' % key, ctext, re.M)
    if not mm:
        return None
    pm_ = re.search(r'\[ext_resource [^\]]*path="res://([^"]+)" id="%s"\]' % mm.group(1), ctext)
    if not pm_ or not os.path.exists(pm_.group(1)):
        return None
    return parse_move_shape(open(pm_.group(1)).read())


def step_marks(ctx):
    pm = ctx.pm
    m = H.ensure_manifest(ctx)
    lim = tres_data.load_limits()
    lib_res, lib_file = H.lib_paths(ctx)
    if not os.path.exists(lib_file) or not os.path.exists(skin_path(ctx)):
        raise H.Failure("the clip library or the skin is missing", "Run: %s --from clips" % ctx.command())
    clips = skin_move_clips(open(skin_path(ctx)).read(), ctx.id)
    marks_path = "content/clip_marks/%s.tres" % ctx.id
    if os.path.exists(marks_path) and ctx.state["args"].get("marks_file") != marks_path:
        return {"outputs": [marks_path], "notes": ["%s exists and was not made by this command: left alone" % marks_path]}
    if os.path.exists(marks_path):
        os.remove(marks_path)  # our own earlier file: write it fresh
    ctx.state["args"]["marks_file"] = marks_path
    result, notes, guesses = {}, [], []
    for slot in MARK_SLOTS:
        clip = clips.get(slot)
        if not clip:
            notes.append("no clip for the %s move: no marks" % slot)
            continue
        shape = template_hits(m, slot)
        cmd = ["tools/anim/detect_hits.sh", model_res(ctx), "imported/" + clip, "--lib=" + lib_res, "--write", "--character=" + ctx.id]
        if shape and shape["kind"] == 0 and shape["hits"] >= 1:
            cmd.append("--hits=%d" % shape["hits"])
        code, text = run_text(cmd, pm.work(ctx.id, "logs", "hsr_marks_%s.log" % slot))
        hits = parse_hits(text)
        if shape and shape["kind"] == 0 and len(hits) < shape["hits"]:
            # fewer blows than the template hero's move: look again with a lower threshold (the weak ones become guesses)
            code, text = run_text(cmd + ["--min-score=%s" % lim["marks_retry_min_score"]], pm.work(ctx.id, "logs", "hsr_marks_%s_retry.log" % slot))
            hits = parse_hits(text) or hits
        times, weak = split_guesses(hits, lim["marks_guess_score"])
        result[slot] = {"clip": clip, "marks": times, "scores": [s for _, s in sorted(hits)]}
        if not times:
            notes.append("%s (%s): no blow found" % (slot, clip))
            continue
        notes.append("%s (%s): %d marks at %s" % (slot, clip, len(times), ", ".join("%.3f" % t for t in times)))
        for t, s in weak:
            guesses.append("%s (%s) at %.3f s scores %.2f, under %.2f: a guess" % (slot, clip, t, s, lim["marks_guess_score"]))
    pm.write_json(pm.work(ctx.id, "hsr_marks.json"), {"slots": result, "guesses": guesses})
    notes += ["guess: " + g for g in guesses]
    ult = result.get("ultimate")
    if ult and ult["marks"] and not ultimate_window(ult["marks"], lim) and H.get_path(m, ["hsr", "ultimate_marks_ok"])[1] != "accept":
        raise H.Question("marks", "The ultimate's first blow lands at %.2f s of the trimmed clip, outside %.1f to %.1f s. Marks are in %s. Accept them, or fix the file by hand and answer accept?" %
                         (min(ult["marks"]), lim["marks_ultimate_min_seconds"], lim["marks_ultimate_max_seconds"], marks_path),
                         ["accept"], ["hsr", "ultimate_marks_ok"], "choice")
    return {"outputs": [marks_path, pm.work(ctx.id, "hsr_marks.json")], "notes": notes}


# ---------------------------------------------------------------- step 13: data

def step_data(ctx):
    pm = ctx.pm
    m = H.ensure_manifest(ctx)
    tpl = template_id(m)
    cpath = "content/characters/%s.tres" % tpl
    out_path = "content/characters/%s.tres" % ctx.id
    if os.path.exists(out_path) and ctx.state["args"].get("data_file") != out_path:
        return {"outputs": [out_path], "notes": ["%s exists and was not made by this command: left alone" % out_path]}
    if not os.path.exists(cpath):
        raise H.Failure("data template hero '%s' has no %s" % (tpl, cpath), "Set hsr.data_template to a hero that exists")
    ctext = open(cpath).read()
    stats = {}
    for field, flag in STAT_FIELDS:
        mm = re.search(r"^%s = (\d+)$" % field, ctext, re.M)
        if not mm:
            raise H.Failure("%s has no %s" % (cpath, field))
        stats[flag] = mm.group(1)
    templates = template_shapes()
    chosen = {}
    for slot in SLOTS:
        shape = template_hits(m, slot)
        if shape is None:
            continue
        name = pick_template(slot, shape, templates)
        if name:
            chosen[slot] = name
    for need in ("basic", "light", "heavy", "ultimate"):
        if need not in chosen:
            raise H.Failure("no move template found for the %s slot (template hero %s)" % (need, tpl))
    marks = (pm.read_json(pm.work(ctx.id, "hsr_marks.json")) or {}).get("slots", {})
    cmd = ["tools/make_character.sh", "--id=" + ctx.id, "--name=" + (m.get("display_name") or ctx.name.title()),
           "--hp=" + stats["hp"], "--attack=" + stats["attack"], "--defense=" + stats["defense"], "--speed=" + stats["speed"],
           "--energy=" + stats["energy"], "--seed=1", "--skin=%s_default" % ctx.id, "--force"]
    for slot, name in chosen.items():
        cmd.append("--%s=%s" % (slot, name))
    log = pm.work(ctx.id, "logs", "hsr_data.log")
    code, text = run_text(cmd, log)
    if code != 0 or not os.path.exists(out_path):
        pm.say(pm.tail(log))
        raise H.Failure("make_character.sh exit code %d" % code, "Read " + log)
    ctx.state["args"]["data_file"] = out_path
    # hidden until her real kit is written: no run row or signature weapon yet (CharacterData.pending_roster)
    made = open(out_path).read()
    open(out_path, "w").write(made.replace("\nmax_hp = ", "\npending_roster = true\nmax_hp = ", 1))
    notes = ["stats copied from %s: %s" % (tpl, ", ".join("%s %s" % (k, v) for k, v in stats.items())),
             "moves from templates: " + ", ".join("%s=%s" % kv for kv in chosen.items()),
             "the move numbers are placeholders rolled from those templates (the owner tunes them in content/moves/%s_*.tres)" % ctx.id]
    patched = []
    for slot in MARK_SLOTS:
        n = len(marks.get(slot, {}).get("marks", []))
        mp = "content/moves/%s_%s.tres" % (ctx.id, slot)
        if n and os.path.exists(mp):
            t = open(mp).read()
            t2 = patch_hits(t, n)
            if t2 != t:
                open(mp, "w").write(t2)
                patched.append("%s -> %d hits" % (slot, n))
    if patched:
        notes.append("hit count set to the number of marks: " + ", ".join(patched))
    return {"outputs": [out_path] + ["content/moves/%s_%s.tres" % (ctx.id, s) for s in chosen], "notes": notes}


# ---------------------------------------------------------------- step 14: body

def step_body(ctx):
    pm = ctx.pm
    log = pm.work(ctx.id, "logs", "hsr_body.log")
    code, text = run_text(["tools/anim/measure_bodies.sh", ctx.id], log)
    path = "content/body_profiles/%s.tres" % ctx.id
    if code != 0 or not os.path.exists(path):
        pm.say(pm.tail(log))
        raise H.Failure("measure_bodies.sh exit code %d" % code, "Read " + log)
    row = [l for l in text.splitlines() if l.startswith("| %s " % ctx.id)]
    return {"outputs": [path], "notes": ["body profile written" + (": " + row[0] if row else "")]}


# ---------------------------------------------------------------- step 15: check

def open_items(problems, cid):
    """Splits validator problems into (the new hero's open items, anything else). A generated hero is not in the run roster and
    owns no signature weapon (the golden session decides both), and the content validator reports exactly those two."""
    mine, other = [], []
    for p in problems:
        if cid in p and ("no run row" in p or "signature weapon" in p):
            mine.append(p)
        else:
            other.append(p)
    return mine, other


def run_verify(pm, id_):
    """Runs tools/verify.sh; returns {"result": "PASSED"|"OPEN ITEMS ONLY"|"FAILED"|"unknown", "lines": [...]}.

    OPEN ITEMS ONLY: the content check found nothing but the new hero's missing run row and signature weapon."""
    if os.environ.get("HSR_SKIP_VERIFY"):  # a batch of heroes: the helper runs the content check and tests once at the end
        return {"result": "SKIPPED", "code": 0, "lines": []}
    code, text = run_text(["tools/verify.sh"], pm.work(id_, "logs", "hsr_verify.log"))
    res = re.findall(r"RESULT:?\s*(\w+)", text)
    result = res[-1] if res else "unknown"
    bad = [l.strip() for l in text.splitlines() if re.search(r"\bFAIL|FAILED|ERROR\b", l) and "RESULT" not in l][:15]
    if result == "FAILED":
        logs = re.findall(r"full log: (\S+/content\.log)", text)
        problems = []
        for log in logs[-1:]:
            if os.path.exists(log):
                problems = [l.split("PROBLEM:", 1)[1].strip() for l in open(log).read().splitlines() if "validate_content: PROBLEM:" in l]
        mine, other = open_items(problems, id_)
        bad = ["open item: " + p for p in mine] + ["problem: " + p for p in other] + bad
        if mine and not other:
            # the content test of the test suite fails for the same reason; any other failing check keeps the result FAILED
            others = [l for l in text.splitlines() if l.startswith("FAIL") and "content" not in l and "tests" not in l]
            if not others:
                result = "OPEN ITEMS ONLY"
    return {"result": result, "code": code, "lines": bad}


def step_check(ctx):
    pm = ctx.pm
    m = H.ensure_manifest(ctx)
    lim = tres_data.load_limits()
    lib_res, lib_file = H.lib_paths(ctx)
    sp = skin_path(ctx)
    if not os.path.exists(sp) or not os.path.exists(lib_file):
        raise H.Failure("the skin or the clip library is missing", "Run: %s --from clips" % ctx.command())
    work = pm.work(ctx.id)
    # the two hard failures: the model does not load, a moment points at a missing clip
    skin_text_ = open(sp).read()
    lib_clips = {c["clip"] for c in (pm.read_json(pm.work(ctx.id, "lib_clips.json")) or [])}
    missing = sorted({c for c in skin_clips(skin_text_).values() if lib_clips and c not in lib_clips})
    if missing:
        raise H.Failure("the skin points at clips that are not in the library: %s" % ", ".join(missing), "Run: %s --from moments" % ctx.command())
    code, ready = run_text(["tools/anim/ready_check.sh", ctx.id, "--no-overview"], pm.work(ctx.id, "logs", "hsr_ready.log"))
    rows = parse_ready(ready)
    for status, check, detail in rows:
        if status == "FAIL" and check in ("model scene", "skin", "slot clips exist"):
            raise H.Failure("ready check: %s: %s" % (check, detail), "Read " + pm.work(ctx.id, "logs", "hsr_ready.log"))
    if not rows:
        raise H.Failure("ready_check.sh printed no checks", "Read " + pm.work(ctx.id, "logs", "hsr_ready.log"))
    code, board = run_text(["tools/pipeline.sh", "board"], pm.work(ctx.id, "logs", "hsr_board.log"))
    row = board_row(board, ctx.id + "_default")
    motion = {}
    for move in lim["check_motion_moves"]:
        c, t = run_text(["tools/anim/motion_meter.sh", ctx.id, move], pm.work(ctx.id, "logs", "hsr_motion_%s.log" % move))
        res = [l for l in t.splitlines() if l.startswith("motion_meter: RESULT")]
        faults = [l.strip() for l in t.splitlines() if re.match(r"^\S.*\s+FAULT\s", l)]
        motion[move] = {"code": c, "result": res[-1] if res else "no result", "faults": faults}
    sheets = []
    sdir = os.path.join("pipeline", ctx.id, "work", "sheets")
    for clip in lim["check_sheet_clips"]:
        out = os.path.join(sdir, "%s.png" % clip)
        c, t = run_text(["tools/anim/sheet.sh", model_res(ctx), lib_res, "imported/Ani_" + clip, out, str(lim["check_sheet_frames"]),
                         lim["check_sheet_views"], "--skin=res://" + sp], pm.work(ctx.id, "logs", "hsr_sheet_%s.log" % clip))
        if c == 0 and os.path.exists(out):
            sheets.append(rel(out))
    refused = any("NOT FILMED" in open(pm.work(ctx.id, "logs", "hsr_sheet_%s.log" % c), errors="replace").read()
                  for c in lim["check_sheet_clips"])  # tools/lib_capture.sh takes a sheet for a film and refuses it: not the hero's fault
    if refused and not sheets:
        pm.say("  no sheets: the capture tool refuses them here (see logs/hsr_sheet_*.log); look at the four-move strip instead")
    if not sheets and not refused:
        raise H.Failure("no sheet could be drawn: the model does not load in the capture", "Read pipeline/%s/work/logs/hsr_sheet_*.log" % ctx.id)
    verify = run_verify(pm, ctx.id)
    marks = pm.read_json(pm.work(ctx.id, "hsr_marks.json")) or {}
    check = {"ready": rows, "board_row": row, "motion": motion, "sheets": sheets, "verify": verify, "marks_guesses": marks.get("guesses", [])}
    pm.write_json(pm.work(ctx.id, "hsr_check.json"), check)
    report = write_report(ctx, m, check)
    fails = [(c, d) for s, c, d in rows if s == "FAIL"]
    notes = ["ready check: %d FAIL, %d WARN, %d PASS" % (len(fails), sum(1 for r in rows if r[0] == "WARN"), sum(1 for r in rows if r[0] == "PASS")),
             "motion meter: " + "; ".join("%s %s" % (k, v["result"].replace("motion_meter: RESULT ", "")) for k, v in motion.items()),
             "tools/verify.sh: " + verify["result"], "report: " + report]
    return {"outputs": [report, pm.work(ctx.id, "hsr_check.json")] + sheets, "notes": notes}


def write_report(ctx, m, check):
    """pipeline/<id>/work/hsr_report.md: what the owner should look at, stylised FAILs first."""
    pm = ctx.pm
    lines = ["# Star Rail import report: %s" % ctx.id, "",
             "Written by `tools/pipeline.sh hsr` (step 15, %s). Nothing here stops the import: these are the things to look at." % time.strftime("%Y-%m-%d %H:%M"), ""]
    fails = [(c, d) for s, c, d in check["ready"] if s == "FAIL"]
    lines += ["## Ready check FAILs (stylised moves often fail the realistic limits; look, then decide)", ""]
    lines += ["- %s: %s" % f for f in fails] or ["- none"]
    warns = [(c, d) for s, c, d in check["ready"] if s == "WARN"]
    lines += ["", "## Ready check WARNs", ""] + ["- %s: %s" % w for w in warns] if warns else ["", "## Ready check WARNs", "", "- none"]
    lines += ["", "## Motion meter", ""]
    for move, r in check["motion"].items():
        lines.append("- %s: %s" % (move, r["result"].replace("motion_meter: ", "")))
        lines += ["    - " + f for f in r["faults"]]
    lines += ["", "## Hit marks guessed (score under the limit)", ""] + ["- " + g for g in check["marks_guesses"]] if check["marks_guesses"] else ["", "## Hit marks guessed", "", "- none"]
    lines += ["", "## Board row", "", "`%s`" % (check["board_row"] or "no row"), "", "## Sheets", ""] + ["- " + s for s in check["sheets"]]
    lines += ["", "## tools/verify.sh", "", "Result: %s" % check["verify"]["result"]] + ["- " + l for l in check["verify"]["lines"]]
    lines += ["", "## Steps", ""]
    for name, st in sorted(ctx.state["steps"].items(), key=lambda kv: H.STEP_NAMES.index(kv[0]) if kv[0] in H.STEP_NAMES else 99):
        lines.append("- %s: %s" % (name, st.get("status")))
        lines += ["    - " + n for n in st.get("notes", [])]
    path = pm.work(ctx.id, "hsr_report.md")
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")
    return rel(path)
