#!/usr/bin/env python3
"""Write (or complete) the skin of a Star Rail hero: which clip plays at which battle moment.

    python3 -I tools/pipeline/write_hsr_skin.py <id> [--clips Ani_A,Ani_B,...] [--dry-run]

Reads pipeline/<id>/manifest.json (hsr.name, hsr.moves / hsr.moments overrides, borrowed_moments) and the clip names of the
imported library (--clips, or pipeline/<id>/work/lib_clips.json written by the one-command import's clips step).
The standard table (idle, basic, light, heavy, ... -> Ani_* clip) is in content/clip_marks/hsr_guess_limits.tres.
A moment whose standard clip does not exist in the library is left out and listed. The entrance and victory moments
(borrowed_moment_keys in the limits file) have no Star Rail clip: they borrow one, and the manifest's borrowed_moments says so.
Writes content/skins/<id>_default.tres. When that file exists it only FILLS what is missing (an absent field, a missing key
of moments / move_anims) and prints the differences it did not touch. Prints one JSON line "SKIN_RESULT {...}" at the end.
The wiring of the pure functions is tested in tools/pipeline/test_hsr.py. Standard library only.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tres_data  # noqa: E402

ROOT = tres_data.ROOT
LIB = "imported"
# the skin's own fields that take one clip, from the key of the standard table
ANIM_FIELDS = {"idle": "anim_idle", "basic": "anim_attack", "ultimate": "anim_ultimate", "hit": "anim_hit", "defeat": "anim_defeat"}
MOVE_KEYS = ("basic", "light", "heavy", "ultimate", "assist", "signature", "support")
MOMENT_KEYS = ("entrance", "ready", "light_hit", "heavy_hit", "stagger_start", "stagger_loop", "stagger_recover", "revive", "victory")


def plan(table, overrides_moves, overrides_moments, clips, borrowed_keys, fallbacks=None):
    """Work out what the skin should say. table: standard key -> clip name (no 'Ani_' needed to match: full names).
    Returns {"anims": {field: clip}, "moments": {key: clip}, "moves": {key: clip}, "missing": [(key, clip)], "borrowed": {key: clip}}."""
    have = set(clips)
    out = {"anims": {}, "moments": {}, "moves": {}, "missing": [], "borrowed": {}}
    merged = dict(table)
    merged.update(overrides_moves or {})
    merged.update(overrides_moments or {})
    for key, clip in merged.items():
        clip = str(clip)
        clip = clip if clip.startswith("Ani_") else "Ani_" + clip
        if clip not in have and key not in (overrides_moves or {}) and key not in (overrides_moments or {}):
            # some heroes have the move only under another name (an ultimate split in parts, no light hit)
            other = ["Ani_" + str(c) for c in (fallbacks or {}).get(key, []) if "Ani_" + str(c) in have]
            clip = other[0] if other else clip
        if clip not in have:
            out["missing"].append((key, clip))
            continue
        if key in ANIM_FIELDS:
            out["anims"][ANIM_FIELDS[key]] = clip
        if key in MOVE_KEYS:
            out["moves"][key] = clip
        if key in MOMENT_KEYS:
            out["moments"][key] = clip
            if key in borrowed_keys:
                out["borrowed"][key] = clip
    return out


def borrowed_text(key, clip):
    return "%s (no Star Rail %s clip exported)" % (clip, key)


# ---------------------------------------------------------------- reading an existing skin

def ext_resources(text):
    """{id: (type, path)} of a .tres file."""
    return {m.group(3): (m.group(1), m.group(2)) for m in re.finditer(r'\[ext_resource type="([^"]+)" path="([^"]+)" id="([^"]+)"\]', text)}


def read_dict_block(text, name):
    """The lines of `name = {` ... `}` as {key: raw value text}, or None when the field is absent."""
    m = re.search(r"^%s = \{\n(.*?)\n?\}" % re.escape(name), text, re.S | re.M)
    if not m:
        m2 = re.search(r"^%s = \{\}" % re.escape(name), text, re.M)
        return {} if m2 else None
    out = {}
    for line in m.group(1).splitlines():
        line = line.strip().rstrip(",")
        if not line:
            continue
        k, _, v = line.partition(":")
        out[k.strip().lstrip("&").strip('"')] = v.strip()
    return out


def clip_of_raw(raw):
    """'&"imported/Ani_X"' or '[&"imported/Ani_X"]' -> 'Ani_X' (the first clip)."""
    m = re.search(r'"(?:%s/)?([^"/]+)"' % LIB, raw)
    return m.group(1) if m else raw


def dict_text(name, entries):
    return "%s = {\n%s\n}" % (name, ",\n".join(entries))


def fill_existing(text, want, ref_paths, wanted_ids):
    """Fill an existing skin file. want = plan(); ref_paths = {"skirt_physics": "res://...", "toon_preset": ..., "portrait": ...}.
    Returns (new text, filled [str], differences [str])."""
    filled, diffs = [], []
    ids = ext_resources(text)
    ref_by_path = {p: i for i, (_t, p) in ids.items()}

    def add_ext(typ, path, want_id):
        nonlocal text
        if path in ref_by_path:
            return ref_by_path[path]
        line = '[ext_resource type="%s" path="%s" id="%s"]' % (typ, path, want_id)
        last = list(re.finditer(r"^\[ext_resource .*\]$", text, re.M))
        pos = last[-1].end() if last else text.index("\n") + 1
        text = text[:pos] + "\n" + line + text[pos:]
        ref_by_path[path] = want_id
        ids[want_id] = (typ, path)
        return want_id

    def append_line(line):
        nonlocal text
        text = text.rstrip("\n") + "\n" + line + "\n"

    for field, clip in want["anims"].items():
        m = re.search(r"^%s = (.*)$" % field, text, re.M)
        val = '&"%s/%s"' % (LIB, clip)
        if not m or m.group(1).strip() in ('&""', '""', ""):
            if m:
                text = text[:m.start()] + "%s = %s" % (field, val) + text[m.end():]
            else:
                append_line("%s = %s" % (field, val))
            filled.append("%s = %s" % (field, clip))
        elif clip_of_raw(m.group(1)) != clip:
            diffs.append("%s: skin has %s, the table says %s" % (field, clip_of_raw(m.group(1)), clip))
    for name, entries in (("moments", want["moments"]), ("move_anims", want["moves"])):
        block = read_dict_block(text, name)
        wanted = {}
        for k, clip in entries.items():
            wanted[k if name == "moments" else k] = clip
        have_lines = []
        if block is not None:
            have_lines = [(k, v) for k, v in block.items()]
        have = dict(have_lines)
        new = []
        for k, clip in wanted.items():
            key = k
            if name == "move_anims":
                key = None
                for hk in have:
                    if hk.endswith("_" + k):
                        key = hk
                        break
                if key is None:
                    key = want["move_prefix"] + "_" + k
            if key in have:
                if clip_of_raw(have[key]) != clip:
                    diffs.append("%s.%s: skin has %s, the table says %s" % (name, key, clip_of_raw(have[key]), clip))
            else:
                raw = '&"%s/%s"' % (LIB, clip)
                new.append((key, "[%s]" % raw if name == "move_anims" else raw))
        if new:
            existing_lines = ["&\"%s\": %s" % (k, v) for k, v in have.items()]
            block_text = dict_text(name, existing_lines + ['&"%s": %s' % (k, v) for k, v in new])
            pat = re.compile(r"^%s = \{.*?\}" % name, re.S | re.M)
            if block is None:
                append_line(block_text)
            else:
                text = pat.sub(lambda _m: block_text, text, count=1)
            filled.extend("%s.%s = %s" % (name, k, clip_of_raw(v)) for k, v in new)
    for field, path in ref_paths.items():
        if not path:
            continue
        typ = {"skirt_physics": "Resource", "toon_preset": "Resource", "portrait": "Texture2D"}[field]
        m = re.search(r"^%s = (.*)$" % field, text, re.M)
        if m and m.group(1).strip() not in ("null", ""):
            mm = re.search(r'ExtResource\("([^"]+)"\)', m.group(1))
            have_path = ids.get(mm.group(1), ("", ""))[1] if mm else ""
            if have_path != path:
                diffs.append("%s: skin has %s, would be %s" % (field, have_path or m.group(1), path))
            continue
        rid = add_ext(typ, path, wanted_ids[field])
        if m:
            text = text[:m.start()] + '%s = ExtResource("%s")' % (field, rid) + text[m.end():]
        else:
            append_line('%s = ExtResource("%s")' % (field, rid))
        filled.append("%s = %s" % (field, path))
    return text, filled, diffs


def render_new(cid, display_name, want, ref_paths, wanted_ids):
    """The text of a new skin."""
    model = "res://assets/characters/%s/%s_model.tscn" % (cid, cid)
    lines = ['[gd_resource type="Resource" script_class="SkinData" format=3]', "",
             '[ext_resource type="Script" path="res://game/content_types/skin_data.gd" id="script"]',
             '[ext_resource type="PackedScene" path="%s" id="m"]' % model]
    typ = {"skirt_physics": "Resource", "toon_preset": "Resource", "portrait": "Texture2D"}
    order = ("toon_preset", "skirt_physics", "portrait")
    for f in order:
        if ref_paths.get(f):
            lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ[f], ref_paths[f], wanted_ids[f]))
    lines += ["", "[resource]", 'script = ExtResource("script")', 'id = &"%s_default"' % cid]
    if ref_paths.get("portrait"):
        lines.append('portrait = ExtResource("%s")' % wanted_ids["portrait"])
    lines += ['display_name = "%s (Default)"' % display_name, 'model_scene = ExtResource("m")', "tint_model = false"]
    if ref_paths.get("toon_preset"):
        lines.append('toon_preset = ExtResource("%s")' % wanted_ids["toon_preset"])
    for field in ("anim_idle", "anim_attack", "anim_ultimate", "anim_hit", "anim_defeat"):
        if field in want["anims"]:
            lines.append('%s = &"%s/%s"' % (field, LIB, want["anims"][field]))
    lines.append(dict_text("moments", ['&"%s": &"%s/%s"' % (k, LIB, want["moments"][k]) for k in MOMENT_KEYS if k in want["moments"]]) if want["moments"] else "moments = {}")
    prefix = want["move_prefix"]
    lines.append(dict_text("move_anims", ['&"%s_%s": [&"%s/%s"]' % (prefix, k, LIB, want["moves"][k]) for k in MOVE_KEYS if k in want["moves"]]) if want["moves"] else "move_anims = {}")
    if ref_paths.get("skirt_physics"):
        lines.append('skirt_physics = ExtResource("%s")' % wanted_ids["skirt_physics"])
    return "\n".join(lines) + "\n"


def main(argv):
    if not argv or argv[0].startswith("-"):
        print(__doc__)
        return 2
    cid, clips, dry = argv[0], None, False
    i = 1
    while i < len(argv):
        if argv[i] == "--clips" and i + 1 < len(argv):
            clips = argv[i + 1].split(",")
            i += 1
        elif argv[i] == "--dry-run":
            dry = True
        i += 1
    mpath = os.path.join(ROOT, "pipeline", cid, "manifest.json")
    m = json.load(open(mpath))
    if clips is None:
        cj = os.path.join(ROOT, "pipeline", cid, "work", "lib_clips.json")
        clips = [c["clip"] for c in json.load(open(cj))] if os.path.exists(cj) else []
    if not clips:
        print("write_hsr_skin: no clip names (pass --clips or run the clips step first)")
        return 2
    lim = tres_data.load_limits()
    hsr = m.get("hsr", {})
    want = plan(lim["standard_moments"], hsr.get("moves"), hsr.get("moments"), clips, lim["borrowed_moment_keys"], lim.get("moment_fallbacks"))
    want["move_prefix"] = cid
    name = hsr.get("name") or cid
    portrait = "res://assets/icons/hsr/heroes/%s.png" % name
    refs = {"skirt_physics": "res://content/presentation/%s_cloth.tres" % cid,
            "toon_preset": "res://content/presentation/toon/%s_toon.tres" % cid, "portrait": portrait}
    refs = {k: v for k, v in refs.items() if os.path.exists(os.path.join(ROOT, v[len("res://"):]))}
    wanted_ids = {"skirt_physics": "cloth", "toon_preset": "toon", "portrait": "portrait_tex"}
    skin_path = os.path.join(ROOT, "content", "skins", "%s_default.tres" % cid)
    result = {"skin": os.path.relpath(skin_path, ROOT), "created": False, "filled": [], "differences": [], "missing": want["missing"],
              "borrowed": {k: borrowed_text(k, c) for k, c in want["borrowed"].items()},
              "unused": sorted(set(clips) - set(want["anims"].values()) - set(want["moments"].values()) - set(want["moves"].values())),
              "no_cloth": "skirt_physics" not in refs, "no_toon": "toon_preset" not in refs, "no_portrait": "portrait" not in refs}
    if os.path.exists(skin_path):
        text, result["filled"], result["differences"] = fill_existing(open(skin_path).read(), want, refs, wanted_ids)
        if result["filled"] and not dry:
            open(skin_path, "w").write(text)
    else:
        result["created"] = True
        if not dry:
            os.makedirs(os.path.dirname(skin_path), exist_ok=True)
            open(skin_path, "w").write(render_new(cid, m.get("display_name") or cid.title(), want, refs, wanted_ids))
    print("SKIN_RESULT " + json.dumps(result))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
