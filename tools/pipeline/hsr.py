#!/usr/bin/env python3
"""One command per Honkai: Star Rail hero:  tools/pipeline.sh hsr <name> [options]   (design: docs/pipeline/hsr-one-command-design.md)

    tools/pipeline.sh hsr <name> [--id <id>] [--variant avatar_00] [--from <step>] [--only <step>]
                                 [--answer key=value ...] [--all-anim] [--verbose]

Runs the steps in order and skips the ones already done (record: pipeline/<id>/hsr_state.json). When it needs a choice
it prints ONE question, saves where it stopped and exits with code 3; answer with --answer and run it again.
Exit codes: 0 done, 3 a question is waiting, 1 a step failed (a broken tool: the log tail and a hint are printed), 2 bad usage.

Built so far (session S1): 1 export, 2 model, 3 bonemap, 4 textures, 5 scale. Steps 6 to 15 are listed as "not built yet".
It never runs pipeline.py wire, anims, all or stock: those write the generic stiff clips into the skin.

The manifest (pipeline/<id>/manifest.json) keeps every old key and gets an "hsr" block plus "decided_by". A step may rewrite
a value only when decided_by says it is "auto..." (or when the key is new). Values the owner answered ("owner <date>") and
everything already in the file of an older hero (counts as "hand") are never touched. What a step did goes in the progress file.
Standard library only; the plain helpers at the top need no other file (tests: tools/pipeline/test_hsr.py).
"""
import contextlib
import difflib
import glob
import io
import json
import os
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from glb_compare import glb_height, mesh_names, read_glb  # noqa: E402

DEFAULT_VARIANT = "avatar_00"
EXPORT_SKILL = os.path.expanduser("~/.claude/skills/hsr-export/hsr_export.py")
KNOWN_PROPS = ("Idleshow", "Phone")  # meshes in the hero file that are not part of the fighter
HEIGHT_RANGE = (1.2, 2.2)  # metres: a hero outside this gets the "is that right?" question
TINY = 0.1  # a model shorter than this (metres) has its mesh still in the FBX's centimetre units

# (name, built in session, one line). The order is the order they run in. Steps after 5 are later sessions.
STEPS = [
    ("export", 1, "get the game files into inbox/<id>/hsr_export/<variant>"),
    ("model", 1, "manifest, inspect, convert to one rigged .glb"),
    ("bonemap", 1, "bone map from the Star Rail template, checked by the pipeline"),
    ("textures", 1, "colour pictures on the meshes, props hidden"),
    ("scale", 1, "centimetres to metres, import into Godot, model scene"),
    ("cloth", 2, "cloth chains"),
    ("clips", 2, "every battle clip"),
    ("moments", 2, "the skin: which clip plays at which battle moment"),
    ("weapon", 3, "weapon model and grip"),
    ("toon", 3, "toon look"),
    ("face", 4, "face expressions (optional, off by default)"),
    ("marks", 3, "hit marks"),
    ("data", 3, "placeholder stats and moves"),
    ("body", 3, "body profile"),
    ("check", 3, "ready check, board, sheets, report"),
]
STEP_NAMES = [s[0] for s in STEPS]
BUILT = {s[0] for s in STEPS if s[1] == 1}
# a step that rewrites the model file makes the later steps that depend on it stale
INVALIDATES = {"model": ["textures", "scale"], "textures": ["scale"]}


# ---------------------------------------------------------------- the manifest: who decided what

def get_path(m, path):
    """(found, value) of a nested key, path = list of keys."""
    cur = m
    for p in path:
        if not isinstance(cur, dict) or p not in cur:
            return False, None
        cur = cur[p]
    return True, cur


def set_path(m, path, value):
    cur = m
    for p in path[:-1]:
        if not isinstance(cur.get(p), dict):
            cur[p] = {}
        cur = cur[p]
    cur[path[-1]] = value


def key_of(path):
    return ".".join(path)


def decided(m, path):
    """Who decided this key: the text in decided_by, or None (old files: everything counts as 'hand')."""
    return m.get("decided_by", {}).get(key_of(path))


