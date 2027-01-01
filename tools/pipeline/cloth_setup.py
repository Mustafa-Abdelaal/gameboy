#!/usr/bin/env python3
"""Give a character spring-bone cloth (skirt, ribbons, loose hair) from one small data file.

    python3 -I tools/pipeline/cloth_setup.py <id> [--bones FILE.json] [--no-skin]

Reads pipeline/<id>/cloth.json (see pipeline/saber/cloth.json: groups of chains found by the name of their
first bone, shared settings, body colliders) and the bone names of assets/characters/<id>/<id>.glb
(through tools/anim/list_bones.gd, or --bones with the BONES_JSON content already saved). Then:
  1. Writes content/presentation/<id>_cloth.tres (a SkirtPhysicsData; every number comes from cloth.json).
  2. Puts "exclude_prefixes" into pipeline/<id>/manifest.json as exclude_bones, so the clips stop keying
     those bones (baked physics pops live in the keys). Re-import the clips afterwards: it prints the command.
  3. Links the resource as skirt_physics in content/skins/<id>_default.tres (skipped with --no-skin or if set).
A group with its own "length" (metres, how far the cloth reaches past the last bone) and "direction" (the way it hangs
from that bone: from_parent, +x, -x, ...) may hold single loose bones too, like the panels of a sleeve.
"collide": false in a group: the body shapes do not push it. "shared" may also hold reference_rate, max_turn_speed, travel_share
and top_speed (what they do: game/content_types/skirt_physics_data.gd).
A chain is the first bone plus its children named with the next number (_00_ -> _01_ -> ...). Safe to re-run.
Stdlib only.
"""
import argparse
import json
import os
import re
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
NUM = re.compile(r"^(.*?)(\d{1,2})(_JNT)$")  # Skirt_01_JNT and HairB1_JNT alike; the width of the number is kept


def bone_data(cid, bones_file):
    if bones_file:
        data = json.load(open(bones_file))
    else:
        glb = "res://assets/characters/%s/%s.glb" % (cid, cid)
        out = subprocess.run([os.path.join(ROOT, "tools/godot.sh"), "headless", "--script", "res://tools/anim/list_bones.gd",
                              "--", "--file=" + glb], capture_output=True, text=True, cwd=ROOT).stdout
        line = next((l for l in out.splitlines() if l.startswith("BONES_JSON ")), None)
        if line is None:
            sys.exit("cloth_setup: could not read the bones of %s (is GODOT_BIN set?)" % glb)
        data = json.loads(line[len("BONES_JSON "):])
    return data["bones"]


def bones_of(cid, bones_file):
    return [b["name"] for b in bone_data(cid, bones_file)]


def follow(first, names, parents=None):
    """The numbered chain starting at `first`: _00_, _01_, ... as long as each next bone exists
    and (when `parents` is given) is a child of the bone before it. Siblings that merely have
    consecutive numbers are not a chain; the engine rejects an end bone outside the root's subtree."""
    chain = [first]
    if parents is not None and not NUM.match(first):
        # a model with its own names (`tools/pipeline.sh character`): no numbers to follow, so walk down the hierarchy
        # for as long as each bone has exactly one child
        kids = {}
        for child, par in parents.items():
            kids.setdefault(par, []).append(child)
        while len(kids.get(chain[-1], [])) == 1 and len(chain) < 12:
            chain.append(kids[chain[-1]][0])
        return chain
    while True:
        m = NUM.match(chain[-1])
        if not m:
            break
        nxt = "%s%0*d%s" % (m.group(1), len(m.group(2)), int(m.group(2)) + 1, m.group(3))
        if nxt not in names or (parents is not None and parents.get(nxt) != chain[-1]):
            break
        chain.append(nxt)
    return chain


def vec(v):
    return "Vector3(%s, %s, %s)" % tuple(("%g" % x) for x in v)


def write_tres(path, shared, chains, colliders):
    lines = ['[gd_resource type="Resource" script_class="SkirtPhysicsData" format=3]', "",
             '[ext_resource type="Script" path="res://game/content_types/skirt_physics_data.gd" id="s"]', "",
             "[resource]", 'script = ExtResource("s")']
    rows = []
    for c in chains:
        own = ('"direction": &"%s", ' % c["direction"] if c.get("direction") else "", '"length": %g, ' % c["length"] if c.get("length") else "")
        if c.get("collide") is False:
            own = ('"collide": false, ' + own[0], own[1])
        rows.append('{\n%s"drag": %g, "end": &"%s", "gravity": %g, %s"radius": %g, "root": &"%s", "stiffness": %g\n}'
                    % (own[0], c["drag"], c["end"], c["gravity"], own[1], c["radius"], c["root"], c["stiffness"]))
    lines.append("chains = Array[Dictionary]([%s])" % ", ".join(rows))
    lines.append("gravity_direction = " + vec(shared.get("gravity_direction", [0, -1, 0])))
    lines.append("end_bone_length = %g" % shared.get("end_bone_length", 0.0))
    lines.append('end_bone_direction = &"%s"' % shared.get("end_bone_direction", "from_parent"))
    lines.append('center = &"%s"' % shared.get("center", "character"))
    lines.append("wind = " + vec(shared.get("wind", [0, 0, 0])))
    lines.append("wind_sway_hz = %g" % shared.get("wind_sway_hz", 0.0))
    for key in ("reference_rate", "max_turn_speed", "travel_share", "top_speed"):  # only when cloth.json names them
        if key in shared:
            lines.append("%s = %g" % (key, shared[key]))
    rows = ['{\n"bone": &"%s", "height": %g, "offset": %s, "radius": %g\n}' % (c["bone"], c["height"], vec(c["offset"]), c["radius"])
            for c in colliders]
    lines.append("colliders = Array[Dictionary]([%s])" % ", ".join(rows))
    open(path, "w").write("\n".join(lines) + "\n")


