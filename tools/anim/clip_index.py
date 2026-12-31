#!/usr/bin/env python3
"""The one index of every animation clip of every hero and pack. Run it through tools/anim/clip_index.sh:
  spec <work>   which models and libraries Godot has to list (clip_index_scan.gd)
  build <work>  pipeline/clip_index.json from that list and the files in inbox/, and the list of pictures to make
  raw <work>    put raw Star Rail .anim files on their model, so clips not in the game yet can be pictured
  page <work>   reports/clip_index/index.html with the pictures (in the main folder)
Search it with tools/anim/find_clip.sh. Only reads inbox/; never runs anything from a pack; never opens inbox/shirou."""
import glob
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import time

import clip_tags
import find_clip

ROOT = clip_tags.ROOT
MAIN = os.environ.get("GAMEBOY_MAIN", "/mnt/f/Projects/gameboy")
INBOX = os.path.join(MAIN, "inbox")
PAGE = os.path.join(MAIN, "reports", "clip_index")
OUT = os.path.join(ROOT, "pipeline", "clip_index.json")
NEVER = ("shirou",)    # inbox folders that are never walked: the owner's rule about that pack
CHUNK = 12    # raw clips per converted .glb, so the converter stays small in memory
LEGS = re.compile(r"hip|knee|leg|thigh|ankle|pelvis", re.I)


def load(path, default=None):
    if not os.path.isfile(path):
        return default
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def save(path, data, **kw):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, **kw)


def picture_name(*parts):
    return hashlib.sha1("|".join(parts).encode()).hexdigest()[:16] + ".jpg"


# ---- spec: what Godot has to open ----

def spec(work):
    models = {}
    for skin in sorted(glob.glob(os.path.join(ROOT, "content/skins/*.tres"))):
        with open(skin, encoding="utf-8") as f:
            text = f.read()
        ref = re.search(r'model_scene = ExtResource\("([^"]+)"\)', text)
        path = ref and re.search(r'\[ext_resource [^\]]*path="([^"]+)"[^\]]*id="%s"' % ref[1], text)
        if not path:
            continue
        scene = path[1]
        key = re.sub(r"_model$", "", os.path.splitext(os.path.basename(scene))[0])
        if "/mannequin/" in scene:
            key = "mannequin"
        models.setdefault(scene, key)
    extra = [{"key": os.path.basename(os.path.dirname(p)) if "/humanoid/" not in p else os.path.basename(p)[:4].lower(), "path": "res://" + os.path.relpath(p, ROOT)}
             for p in sorted(glob.glob(os.path.join(ROOT, "assets/animations/humanoid/*.glb")))]
    extra += [{"key": "stock", "path": "res://" + os.path.relpath(p, ROOT)} for p in sorted(glob.glob(os.path.join(ROOT, "assets/animations/stock/*.fbx")))]
    extra += [{"key": "madara_susanoo", "path": "res://assets/props/madara_susanoo/susanoo_clips.res"}]
    save(os.path.join(work, "spec.json"), {"models": [{"key": k, "scene": s} for s, k in models.items()],
                                            "extra": [e for e in extra if os.path.isfile(os.path.join(ROOT, e["path"][6:]))]})


# ---- reading the files in inbox/ without loading them ----

def inbox_files():
    for top, dirs, files in os.walk(INBOX):
        rel = os.path.relpath(top, INBOX)
        if rel == ".":
            dirs[:] = [d for d in dirs if d.lower() not in NEVER]
        dirs[:] = sorted(d for d in dirs if d not in ("effects", "hsr_effects"))    # effect meshes and their curves, not character clips
        for f in sorted(files):
            yield os.path.join(top, f), "" if rel == "." else rel


def anim_seconds(path):
    """The length of a Unity text clip, from the end of the file only (some are 100 MB)."""
    with open(path, "rb") as f:
        size = f.seek(0, 2)
        for back in (8192, 262144):
            f.seek(max(0, size - back))
            m = re.search(rb"m_StopTime: ([0-9.eE+-]+)", f.read())
            if m:
                return round(float(m[1]), 2)
    return None


