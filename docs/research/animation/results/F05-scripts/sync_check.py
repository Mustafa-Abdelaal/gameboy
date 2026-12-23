"""F05 sync check: reads a party ultimate's timeline (content/presentation/timelines/<id>.tres), its effect
schedules, its sounds (content/audio/audio.tres) and the skin's clip settings, puts every cue on ONE clock
(seconds from the start of the move), and lists what can fall out of step and by how much.
Read-only. Run from the repo root: python3 -I sync_check.py welt_ultimate [saber_ultimate ...]
Needs ffprobe for sound lengths (skips them if missing)."""
import re, subprocess, sys, os

def sub_resources(text):
    out = {}
    for m in re.finditer(r'\[sub_resource type="Resource" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', text, re.S):
        out[m.group(1)] = m.group(2)
    return out

def field(body, key, cast=str, default=None):
    m = re.search(r"^%s = (.*)$" % key, body, re.M)
    if not m:
        return default
    v = m.group(1).strip()
    v = re.sub(r'^&?"(.*)"$', r"\1", v)
    try:
        return cast(v)
    except ValueError:
        return default

def timeline(path):
    text = open(path).read()
    subs = sub_resources(text)
    head = text[text.find("[resource]"):]
    tl = {k: field(head, k, int, 0) for k in ("fps", "contact_frame", "fallback_hit_gap_frames")}
    tl["rounds"] = field(head, "hits_in_rounds", str, "false") == "true"
    tl["cues"], tl["beats"] = [], []
    for sid, body in subs.items():
        if field(body, "kind") is not None and field(body, "start_frame") is None:
            tl["cues"].append({"id": sid, "kind": field(body, "kind"), "name": field(body, "name", str, ""),
                               "frame": field(body, "frame", int, 0), "scope": field(body, "scope", int, 1),
                               "tier": field(body, "tier", str, "")})
        elif field(body, "start_frame") is not None:
            tl["beats"].append((field(body, "name"), field(body, "start_frame", int), field(body, "end_frame", int)))
    return tl

def schedule(name):
    p = "content/presentation/fx_schedules/%s.tres" % name
    if not os.path.exists(p):
        return []
    subs = sub_resources(open(p).read())
    out = []
    for body in subs.values():
        s = field(body, "start", float)
        if s is not None:
            out.append((s, field(body, "seconds", float, 0.0)))
    return out

def audio_entries():
    text = open("content/audio/audio.tres").read()
    out = {}
    for body in sub_resources(text).values():
        k = field(body, "key")
        if k:
            layers = re.findall(r'&"([^"]+)"', (re.search(r"^layers = (.*)$", body, re.M) or [None, ""])[1])
            out[k] = {"path": field(body, "path", str, ""), "delay": field(body, "delay", float, 0.0), "layers": layers,
                      "bus": field(body, "bus", str, "")}
    return out

_len_cache = {}
def sound_length(res_path):
    if not res_path:
        return None
    p = res_path.replace("res://", "")
    if p in _len_cache:
        return _len_cache[p]
    try:
        r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p],
                           capture_output=True, text=True, timeout=20)
        v = float(r.stdout.strip())
    except Exception:
        v = None
    _len_cache[p] = v
    return v

def feedback_hitstop():
    t = open("content/presentation/feedback.tres").read()
    m = re.search(r"^ultimate_frames = (\d+)", t, re.M)
    return int(m.group(1)) / 30.0 if m else None

def skin_clip_settings(clip, hero):
    for f in [hero + "_default.tres"]:
        if not os.path.exists("content/skins/" + f):
            continue
        t = open("content/skins/" + f).read()
        if clip and ('&"%s"' % clip) in t:
            ends = re.search(r'clip_ends = \{(.*?)\}', t, re.S)
            cams = re.search(r'clip_cameras = \{(.*?)\}', t, re.S)
            end = None
            if ends:
                m = re.search(r'&"%s": ([\d.]+)' % re.escape(clip), ends.group(1))
                end = float(m.group(1)) if m else None
            has_cam = bool(cams and ('&"%s"' % clip) in cams.group(1))
            return f, end, has_cam
    return None, None, False

