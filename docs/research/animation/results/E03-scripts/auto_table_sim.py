"""Simulate tools/anim/import_clip.gd _auto_table() on a BVH skeleton (names only)."""
import re, sys
SIDE = {"shoulder":"Shoulder","clavicle":"Shoulder","collar":"Shoulder","arm":"UpperArm","upperarm":"UpperArm",
 "forearm":"LowerArm","lowerarm":"LowerArm","hand":"Hand","upleg":"UpperLeg","upperleg":"UpperLeg","thigh":"UpperLeg",
 "leg":"LowerLeg","lowerleg":"LowerLeg","calf":"LowerLeg","foot":"Foot","toebase":"Toes","toes":"Toes","toe":"Toes"}
CORE = {"hips":"Hips","pelvis":"Hips","spine":"Spine","spine1":"Chest","spine2":"UpperChest","chest":"Chest",
 "upperchest":"UpperChest","neck":"Neck","head":"Head"}
def norm(n):
    if ":" in n: n = n.rsplit(":",1)[1]
    low = n.lower()
    if low.startswith("mixamorig"): low = low[9:]
    return re.sub(r"[^a-z0-9]","",low)
names = [l.split()[1] for l in open(sys.argv[1]) if l.strip().split()[:1] and l.split()[0] in ("ROOT","JOINT")]
t = {}
for n in names:
    k = norm(n); h = ""
    if k in CORE: h = CORE[k]
    else:
        for side in ("left","right"):
            if k.startswith(side):
                rest = k[len(side):]
                lab = "Left" if side=="left" else "Right"
                h = lab + SIDE[rest] if rest in SIDE else ""
                break
    if h and h not in t: t[h] = n
for k in sorted(t): print(f"{k:16s} <- {t[k]}")
