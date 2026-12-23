"""Give the BVH's hips a rest height (OFFSET y = first frame's hips height), keeping the motion as it is.
ML Inbetweener's BVH has the hips' rest at the floor (OFFSET 0 0 0); tools/anim/import_clip.sh then lifts the
character by one hip height. Blender treats the root position channels as absolute, so they stay unchanged. usage: python fix_bvh_hips_rest.py in.bvh out.bvh"""
import sys
src, dst = sys.argv[1], sys.argv[2]
head, motion = open(src).read().split("MOTION", 1)
lines = motion.strip().splitlines()
frames = [[float(v) for v in l.split()] for l in lines[2:]]
h = frames[0][1]                                   # first frame's hips height (file units)
hl = head.splitlines()
for i, l in enumerate(hl):
    if l.strip().startswith("ROOT"):
        j = i + 2                                  # ROOT x / { / OFFSET
        assert hl[j].strip().startswith("OFFSET")
        x, y, z = (float(v) for v in hl[j].split()[1:4])
        hl[j] = hl[j][: len(hl[j]) - len(hl[j].lstrip())] + f"OFFSET {x:.5f} {y + h:.5f} {z:.5f}"
        break
out = "\n".join(hl) + "\nMOTION\n" + "\n".join(lines[:2]) + "\n" + "\n".join(" ".join(f"{v:.5f}" for v in f) for f in frames) + "\n"
open(dst, "w").write(out)
print("hips rest height set in OFFSET:", h)