def set_auto(m, path, value, why):
    """Write a value a step worked out. Only when the key is new or decided_by says 'auto...'.
    Returns True when the value was written; False when a person's value stays."""
    found, _ = get_path(m, path)
    by = decided(m, path)
    if found and not (by and by.startswith("auto")):
        return False
    set_path(m, path, value)
    m.setdefault("decided_by", {})[key_of(path)] = "auto: " + why
    return True


def set_default(m, path, value):
    """Add a starting value when the key does not exist yet (not recorded as a decision)."""
    found, _ = get_path(m, path)
    if found:
        return False
    set_path(m, path, value)
    return True


def set_owner(m, path, value, when=None):
    """Write an answer from the owner: it beats everything and no step rewrites it."""
    set_path(m, path, value)
    m.setdefault("decided_by", {})[key_of(path)] = "owner " + (when or time.strftime("%Y-%m-%d"))


# ---------------------------------------------------------------- the progress file

def load_state(path):
    if os.path.exists(path):
        with open(path) as f:
            st = json.load(f)
    else:
        st = {}
    st.setdefault("steps", {})
    st.setdefault("waiting", None)
    st.setdefault("args", {})
    return st


def save_state(path, st):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(st, f, indent=2)
        f.write("\n")


def step_done(st, name):
    return st["steps"].get(name, {}).get("status") == "done"


def mark_step(st, name, status, seconds, outputs=None, notes=None, error=None):
    rec = {"status": status, "at": time.strftime("%Y-%m-%d %H:%M:%S"), "seconds": round(seconds, 1),
           "outputs": outputs or [], "notes": notes or []}
    if error:
        rec["error"] = error
    st["steps"][name] = rec


def forget_from(st, name):
    """--from <step>: the step and every later one count as not done."""
    for n in STEP_NAMES[STEP_NAMES.index(name):]:
        st["steps"].pop(n, None)
    st["waiting"] = None


def invalidate(st, name):
    for n in INVALIDATES.get(name, []):
        st["steps"].pop(n, None)


# ---------------------------------------------------------------- small helpers

def clip_list(anim_dir):
    """Battle clips of an export: every Ani_* except *_Camera (the Adv_Ani_* story clips are not battle clips)."""
    out = set()
    for p in glob.glob(os.path.join(anim_dir, "*.anim")):
        m = re.match(r"^(?!.*_Adv_Ani_).*?_(Ani_.+)\.anim$", os.path.basename(p))
        if m and not m.group(1).endswith("_Camera"):
            out.add(m.group(1))
    return sorted(out)


def is_battle_clip_file(fname):
    return bool(re.match(r"^(?!.*_Adv_Ani_).*?_Ani_.+\.anim$", fname))


class Question(Exception):
    def __init__(self, step, text, options, path, kind, extra=None):
        Exception.__init__(self, text)
        self.step, self.text, self.options, self.path, self.kind, self.extra = step, text, options, path, kind, extra or {}


class Failure(Exception):
    def __init__(self, text, hint=""):
        Exception.__init__(self, text)
        self.text, self.hint = text, hint