def patient(read, path):
    """read(path), again if the Windows drive answers "cannot allocate memory", which it does while memory is short."""
    for left in (5, 4, 3, 2, 1, 0):
        try:
            return read(path)
        except OSError as err:
            if not left:
                raise
            print("waiting to read %s (%s)" % (os.path.basename(path), err), flush=True)
            time.sleep(30)


def glb_clips(path):
    """-> [(name, seconds)] from the description part of a .glb or .gltf"""
    with open(path, "rb") as f:
        if path.lower().endswith(".glb"):
            magic, _, _, size, _ = struct.unpack("<4sIII4s", f.read(20))
            if magic != b"glTF":
                return []
        else:
            size = -1
        js = json.loads(f.read(size))
    out = []
    for a in js.get("animations", []):
        ends = [js["accessors"][s["input"]].get("max", [0])[0] for s in a["samplers"]]
        out.append((a.get("name", "clip"), round(max(ends, default=0), 2)))
    return out


def fbx_clips(path):
    """-> [(name, seconds)] of the animation stacks of a binary .fbx; [] for a text .fbx"""
    with open(path, "rb") as f:
        head = f.read(27)
        if not head.startswith(b"Kaydara FBX Binary"):
            return []
        wide = struct.unpack("<I", head[23:27])[0] >= 7500
        fmt, n = ("<QQQB", 25) if wide else ("<IIIB", 13)

        def node():
            end, props, plen, nlen = struct.unpack(fmt, f.read(n))
            return (end, props, plen, f.read(nlen).decode("latin1")) if end else None

        def value():
            t = f.read(1)
            if t in b"SR":
                return f.read(struct.unpack("<I", f.read(4))[0])
            if t in b"YCIFDL":
                code = {b"Y": "h", b"C": "b", b"I": "i", b"F": "f", b"D": "d", b"L": "q"}[t]
                return struct.unpack("<" + code, f.read(struct.calcsize("<" + code)))[0]
            _, _, size = struct.unpack("<III", f.read(12))
            f.seek(size, 1)
            return None

        def children(end):
            while f.tell() < end - n + 1:
                c = node()
                if c is None:
                    return
                yield c
                f.seek(c[0])

        out, size = [], os.path.getsize(path)
        while f.tell() < size - n:
            top = node()
            if top is None:
                break
            if top[3] == "Objects":
                f.seek(top[2], 1)
                for c in children(top[0]):
                    if c[3] != "AnimationStack":
                        continue
                    props = [value() for _ in range(c[1])]
                    name, times = props[1].split(b"\x00")[0].decode("utf-8", "replace"), {}
                    for block in children(c[0]):
                        for p in children(block[0]) if block[3] == "Properties70" else ():
                            vals = [value() for _ in range(p[1])]
                            times[vals[0]] = vals[-1]
                    stop = times.get(b"LocalStop", 0) - times.get(b"LocalStart", 0)
                    out.append((name, round(stop / 46186158000, 2)))    # FBX time units per second
                return out
            f.seek(top[0])
        return out


def xfbin_clips(path):
    """Clip names of a Naruto Storm .xfbin, from the name table at its start (lengths are not read)."""
    with open(path, "rb") as f:
        head = f.read(68)
        if head[:4] != b"NUCC":
            return []
        table = struct.unpack(">I", head[16:20])[0]
        types_n, types_size, _, paths_size, names_n, names_size, maps_n = struct.unpack(">7I", head[28:56])
        if table > 4 * 1024 * 1024:
            return []
        f.seek(68)
        body = f.read(table)
    split = lambda a, size: body[a:a + size].split(b"\x00")
    types, names = split(0, types_size), split(types_size + paths_size, names_size)
    at = types_size + paths_size + names_size
    at += -(68 + at) % 4
    out = []
    for i in range(maps_n):
        t, _, name = struct.unpack(">3I", body[at + 12 * i:at + 12 * i + 12])
        if t < len(types) and types[t] == b"nuccChunkAnm" and name < len(names):
            out.append(names[name].decode("latin1"))
    return out