def link_skin(skin_id, res_path):
    skin = os.path.join(ROOT, "content/skins/%s.tres" % skin_id)
    if not os.path.exists(skin):
        print("cloth_setup: no skin file %s; add skirt_physics = <the resource> by hand" % skin)
        return
    text = open(skin).read()
    if "skirt_physics" in text:
        print("cloth_setup: the skin already has skirt_physics, left alone")
        return
    text = re.sub(r'(\[ext_resource [^\n]*\n)(?!\[ext_resource)', lambda m: m.group(1) + '[ext_resource type="Resource" path="%s" id="cloth"]\n' % res_path, text, count=1)
    text = text.rstrip("\n") + '\nskirt_physics = ExtResource("cloth")\n'
    open(skin, "w").write(text)
    print("cloth_setup: linked skirt_physics in", os.path.relpath(skin, ROOT))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("id")
    ap.add_argument("--bones")
    ap.add_argument("--no-skin", action="store_true")
    ap.add_argument("--variant", help="another model of the same hero: reads cloth_<variant>.json (its 'skin' names the skin file), writes <id>_<variant>_cloth.tres")
    a = ap.parse_args()
    part = "_" + a.variant if a.variant else ""
    if a.variant and not a.bones:
        sys.exit("cloth_setup: --variant needs --bones, the hero's own model has other bones")
    cfg = json.load(open(os.path.join(ROOT, "pipeline", a.id, "cloth%s.json" % part)))
    bones = bone_data(a.id, a.bones)
    names = [b["name"] for b in bones]
    parents = {b["name"]: b.get("parent", "") for b in bones}
    nameset = set(names)
    chains, seen = [], set()
    for g in cfg["groups"]:
        rx = re.compile(g["roots"])
        found = 0
        for n in names:
            if not rx.match(n) or n in seen:
                continue
            chain = follow(n, nameset, parents)
            if len(chain) < 2 and not g.get("length"):
                print("cloth_setup: skipped %s (a chain needs two or more bones, or a 'length' in its group)" % n)
                continue
            seen.update(chain)
            chains.append({"root": chain[0], "end": chain[-1], "stiffness": g["stiffness"], "drag": g["drag"],
                           "gravity": g["gravity"], "radius": g["radius"], "bones": chain,
                           "length": g.get("length"), "direction": g.get("direction"), "collide": g.get("collide")})
            found += 1
        print("cloth_setup: group %s: %d chains" % (g["name"], found))
        if found == 0:
            sys.exit("cloth_setup: group %s matched nothing; check its 'roots' pattern" % g["name"])
    colliders = []
    # colliders sit on body bones, which the game knows by their humanoid names (the keys of the bone map)
    bonemap = os.path.join(ROOT, "pipeline", a.id, "bonemap.json")
    body = set(json.load(open(bonemap))["map"].keys()) if os.path.exists(bonemap) else set()
    if any(n.startswith("mixamorig") for n in nameset):  # a Mixamo skeleton gets its humanoid names when Godot imports it
        body |= {"Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"} | {
            side + part for side in ("Left", "Right")
            for part in ("Shoulder", "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")}
    for c in cfg["colliders"]:
        if c["bone"] in nameset or c["bone"] in body:
            colliders.append(c)
        else:
            print("cloth_setup: collider bone %s is not in the model, skipped" % c["bone"])
    res_rel = "content/presentation/%s%s_cloth.tres" % (a.id, part)
    write_tres(os.path.join(ROOT, res_rel), cfg.get("shared", {}), chains, colliders)
    print("cloth_setup: wrote %s (%d chains, %d colliders)" % (res_rel, len(chains), len(colliders)))
    mpath = os.path.join(ROOT, "pipeline", a.id, "manifest.json")
    m = json.load(open(mpath))
    # "exclude_prefixes" in cloth.json wins; without it, exactly the bones of the chains found are excluded
    # (their full names work as prefixes), so single loose bones that cannot be sprung stay keyed.
    exclude = cfg["exclude_prefixes"] if "exclude_prefixes" in cfg else [b for c in chains for b in c["bones"]]
    if not a.variant and m.get("exclude_bones") != exclude:
        m["exclude_bones"] = exclude
        json.dump(m, open(mpath, "w"), indent=2)
        open(mpath, "a").write("\n")
        print("cloth_setup: manifest exclude_bones updated. Re-import the clips so they stop keying those bones:")
        print("  tools/anim/port_pack.sh %s <the clip file or folder> --bonemap pipeline/%s/bonemap.json --fingers --fps 60 --no-clearance --exclude-bones %s"
              % (a.id, a.id, ",".join(exclude)))
        print("  (or each clip's 'redo' line in pipeline/%s/clips.json with --exclude-bones added)" % a.id)
    if not a.no_skin:
        link_skin(cfg.get("skin", a.id + "_default"), "res://" + res_rel)


if __name__ == "__main__":
    main()
