#!/usr/bin/env python3
"""Port a pack of animations (many clips) onto one of our characters with ONE command. Run it through tools/anim/port_pack.sh.

    tools/anim/port_pack.sh <id> <file or folder> [--only A,B,C] [--share] [--loop-auto] [--library NAME] [--bonemap FILE]
                            [--rig RIGGED.GLB] [--out-dir DIR] [--fingers] [--fps N] [--exclude-bones A,B] [--no-clearance] [--raw] [--no-overview] [--rows N]

What it does: reads the skeleton of the source, finds its bone map from the templates in tools/anim/bonemaps/
(tools/anim/match_bonemap.py), imports the clips in ONE Godot run per source file (tools/anim/import_clips_batch.gd),
checks them all (tools/anim/qa_library.gd) and draws overview pictures (tools/anim/overview.sh, one row per clip).
Source: a .glb/.fbx/.gltf with one or many animations, a folder of such files, or Unity .anim files (converted first with
tools/anim/unity_anim_to_glb.py, needs pipeline/<id>/work/<id>_rigged.glb). Untrusted data: files are only read.
"""
import datetime
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "anim"))
import match_bonemap  # noqa: E402

LOOP_RE = re.compile(r"(loop$|idle|standby|stand_by|(run|walk|jog|sprint|breath|hover)$)", re.I)
TRAVEL_RE = re.compile(r"(run|walk|jog|sprint|turn|strafe|step|stop|sneak|roll|dodge|crawl|dash)", re.I)
SKIP_ANIMS = {"RESET", "T-Pose", "tpose"}


def say(*a):
    print(*a, flush=True)


def clean_name(n):
    """Same rule as tools/anim/import_clip.gd _clean_name."""
    out, up = "", True
    for ch in n:
        if ch.isascii() and (ch.isalnum() or ch == "_"):
            out += ch.upper() if up else ch
            up = False
        elif ch in " -.":
            up = True
    if out == "" or out[0].isdigit():
        out = "Clip" + out
    return out


def res(p):
    return "res://" + os.path.relpath(os.path.abspath(p), ROOT).replace(os.sep, "/")


def run_godot(args, log_path, retry=True):
    cmd = [os.path.join(ROOT, "tools", "godot.sh"), "headless"] + args
    for attempt in (1, 2):
        r = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
        out = (r.stdout + r.stderr).replace("\r", "")
        with open(log_path, "w") as f:
            f.write(out)
        if r.returncode == 5 and retry and attempt == 1:  # first Godot run after new files
            continue
        return r.returncode, out
    return r.returncode, out


def find_model(cid):
    for p in (f"assets/characters/{cid}/{cid}_model.tscn", f"assets/characters/{cid}_model.tscn"):
        if os.path.exists(os.path.join(ROOT, p)):
            return p
    return None


def collect_sources(src, cid, outdir, rig=None, fps=None):
    """Returns [(file path, pack name)]. Unity .anim files are converted to one .glb first."""
    if os.path.isdir(src):
        files = sorted(f for ext in ("glb", "fbx", "gltf") for f in glob.glob(os.path.join(src, "**", "*." + ext), recursive=True))
        anims = sorted(glob.glob(os.path.join(src, "**", "*.anim"), recursive=True))
        pack = os.path.basename(os.path.abspath(src))
    else:
        files, anims = ([src] if not src.lower().endswith(".anim") else []), ([src] if src.lower().endswith(".anim") else [])
        pack = os.path.splitext(os.path.basename(src))[0]
    if anims and not files:
        rigged = rig or os.path.join(ROOT, "pipeline", cid, "work", cid + "_rigged.glb")
        if not os.path.exists(rigged):
            say("FAIL: the source is Unity .anim files, which need %s (the model the .anim clips were made for; run tools/pipeline.sh all <id> first, or pass --rig <rigged.glb>)." % rigged)
            sys.exit(2)
        out = os.path.join(outdir, pack + "_converted.glb")
        say("Converting %d Unity .anim file(s) to one .glb ..." % len(anims))
        r = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools", "anim", "unity_anim_to_glb.py"), rigged, out] + (["--fps", str(fps)] if fps else []) + anims,
                           capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(out):
            say("FAIL: unity_anim_to_glb.py failed:\n" + (r.stdout + r.stderr)[-1500:])
            sys.exit(2)
        files = [out]
    return [(f, pack) for f in files], pack