# ---- build ----

def weapon_of(hero):
    return clip_tags.SOURCES["weapons"].get(hero, {}).get("is")


def family(bones):
    s = set(bones)
    if any(b.startswith("mixamorig") for b in s):
        return "Mixamo bones"
    if "Root_M" in s:
        return "Star Rail bones"
    if any(b.startswith("Bip0") for b in s):
        return "3ds Max Biped bones"
    if {"Hips", "LeftUpperArm"} <= s:
        return "Godot humanoid bones"
    if "upperarm_l" in s:
        return "Unreal mannequin bones"
    return "own bones" if s else "no skeleton given"


def measured():
    """{"hero/clip": words about its hits and what it does}, from the numbers in tools/anim/index/."""
    out = {}
    for e in find_clip.load_index() + [e for f in glob.glob(os.path.join(ROOT, "tools/anim/index/own_*.json")) for e in load(f)]:
        hero = e["id"].split("/")[0]
        bare = weapon_of(hero) in (None, "bare", "any", "caster")
        words = set(clip_tags.tags(e))
        for b in e.get("blows", []):
            ways = set(b.get("way", []))
            if b["kind"] == "kick":
                words.add("kick")
            elif bare:
                words.add("punch")
                words.update(w for way, w in (("left", "hook"), ("right", "hook"), ("up", "uppercut"), ("forward", "straight")) if way in ways)
            else:
                words.add("swing slash")
                if "forward" in ways:
                    words.add("thrust")
            words.update({"up": "upward", "down": "downward chop", "left": "sideways", "right": "sideways"}.get(w, "") for w in ways)
        if len(e.get("blows", [])) > 1:
            words.add("%d hits" % len(e["blows"]))
        out[e["id"]] = " ".join(sorted(words - {""}))
    return out


def row(hero, name, length, skeleton, file, in_game, words="", note="", picture=None):
    return {"hero": hero, "name": name, "length": length, "kind": clip_tags.kind(name, weapon_of(hero)), "skeleton": skeleton, "file": file,
            "in_game": in_game, "words": words, "note": note, "picture": picture}


