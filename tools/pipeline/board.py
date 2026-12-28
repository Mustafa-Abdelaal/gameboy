"""`tools/pipeline.sh board`: one record per character and enemy skin, saying how complete its battle moves are.

Reads only data files as text (never Godot, never the stale pipeline/<id>/status.json):
  content/skins/*.tres          which clip each moment plays (anim_* slots, move_anims), sounds, effects, cloth, weapon
  content/animation_map/*.tres  extra clip rules (a heavy hit, death by projectile ...)
  content/clip_marks/*.tres     hit marks per clip
  content/audio/audio.tres      sound keys that exist (with content/audio/sounds/<hero>.tres)
  pipeline/<id>/clips.json      the clips in the character's library and where each came from
Writes pipeline/board.json and prints a compact table. Standard library only.
"""
import glob
import json
import os
import re

# The moments shown in the table, in order. The first group are moves; the rest are reactions.
MOMENTS = ["idle", "basic", "light", "heavy", "ultimate", "hit", "hit_heavy", "stun", "ready", "death"]
HEAD = {"idle": "idle", "basic": "basic", "light": "light", "heavy": "heavy", "ultimate": "ult",
        "hit": "hit", "hit_heavy": "hit_h", "stun": "stun", "ready": "ready", "death": "death"}
MOVE_MOMENTS = ("basic", "light", "heavy", "ultimate")
# Moments with no slot in the game yet: the game can only play a clip that a move or a map rule names.
# A library clip whose name matches counts as "available" (and as used if a move already plays it).
SLOTLESS = {"hit_heavy": re.compile(r"Hit_H$"), "stun": re.compile(r"(Hit_Stun|State_Stun)"),
            "ready": re.compile(r"Ready")}
LETTER = {"own": "O", "borrowed": "B", "same": "S", "missing": "-", "unknown": "?"}


def read(path):
    try:
        return open(path, encoding="utf-8").read()
    except OSError:
        return ""


def res_path(p):
    return p.replace("res://", "") if p else ""


def tres_value(text, key):
    m = re.search(r"^%s = (.+)$" % re.escape(key), text, re.M)
    return m.group(1).strip() if m else None


def sname(v):
    """&"imported/X" or "x" -> imported/X"""
    if v is None:
        return ""
    m = re.match(r'^&?"(.*)"$', v)
    return m.group(1) if m else v