def parse_args(argv):
    o = {"name": None, "id": None, "variant": None, "from": None, "only": None, "answers": [], "all_anim": False,
         "verbose": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--id", "--variant", "--from", "--only", "--answer"):
            if i + 1 >= len(argv):
                raise ValueError("%s needs a value" % a)
            v = argv[i + 1]
            if a == "--answer":
                if "=" not in v:
                    raise ValueError("--answer needs key=value, for example --answer weapon_mesh=none")
                o["answers"].append(tuple(v.split("=", 1)))
            else:
                o[a[2:]] = v
            i += 2
        elif a == "--all-anim":
            o["all_anim"] = True
            i += 1
        elif a == "--verbose":
            o["verbose"] = True
            i += 1
        elif a.startswith("-"):
            raise ValueError("unknown option " + a)
        elif o["name"] is None:
            o["name"] = a
            i += 1
        else:
            raise ValueError("one hero name only (got '%s' and '%s')" % (o["name"], a))
    if o["name"] is None:
        raise ValueError("a hero name is needed")
    if not re.fullmatch(r"[a-z][a-z0-9_]*", o["name"]):
        raise ValueError("the hero name must be lowercase letters, digits and underscores, e.g. 'phainon'")
    if o["id"] is not None and not re.fullmatch(r"[a-z][a-z0-9_]*", o["id"]):
        raise ValueError("--id must be lowercase letters, digits and underscores")
    if o["variant"] is not None and not re.fullmatch(r"avatar_\d\d", o["variant"]):
        raise ValueError("--variant looks like avatar_00")
    for k in ("from", "only"):
        if o[k] is not None and o[k] not in STEP_NAMES:
            raise ValueError("unknown step '%s'. Steps: %s" % (o[k], ", ".join(STEP_NAMES)))
    if o["from"] and o["only"]:
        raise ValueError("use --from or --only, not both")
    return o


def find_download(name, variant):
    """The export folder the hsr-export skill left in the owner's Downloads, or None."""
    roots = [os.environ["HSR_DOWNLOADS"]] if os.environ.get("HSR_DOWNLOADS") else glob.glob("/mnt/c/Users/*/Downloads/hsr")
    for r in roots:
        p = os.path.join(r, name, variant)
        if os.path.isdir(os.path.join(p, "model")):
            return p
    return None


def known_names():
    names = set()
    for r in glob.glob("/mnt/c/Users/*/Downloads/hsr") + [os.environ.get("HSR_DOWNLOADS", "")]:
        if r and os.path.isdir(r):
            names.update(d for d in os.listdir(r) if os.path.isdir(os.path.join(r, d, DEFAULT_VARIANT)))
    for p in glob.glob(os.path.expanduser("~/.cache/hsr-export/*.json")):
        names.add(re.sub(r"_\d\d$", "", os.path.basename(p)[:-5]))
    return sorted(names)


def copy_tree(src, dst, keep, say):
    """Copy the regular files of src into dst that keep(filename) accepts; a file already there with the same size stays."""
    os.makedirs(dst, exist_ok=True)
    n = copied = 0
    for fname in sorted(os.listdir(src)):
        sp = os.path.join(src, fname)
        if not os.path.isfile(sp) or os.path.islink(sp) or not keep(fname):
            continue
        n += 1
        dp = os.path.join(dst, fname)
        if os.path.exists(dp) and os.path.getsize(dp) == os.path.getsize(sp):
            continue
        shutil.copyfile(sp, dp)
        copied += 1
        if copied % 10 == 0:
            say("    copied %d files into %s ..." % (copied, dst))
    return n, copied


# ---------------------------------------------------------------- the runner

class Ctx:
    """What a step needs: the pipeline module, ids, paths, the options."""

    def __init__(self, pm, opts, state):
        self.pm, self.opts, self.state = pm, opts, state
        self.id = opts["id"] or opts["name"]
        self.say = pm.say
        args = state["args"]
        if opts["variant"]:
            args["variant"] = opts["variant"]
        self.variant = args.get("variant", DEFAULT_VARIANT)
        self.name = args.get("name_override") or opts["name"]  # the owner may have answered "which hero?"
        self.pm.HINTS.update(HINTS)

    # paths (relative to the repo root: the pipeline changes into it)
    @property
    def export_dir(self):
        return os.path.join("inbox", self.id, "hsr_export", self.variant)

    @property
    def manifest_path(self):
        return os.path.join(self.pm.pdir(self.id), "manifest.json")

    @property
    def state_path(self):
        return os.path.join(self.pm.pdir(self.id), "hsr_state.json")

    @property
    def glb(self):
        return self.pm.work(self.id, self.id + "_rigged.glb")

    @property
    def tex_dir(self):
        return os.path.join(self.export_dir, "textures")

    def manifest(self):
        return json.load(open(self.manifest_path))

    def save_manifest(self, m):
        self.pm.write_json(self.manifest_path, m)

    def command(self, extra=""):
        s = "tools/pipeline.sh hsr %s" % self.name
        if self.id != self.name:
            s += " --id " + self.id
        if self.variant != DEFAULT_VARIANT:
            s += " --variant " + self.variant
        return s + (" " + extra if extra else "")


HINTS = {
    "export": "Is the export in Downloads\\hsr\\<name>\\avatar_00? Otherwise run the hsr-export skill by hand (python3 -I ~/.claude/skills/hsr-export/hsr_export.py export <name>).",
    "textures": "Read the log. The pictures must be the game's *_Color*.png files in the export's textures folder.",
    "scale": "Read the log above. rescale_mesh.py multiplies the vertices by 100 once; check the height with python3 -I tools/pipeline/glb_compare.py pipeline/<id>/work/<id>_rigged.glb.",
}


def sync_hsr_block(ctx, m):
    """Keep the facts about the export current in the manifest's hsr block (only where nobody decided otherwise)."""
    set_auto(m, ["hsr", "name"], ctx.name, "hero name given to the command")
    set_auto(m, ["hsr", "variant"], ctx.variant, "skin folder of the export")
    set_auto(m, ["hsr", "export_dir"], ctx.export_dir.replace(os.sep, "/"), "where step 1 put the export")
    set_auto(m, ["hsr", "clips"], clip_list(os.path.join(ctx.export_dir, "anim")), "every Ani_* clip of the export except _Camera")
    for key, val in (("skip_clips", []), ("texture_map", {}), ("hide_meshes", []), ("moves", {}), ("moments", {}),
                     ("face_map", "default"), ("data_template", "archer"), ("face", False)):
        set_default(m, ["hsr", key], val)


def ensure_manifest(ctx):
    """Create the manifest (the pipeline's own `init`) the first time; add the hsr block."""
    pm = ctx.pm
    if not os.path.exists(ctx.manifest_path):
        fbx = glob.glob(os.path.join(ctx.export_dir, "model", "*_Model_Chara.fbx"))
        if not fbx:
            raise Failure("no *_Model_Chara.fbx in %s/model" % ctx.export_dir, HINTS["export"])
        quiet(ctx, pm.cmd_init, ctx.id, [fbx[0]])
        m = ctx.manifest()
        m["display_name"] = ctx.name.replace("_", " ").title()  # init wrote "<Id> P15"-style text from the id
        m.setdefault("decided_by", {})["display_name"] = "auto: from the hero name"
    else:
        m = ctx.manifest()
    sync_hsr_block(ctx, m)
    ctx.save_manifest(m)
    return m


def quiet(ctx, fn, *a):
    """Run a pipeline.py command and keep its chatter unless --verbose; on SystemExit show it and fail."""
    buf = io.StringIO()
    try:
        if ctx.opts["verbose"]:
            fn(*a)
        else:
            with contextlib.redirect_stdout(buf):
                fn(*a)
    except SystemExit as e:
        if not ctx.opts["verbose"]:
            sys.stdout.write(buf.getvalue())
        raise Failure("a pipeline command stopped with exit code %s (its output is above)" % e.code)
    return buf.getvalue()


# ---------------------------------------------------------------- steps

def step_export(ctx):
    pm = ctx.pm
    name, variant, dest = ctx.name, ctx.variant, ctx.export_dir
    src = find_download(name, variant)
    notes = []
    if src is None:
        if not os.path.exists(EXPORT_SKILL):
            raise Failure("no export for '%s' in Downloads and the hsr-export skill is missing" % name, HINTS["export"])
        ctx.say("  no export in Downloads: running the hsr-export skill (about 90 s, the first scan of the game map 70 s more)")
        log = pm.work(ctx.id, "logs", "hsr_export.log")
        code = pm.run(["python3", "-I", EXPORT_SKILL, "export", name, "--variant", variant], log)
        src = find_download(name, variant)
        if src is None:
            if code == 0:  # the tool ran but found nothing: the name is probably wrong
                close = difflib.get_close_matches(name, known_names(), n=5, cutoff=0.5)
                raise Question("export", "The game has no hero called '%s'; close names: %s. Which one?" % (name, ", ".join(close) or "none known"),
                               close, ["name"], "name")
            ctx.say(pm.tail(log))
            raise Failure("the hsr-export skill failed (exit code %d)" % code, HINTS["export"])
        notes.append("exported with the hsr-export skill")
    else:
        notes.append("copied from " + src)
    keep_anim = (lambda f: f.endswith(".anim")) if ctx.opts["all_anim"] else is_battle_clip_file
    counts = {}
    for sub, keep in (("model", lambda f: True), ("textures", lambda f: True), ("anim", keep_anim)):
        sdir = os.path.join(src, sub)
        if not os.path.isdir(sdir):
            counts[sub] = (0, 0)
            continue
        counts[sub] = copy_tree(sdir, os.path.join(dest, sub), keep, ctx.say)
    fbx = glob.glob(os.path.join(dest, "model", "*_Model_Chara.fbx"))
    if not fbx or os.path.getsize(fbx[0]) < 1_000_000:
        raise Failure("the *_Model_Chara.fbx is missing or under 1 MB (a bones-only file) in %s/model" % dest,
                      "Export again: python3 -I %s export %s --variant %s" % (EXPORT_SKILL, name, variant))
    clips = clip_list(os.path.join(dest, "anim"))
    if not clips:
        raise Failure("no Ani_*.anim clip in %s/anim" % dest, HINTS["export"])
    notes.append("%d model files, %d textures, %d battle clips (%s)" % (counts["model"][0], counts["textures"][0], len(clips),
                                                                       "all clips" if ctx.opts["all_anim"] else "Adv_Ani story clips left out; --all-anim copies them"))
    return {"outputs": [dest], "notes": notes}


def step_model(ctx):
    pm = ctx.pm
    m = ensure_manifest(ctx)
    quiet(ctx, pm.cmd_inspect, ctx.id, [])
    insp = pm.read_json(pm.work(ctx.id, "inspect.json"), {})
    status = insp.get("verdict", {}).get("status")
    if status != "already_rigged":
        raise Failure("the model has no skeleton (verdict '%s')" % status, "This is not a Star Rail export, or the FBX is the wrong file.")
    quiet(ctx, pm.cmd_convert, ctx.id, [])
    js = read_glb(ctx.glb)[0]
    front = pm.work(ctx.id, "inspect_renders", "front.png")
    invalidate(ctx.state, "model")
    return {"outputs": [pm.work(ctx.id, "inspect.json"), ctx.glb, front],
            "notes": ["%d bones, %d meshes (%s)" % (len(js["skins"][0]["joints"]), len(mesh_names(js)), ", ".join(mesh_names(js))),
                      "look at %s: the face should show" % front]}


def step_bonemap(ctx):
    pm = ctx.pm
    ensure_manifest(ctx)
    bm = pm.bonemap_path(ctx.id)
    notes = []
    data = pm.read_json(bm)
    if data is None or not data.get("checked"):
        if data is not None:  # a guess from an earlier run: a person or review agent must check it, we do not overwrite it
            m = ctx.manifest()
            _, choice = get_path(m, ["hsr", "bonemap_review"])
            if choice == "stop":
                raise Failure("stopped at the bone map as the owner answered; %s is an unchecked guess" % bm)
            raise Question("bonemap", "%s is a best guess (\"checked\": false). A review agent should check every line against the model's bones and set \"checked\": true; then run the same command again." % bm,
                           [], ["hsr", "bonemap_review"], "wait")
        log = pm.work(ctx.id, "logs", "hsr_bonemap.log")
        code = pm.run(["python3", "-I", "tools/anim/match_bonemap.py", ctx.glb, ctx.id, "--template", "hsr_unity"], log)
        if code == 3:
            text = pm.tail(log, 4)
            miss = re.search(r"\(missing ([^)]*)\)", text)
            raise Question("bonemap", "The skeleton is not the usual Star Rail one (%s). Let a review agent check the best guess (written to %s), or stop?"
                           % (("missing: " + miss.group(1)) if miss else "see " + log, bm),
                           ["review", "stop"], ["hsr", "bonemap_review"], "choice")
        if code != 0:
            pm.say(pm.tail(log))
            raise Failure("match_bonemap.py exit code %d (log %s)" % (code, log), "Is the model a glb with a skin? Run: tools/pipeline.sh convert %s" % ctx.id)
        notes.append(pm.tail(log, 1))
    quiet(ctx, pm.cmd_bonemap, ctx.id, [])  # the pipeline's own check: every mapped bone exists in the model
    data = pm.read_json(bm)
    if not data or not data.get("checked"):
        raise Failure("%s is not marked checked after the check" % bm)
    notes.append("%d humanoid bones mapped (%s)" % (len(data["map"]), data.get("source", "?")))
    return {"outputs": [bm], "notes": notes}


def run_apply_textures(ctx, extra, check):
    pm = ctx.pm
    cmd = ["python3", "-I", "tools/pipeline/apply_textures.py", ctx.glb, ctx.tex_dir] + extra + (["--check"] if check else [])
    log = pm.work(ctx.id, "logs", "hsr_textures_check.log" if check else "hsr_textures.log")
    p = subprocess.run(cmd, capture_output=True, text=True)
    os.makedirs(os.path.dirname(log), exist_ok=True)
    open(log, "w").write(p.stdout + p.stderr)
    if p.returncode != 0:
        pm.say(pm.tail(log))
        raise Failure("apply_textures.py exit code %d" % p.returncode, HINTS["textures"])
    return p.stdout


def step_textures(ctx):
    pm = ctx.pm
    m = ensure_manifest(ctx)
    if not os.path.exists(ctx.glb):
        raise Failure("%s is missing" % ctx.glb, "Run: %s --from model" % ctx.command())
    names = mesh_names(read_glb(ctx.glb)[0])
    props = [n for n in names if n.lower() in {p.lower() for p in KNOWN_PROPS}]
    if props or not get_path(m, ["hsr", "hide_meshes"])[0]:
        set_auto(m, ["hsr", "hide_meshes"], sorted(set(props)), "known prop meshes (%s)" % ", ".join(KNOWN_PROPS))
    ctx.save_manifest(m)

    def build_args(mm):
        a = []
        for k, v in sorted(mm["hsr"].get("texture_map", {}).items()):
            a += ["--map", "%s=%s" % (k, v)]
        for h in mm["hsr"].get("hide_meshes", []):
            a += ["--hide", h]
        return a

    args = build_args(m)
    plan = json.loads(run_apply_textures(ctx, args, True).strip().splitlines()[-1])
    if plan["already"]:  # the file was textured by an earlier run: start again from the fresh conversion
        ctx.say("  the model already has pictures: converting it again first")
        quiet(ctx, pm.cmd_convert, ctx.id, [])
        plan = json.loads(run_apply_textures(ctx, args, True).strip().splitlines()[-1])
    if plan["unmatched"]:
        mesh = plan["unmatched"][0]
        files = sorted(os.path.basename(p) for p in glob.glob(os.path.join(ctx.tex_dir, "*_Color*.png")))
        raise Question("textures", "Mesh %s has no colour picture. Which file does it get, or is it a prop to hide?%s" % (mesh, "" if files else " (no *_Color*.png found in the export)"),
                       files + ["hide"], ["hsr", "texture_map", mesh], "texture", {"mesh": mesh})
    out = run_apply_textures(ctx, args, False)
    invalidate(ctx.state, "textures")
    notes = ["%s <- %s" % (k, v) for k, v in sorted(plan["assigned"].items())] + ["hidden: " + h for h in plan["hidden"]]
    notes += [l for l in out.splitlines() if "textured" in l]
    return {"outputs": [ctx.glb], "notes": notes}


def step_scale(ctx):
    pm = ctx.pm
    m = ensure_manifest(ctx)
    notes = []
    h0 = glb_height(ctx.glb)
    if h0 < TINY:
        log = pm.work(ctx.id, "logs", "hsr_rescale.log")
        code = pm.run(["python3", "-I", "tools/pipeline/rescale_mesh.py", ctx.glb, "100"], log)
        if code != 0:
            pm.say(pm.tail(log))
            raise Failure("rescale_mesh.py exit code %d" % code, HINTS["scale"])
        notes.append("rescaled the mesh x100: %.4f m -> %.2f m" % (h0, glb_height(ctx.glb)))
    else:
        notes.append("already in metres (%.2f m), not rescaled" % h0)
    h = glb_height(ctx.glb)
    lo, hi = HEIGHT_RANGE
    if not lo <= h <= hi and get_path(m, ["hsr", "height_ok"])[1] is not True:
        raise Question("scale", "He comes out %.2f m tall. Right (a child hero, or very big), or wrong?" % h, ["yes"], ["hsr", "height_ok"], "choice")
    quiet(ctx, pm.cmd_import, ctx.id, [])
    quiet(ctx, pm.cmd_model, ctx.id, [])
    out = [pm.adir(ctx.id, ctx.id + ".glb"), pm.adir(ctx.id, ctx.id + "_model.tscn")]
    notes.append("height %.3f m; imported into Godot; model scene written" % h)
    return {"outputs": out, "notes": notes}


STEP_FUNCS = {"export": step_export, "model": step_model, "bonemap": step_bonemap, "textures": step_textures, "scale": step_scale}


# ---------------------------------------------------------------- answers

def apply_answer(ctx, key, value):
    """Write an answer. The key is the waiting question's key (with or without the leading 'hsr.') or a full 'hsr.<path>'."""
    st = ctx.state
    w = st.get("waiting")
    cands = {key, "hsr." + key}
    if w and key_of(w["path"]) in cands:
        kind, path = w["kind"], w["path"]
        if kind == "name":
            if not re.fullmatch(r"[a-z][a-z0-9_]*", value):
                raise ValueError("a hero name is lowercase letters and digits")
            st["args"]["name_override"] = value
            ctx.name = value
            return "the hero name is now '%s' (the id stays '%s')" % (value, ctx.id)
        m = ctx.manifest()
        if kind == "texture":
            mesh = w["extra"]["mesh"]
            if value == "hide":
                hidden = list(get_path(m, ["hsr", "hide_meshes"])[1] or [])
                set_owner(m, ["hsr", "hide_meshes"], sorted(set(hidden + [mesh])))
                msg = "mesh %s will be hidden" % mesh
            else:
                files = [os.path.basename(p) for p in glob.glob(os.path.join(ctx.tex_dir, "*.png"))]
                hits = [f for f in files if f == value] or [f for f in files if value.lower() in f.lower()]
                if len(hits) != 1:
                    raise ValueError("'%s' matches %d pictures in %s (need exactly one, or 'hide')" % (value, len(hits), ctx.tex_dir))
                set_owner(m, path, hits[0])
                msg = "mesh %s gets %s" % (mesh, hits[0])
        elif kind == "wait":
            set_owner(m, path, value)
            msg = "noted (%s)" % value
        else:  # choice
            set_owner(m, path, True if value == "yes" and path[-1] == "height_ok" else value)
            msg = "%s = %s" % (key_of(path), value)
        ctx.save_manifest(m)
        st["waiting"] = None
        return msg
    if key.startswith("hsr.") and os.path.exists(ctx.manifest_path):
        try:
            val = json.loads(value)
        except ValueError:
            val = value
        m = ctx.manifest()
        set_owner(m, key.split("."), val)
        ctx.save_manifest(m)
        return "%s set (owner)" % key
    raise ValueError("no question is waiting for '%s'%s. To set a manifest value yourself, write the full key, e.g. hsr.face_map=..." %
                     (key, "" if not w else " (the waiting one is '%s')" % key_of(w["path"])))


# ---------------------------------------------------------------- main

def print_question(ctx, q):
    pm = ctx.pm
    short = key_of(q.path)
    short = short[4:] if short.startswith("hsr.") else short
    pm.say("")
    pm.say("QUESTION (step %d, %s): %s" % (STEP_NAMES.index(q.step) + 1, q.step, q.text))
    if q.options:
        pm.say("  options: " + " | ".join(q.options))
        pm.say("  answer:  %s" % ctx.command("--answer %s=<option>" % short))
    else:
        pm.say("  then run:  %s" % ctx.command())
    pm.say("  (progress is saved in %s)" % ctx.state_path)


def print_table(ctx):
    pm = ctx.pm
    pm.say("")
    for i, (name, built, what) in enumerate(STEPS):
        st = ctx.state["steps"].get(name, {})
        if st.get("status") == "done":
            mark = "done (%ss)" % st.get("seconds")
        elif name not in BUILT:
            mark = "not built yet" + (" (optional, off by default)" if name == "face" else "")
        else:
            mark = st.get("status", "todo")
        pm.say("  %2d. %-9s %s" % (i + 1, name, mark))


def main(pm, argv):
    try:
        opts = parse_args(argv)
    except ValueError as e:
        pm.say("hsr: " + str(e))
        pm.say("usage: tools/pipeline.sh hsr <name> [--id <id>] [--variant avatar_00] [--from <step>] [--only <step>] [--answer key=value ...] [--all-anim] [--verbose]")
        pm.say("steps: " + ", ".join(STEP_NAMES))
        return 2
    sp = os.path.join(pm.pdir(opts["id"] or opts["name"]), "hsr_state.json")
    state = load_state(sp)
    ctx = Ctx(pm, opts, state)
    for key, value in opts["answers"]:
        try:
            pm.say("answer: " + apply_answer(ctx, key, value))
        except ValueError as e:
            pm.say("hsr: " + str(e))
            return 2
    save_state(sp, state)
    if opts["from"]:
        forget_from(state, opts["from"])
    selected = [opts["only"]] if opts["only"] else [n for n in STEP_NAMES if opts["from"] is None or STEP_NAMES.index(n) >= STEP_NAMES.index(opts["from"])]
    if opts["only"] and opts["only"] not in BUILT:
        pm.say("Step '%s' is not built yet (later sessions). Built: %s" % (opts["only"], ", ".join(sorted(BUILT, key=STEP_NAMES.index))))
        return 2
    pm.say("hsr %s (id %s, skin %s)" % (ctx.name, ctx.id, ctx.variant))
    for name in selected:
        if name not in BUILT:
            pm.say("\nSteps from '%s' on are not built yet (later sessions): %s." % (name, ", ".join(n for n in STEP_NAMES if n not in BUILT)))
            break
        if step_done(state, name) and not opts["only"]:
            pm.say("== %d/%d %s: done already (--from %s redoes it)" % (STEP_NAMES.index(name) + 1, len(STEPS), name, name))
            continue
        pm.say("\n== %d/%d %s ==" % (STEP_NAMES.index(name) + 1, len(STEPS), name))
        t0 = time.time()
        try:
            res = STEP_FUNCS[name](ctx) or {}
        except Question as q:
            state["waiting"] = {"step": q.step, "question": q.text, "options": q.options, "key": key_of(q.path), "path": q.path,
                                "kind": q.kind, "extra": q.extra}
            save_state(sp, state)
            print_question(ctx, q)
            return 3
        except Failure as f:
            mark_step(state, name, "failed", time.time() - t0, error=f.text)
            save_state(sp, state)
            pm.say("")
            pm.say("Step '%s' FAILED: %s" % (name, f.text))
            if f.hint:
                pm.say("What to try: " + f.hint)
            return 1
        except Exception as e:  # a bug in the runner itself: say so, keep what was done
            mark_step(state, name, "failed", time.time() - t0, error="%s: %s" % (type(e).__name__, e))
            save_state(sp, state)
            raise
        mark_step(state, name, "done", time.time() - t0, res.get("outputs"), res.get("notes"))
        if state["waiting"] and state["waiting"]["step"] == name:
            state["waiting"] = None
        save_state(sp, state)
        for n in res.get("notes", []):
            pm.say("  " + n)
    print_table(ctx)
    return 0


if __name__ == "__main__":
    sys.path.insert(0, os.path.join(HERE))
    import pipeline  # noqa: E402  (changes into the repo root)
    sys.exit(main(pipeline, sys.argv[1:]))