def build(work):
    scan = load(os.path.join(work, "scan.json"))
    if scan is None:
        sys.exit("Godot listed nothing (see CLIPSCAN above)")
    words = measured()
    rows, jobs, seen, by_clip = [], {}, set(), {}

    def job(model, anim, out):
        jobs.setdefault(model, []).append({"anim": anim, "out": os.path.join(work, "img", out)})

    lines = set()    # models drawn as bare bones: the welt_clips skin comes out stretched away from its skeleton

    stock_in_game = set()
    for c in sorted(scan, key=lambda c: (c["key"] in ("stock", "ual1", "ual2"), c["key"], c["anim"])):
        hero, name = c["key"], c["name"]
        ident = (c["file"], c["anim"])
        if ident in seen:    # one library on two models (a second look of the same hero)
            continue
        seen.add(ident)
        pack = hero in ("stock", "ual1", "ual2")
        if hero == "stock":    # a Mixamo file holds one clip with a useless name: the file's name is the clip's name
            name = os.path.splitext(os.path.basename(c["file"]))[0]
            used = "Stock_" + re.sub(r"[^A-Za-z0-9]+", "_", name) in stock_in_game
        else:
            used = not pack
        if c["library"] == "stock":
            stock_in_game.add(name)
        pic = picture_name(c["scene"], c["anim"], str(c["length"]))
        r = row(hero, name, c["length"], "%s (%s)" % (family(c["bones"]), hero), c["file"].replace("res://", ""), used,
                words.get("%s/%s" % (hero, name), words.get("%s/%s" % (hero, c["anim"]), "")), picture=pic)
        rows.append(r)
        by_clip[(hero, name)] = r
        if c["bones"] or c["scene"].endswith((".glb", ".fbx")):
            job(c["scene"], c["anim"], pic)
        else:
            r["picture"], r["note"] = None, "no picture: a bare list of movements with no body of its own"

    # raw files that the game's own clips were made from
    brought = {}
    for f in glob.glob(os.path.join(ROOT, "pipeline/*/clips.json")):
        hero = os.path.basename(os.path.dirname(f))
        for name, c in (load(f) or {}).get("clips", {}).items():
            if c.get("source_file"):
                brought.setdefault((os.path.basename(c["source_file"]), c.get("source_animation") or ""), by_clip.get((hero, name)))
    by_source = {}
    for (base, _), r in brought.items():
        by_source.setdefault(base, r)

    raw, storm, common = [], {}, clip_tags.SOURCES["sources"]
    for path, rel in inbox_files():
        ext = os.path.splitext(path)[1].lower()
        parts = rel.split(os.sep)
        where = os.path.relpath(path, MAIN)
        if ext == ".anim":
            hero = parts[0]
            if "Camera" in os.path.basename(path):
                continue
            if hero == "hsr_common":
                hero = "hsr_male" if "Avatar_Male_" in path else "hsr_maid" if "Avatar_Maid_" in path else "hsr_common"
            elif hero in ("hsr_enemies_run", "hsr_exports"):
                hero = parts[1]
            name = clip_tags.name_of(path, common.get(hero, {}) if hero.startswith("hsr_") else {})
            have = by_clip.get((hero, name)) or by_source.get(os.path.basename(path))
            if have:
                have["note"] = have["note"] or "raw file: " + where
                continue
            r = row(hero, name, patient(anim_seconds, path), "Star Rail bones (%s)" % hero, where, False, words.get("%s/%s" % (hero, name), ""))
            rows.append(r)
            raw.append({"hero": hero, "path": path, "row": len(rows) - 1})
        elif ext in (".glb", ".gltf", ".fbx") and parts[0] not in ("storm_naruto_last", "storm_preview") and "model" not in parts:
            try:
                clips = patient(fbx_clips if ext == ".fbx" else glb_clips, path)
            except (ValueError, KeyError, IndexError, struct.error) as err:
                print("not read: %s (%s)" % (where, err))
                continue
            hero = parts[0].removesuffix("_clips")    # "welt_clips" holds Welt's raw files already put on his model
            unpictured = {(e["hero"], rows[e["row"]]["name"]): i for i, e in enumerate(raw)} if hero != parts[0] else {}
            if hero != parts[0]:
                lines.add(path)
            for name, length in clips:
                if length <= 0.05:    # a single pose saved with a model
                    continue
                pic = picture_name(path, name, str(length))
                same = unpictured.get((hero, clip_tags.name_of(name + ".anim", common.get(hero, {}) if hero.startswith("hsr_") else {})))
                if same is not None:
                    rows[raw[same]["row"]]["picture"] = pic
                    raw[same] = dict(raw[same], done=True)
                    job(path, name, pic)
                    continue
                label = name if len(clips) > 1 else os.path.splitext(os.path.basename(path))[0]
                rows.append(row(hero or "inbox", label, length, "the file's own", where, False, picture=pic))
                job(path, name, pic)
        elif ext == ".xfbin" and parts[0] not in ("storm_naruto_last", "storm_preview"):
            for name in patient(xfbin_clips, path):
                storm.setdefault((parts[0], name), where)

    for (folder, name), where in sorted(storm.items()):
        pack = re.split(r"-\d| \d", folder)[0]
        rows.append(row(pack, name, None, "Naruto Storm mod bones (%s)" % pack, where, False, note="no picture: Storm file, nothing here can draw it; length not read"))

    # the Storm clips of Naruto The Last (a table) and of the Storm preview films
    tsv = os.path.join(INBOX, "storm_naruto_last", "clips.tsv")
    if os.path.isfile(tsv):
        with open(tsv, encoding="utf-8") as f:
            for line in f.read().splitlines()[1:]:
                clip, file, _, seconds = line.split("\t")[:4]
                rows.append(row("naruto_last", clip, float(seconds), "Naruto Storm bones (Naruto, The Last)", "inbox/storm_naruto_last/files/" + file, False,
                                note="no picture: not in the converted model"))
        glb = os.path.join(INBOX, "storm_naruto_last", "naruto_last.glb")
        if os.path.isfile(glb):
            for name, length in glb_clips(glb):
                pic = picture_name(glb, name, str(length))
                rows.append(row("naruto_last", name, length, "Naruto Storm bones (Naruto, The Last)", os.path.relpath(glb, MAIN), False, picture=pic))
                job(glb, name, pic)
    for f in sorted(glob.glob(os.path.join(INBOX, "storm_preview", "files", "*.json"))):
        data, film = load(f), f[:-5] + ".mp4"
        for c in data.get("clips", []):
            r = row(data["title"], c["name"], round(c["length"] / 30, 2), "Naruto Storm bones (%s)" % data["title"], os.path.relpath(f[:-5] + ".blend", MAIN), False,
                    note="pictured by the preview film" if os.path.isfile(film) else "no picture: no preview film")
            if os.path.isfile(film):    # render.py writes it at 30 frames a second: the page shows this piece of the film
                r["film"] = [os.path.relpath(film, PAGE), round((c["frame"] - 1) / 30, 2), round((c["frame"] - 1 + c["length"]) / 30, 2)]
            rows.append(r)

    save(os.path.join(work, "rows.json"), rows)
    raw = [e for e in raw if not e.get("done")]
    save(os.path.join(work, "raw.json"), raw)
    save(os.path.join(work, "jobs.json"), {"jobs": [{"model": m, "clips": c, "lines": m in lines} for m, c in jobs.items()]})
    write_index(rows)
    print("%d clips, %d pictures listed, %d raw files still to put on a model" % (len(rows), sum(map(len, jobs.values())), len(raw)))