def ext_resources(text):
    return {m.group(2): m.group(1) for m in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"\]', text)}


def dict_block(text, key):
    """Lines of `key = { ... }` as a list of (key, rest) pairs, for the skin's one-entry-per-line dictionaries."""
    m = re.search(r"^%s = \{(.*?)^\}" % re.escape(key), text, re.M | re.S)
    if not m:
        return []
    return [(sname(a), b.strip().rstrip(",")) for a, b in re.findall(r'^(&?"[^"]+"):\s*(.+)$', m.group(1) + "\n", re.M)]


def names_in(s):
    return [sname(x) for x in re.findall(r'&?"[^"]+"', s)]


def load_audio_keys():
    paths = ["content/audio/audio.tres"] + sorted(glob.glob("content/audio/sounds/*.tres"))
    return {k for p in paths for k in re.findall(r'^key = &"([^"]+)"', read(p), re.M)}


def load_marks(char):
    out = {}
    for name in (char, "_stock"):
        for m in re.finditer(r'"([^"]+)"\s*:\s*PackedFloat32Array\(([^)]*)\)', read("content/clip_marks/%s.tres" % name)):
            out.setdefault(m.group(1), len([x for x in m.group(2).split(",") if x.strip()]))
    return out


def load_map_rules(char):
    """(slot, clip, min_tier) for each rule of content/animation_map/<char>.tres."""
    text = read("content/animation_map/%s.tres" % char)
    subs = {}
    for m in re.finditer(r'\[sub_resource type="Resource" id="([^"]+)"\](.*?)(?=\n\[|\Z)', text, re.S):
        subs[m.group(1)] = m.group(2)
    rules = []
    for sid, body in subs.items():
        slot, clip = tres_value(body, "slot"), tres_value(body, "clip")
        if not slot or not clip:
            continue
        tier = 0
        for c in re.findall(r'SubResource\("([^"]+)"\)', tres_value(body, "conditions") or ""):
            t = re.search(r"min_tier = (\d+)", subs.get(c, ""))
            tier = max(tier, int(t.group(1))) if t else tier
        rules.append((sname(slot), sname(clip), tier))
    return rules


def load_library(pid):
    """clip key ('imported/Ani_X') -> source description, from pipeline/<id>/clips.json; None when there is no such file."""
    path = "pipeline/%s/clips.json" % pid
    if not os.path.exists(path):
        return None
    try:
        data = json.load(open(path)).get("clips", {})
    except ValueError:
        return None
    return {"%s/%s" % (v.get("library", "imported"), k): v.get("source_file", "") for k, v in data.items()}


def origin(clip, source, own_id):
    """(kind, from_whom) for one clip: own, borrowed or unknown."""
    lib = clip.split("/")[0] if "/" in clip else ""
    if lib == "custom":
        return "own", ""  # authored for this character (author-animation skill)
    if lib == "stock":
        return "borrowed", "stock library"
    if source is None:
        return "unknown", ""
    m = re.search(r"port_pack/([^/]+)/", source)
    if m:
        who = m.group(1)
        return ("own", "") if who == own_id or who.startswith(own_id) else ("borrowed", who)
    if "animations/shared" in source:
        return "borrowed", "shared dances"
    if "animations/stock" in source:
        return "borrowed", "stock library"
    m = re.search(r"animations/([^/]+)/", source)
    if m:
        return "borrowed", m.group(1) + " pack"
    return "unknown", ""


def toon_info(tres_path):
    text = read(res_path(tres_path))
    kinds = [int(k) for k in re.findall(r"^kind = (\d)", text, re.M)]
    return {"present": True, "face_surface": 2 in kinds, "surfaces": len(kinds)}


# A skin's own entry in the second table drops the base's entry for that move in the first (SkinData.REPEAT_OF).
REPEAT_OF = {"repeat_timelines": "timelines", "repeat_move_anims": "move_anims"}


def skin_layers(path):
    """The skin's text, then its base's, then the base's base's: [(text, ext_resources)]. Stops at a circle."""
    out, seen = [], set()
    while path and path not in seen:
        seen.add(path)
        text = read(path)
        ext = ext_resources(text)
        out.append((text, ext))
        m = re.search(r'ExtResource\("([^"]+)"\)', tres_value(text, "base") or "")
        path = res_path(ext.get(m.group(1), "")) if m else ""
    return out


class Skin:
    """A skin read through its bases, joined the way SkinData.worn() does it: own values win, tables join per entry."""

    def __init__(self, path):
        self.layers = skin_layers(path)

    def _layers_for(self, key):
        """The layers `key` can come from, own first: none below the one that lists it in keep_own."""
        for text, ext in self.layers:
            yield text, ext
            if key in names_in(tres_value(text, "keep_own") or ""):
                return

    def value(self, key):
        return next((v for v in (tres_value(text, key) for text, _ in self._layers_for(key)) if v is not None), None)

    def ref(self, key):
        """The file that `key` points at, or an empty string."""
        for text, ext in self._layers_for(key):
            v = tres_value(text, key)
            if v is not None:
                m = re.search(r'ExtResource\("([^"]+)"\)', v)
                return res_path(ext.get(m.group(1), "")) if m else ""
        return ""

    def table(self, key):
        out = {}
        for text, _ in reversed(list(self._layers_for(key))):  # the oldest base first
            for k, _v in dict_block(text, REPEAT_OF.get(key, "")):
                out.pop(k, None)
            for k, v in dict_block(text, key):
                if v == "null":
                    out.pop(k, None)
                else:
                    out[k] = v
        return list(out.items())


def build_skin(path, audio_keys):
    skin = Skin(path)
    sid = sname(tres_value(skin.layers[0][0], "id")) or os.path.basename(path)[:-5]
    ref = skin.ref

    model = ref("model_scene")
    mdir = os.path.basename(os.path.dirname(model)) if model.startswith("assets/characters/") else ""
    char = mdir or re.sub(r"_(default|dawn|soot|shadow|supershadow|supersonic)$", "", sid)
    lib = load_library(char) if mdir else None
    rec = {"id": sid, "character": char, "model": model, "kind": "hero" if mdir else "enemy_or_other"}

    # --- which clip each moment plays ---
    slots = {k: sname(skin.value("anim_" + k)) for k in ("idle", "attack", "hit", "defeat", "ultimate")}
    moves = {}
    for mid, rest in skin.table("move_anims"):
        moves[mid] = names_in(rest)
    by_kind = {}
    for mid, clips in moves.items():
        by_kind[mid.rsplit("_", 1)[-1]] = (mid, clips)
    plays = {}  # moment -> (clip, how it was found)
    plays["idle"] = (slots["idle"], "anim_idle")
    for k in MOVE_MOMENTS:
        if k in by_kind and by_kind[k][1]:
            plays[k] = (by_kind[k][1][0], "move " + by_kind[k][0])
        else:
            fallback = slots["ultimate"] if k == "ultimate" else slots["attack"]
            plays[k] = (fallback, "anim_ultimate" if k == "ultimate" else "anim_attack")
    plays["hit"] = (slots["hit"], "anim_hit")
    plays["death"] = (slots["defeat"], "anim_defeat")
    rules = load_map_rules(char)
    for slot, clip, tier in rules:
        if slot == "hit" and tier >= 3:
            plays["hit_heavy"] = (clip, "animation_map hit rule")
        if slot == "death" and "death" not in plays:
            plays["death"] = (clip, "animation_map")
    # the skin's own moments table (SkinData.moments) names a clip per battle moment
    mom = {a: sname(b) for a, b in skin.table("moments")}
    for key, moment in (("heavy_hit", "hit_heavy"), ("stagger_start", "stun"), ("entrance", "ready"), ("ready", "ready")):
        if mom.get(key) and (moment != "ready" or "ready" not in plays or key == "ready"):
            plays[moment] = (mom[key], "moments." + key)
    # moves outside the four main ones (assist, signature, support, enemy moves) also use clips
    extra_moves = {mid: clips for mid, clips in moves.items() if mid.rsplit("_", 1)[-1] not in MOVE_MOMENTS}
    all_used = {c for c, _ in plays.values() if c} | set(v for v in mom.values() if v) | {c for cl in moves.values() for c in cl} | {r[1] for r in rules}

    # slotless moments: a move or rule already playing a matching clip, else missing (available clips noted)
    for moment, pat in SLOTLESS.items():
        if moment in plays:
            continue
        hit = next(((mid, c) for mid, cl in extra_moves.items() for c in cl if pat.search(c)), None)
        hit = hit or next(((mid, c) for mid, cl in moves.items() for c in cl if pat.search(c)), None)
        if hit:
            plays[moment] = (hit[1], "move " + hit[0])

    # --- status per moment ---
    first_user = {}
    moments = {}
    for m in MOMENTS:
        clip, how = plays.get(m, ("", ""))
        entry = {"clip": clip, "via": how}
        avail = []
        if m in SLOTLESS and lib:
            avail = sorted(c for c in lib if SLOTLESS[m].search(c))
        if not clip:
            entry["status"] = "missing"
            if avail:
                entry["note"] = "no slot plays it; library has " + ", ".join(avail)
            elif m in SLOTLESS:
                entry["note"] = "no slot, no clip"
        else:
            if lib is None and mdir == "" :
                kind, who = "unknown", ""
            else:
                kind, who = origin(clip, lib.get(clip) if lib is not None else None, char)
            if lib is not None and clip not in lib and not clip.startswith("custom/"):
                entry["note"] = "clip not in pipeline/%s/clips.json" % char
            other = first_user.get(clip)
            if other:
                entry["status"] = "same"
                entry["same_as"] = other
            else:
                first_user[clip] = m
                entry["status"] = kind
                if who:
                    entry["from"] = who
        moments[m] = entry
    rec["moments"] = moments
    users = {}  # clip -> every move (main or extra) that plays it
    for m in MOVE_MOMENTS:
        if plays[m][0]:
            users.setdefault(plays[m][0], []).append(m)
    for mid, cl in extra_moves.items():
        for c in cl[:1]:
            users.setdefault(c, []).append(mid.rsplit("_", 1)[-1])
    rec["shared_clips"] = {c: u for c, u in users.items() if len(u) > 1}

    # --- the rest of the clip use ---
    rec["other_moves"] = {mid: cl for mid, cl in extra_moves.items()}
    unused = sorted(c for c in (lib or {}) if c not in all_used)
    rec["library_clips"] = len(lib) if lib is not None else None
    rec["unused_clips"] = unused
    marks = load_marks(char)
    attack_clips = {plays[k][0] for k in MOVE_MOMENTS if plays[k][0]}
    rec["clips_without_hit_marks"] = sorted(c for c in attack_clips if c not in marks)

    # --- look, cloth, weapon, face, sounds, effects ---
    toon = ref("toon_preset")
    rec["toon"] = toon_info(toon) if toon else {"present": False}
    rec["face"] = bool(rec["toon"].get("face_surface"))
    rec["cloth"] = bool(ref("skirt_physics"))
    rec["weapon"] = bool(ref("weapon_scene") or ref("offhand_weapon_scene"))
    swing = {a: sname(b) for a, b in skin.table("move_swing_sounds")}
    hit_s = {a: sname(b) for a, b in skin.table("move_hit_sounds")}
    defeat = sname(skin.value("defeat_sound"))
    keys = set(swing.values()) | set(hit_s.values()) | ({defeat} if defeat else set())
    rec["sounds"] = {"present": bool(keys), "swing": len(swing), "hit": len(hit_s), "defeat": bool(defeat),
                     "unknown_keys": sorted(k for k in keys if k not in audio_keys)}
    styles = skin.table("move_effect_styles")
    rec["effects"] = {"present": bool(ref("effect_style") or styles), "default_style": bool(ref("effect_style")),
                      "move_styles": len(styles)}
    rec["problems"] = problems(rec, plays)
    return rec


def problems(rec, plays):
    out = []
    mo = rec["moments"]
    for m in MOMENTS:
        e = mo[m]
        if e.get("note", "").startswith("clip not in"):
            out.append("%s: %s" % (m, e["note"]))
    for c, u in rec["shared_clips"].items():
        out.append("%s shared by %s" % (c.split("/")[-1], ", ".join(u)))
    nomov = [m for m in MOVE_MOMENTS if mo[m]["status"] == "missing"]
    if nomov:
        out.append("no clip: " + ",".join(nomov))
    if rec["unused_clips"]:
        out.append("%d unused clip(s)" % len(rec["unused_clips"]))
    if rec["sounds"]["unknown_keys"]:
        out.append("sound keys not in content/audio/: " + ",".join(rec["sounds"]["unknown_keys"]))
    return out


def cell(e):
    s = LETTER[e["status"]]
    if e["status"] == "same":
        s += "=" + e["same_as"][:5]
    elif e["status"] == "borrowed":
        s += ":" + e.get("from", "?").split()[0][:6]
    return s


def flags(rec):
    f = lambda ok, ch: ch if ok else "."
    return f(rec["toon"]["present"], "T") + f(rec["cloth"], "C") + f(rec["weapon"], "W") + f(rec["face"], "F") \
        + f(rec["sounds"]["present"], "S") + f(rec["effects"]["present"], "E")


def print_table(recs):
    heads = ["skin"] + [HEAD[m] for m in MOMENTS] + ["TCWFSE", "unused", "problems"]
    rows = []
    for r in recs:
        rows.append([r["id"]] + [cell(r["moments"][m]) for m in MOMENTS] + [flags(r), str(len(r["unused_clips"])),
                    "; ".join(r["problems"][:3]) + (" ..." if len(r["problems"]) > 3 else "")])
    widths = [max(len(x[i]) for x in rows + [heads]) for i in range(len(heads) - 1)]
    for row in [heads] + rows:
        print("  ".join(c.ljust(w) for c, w in zip(row[:-1], widths)) + "  " + row[-1])
    print("\nO own clip, B borrowed (from whom), S same clip as another moment (which), - missing, ? clips not listed.")
    print("TCWFSE = toon look, cloth, weapon, face, sounds, effects (letter = present, . = absent).")
    print("hit_h / stun / ready come from the skin's moments table (heavy_hit, stagger_start, ready or entrance), else from a clip a move or map rule plays.")
    print("Full detail (unused clips by name, sources, marks): pipeline/board.json")


def cmd_board(args=None):
    audio_keys = load_audio_keys()
    recs = [build_skin(p, audio_keys) for p in sorted(glob.glob("content/skins/*.tres"))]
    os.makedirs("pipeline", exist_ok=True)
    with open("pipeline/board.json", "w") as f:
        json.dump({"moments": MOMENTS, "skins": recs}, f, indent=2)
        f.write("\n")
    print_table(recs)
    for r in recs:
        if r["id"] in ("mydei_default", "welt_default"):
            print("\n%s unused clips: %s" % (r["id"], ", ".join(r["unused_clips"]) or "none"))
