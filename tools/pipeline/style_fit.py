#!/usr/bin/env python3
"""Make an imported character fit the look of the Star Rail style heroes (docs/plans/style-fit.md).

    python3 tools/pipeline/style_fit.py <id> [--no-import]

Reads the untouched model pipeline/<id>/work/<id>_rigged.glb, writes <id>_styled.glb, new textures in
assets/characters/<id>/toon/, content/presentation/toon/<id>_toon.tres, sets it on the skin and puts the
styled model in assets/characters/<id>/. Strengths: tools/pipeline/style_defaults.json, overridden by the
"style" block of pipeline/<id>/manifest.json ("enabled": false puts the original back).
"""
import glob
import json
import os
import re
import shutil
import struct
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "pipeline"))
import toon_setup  # noqa: E402  (.import settings, the same as the Star Rail heroes)


def p(*parts):
    return os.path.join(ROOT, *parts)


def die(msg):
    sys.exit("style_fit: " + msg)


def glb_json(path):
    with open(path, "rb") as f:
        head = f.read(20)
        return json.loads(f.read(struct.unpack("<I", head[12:16])[0]))


def is_styled(path):
    return bool(glb_json(path).get("asset", {}).get("extras", {}).get("styled"))


def skip_reason(cid, manifest, explicit):
    """Why this hero is not restyled (a sentence), or None. `explicit` = the user asked for the style step by name."""
    own = manifest.get("style", {}).get("enabled")
    if own is False:
        return "turned off in the manifest (\"style\": {\"enabled\": false})"
    if own:
        return None
    if "hsr" in manifest or "hsr_export" in manifest.get("source", ""):
        return "a Star Rail hero, which has its own toon pictures (toon_setup.py)"
    if any("toon_preset =" in open(f).read() for f in skins_of(cid)):
        return "its skin already has a toon preset"
    if not explicit and os.path.exists(p("assets", "characters", cid, cid + ".glb")):
        return "already in the game unstyled; to restyle it run: tools/pipeline.sh style %s" % cid
    return None


def stale(cid):
    """True when the styled model must be made (again): missing, or older than what it is made from."""
    styled = p("pipeline", cid, "work", cid + "_styled.glb")
    if not os.path.exists(styled) or not os.path.exists(p("content", "presentation", "toon", cid + "_toon.tres")):
        return True
    made_from = [p("pipeline", cid, "work", cid + "_rigged.glb"), p("pipeline", cid, "manifest.json"),
                 p("tools", "pipeline", "style_defaults.json"), p("tools", "blender", "style_fit_blender.py")]
    return any(os.path.exists(f) and os.path.getmtime(f) > os.path.getmtime(styled) for f in made_from)


def remember(cid):
    """Write "style": {"enabled": true} in the manifest, so later runs know this hero is styled."""
    path = p("pipeline", cid, "manifest.json")
    with open(path) as f:
        m = json.load(f)
    if "enabled" not in m.get("style", {}):
        m.setdefault("style", {})["enabled"] = True
        with open(path, "w", newline="\n") as f:
            f.write(json.dumps(m, indent=2) + "\n")


def settings_for(cid):
    with open(p("tools", "pipeline", "style_defaults.json")) as f:
        s = {k: v["value"] for k, v in json.load(f).items()}
    with open(p("pipeline", cid, "manifest.json")) as f:
        own = json.load(f).get("style", {})
    unknown = set(own) - set(s) - {"enabled", "pieces", "extra_pieces", "piece_rim", "piece_cut"}
    if unknown:
        die("unknown keys in the manifest style block: %s" % ", ".join(sorted(unknown)))
    s.update(own)
    s.setdefault("enabled", True)
    return s


def vec(values):
    return ", ".join("%g" % v for v in values)