def write_index(rows):
    clips = [{k: r[k] for k in ("hero", "name", "length", "kind", "skeleton", "file", "in_game", "words", "note")} for r in
             sorted(rows, key=lambda r: (r["hero"], r["name"], r["file"]))]
    with open(OUT, "w", encoding="utf-8") as f:    # one clip a line, so a change shows as one line
        f.write('{"about": "Every animation clip of every hero and pack. Written by tools/anim/clip_index.sh, search with tools/anim/find_clip.sh",\n "clips": [\n')
        f.write(",\n".join(json.dumps(c, ensure_ascii=False) for c in clips))
        f.write("\n]}\n")


# ---- raw: Star Rail .anim files onto their model ----

def rig_of(hero):
    """The model whose skeleton this hero's raw files are made for, or None."""
    src = clip_tags.SOURCES["sources"].get(hero, {})
    places = [src.get("rig", ""), "pipeline/%s/work/%s_rigged.glb" % (hero, hero), "assets/characters/%s/%s.glb" % (hero, hero)]
    return next((os.path.join(top, p) for p in places if p for top in (ROOT, MAIN) if os.path.isfile(os.path.join(top, p))), None)


def raw(work):
    rows, jobs = load(os.path.join(work, "rows.json")), load(os.path.join(work, "jobs.json"))["jobs"]
    heroes = {}
    for e in load(os.path.join(work, "raw.json")):
        heroes.setdefault(e["hero"], []).append(e)
    for hero, items in sorted(heroes.items()):
        rig = rig_of(hero)
        if not rig:
            for e in items:
                rows[e["row"]]["note"] = "no picture: no model for this skeleton in the project"
            continue
        for i in range(0, len(items), CHUNK):
            part = items[i:i + CHUNK]
            names = [os.path.splitext(os.path.basename(e["path"]))[0] for e in part]
            todo = [(e, n, picture_name(e["path"], str(os.path.getsize(e["path"])))) for e, n in zip(part, names)]
            key = hashlib.sha1("|".join(t[2] for t in todo).encode()).hexdigest()[:12]
            glb = os.path.join(work, "raw_%s_%s.glb" % (hero, key))
            if not os.path.isfile(glb):
                done = subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools/anim/unity_anim_to_glb.py"), rig, glb + ".part", "--strip-prefix", "$^"]
                                      + [e["path"] for e in part], capture_output=True, text=True)
                if done.returncode:
                    print("not converted: %s %d..: %s" % (hero, i, done.stderr.strip()[-300:]), flush=True)
                    for e, _, _ in todo:
                        rows[e["row"]]["note"] = "no picture yet: the conversion failed, run tools/anim/clip_index.sh again"
                    continue
                os.replace(glb + ".part", glb)
            with open(glb, "rb") as f:
                size = struct.unpack("<4sIII4s", f.read(20))[3]
                js = json.loads(f.read(size))
            moves = {a["name"]: any(LEGS.search(js["nodes"][c["target"]["node"]].get("name", "")) for c in a["channels"]) for a in js["animations"]}
            want = []
            for e, name, pic in todo:
                if moves.get(name):
                    rows[e["row"]]["picture"] = pic
                    want.append({"anim": name, "out": os.path.join(work, "img", pic)})
                else:
                    rows[e["row"]]["note"] = "no picture: moves no legs (hair and cloth only, or other bones)"
            if want:
                jobs.append({"model": glb, "clips": want})
            print("converted %s %d/%d" % (hero, min(i + CHUNK, len(items)), len(items)), flush=True)
    save(os.path.join(work, "rows.json"), rows)
    save(os.path.join(work, "jobs.json"), {"jobs": jobs})


