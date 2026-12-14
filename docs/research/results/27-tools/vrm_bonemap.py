#!/usr/bin/env python3
"""Scratch tool (research 27): read the humanoid bone map that a VRM file already carries and write it in the
format of tools/anim/match_bonemap.py ({"name", "checked", "source", "about", "map": {GodotProfileBone: fileBone}}).
A VRM (0.0 or 1.0) names its own hips, knees, fingers ..., so no guessing is needed.
    python3 -I vrm_bonemap.py model.vrm <id> [--out bonemap.json]
Standard library only. The file is untrusted data: it is only read, never run."""
import json, struct, sys

# VRM 0.0 thumb names are one step off from Godot's SkeletonProfileHumanoid (and VRM 1.0).
VRM0_THUMB = {"ThumbProximal": "ThumbMetacarpal", "ThumbIntermediate": "ThumbProximal", "ThumbDistal": "ThumbDistal"}

def read_json(path):
    b = open(path, "rb").read()
    if b[:4] != b"glTF":
        raise SystemExit("not a binary glTF/VRM file")
    n = struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20:20 + n])

def godot_name(vrm_name, v0):
    n = vrm_name[0].upper() + vrm_name[1:]
    if v0:
        for side in ("Left", "Right"):
            for a, g in VRM0_THUMB.items():
                if n == side + a:
                    return side + g
    return n

def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    if len(args) < 2:
        print(__doc__); return 2
    out = argv[argv.index("--out") + 1] if "--out" in argv else None
    g = read_json(args[0]); ext = g.get("extensions", {}); nodes = g["nodes"]
    m = {}
    if "VRMC_vrm" in ext:          # VRM 1.0: {"hips": {"node": 3}, ...}
        ver = "1.0"
        for k, v in ext["VRMC_vrm"]["humanoid"]["humanBones"].items():
            m[godot_name(k, False)] = nodes[v["node"]]["name"]
    elif "VRM" in ext:             # VRM 0.0: [{"bone": "hips", "node": 3}, ...]
        ver = "0.0"
        for e in ext["VRM"]["humanoid"]["humanBones"]:
            if e.get("node", -1) >= 0:
                m[godot_name(e["bone"], True)] = nodes[e["node"]]["name"]
    else:
        print("No VRM humanoid extension in this file."); return 3
    need = ["Hips", "Spine", "Head"] + [s + b for s in ("Left", "Right") for b in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]
    missing = [b for b in need if b not in m]
    data = {"name": args[1], "checked": not missing, "source": "vrm-humanoid:" + ver,
            "about": "Read from the VRM %s humanoid extension by vrm_bonemap.py (research 27)." % ver, "map": dict(sorted(m.items()))}
    txt = json.dumps(data, indent=1) + "\n"
    (open(out, "w").write(txt) if out else sys.stdout.write(txt))
    print("VRM %s: %d humanoid bones%s" % (ver, len(m), "" if not missing else ", MISSING " + ", ".join(missing)), file=sys.stderr)
    return 0 if not missing else 3

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