def write_preset(cid, result, s):
    ids = {}

    def tex(path):
        if path not in ids:
            ids[path] = "t%d" % len(ids)
        return 'ExtResource("%s")' % ids[path]

    subs, names = [], []
    for i, e in enumerate(result["surfaces"]):
        kind = e["kind"]
        lines = ['[sub_resource type="Resource" id="s%d"]' % i, 'script = ExtResource("s_surface")',
                 'mesh_name = %s' % json.dumps(e["mesh_name"]),
                 *(["surface_index = %d" % e["surface_index"]] if e.get("surface_index", -1) >= 0 else []),
                 "kind = %d" % (1 if kind == "hair" else 0),
                 "base = " + tex(e["base"]), "light_map = " + tex(e["light_map"]),
                 "ramp_warm = " + tex(e["ramp_warm"]), "ramp_cool = " + tex(e["ramp_cool"])]
        shine = {"metal": s["metal_shine"], "hair": s["hair_shine"]}.get(kind, 0.0)
        lines.append("spec_shininess = PackedFloat32Array(%s)" % vec([10] * 8))
        lines.append("spec_roughness = PackedFloat32Array(%s)"
                     % vec(e.get("spec_roughness", [0.3 if kind == "metal" else 0.02] * 8)))
        lines.append("spec_strength = PackedFloat32Array(%s)" % vec(e.get("spec_strength", [shine] * 8)))
        lines.append("rim_strength = %g" % e["rim"])
        if e.get("cut"):
            lines.append("alpha_cut = %g" % e["cut"])
        lines.append("outline_width = %g" % e["outline"])
        lines.append("outline_color = Color(%s, 1)" % vec(s["outline_colour"]))
        subs.append("\n".join(lines))
        names.append('SubResource("s%d")' % i)

    head = ['[gd_resource type="Resource" script_class="ToonPreset" format=3]', "",
            '[ext_resource type="Script" path="res://game/content_types/toon_preset.gd" id="s_preset"]',
            '[ext_resource type="Script" path="res://game/content_types/toon_surface.gd" id="s_surface"]']
    head += ['[ext_resource type="Texture2D" path="res://%s" id="%s"]' % (path, i) for path, i in ids.items()]
    body = ["[resource]", 'script = ExtResource("s_preset")', 'id = "%s_toon"' % cid, 'head_bone = &"Head"',
            "head_forward_axis = Vector3(0, 0, 1)", "head_right_axis = Vector3(-1, 0, 0)",
            "outline_enabled = true", "outline_width_px = %g" % s["outline_width_px"],
            "outline_z_push = %g" % s["outline_z_push_m"],
            "rim_width = %g" % s["rim_width"],
            'surfaces = Array[ExtResource("s_surface")]([%s])' % ", ".join(names)]
    out = p("content", "presentation", "toon", "%s_toon.tres" % cid)
    with open(out, "w", newline="\n") as f:
        f.write("\n".join(head) + "\n\n" + "\n\n".join(subs) + "\n\n" + "\n".join(body) + "\n")


def skins_of(cid):
    return [f for f in glob.glob(p("content", "skins", "*.tres"))
            if "res://assets/characters/%s/" % cid in open(f).read()]


def set_skin(cid, on):
    """Put the toon preset on (or take it off) every skin that uses the hero's model. A new hero has no skin yet:
    the pipeline's `wire` step calls this again when it writes one."""
    skins = skins_of(cid)
    preset = "res://content/presentation/toon/%s_toon.tres" % cid
    for path in skins:
        text = open(path).read()
        text = re.sub(r'\[ext_resource [^\n]*path="%s"[^\n]*\n' % re.escape(preset), "", text)
        text = re.sub(r'\ntoon_preset = ExtResource\("style_toon"\)', "", text)
        if on and "\nbase = " in text:
            continue  # it takes the preset from its base skin
        if on:
            if "toon_preset =" in text:
                die("%s already has another toon preset" % path)
            text = text.replace("\n\n[resource]", '\n[ext_resource type="Resource" path="%s" id="style_toon"]\n\n[resource]' % preset)
            text = text.rstrip("\n") + '\ntoon_preset = ExtResource("style_toon")\n'
        with open(path, "w", newline="\n") as f:
            f.write(text)
    if on and not skins:
        print("  no skin uses assets/characters/%s/ yet: the preset is added when the skin is written" % cid)


def add_hair_bones(cid):
    """A hero with pipeline/<id>/hair_bones.json gets his hair's bones again: the fresh model has none (docs/pipeline/hair-bones.md)."""
    if not os.path.exists(p("pipeline", cid, "hair_bones.json")):
        return
    if subprocess.run([p("tools", "blender", "run_blender.sh"), "tools/pipeline/hair_bones.py", cid], cwd=ROOT).returncode:
        die("the hair bones step failed for %s" % cid)
    with open(p("assets", "characters", cid, cid + ".glb"), "rb") as f:
        if b'"hair_bones"' not in f.read(4 << 20):  # Blender can end with 0 after a script error
            die("the hair bones step did not finish for %s" % cid)


