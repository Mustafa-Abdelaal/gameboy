#!/usr/bin/env python3
"""Guess the cloth setup of a Star Rail hero: write pipeline/<id>/cloth.json if it is missing.

    python3 -I tools/pipeline/cloth_propose.py <id> [--force] [--bones FILE.json] [--height M]

Finds the numbered bone chains (name_01_JNT -> name_02_JNT -> ...) of two or more bones whose first bone is named like one
of the families in content/clip_marks/hsr_guess_limits.tres (skirt, belt, pendant, ribbon, hair, cloak/cape), and writes
the same file format as pipeline/archer/cloth.json: one group per family listing the chains' first bones, the family's numbers
(Archer's, radius scaled by the hero's height over cloth_reference_height_m) and the body colliders (also scaled).
Single loose bones and chains outside the families stay keyed (collars sit on the neck, a lone lock cannot be sprung).
No chains: no file is written and the exit code is 4 (the one-command import then says "no cloth").
tools/pipeline/cloth_setup.py <id> --no-skin turns the file into the cloth resource and the manifest's exclude_bones.
Every number comes from the limits file; this script holds none. Standard library only (bone names come from Godot through cloth_setup.py).
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tres_data  # noqa: E402

ROOT = tres_data.ROOT
NUM = re.compile(r"^(.*?)(\d{1,2})(_JNT)$")  # Skirt_01_JNT and HairB1_JNT alike; the width of the number is kept


def find_chains(names, min_bones):
    """Every numbered chain with at least min_bones bones, as lists of bone names, in the order of `names`."""
    nameset = set(names)
    chains = []
    for n in names:
        m = NUM.match(n)
        if not m:
            continue
        prev = "%s%0*d%s" % (m.group(1), len(m.group(2)), int(m.group(2)) - 1, m.group(3))
        if prev in nameset:
            continue  # not the first bone of its chain
        chain = [n]
        while True:
            mm = NUM.match(chain[-1])
            nxt = "%s%0*d%s" % (mm.group(1), len(mm.group(2)), int(mm.group(2)) + 1, mm.group(3))
            if nxt not in nameset:
                break
            chain.append(nxt)
        if len(chain) >= min_bones:
            chains.append(chain)
    return chains


def family_of(bone, families):
    for fam in families:
        if re.search(fam["pattern"], bone, re.I):
            return fam
    return None


def num(x):
    return float("%.3g" % x)


def propose(names, height_m, lim):
    """The cloth.json content for these bone names, or None when no chain is in a family."""
    chains = find_chains(names, lim["cloth_min_chain_bones"])
    by_family = {}
    for ch in chains:
        fam = family_of(ch[0], lim["cloth_families"])
        if fam is not None:
            by_family.setdefault(fam["name"], []).append(ch[0])
    if not by_family:
        return None
    scale = height_m / lim["cloth_reference_height_m"]
    groups = []
    for fam in lim["cloth_families"]:  # the limits file's order
        roots = by_family.get(fam["name"])
        if not roots:
            continue
        groups.append({"name": fam["name"], "roots": "^(%s)$" % "|".join(re.escape(r) for r in roots),
                       "stiffness": fam["stiffness"], "drag": fam["drag"], "gravity": fam["gravity"], "radius": num(fam["radius"] * scale)})
    colliders = [{"bone": c["bone"], "radius": num(c["radius"] * scale), "height": num(c["height"] * scale),
                  "offset": [num(v * scale) for v in c["offset"]]} for c in lim["cloth_colliders"]]
    return {"about": "Proposed by tools/pipeline/cloth_propose.py from content/clip_marks/hsr_guess_limits.tres (chains of the families %s, "
                     "numbers scaled by height %.2f m over %.2f m). Read by tools/pipeline/cloth_setup.py. Edit by hand freely: an existing file is never rewritten."
                     % (", ".join(g["name"] for g in groups), height_m, lim["cloth_reference_height_m"]),
            "shared": {"gravity_direction": [0, -1, 0], "end_bone_length": lim["cloth_end_bone_length"], "end_bone_direction": "from_parent", "center": "character"},
            "groups": groups, "colliders": colliders}


def main(argv):
    force, bones_file, height, cid = False, None, None, None
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--force":
            force = True
        elif a in ("--bones", "--height") and i + 1 < len(argv):
            if a == "--bones":
                bones_file = argv[i + 1]
            else:
                height = float(argv[i + 1])
            i += 1
        elif cid is None and not a.startswith("-"):
            cid = a
        else:
            print(__doc__)
            return 2
        i += 1
    if cid is None:
        print(__doc__)
        return 2
    path = os.path.join(ROOT, "pipeline", cid, "cloth.json")
    if os.path.exists(path) and not force:
        print("cloth_propose: %s exists, left alone" % os.path.relpath(path, ROOT))
        return 0
    import cloth_setup  # noqa: E402
    from glb_compare import glb_height  # noqa: E402
    names = cloth_setup.bones_of(cid, bones_file)
    if height is None:
        height = glb_height(os.path.join(ROOT, "pipeline", cid, "work", cid + "_rigged.glb"))
    cfg = propose(names, height, tres_data.load_limits())
    if cfg is None:
        print("cloth_propose: no skirt, belt, pendant, ribbon, hair or cloak chain of two or more bones in the %d bones: no cloth" % len(names))
        return 4
    with open(path, "w") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")
    print("cloth_propose: wrote %s: %s" % (os.path.relpath(path, ROOT), ", ".join("%s %d" % (g["name"], g["roots"].count("|") + 1) for g in cfg["groups"])))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