# ---- page ----

PAGE_HTML = """<!doctype html>
<meta charset="utf-8"><title>Every animation clip</title>
<style>
body{font:14px system-ui,sans-serif;background:#1c1f26;color:#dde;margin:0;padding:0 16px 40px}
header{position:sticky;top:0;background:#1c1f26;padding:12px 0;z-index:2}
input,select,button{font:inherit;padding:6px 8px;background:#2a2e38;color:#dde;border:1px solid #444;border-radius:4px}
input[type=search]{width:320px}
.row{display:flex;gap:12px;align-items:center;border-bottom:1px solid #333;padding:6px 0;content-visibility:auto;contain-intrinsic-size:auto 140px}
.pic{width:480px;height:128px;flex:none;display:flex;align-items:center;justify-content:center;background:#262a33;color:#889;text-align:center}
.pic img,.pic video{max-width:480px;height:128px}
b{font-size:15px}small{color:#99a;display:block}.tag{color:#8c8}
</style>
<header>
<input type="search" id="q" placeholder="words, e.g. hook punch" autofocus>
<select id="hero"><option value="">every hero and pack</option></select>
<select id="kind"><option value="">every kind</option></select>
<label><input type="checkbox" id="game"> only in the game</label> <span id="count"></span>
<small>"Kind" is a guess from the clip's name. Five stills, left to right in time.</small>
</header>
<div id="list"></div><button id="more">show more</button>
<script src="data.js"></script>
<script>
const $=id=>document.getElementById(id), STEP=200; let shown=STEP, hits=[];
let partial=false; const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const split=s=>(s.replace(/([a-z])([A-Z])/g,'$1 $2').replace(/([A-Za-z])(\\d)/g,'$1 $2').replace(/[^A-Za-z0-9]+/g,' ')+' '+s).toLowerCase();
for(const c of CLIPS) c.t=[['name',5],['hero',4],['kind',3],['words',2],['skeleton',1]].map(([f,p])=>[' '+split(c[f]),p]);
for(const [id,key] of [['hero','hero'],['kind','kind']]) for(const v of [...new Set(CLIPS.map(c=>c[key]))].sort()) $(id).add(new Option(v,v));
function search(){
  const terms=$('q').value.toLowerCase().match(/[a-z0-9_]+/g)||[];
  hits=[]; const some=[]; let most=1;    // no clip with all the words: show those with the most of them
  for(const c of CLIPS){
    if($('hero').value&&c.hero!==$('hero').value||$('kind').value&&c.kind!==$('kind').value||$('game').checked&&!c.in_game) continue;
    let points=0, found=0;
    for(const t of terms){
      let best=0; for(const [text,p] of c.t) if((SAME[t]||[t]).some(w=>new RegExp('[^a-z]'+w).test(text))) best=Math.max(best,p);
      if(best){found++; points+=best}
    }
    if(found===terms.length) hits.push([points,c]);
    else if(found>=most){ if(found>most){most=found; some.length=0} some.push([points,c]) }
  }
  partial=!hits.length&&terms.length>1; if(partial) hits=some;
  hits.sort((a,b)=>b[0]-a[0]||b[1].in_game-a[1].in_game); shown=STEP; draw();
}
function draw(){
  $('list').innerHTML=hits.slice(0,shown).map(([,c])=>{
    const pic=c.picture?`<img loading="lazy" src="img/${c.picture}">`
      :c.film?`<video muted preload="none" data-a="${c.film[1]}" data-b="${c.film[2]}" data-src="${encodeURI(c.film[0])}#t=${(c.film[1]+c.film[2])/2}"></video>`
      :esc(c.note||'no picture');
    return `<div class="row"><div class="pic">${pic}</div><div><b>${esc(c.name)}</b> <span class="tag">${c.in_game?'in the game':'not in the game'}</span>
<small>${esc(c.hero)} · ${c.length==null?'? ':c.length}s · ${c.kind} · ${esc(c.skeleton)}</small><small>${esc(c.file)}</small><small>${esc(c.words)} ${c.picture||c.film?esc(c.note):''}</small></div></div>`}).join('');
  $('count').textContent=(partial?'no clip has all the words, these have most: ':'')+`${hits.length} of ${CLIPS.length} clips`; $('more').hidden=hits.length<=shown;
  for(const v of $('list').querySelectorAll('video')){
    see.observe(v);
    v.onmouseenter=()=>{v.currentTime=+v.dataset.a;v.play()}; v.onmouseleave=()=>v.pause();
    v.ontimeupdate=()=>{if(!v.paused&&v.currentTime>=+v.dataset.b) v.currentTime=+v.dataset.a};
  }
}
const see=new IntersectionObserver(es=>{for(const e of es) if(e.isIntersecting&&!e.target.src){e.target.preload='metadata';e.target.src=e.target.dataset.src;see.unobserve(e.target)}});
for(const id of ['q','hero','kind','game']) $(id).addEventListener('input',search);
$('more').onclick=()=>{shown+=STEP;draw()};
search();
</script>
"""