def install(cid, source, run_import):
    os.makedirs(p("assets", "characters", cid), exist_ok=True)
    shutil.copyfile(source, p("assets", "characters", cid, cid + ".glb"))  # the .import file beside it stays
    add_hair_bones(cid)
    for f in glob.glob(p(".godot", "imported", cid + ".glb-*")):
        os.remove(f)
    if run_import:
        log = p("pipeline", cid, "work", "style_import.log")
        with open(log, "w") as f:
            code = subprocess.run([p("tools", "godot.sh"), "headless", "--import"], cwd=ROOT, stdout=f,
                                  stderr=subprocess.STDOUT).returncode
        if code:
            die("Godot import failed, see " + os.path.relpath(log, ROOT))


def main(argv):
    run_import = "--no-import" not in argv
    args = [a for a in argv if not a.startswith("--")]
    if len(args) != 1:
        sys.exit(__doc__)
    cid = args[0]
    s = settings_for(cid)
    work = p("pipeline", cid, "work")
    os.makedirs(work, exist_ok=True)
    original = os.path.join(work, cid + "_rigged.glb")
    asset = p("assets", "characters", cid, cid + ".glb")
    if not os.path.exists(original):
        if not os.path.exists(asset) or is_styled(asset):
            die("the untouched model %s is missing (restore the asset with git, then run again)" % os.path.relpath(original, ROOT))
        shutil.copyfile(asset, original)
    if is_styled(original):
        die("%s is already styled; it must be the untouched model" % os.path.relpath(original, ROOT))

    if not s["enabled"]:
        set_skin(cid, False)
        install(cid, original, run_import)
        print("style_fit: off for %s, original model put back" % cid)
        return

    s["id"] = cid
    settings = os.path.join(work, "style_settings.json")
    with open(settings, "w") as f:
        json.dump(s, f, indent=1)
    result_path = os.path.join(work, "style_result.json")
    if os.path.exists(result_path):
        os.remove(result_path)
    log = os.path.join(work, "style_blender.log")
    with open(log, "w") as f:
        subprocess.run([p("tools", "blender", "run_blender.sh"), "tools/blender/style_fit_blender.py",
                        os.path.relpath(settings, ROOT)], cwd=ROOT, stdout=f, stderr=subprocess.STDOUT)
    if not os.path.exists(result_path):
        print("".join(open(log, errors="replace").readlines()[-25:]))
        die("the Blender step failed, see " + os.path.relpath(log, ROOT))
    with open(result_path) as f:
        result = json.load(f)

    for path in result["textures"]["colour"]:
        if not os.path.exists(p(path) + ".import"):
            toon_setup.write_import(p(path), toon_setup.COLOR_PARAMS)
    for path in result["textures"]["data"]:
        if not os.path.exists(p(path) + ".import"):
            toon_setup.write_import(p(path), toon_setup.DATA_PARAMS)
    folder = p("assets", "characters", cid, "toon")  # drop pictures an earlier run made and this one did not
    keep = {os.path.basename(f) for f in result["textures"]["colour"] + result["textures"]["data"]}
    for f in os.listdir(folder):
        if f.removesuffix(".import") not in keep:
            os.remove(os.path.join(folder, f))
    write_preset(cid, result, s)
    set_skin(cid, True)
    install(cid, os.path.join(work, cid + "_styled.glb"), run_import)
    remember(cid)
    os.utime(os.path.join(work, cid + "_styled.glb"))  # newer than the manifest it just wrote
    for e in result["surfaces"]:
        number = e.get("surface_index", -1)
        print("  %-42s %s" % (e["mesh_name"] + (" (material %d)" % number if number >= 0 else ""), e["kind"]))
    for line in result.get("left_out", []):
        print("  note: left with its own look: " + line)
    print("style_fit: done, report in pipeline/%s/work/style_report.json" % cid)


if __name__ == "__main__":
    main(sys.argv[1:])
