#!/usr/bin/env python3
"""A hero's spoken lines, from a plain list to the game. Usage (usually through voice.sh, how-to: .claude/skills/voice-lines/SKILL.md):
  voice.py <hero> lines                       check pipeline/<hero>/voice/lines.md and show how far every line is
  voice.py <hero> say   [--model qwen|chatterbox|f5] [--only <file> ...] [--takes 8] [--first 1]     speak takes (graphics card)
  voice.py <hero> check [--only <file> ...] [--top 4]     measure the new takes, show the best of every line, pick one
  voice.py <hero> pick  <file> <take>         choose another take by hand (the name `check` prints)
  voice.py <hero> mouth                       cut, level and save the picked takes in assets/audio/<hero>/voice/, write the mouth timings
  voice.py <hero> wire  [--dry-run]           write the sounds, subtitles, skin fields and the face's mouth into the hero's files in content/
  voice.py <hero> film  <film.avi> <out.png> [--at 300,306] [--crop 0.3,0.1,0.7,0.9]      pictures out of a film of tools/move_video.sh
Takes, models and environments live outside the repo in $VOICE_HOME."""
import argparse
import json
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.join(REPO, "tools", "voice")
HOME = os.environ.get("VOICE_HOME", os.path.expanduser("~/.cache/gameboy-study-scratch/voice"))
LANES = {"V": 2, "R": 2, "K": 6, "L": 6, "H": 1}
SKIN_FIELDS = ("hurt_sound", "hurt_heavy_sound", "defeat_sound")
STEP, SMOOTH, QUIET = 1 / 30, 0.035, 26     # of the mouth timings: a number per frame of film, seconds of smoothing, dB under the vowels that count as closed
NEED_MB = 5000


def stop(text):
    sys.exit("PROBLEM: " + text)


def read_lines(path):
    """The rows of lines.md -> {"V": {...}, "R": {...}, "K": {...}, "L": {...}} and a list of faults."""
    out, faults = {k: {} for k in LANES}, []
    for n, row in enumerate(open(path, encoding="utf-8"), 1):
        cells = [c.strip() for c in row.rstrip("\n").split("|")]
        if cells[0] not in LANES or len(cells) < 2:
            continue
        lane, name, rest = cells[0], cells[1], cells[2:]
        if len(rest) != LANES[lane] - 1:
            faults.append("line %d: a %s row has %d cells after the letter, this one has %d" % (n, lane, LANES[lane], len(rest) + 1))
        elif name in out[lane]:
            faults.append("line %d: %s stands there twice" % (n, name))
        else:
            out[lane][name] = rest
    v = out["V"]
    if v.get("language", ["English"])[0] not in ("English", "Japanese"):
        faults.append("V | language is English or Japanese")
    for k in ("speaker", "skin", "real", "colour", "loud"):
        if k not in v:
            faults.append("no row V | %s" % k)
    for k, (where, vol, chance, prio, again) in out["K"].items():
        if not (where in SKIN_FIELDS or where == "ultimate" or re.fullmatch(r"form \w+", where)):
            faults.append("%s: where must be `form <Name>`, `ultimate` or one of %s" % (k, ", ".join(SKIN_FIELDS)))
        for x in (vol, chance, prio, again):
            if not re.fullmatch(r"-?\d+(\.\d+)?", x):
                faults.append("%s: '%s' is not a number" % (k, x))
    for f, (key, mood, text, secs, say) in out["L"].items():
        if not re.fullmatch(r"[a-z0-9_]+", f):
            faults.append("%s: file names are small letters, digits and _" % f)
        if key not in out["K"]:
            faults.append("%s: no K row for %s" % (f, key))
        if mood not in out["R"]:
            faults.append("%s: no R row for the mood %s" % (f, mood))
        if not re.fullmatch(r"[\d.]+-[\d.]+", secs):
            faults.append("%s: seconds look like 0.3-0.8" % f)
        if not text or not say:
            faults.append("%s: words or what to say is empty" % f)
    for k in out["K"]:
        if not any(l[0] == k for l in out["L"].values()):
            faults.append("%s: no L row speaks it" % k)
    return out, faults