def page(work):
    rows = load(os.path.join(work, "rows.json"))
    img = os.path.join(PAGE, "img")
    os.makedirs(img, exist_ok=True)
    have, missing = set(os.listdir(img)), 0
    for r in rows:
        if not r.get("picture"):
            continue
        src = os.path.join(work, "img", r["picture"])
        if os.path.isfile(src):
            if r["picture"] not in have:
                shutil.copyfile(src, os.path.join(img, r["picture"]))
                have.add(r["picture"])
        else:
            r["picture"], missing = None, missing + 1
            r["note"] = "no picture yet: run tools/anim/clip_index.sh"
    rows.sort(key=lambda r: (not r["in_game"], not r.get("picture"), r["hero"], r["name"]))
    with open(os.path.join(PAGE, "data.js"), "w", encoding="utf-8") as f:
        f.write("const CLIPS=%s;\nconst SAME=%s;\n" % (json.dumps(rows), json.dumps(find_clip.SAME)))
    with open(os.path.join(PAGE, "index.html"), "w", encoding="utf-8") as f:
        f.write(PAGE_HTML)
    counts = {}
    for r in rows:
        c = counts.setdefault(r["hero"], [0, 0, 0])
        c[0] += 1
        c[1] += r["in_game"]
        c[2] += bool(r.get("picture") or r.get("film"))
    for hero, (n, game, pics) in sorted(counts.items()):
        print("%-40s %4d clips, %4d in the game, %4d pictured" % (hero, n, game, pics))
    print("total %d clips, %d pictured, %d still to draw. Page: %s" % (len(rows), sum(c[2] for c in counts.values()), missing, os.path.join(PAGE, "index.html")))


if __name__ == "__main__":
    {"spec": spec, "build": build, "raw": raw, "page": page}[sys.argv[1]](sys.argv[2])