def parse_qa(text):
    """clip -> (verdict, [messages], fastest deg/s or None)."""
    v = {}
    for line in text.splitlines():
        m = re.match(r"^(PASS|WARN|FAIL)\s+(\S+)\s+(.*)$", line)
        if not m:
            continue
        level, clip, msg = m.groups()
        cur = v.setdefault(clip, ["PASS", [], None])
        if level == "FAIL" or (level == "WARN" and cur[0] == "PASS"):
            cur[0] = level
        if level != "PASS":
            cur[1].append(msg)
        fm = re.search(r"fastest move (\d+) deg/s", msg)
        if fm:
            cur[2] = int(fm.group(1))
    return v


def main(argv):
    pos, opt = [], {"only": None, "share": False, "loop_auto": False, "library": "imported", "bonemap": None,
                    "out_dir": None, "overview": True, "rows": 10, "rig": None, "fingers": False, "fps": None, "exclude_bones": None, "no_clearance": False, "raw": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--only", "--library", "--bonemap", "--out-dir", "--rows", "--rig", "--fps", "--exclude-bones") and i + 1 < len(argv):
            opt[a[2:].replace("-", "_")] = argv[i + 1]
            i += 2
            continue
        if a == "--share":
            opt["share"] = True
        elif a == "--fingers":
            opt["fingers"] = True
        elif a == "--no-clearance":
            opt["no_clearance"] = True
        elif a == "--raw":
            opt["raw"] = True
        elif a == "--loop-auto":
            opt["loop_auto"] = True
        elif a == "--no-overview":
            opt["overview"] = False
        elif a.startswith("--"):
            say("port_pack: unknown option " + a)
            return 2
        else:
            pos.append(a)
        i += 1
    if len(pos) != 2:
        print(__doc__)
        return 2
    cid, src = pos
    if not os.path.exists(src):
        say("FAIL: not found: " + src)
        return 2
    model = find_model(cid)
    if model is None:
        say("FAIL: no model scene for '%s' (assets/characters/%s/%s_model.tscn). Run the model half of the pipeline first." % (cid, cid, cid))
        return 2
    t0 = time.time()
    outdir = os.path.abspath(opt["out_dir"] or os.path.join(ROOT, "reports", "port_pack", cid))
    if os.path.relpath(outdir, ROOT).startswith(".."):
        say("FAIL: --out-dir must be inside the project (Godot has to read the spec files there).")
        return 2
    os.makedirs(outdir, exist_ok=True)
    sources, pack = collect_sources(src, cid, outdir, opt["rig"], opt["fps"])
    if not sources:
        say("FAIL: no .glb, .fbx, .gltf or .anim files in " + src)
        return 2
    for n, (f, pk) in enumerate(sources):   # Godot can only read files inside the project
        if os.path.relpath(os.path.abspath(f), ROOT).startswith(".."):
            os.makedirs(os.path.join(outdir, "src"), exist_ok=True)
            dst = os.path.join(outdir, "src", os.path.basename(f))
            shutil.copy(f, dst)
            sources[n] = (dst, pk)
    # per-clip root motion table in pipeline/<id>/manifest.json: {"root_motion": {"Ani_Hit_L": false, "Ani_Die": true}}.
    # An entry there wins over the name pattern below (false = remove the travel, true = keep it).
    try:
        rm_table = json.load(open(os.path.join(ROOT, "pipeline", cid, "manifest.json"))).get("root_motion", {})
    except (OSError, ValueError):
        rm_table = {}
    # per-clip trim in the manifest: {"trim": {"Ani_Skill03": "3.3,4.8"}} (seconds, start,end); marks must be written in the trimmed time
    try:
        trim_table = json.load(open(os.path.join(ROOT, "pipeline", cid, "manifest.json"))).get("trim", {})
    except (OSError, ValueError):
        trim_table = {}
    try:
        manifest_exclude = json.load(open(os.path.join(ROOT, "pipeline", cid, "manifest.json"))).get("exclude_bones", [])
    except (OSError, ValueError):
        manifest_exclude = []
    try:
        in_place_list = json.load(open(os.path.join(ROOT, "pipeline", cid, "manifest.json"))).get("in_place", [])
    except (OSError, ValueError):
        in_place_list = []
    if opt["raw"]:   # --raw: ignore the manifest's root_motion, trim and in_place tables (first pass of tools/pipeline.sh hsr: look at the unedited clips)
        rm_table, trim_table, in_place_list = {}, {}, []
    only = [o.strip().lower() for o in opt["only"].split(",")] if opt["only"] else None
    library = opt["library"]
    rows = []          # one dict per clip
    problems = []
    used_names = set()
    for k, (path, _) in enumerate(sources):
        stem = os.path.splitext(os.path.basename(path))[0]
        # in pipeline/, which git saves: clips.json points at this file, and reports/ is lost with the folder
        bm_path = os.path.join(ROOT, "pipeline", cid, "bonemaps", "%s_bonemap.json" % clean_name(stem))
        os.makedirs(os.path.dirname(bm_path), exist_ok=True)
        anims_path = os.path.join(outdir, "%s_anims.json" % clean_name(stem))
        if opt["bonemap"]:
            shutil.copy(opt["bonemap"], bm_path)
            code = 0 if json.load(open(bm_path)).get("checked") else 3
            if code == 0:
                match_bonemap.main([path, cid, "--out", os.path.join(outdir, "_unused.json"), "--anims-out", anims_path, "--quiet"])
        else:
            code = match_bonemap.main([path, cid, "--out", bm_path, "--anims-out", anims_path, "--quiet"])
        if code == 4 or not os.path.exists(anims_path):
            problems.append("%s: cannot read a skeleton from it" % os.path.basename(path))
            continue
        bm = json.load(open(bm_path))
        if not bm.get("checked"):
            problems.append("%s: bone map NOT matched (%s). Guess written to %s; check it, set \"checked\": true, then run again with --bonemap %s"
                            % (os.path.basename(path), bm.get("source"), os.path.relpath(bm_path, ROOT), os.path.relpath(bm_path, ROOT)))
            continue
        if k == 0 or len(sources) <= 3:
            say("%s: bone map %s" % (os.path.basename(path), bm.get("source")))
        anims = [a for a in json.load(open(anims_path)) if a not in SKIP_ANIMS]
        clips = []
        for a in anims:
            name = clean_name(stem if len(anims) == 1 else a)
            if only and not (a.lower() in only or name.lower() in only or (len(anims) == 1 and stem.lower() in only)):
                continue
            base, n = name, 2
            while name in used_names:
                name = "%s_%d" % (base, n)
                n += 1
            used_names.add(name)
            loop = bool(opt["loop_auto"] and LOOP_RE.search(a if len(anims) > 1 else stem))
            nroot = bool(TRAVEL_RE.search(a if len(anims) > 1 else stem) or loop)
            key = a if len(anims) > 1 else stem
            if key in rm_table:
                nroot = not bool(rm_table[key])
            elif name in rm_table:
                nroot = not bool(rm_table[name])
            clip_entry = {"anim": a, "name": name, "loop": loop, "no_root_motion": nroot}
            if key in in_place_list or name in in_place_list:
                clip_entry["in_place"] = True      # manifest "in_place": ["Ani_Skill01"]: clips that dash away and come back
            if key in trim_table or name in trim_table:
                clip_entry["trim"] = trim_table.get(key, trim_table.get(name))
            clips.append(clip_entry)
        if not clips and only:
            continue
        if not clips:
            problems.append("%s: no clip selected (it has: %s)" % (os.path.basename(path), ", ".join(anims[:8])))
            continue
        spec = {"character": cid, "file": res(path), "bonemap": res(bm_path), "library": library,
                "source_label": os.path.relpath(os.path.abspath(path), ROOT) if not os.path.relpath(path, ROOT).startswith("..") else path,
                "clips": clips}
        if opt["fingers"]:
            spec["fingers"] = True
        if opt["fps"]:
            spec["fps"] = float(opt["fps"])
        if opt["exclude_bones"]:
            spec["exclude_bones"] = opt["exclude_bones"].split(",")
        elif manifest_exclude:
            spec["exclude_bones"] = manifest_exclude
        if opt["no_clearance"]:
            spec["no_clearance"] = True
        spec_p, rep_p, log_p = (os.path.join(outdir, "%s_%s" % (clean_name(stem), x)) for x in ("spec.json", "report.json", "import.log"))
        json.dump(spec, open(spec_p, "w"), indent=1)
        say("Importing %d clip(s) of %s into library '%s' ..." % (len(clips), os.path.basename(path), library))
        if os.path.exists(rep_p):
            os.remove(rep_p)
        code, out = run_godot(["--script", "res://tools/anim/import_clips_batch.gd", "--", "--spec=" + res(spec_p), "--report=" + res(rep_p)], log_p)
        rep = json.load(open(rep_p)) if os.path.exists(rep_p) else {"results": []}
        by = {r["name"]: r for r in rep["results"]}
        for c in clips:
            r = by.get(c["name"], {})
            rows.append({"name": c["name"], "anim": c["anim"], "loop": c["loop"], "length": r.get("length"), "ok": bool(r.get("ok")),
                         "source": path, "pack": pack, "bonemap": bm_path, "clip": c})
        if not rep["results"]:
            problems.append("%s: the import run did not finish. Read %s" % (os.path.basename(path), os.path.relpath(log_p, ROOT)))
    imported = [r for r in rows if r["ok"]]
    # ---- joined clips (pipeline/<id>/joins.json: one clip cut from parts of several); made again after every import
    joins_p = os.path.join(ROOT, "pipeline", cid, "joins.json")
    if imported and library == "imported" and not opt["raw"] and os.path.exists(joins_p):
        code, out = run_godot(["--script", "res://tools/anim/join_clips.gd", "--", "--spec=" + res(joins_p)], os.path.join(outdir, "joins.log"))
        if code != 0:
            problems.append("join_clips.gd failed. Read " + os.path.relpath(os.path.join(outdir, "joins.log"), ROOT))
    # ---- QA
    qa = {}
    if imported:
        lib_path = "res://assets/characters/%s/%s_%s.res" % (cid, cid, library) if os.path.exists(os.path.join(ROOT, "assets/characters/%s/%s_model.tscn" % (cid, cid))) else "res://assets/characters/%s_%s.res" % (cid, library)
        say("Checking %d clip(s) with qa_library.gd ..." % len(imported))
        code, out = run_godot(["--script", "res://tools/anim/qa_library.gd", "--", "--model", "res://" + model, "--lib", lib_path,
                               "--clips", ",".join(r["name"] for r in imported)], os.path.join(outdir, "qa.log"))
        qa = parse_qa(out)
    for r in rows:
        if not r["ok"]:
            r["verdict"], r["notes"] = "FAIL", ["import failed (see import.log in " + os.path.relpath(outdir, ROOT) + ")"]
            continue
        v = qa.get(r["name"])
        if v is None:
            r["verdict"], r["notes"] = "WARN", ["no QA line"]
            continue
        r["verdict"], r["notes"] = v[0], list(v[1])
        if v[2] is not None and v[2] < 5 and r["verdict"] == "PASS":
            r["verdict"] = "WARN"
            r["notes"].append("barely moves (%d deg/s): an empty clip or a very subtle idle" % v[2])
    # ---- overview
    images = []
    if opt["overview"] and imported:
        items = [{"clip": "%s/%s" % (library, r["name"]), "frames": 4, "verdict": r["verdict"],
                  "label": "%s\n%s%s" % (r["name"], ("%.2fs" % r["length"]) if r["length"] else "?s", ", loop" if r["loop"] else "")} for r in imported]
        spec_p = os.path.join(outdir, "overview_spec.json")
        prefix = os.path.join(outdir, "overview")
        for old in glob.glob(prefix + "_*.png"):
            os.remove(old)
        json.dump({"model": "res://" + model, "layout": "rows", "per_image": int(opt["rows"]), "cell": [200, 280], "out": prefix,
                   "title": "%s: %s -> library %s" % (pack, cid, library), "items": items}, open(spec_p, "w"))
        say("Drawing the overview picture(s) (about a minute) ...")
        r = subprocess.run([os.path.join(ROOT, "tools", "anim", "overview.sh"), spec_p], capture_output=True, text=True)
        images = [l.split(" ", 1)[1] for l in r.stdout.splitlines() if l.startswith("OVERVIEW ")]
        if not images:
            say("WARN: no overview picture was made:\n" + (r.stdout + r.stderr)[-800:])
    # ---- table
    say("")
    say("%-34s %7s %-5s %-5s %s" % ("clip", "length", "loop", "QA", "notes"))
    for r in rows:
        say("%-34s %7s %-5s %-5s %s" % (r["name"], ("%.2fs" % r["length"]) if r["length"] else "-", "yes" if r["loop"] else "no", r["verdict"],
                                         "; ".join(r["notes"])[:90]))
    cnt = {k: sum(1 for r in rows if r["verdict"] == k) for k in ("PASS", "WARN", "FAIL")}
    say("")
    say("%d clips: %d PASS, %d WARN, %d FAIL.  Library: assets/characters/.../%s_%s.res (clip names '%s/<name>')" % (len(rows), cnt["PASS"], cnt["WARN"], cnt["FAIL"], cid, library, library))
    for p in problems:
        say("PROBLEM: " + p)
    for im in images:
        say("OVERVIEW " + im)
    # ---- share
    if opt["share"]:
        share(rows, pack, say)
    say("Took %.0f s. Logs and specs: %s" % (time.time() - t0, os.path.relpath(outdir, ROOT)))
    return 1 if (cnt["FAIL"] or problems) else 0


def share(rows, pack, say):
    cat_path = os.path.join(ROOT, "content", "animation_catalog", "shared_clips.json")
    cat = json.load(open(cat_path)) if os.path.exists(cat_path) else {
        "_about": "Shared animation catalog (made by tools/anim/port_pack.sh --share). Same shape as stock_clips.json, "
                  "but one source file can hold many clips: 'anim' is the animation inside 'file', 'bonemap' says which bone of the "
                  "source is which humanoid bone (path under assets/animations/shared/). Every humanoid can import these. "
                  "The owner's stock list (stock_clips.json) is not touched.",
        "triggers": ["none", "unknown"], "clips": []}
    have = {c["id"] for c in cat["clips"]}
    added = skipped = 0
    for r in rows:
        if r["verdict"] != "PASS":
            skipped += 1
            continue
        d = os.path.join(ROOT, "assets", "animations", "shared", clean_name(r["pack"]))
        os.makedirs(d, exist_ok=True)
        fname = os.path.basename(r["source"])
        if not os.path.exists(os.path.join(d, fname)):
            shutil.copy(r["source"], os.path.join(d, fname))
        bm_name = clean_name(os.path.splitext(fname)[0]) + "_bonemap.json"
        shutil.copy(r["bonemap"], os.path.join(d, bm_name))
        cid_ = "Shared_" + r["name"]
        if cid_ in have:
            cat["clips"] = [c for c in cat["clips"] if c["id"] != cid_]
        entry = {"id": cid_, "file": "%s/%s" % (clean_name(r["pack"]), fname), "anim": r["anim"],
                 "bonemap": "%s/%s" % (clean_name(r["pack"]), bm_name), "gender": "neutral", "category": "unknown", "weapon": "any",
                 "loop": r["loop"], "use_when": "Ported from %s; not judged yet." % r["pack"], "trigger": "unknown", "needs_owner_review": True,
                 "length": r["length"]}
        if r["clip"].get("no_root_motion"):
            entry["import"] = {"no_root_motion": True}
        cat["clips"].append(entry)
        added += 1
    cat["clips"].sort(key=lambda c: c["id"])
    with open(cat_path, "w") as f:
        json.dump(cat, f, indent=1)
        f.write("\n")
    say("Shared catalog: %d clip(s) added (only PASS clips), %d skipped. File: content/animation_catalog/shared_clips.json" % (added, skipped))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