def check(tid, display_hz=60):
    tl = timeline("content/presentation/timelines/%s.tres" % tid)
    fps, contact = tl["fps"], tl["contact_frame"]
    sec = lambda frames: frames / fps
    total = max([e for _, _, e in tl["beats"]] + [contact])
    print("=" * 78)
    print("%s: %d fps, contact %d (%.2f s), move %.2f s, round gap %.2f s" % (
        tid, fps, contact, sec(contact), sec(total), sec(tl["fallback_hit_gap_frames"])))
    opening = sorted({c["frame"] for c in tl["cues"] if c["scope"] == 0})
    steps = max(len(opening) - 1, 0)
    print("  sheet clock: %d chained timer steps before the first blow; each can fire up to one display frame late"
          " -> up to %.0f ms late at %d Hz, %.0f ms at 30 Hz" % (steps, steps * 1000 / display_hz, display_hz, steps * 1000 / 30))
    audio = audio_entries()
    hitstop = feedback_hitstop()
    findings = []
    hero = tid.split("_")[0]
    clip_cues = sorted([c for c in tl["cues"] if c["kind"] == "clip" and c["scope"] == 0], key=lambda c: c["frame"])
    contacts = [sec(contact)] + ([sec(contact + tl["fallback_hit_gap_frames"])] if tl["rounds"] else [])
    for c in sorted(tl["cues"], key=lambda c: (c["scope"], c["frame"])):
        if c["scope"] == 0:
            at = sec(contact + c["frame"])
        else:
            at = None
        if c["kind"] == "sfx" and c["name"] and at is not None:
            e = audio.get(c["name"])
            if e is None:
                findings.append("sfx '%s' at %.2f s has no audio entry: silent" % (c["name"], at))
                continue
            parts = [(c["name"], e)] + [(l, audio.get(l)) for l in e["layers"]]
            for key, pe in parts:
                if pe is None:
                    continue
                length = sound_length(pe["path"])
                start = at + pe["delay"]
                if length is None:
                    continue
                end = start + length
                note = "sound '%s' %.2f s long, plays %.2f-%.2f s (sound clock)" % (key, length, start, end)
                if pe["delay"] > 0:
                    note += "; its %.2f s delay counts game time but the sound itself does not" % pe["delay"]
                if end > sec(total) + 0.05:
                    note += "; RUNS %.2f s PAST THE MOVE END (keeps playing after a skip)" % (end - sec(total))
                if length > 1.0:
                    note += "; long enough to drift from the picture in a short replay or a skip"
                findings.append(note)
        if c["kind"] == "fx_schedule" and at is not None:
            for s, d in schedule(c["name"]):
                for hit_at in contacts:
                    if abs(at + s - hit_at) <= 1.5 / fps:
                        findings.append("effect in schedule '%s' starts at %.2f s, the planned moment of a blow, but on its own clock:"
                                        " it lands early by however late the blow is" % (c["name"], at + s))
        if c["kind"] == "clip" and at is not None:
            f, end, cam = skin_clip_settings(c["name"], hero)
            clip_end = at + end if end else None
            later = [sec(contact + x["frame"]) for x in clip_cues if x["frame"] > c["frame"]]
            if later:  # the next clip cue replaces this clip
                clip_end = min(later + ([clip_end] if clip_end else []))
            crosses = clip_end is None or clip_end > contacts[0]
            if crosses and hitstop and any(x["kind"] == "hitstop" for x in tl["cues"]):
                findings.append("clip '%s' (from %.2f s%s) is playing at the blow: the %.0f ms hit-stop holds it while effects,"
                                " sound and camera moves go on" % (c["name"], at, ", cut at %.2f s" % clip_end if clip_end else "", hitstop * 1000))
            if cam:
                tp = "content/presentation/camera/tracks/%s.tres" % tid
                tend = None
                if os.path.exists(tp):
                    tt = open(tp).read()
                    tend = at + field(tt, "end_frame", int, 0) / field(tt, "fps", int, 60)
                when = "until %.2f s, %s the first blow" % (tend, "before" if tend < contacts[0] else "AFTER") if tend else ""
                findings.append("clip '%s' drives a recorded camera %s (the camera follows the clip's position, so a hit-stop"
                                " would hold it too)" % (c["name"], when))
    for f in findings:
        print("  - " + f)

if __name__ == "__main__":
    for t in sys.argv[1:] or ["welt_ultimate", "saber_ultimate", "archer_ultimate", "mydei_ultimate"]:
        check(t)