class Hero:
    def __init__(self, hero):
        self.id = hero
        self.list = os.path.join(REPO, "pipeline", hero, "voice", "lines.md")
        if not os.path.exists(self.list):
            stop("%s is not there; copy pipeline/alice/voice/lines.md and change its rows" % self.list)
        self.rows, self.faults = read_lines(self.list)
        self.takes = os.path.join(HOME, "takes", hero)
        self.real = os.path.join(HOME, self.rows["V"].get("real", [""])[0])
        self.out = os.path.join(REPO, "assets", "audio", hero, "voice")
        self.res = "res://assets/audio/%s/voice/" % hero

    def v(self, key):
        return self.rows["V"][key][0]

    def store(self, name, data=None):
        path = os.path.join(self.takes, name)
        if data is None:
            return json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
        os.makedirs(self.takes, exist_ok=True)
        json.dump(data, open(path + ".new", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
        os.replace(path + ".new", path)

    def files(self, only):
        for f in only or []:
            if f not in self.rows["L"]:
                stop("no L row is called %s" % f)
        return {f: r for f, r in self.rows["L"].items() if not only or f in only}


def free_mb():
    return int(re.search(r"MemAvailable:\s+(\d+)", open("/proc/meminfo").read()).group(1)) // 1024


def tool(env, script, *args, **kw):
    py = os.path.join(HOME, "envs", env, "bin", "python")
    if not os.path.exists(py):
        stop("%s is not installed: tools/voice/setup.sh %s %s" % (env, HOME, env))
    e = dict(os.environ, VOICE_MODELS=os.path.join(HOME, "models"), HF_HOME=os.path.join(HOME, "models", "hf"), TORCH_HOME=os.path.join(HOME, "models", "torch"), HF_HUB_DISABLE_TELEMETRY="1")
    return subprocess.run([py, "-I", os.path.join(HERE, script), *args], env=e, **kw)


def real_clip(h, n):
    wav = os.path.join(h.real, "%s_audio.wav" % n)
    if not os.path.exists(wav):
        stop("there is no real clip %s" % wav)
    return wav, json.load(open(wav[:-9] + "metadata.json", encoding="utf-8"))["transcription"]


def real_piece(way, text):
    """`real:60733` or `real:60733[Ehehe]` or `real:60733[1.4-1.9s]` -> (clip, words or seconds to cut out)"""
    m = re.fullmatch(r"real:(\w+)(?:\[(.+)\])?", way.strip())
    if not m:
        stop("'%s' should look like real:60733 or real:60733[Ehehe]" % way)
    return m[1], m[2] or text


def plan_takes(h, model, only, takes, first=1):
    """The jobs of say.py: every way of saying a line, over the mood's clips, the liveliest settings mixed."""
    jobs, language = [], h.rows["V"].get("language", ["English"])[0]
    for f, (_key, mood, text, _secs, say) in h.files(only).items():
        clips = h.rows["R"][mood][0].split()
        ways = [w.strip() for w in say.split(" / ")]
        for w in [w for w in ways if w.startswith("real:") and " + " not in w]:
            clip, want = real_piece(w, text)
            wav, words = real_clip(h, clip)
            jobs.append(dict(file=wav, take="%s.real_%s" % (f, clip), text=words, want=want, group=f, model="real", language=language))
        ways = [w for w in ways if not w.startswith("real:") or " + " in w]
        for n in range(first - 1, takes if ways else 0):
            way, clip = ways[n % len(ways)], clips[(n // len(ways)) % len(clips)]
            wav, words = real_clip(h, clip)
            name = "%s.%s_%d" % (f, model, n + 1)
            job = dict(file=os.path.join(h.takes, name + ".wav"), take=name, line=text, ref=wav, ref_text=words, ref_clip=clip,
                       seed=100 + n, lively=(0.5, 0.7, 0.9)[n % 3], group=f, model=model, language=language)
            if " + " in way:
                laugh, way = way.split(" + ")
                laugh = real_piece(laugh, "")
                job["before"] = dict(file=real_clip(h, laugh[0])[0], want=laugh[1])
            want = re.search(r"\[(.+?)\]", way)
            job["text"] = re.sub(r"[\[\]]", "", way)
            if want:
                job["want"] = want.group(1)
            jobs.append(job)
    return jobs


def score(row, secs):
    """One number to sort takes. A take with wrong words, a wrong length or clipping is out (below 0)."""
    lo, hi = (float(x) for x in secs.split("-"))
    s = row["like_pct"] / 100 + 0.25 * (row.get("mos", 3) - 3) + 0.3 * row.get("sure", 0)
    if not row["words_ok"]:
        s -= 10
    if row["seconds"] < lo or row["seconds"] - row.get("pauses", 0) > hi:      # `mouth` shortens the pauses of a take that is a bit long
        s -= 3
    if row.get("clipped", 0) > 3:
        s -= 1
    return round(s, 3)


def show(rows):
    print("  %-26s %6s %5s %5s %5s %5s %5s %5s %6s  %s" % ("take", "score", "like", "pct", "nat", "sec", "pitch", "range", "noise", "heard"))
    for r in rows:
        print("  %-26s %6.2f %5.2f %5d %5.1f %5.2f %5d %5.1f %6.0f  %s" % (r["take"], r["score"], r["like"], r["like_pct"], r.get("mos", 0), r["seconds"], r.get("f0", 0), r.get("f0_range", 0), r.get("noise_db", 0), r["heard"][:44]))


def do_lines(h, _a):
    picks, report = h.store("picks.json"), h.store("report.json")
    for f, (key, mood, text, secs, _say) in h.rows["L"].items():
        n = sum(1 for r in report.values() if r["group"] == f)
        done = os.path.exists(os.path.join(h.out, f + ".wav"))
        print("%-20s %-22s %-34s %-24s %s" % (f, key, h.rows["K"].get(key, ["?"])[0], text, "in the game's folder" if done else "picked" if f in picks else "%d takes measured" % n if n else "nothing yet"))
    print("OK %d lines" % len(h.rows["L"]))


def do_say(h, a):
    if free_mb() < NEED_MB:
        stop("only %d MB of memory free, a voice model wants %d; try again later" % (free_mb(), NEED_MB))
    jobs = [j for j in plan_takes(h, a.model, a.only, a.takes, a.first) if j["model"] != "real"]
    every, report = {j["take"]: j for j in h.store("jobs_%s.json" % a.model) or []}, h.store("report.json")
    for j in jobs:
        was = every.get(j["take"], j)
        if (was["text"], was["ref"]) != (j["text"], j["ref"]) and os.path.exists(j["file"]):
            os.remove(j["file"])        # the list changed: this take says something else now
        every[j["take"]] = j
        if not os.path.exists(j["file"]):
            report.pop(j["take"], None)
    h.store("report.json", report)
    h.store("jobs_%s.json" % a.model, list(every.values()))
    r = tool(a.model, "say.py", "--model", a.model, "--jobs", os.path.join(h.takes, "jobs_%s.json" % a.model))
    sys.exit(r.returncode)


def asked(job):
    return " + ".join([job.get("before", {}).get("want", ""), job["text"], job.get("want", "")])


def do_check(h, a):
    report, jobs = h.store("report.json"), []
    for m in ("chatterbox", "qwen", "f5"):
        jobs += [j for j in (h.store("jobs_%s.json" % m) or []) if os.path.exists(j["file"])]
    jobs += [j for j in plan_takes(h, "none", None, 0)]
    known = h.files(a.only)
    jobs = [j for j in jobs if j["group"] in known]
    new = [j for j in jobs if j["take"] not in report or report[j["take"]].get("asked") != asked(j)]
    if new:
        if free_mb() < NEED_MB:
            stop("only %d MB of memory free, measuring wants %d; try again later" % (free_mb(), NEED_MB))
        h.store("new.json", [dict(j, asked=asked(j)) for j in new])
        if tool("measure", "judge.py", "--real", h.real, "--jobs", os.path.join(h.takes, "new.json"), "--out", os.path.join(h.takes, "new_report.json")).returncode:
            stop("measuring failed, see above")
        for r in json.load(open(os.path.join(h.takes, "new_report.json"), encoding="utf-8")):
            report[r["take"]] = r
        h.store("report.json", report)
    picks, weak = h.store("picks.json"), []
    for f, (_key, _mood, text, secs, _say) in known.items():
        rows = sorted((dict(r, score=score(r, secs)) for r in report.values() if r["group"] == f), key=lambda r: -r["score"])
        print("\n%s  \"%s\"  %s s  (%d takes, %d with the right words)" % (f, text, secs, len(rows), sum(r["words_ok"] for r in rows)))
        show(rows[:a.top])
        if picks.get(f, {}).get("by") == "hand":
            print("  picked by hand: %s" % picks[f]["take"])
        elif rows and rows[0]["score"] > 0:
            picks[f] = {"take": rows[0]["take"], "by": "score"}
        else:
            picks.pop(f, None)
            weak.append(f)
    h.store("picks.json", picks)
    print("\n" + ("NO GOOD TAKE for: %s. More takes, another model, or a longer sentence with [the words] in it." % ", ".join(weak) if weak else "PICKED one for every line"))


def do_pick(h, a):
    if len(a.more) != 2:
        stop("pick <file> <take>")
    f, take = a.more
    h.files([f])
    if take not in h.store("report.json"):
        stop("no measured take is called %s" % take)
    h.store("picks.json", dict(h.store("picks.json"), **{f: {"take": take, "by": "hand"}}))
    print("PICKED %s for %s" % (take, f))


def do_mouth(h, _a):
    picks, report, plan = h.store("picks.json"), h.store("report.json"), []
    for f in h.rows["L"]:
        if f in picks:
            plan.append({"from": report[picks[f]["take"]]["file"], "to": os.path.join(h.out, f + ".wav"), "loud": float(h.v("loud")), "longest": float(h.rows["L"][f][3].split("-")[1])})
        elif not os.path.exists(os.path.join(h.out, f + ".wav")):
            stop("%s has no picked take yet: say, then check" % f)
    h.store("finish.json", plan)
    if tool("measure", "sound.py", "finish", "--plan", os.path.join(h.takes, "finish.json")).returncode:
        stop("cutting failed, see above")
    files = [os.path.join(h.out, f + ".wav") for f in h.rows["L"]]
    r = tool("measure", "sound.py", "mouth", "--step", str(STEP), "--smooth", str(SMOOTH), "--quiet", str(QUIET), "--files", *files, stdout=subprocess.PIPE, text=True)
    if r.returncode:
        stop("the mouth timings failed, see above")
    path = mouth_path(h.id)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    kept = {f: c for f, c in mouth_rows(h.id).items() if os.path.exists(os.path.join(h.out, f + ".wav"))}     # files lines.md doesn't speak
    open(path, "w", encoding="utf-8", newline="\n").write(mouth_tres(h, {**kept, **json.loads(r.stdout)}))
    print("WROTE %s (%d lines). New sounds need `tools/godot.sh import` before the game sees them." % (os.path.relpath(path, REPO), len(files)))


def mouth_path(hero):
    return os.path.join(REPO, "content", "audio", "mouth", hero + ".tres")


def mouth_rows(hero):
    """The lists a hero's mouth timings hold now."""
    if not os.path.exists(mouth_path(hero)):
        return {}
    rows = re.findall(r'^"([^"]+)": PackedFloat32Array\(([^)]*)\)', open(mouth_path(hero), encoding="utf-8").read(), re.M)
    return {f: [float(v) for v in c.split(",") if v.strip()] for f, c in rows}


def mouth_tres(h, curves):
    rows = ",\n".join('"%s": PackedFloat32Array(%s)' % (f, ", ".join("%g" % v for v in c)) for f, c in curves.items())
    return ('[gd_resource type="Resource" script_class="MouthTimings" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/mouth_timings.gd" id="1"]\n\n'
            '; Written by tools/voice/voice.sh %s mouth. Don\'t edit by hand.\n\n[resource]\nscript = ExtResource("1")\nid = &"%s"\nfolder = "%s"\nstep = %.6f\nlines = Dictionary[String, PackedFloat32Array]({\n%s\n})\n'
            % (h.id, h.id, h.res, STEP, rows))


# ---- wire: small edits in the .tres files of content/, each of them safe to repeat ----

# The hero's own file of each list: kind -> (path, class, class script, entry script, array).
LISTS = {"sounds": ("content/audio/sounds/%s.tres", "AudioMap", "audio_map.gd", "audio_entry.gd", "sounds"),
         "subtitles": ("content/audio/subtitles/%s.tres", "SubtitleMap", "subtitle_map.gd", "subtitle_entry.gd", "entries")}
FACE_FILE = "content/presentation/faces/%s.tres"


def empty_list(kind, hero):
    """A hero's file with nothing in it yet."""
    _path, cls, script, entry, array = LISTS[kind]
    return ('[gd_resource type="Resource" script_class="%s" format=3]\n\n[ext_resource type="Script" path="res://game/content_types/%s" id="1_map"]\n'
            '[ext_resource type="Script" path="res://game/content_types/%s" id="2_ent"]\n\n[resource]\nscript = ExtResource("1_map")\nid = &"%s"\n%s = Array[ExtResource("2_ent")]([])\n'
            % (cls, script, entry, hero, array))

def put_block(text, sub_id, body, list_name):
    """Add or replace one [sub_resource] and make sure the list of the [resource] holds it."""
    block = '[sub_resource type="Resource" id="%s"]\n%s\n' % (sub_id, body.strip("\n"))
    old = re.search(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n(?=\n\[|\Z)' % re.escape(sub_id), text, re.S)
    if old:
        extra = re.search(r"^metadata/.*", old.group(0), re.M | re.S)     # set by hand in the file, not from lines.md
        text = text[:old.start()] + block + (extra.group(0) if extra else "") + text[old.end():]
    else:
        at = text.index("\n[resource]\n")
        text = text[:at] + "\n" + block + text[at:]
    m = re.search(r"^%s = .*\]\)$" % list_name, text, re.M)
    if not m:
        stop("no list %s found" % list_name)
    if 'SubResource("%s")' % sub_id not in m.group(0):
        comma = "" if m.group(0).endswith("([])") else ", "
        text = text[:m.end() - 2] + comma + 'SubResource("%s")' % sub_id + text[m.end() - 2:]
    return text


def drop_blocks(text, prefix, keep):
    """Sounds of this hero that are no longer in lines.md."""
    for sub_id in re.findall(r'\[sub_resource type="Resource" id="(%s\w+)"\]' % re.escape(prefix), text):
        if sub_id not in keep:
            text = re.sub(r'\[sub_resource type="Resource" id="%s"\]\n.*?\n\n(?=\[)' % re.escape(sub_id), "", text, flags=re.S)
            for gone in (', SubResource("%s")' % sub_id, 'SubResource("%s"), ' % sub_id, 'SubResource("%s")' % sub_id):     # later, first, only one
                text = text.replace(gone, "")
    return text


def num(x):
    return "%.6g" % float(x) if "." in "%.6g" % float(x) else "%.1f" % float(x)


def wire_sounds(h, text, files):
    keep = []
    for key, (where, vol, chance, prio, again) in h.rows["K"].items():
        mine = [h.res + f + ".wav" for f, l in files.items() if l[0] == key]
        body = ['script = ExtResource("2_ent")', 'key = &"%s"' % key, 'path = "%s"' % mine[0], "volume_db = %s" % num(vol)]
        if mine[1:]:
            body.append("variants = Array[String]([%s])" % ", ".join('"%s"' % m for m in mine[1:]))
        if where == "defeat_sound":
            body.append('layers = Array[StringName]([&"hero_defeat", &"layer_hero_defeat"])')
        body += ["chance = %s" % num(chance), "priority = %d" % int(float(prio)), "cooldown = %s" % num(again), 'bus = &"Voice"', "pitch_random = 0.0"]
        keep.append("vo_" + key)
        text = put_block(text, "vo_" + key, "\n".join(body), "sounds")
    return drop_blocks(text, "vo_%s_" % h.id, keep + ["vo_" + k for k in h.rows["H"]])


def wire_subtitles(h, text, files):
    keep = []
    for key in h.rows["K"]:
        lines = ",\n".join('"%s": "%s"' % (f, l[2]) for f, l in files.items() if l[0] == key)
        keep.append("vo_" + key)
        text = put_block(text, "vo_" + key, 'script = ExtResource("2_ent")\nkey = &"%s"\nspeaker = "%s"\ncolor = Color(%s, 1)\nlines = {\n%s\n}' % (key, h.v("speaker"), h.v("colour"), lines), "entries")
    return drop_blocks(text, "vo_%s_" % h.id, keep + ["vo_" + k for k in h.rows["H"]])


def wire_skin(h, text):
    for field in SKIN_FIELDS:
        key = next((k for k, r in h.rows["K"].items() if r[0] == field), None)
        if key is None:
            continue
        row = '%s = &"%s"' % (field, key)
        text = re.sub(r"^%s = .*$" % field, row, text, flags=re.M) if re.search(r"^%s = " % field, text, re.M) else text.rstrip("\n") + "\n" + row + "\n"
    return text


def wire_face(h, text):
    """Give the hero's face its mouth, if it has none. The amounts in it are yours to tune; this never overwrites them."""
    m = re.search(r'\[sub_resource type="Resource" id="[^"]*"\]\nscript = ExtResource\("[^"]*"\)\nskin_id = &"%s"\n.*?(?=\n\[)' % re.escape(h.v("skin")), text, re.S)
    if not m:
        print("NOTE: %s has no face set in %s, so no mouth" % (h.v("skin"), FACE_FILE % h.id))
        return text
    if "\nmouth = " in m.group(0):
        return text
    lib = re.search(r'^library = ExtResource\("([^"]+)"\)', m.group(0), re.M)
    path = lib and re.search(r'^\[ext_resource [^\]]*path="res://([^"]+)" id="%s"\]' % lib.group(1), text, re.M)
    full = path and os.path.join(REPO, path.group(1))
    if full and os.path.exists(full) and b"Mouth_A01" not in open(full, "rb").read():
        print("NOTE: %s's face has no mouth shape (posed by bones), so no mouth" % h.v("skin"))
        return text
    ext = ""
    if "face_mouth.gd" not in text:
        ext += '[ext_resource type="Script" path="res://game/content_types/face_mouth.gd" id="mouth"]\n'
    ext += '[ext_resource type="Resource" path="res://content/audio/mouth/%s.tres" id="mouth_%s"]\n' % (h.id, h.id)
    sub = ('[sub_resource type="Resource" id="Mouth_%s"]\nscript = ExtResource("mouth")\nopen_shapes = Dictionary[StringName, float]({\n&"Mouth_A01": 0.7\n})\n'
           'mouth_prefix = "Mouth_"\nkeep_expression = 0.3\nclose_seconds = 0.08\ntimings = ExtResource("mouth_%s")\n\n') % (h.id, h.id)
    block = m.group(0).rstrip("\n") + '\nmouth = SubResource("Mouth_%s")\n' % h.id
    text = text[:m.start()] + sub + block + text[m.end():]
    last = [x.end() for x in re.finditer(r"^\[ext_resource .*\]\n", text, re.M)][-1]
    return text[:last] + ext + text[last:]


def do_wire(h, a):
    files = h.rows["L"]
    for f in files:
        if not os.path.exists(os.path.join(h.out, f + ".wav")):
            stop("%s.wav is not in %s yet: run `mouth` first" % (f, os.path.relpath(h.out, REPO)))
    changed = 0
    sounds, subtitles, face = LISTS["sounds"][0] % h.id, LISTS["subtitles"][0] % h.id, FACE_FILE % h.id
    for path, fix, fresh in ((sounds, lambda t: wire_sounds(h, t, files), empty_list("sounds", h.id)), (subtitles, lambda t: wire_subtitles(h, t, files), empty_list("subtitles", h.id)),
                             ("content/skins/%s.tres" % h.v("skin"), lambda t: wire_skin(h, t), None), (face, lambda t: wire_face(h, t), None)):
        full = os.path.join(REPO, path)
        if not os.path.exists(full) and path == face:
            print("NOTE: %s has no face set yet (%s), so no mouth" % (h.v("skin"), face))
            continue
        old = open(full, encoding="utf-8", newline="").read() if os.path.exists(full) or fresh is None else ""
        new = fix(old.replace("\r\n", "\n") or fresh)
        if "\r\n" in old:
            new = new.replace("\n", "\r\n")
        if new != old:
            changed += 1
            print("%s %s" % ("WOULD CHANGE" if a.dry_run else "CHANGED", path))
            if not a.dry_run:
                os.makedirs(os.path.dirname(full), exist_ok=True)
                open(full, "w", encoding="utf-8", newline="").write(new)
    for key, (where, *_rest) in h.rows["K"].items():
        if where in SKIN_FIELDS:
            continue
        form = where[5:] + ".form.md" if where.startswith("form ") else None
        folder = os.path.join(REPO, "pipeline", h.id, "forms")
        hits = [n for n in (sorted(os.listdir(folder)) if os.path.isdir(folder) else []) if (form is None or n == form) and re.search(r"^N \|[^|]*\| *%s *\|" % re.escape(key), open(os.path.join(folder, n), encoding="utf-8").read(), re.M)]
        print("%-24s %s" % (key, "N row in " + ", ".join(hits) if hits else "NO N ROW YET: add `N | <frame> | %s | <words>` to %s, then wire that move again" % (key, form or "the ultimate's form")))
    print("WIRED" if changed and not a.dry_run else "NOTHING TO CHANGE" if not changed else "DRY RUN")


def main():
    if sys.argv[2:3] == ["film"]:
        sys.exit(tool("measure", "mouth_film.py", *sys.argv[3:]).returncode)
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("hero")
    p.add_argument("what", choices=["lines", "say", "check", "pick", "mouth", "wire"])
    p.add_argument("more", nargs="*")
    p.add_argument("--model", default="qwen", choices=["qwen", "chatterbox", "f5"])
    p.add_argument("--only", nargs="*")
    p.add_argument("--takes", type=int, default=8)
    p.add_argument("--first", type=int, default=1, help="number of the first take; 9 keeps takes 1 to 8 as they are")
    p.add_argument("--top", type=int, default=4)
    p.add_argument("--dry-run", action="store_true")
    a = p.parse_args()
    h = Hero(a.hero)
    if h.faults:
        stop("lines.md:\n  " + "\n  ".join(h.faults))
    globals()["do_" + a.what](h, a)


if __name__ == "__main__":
    main()
