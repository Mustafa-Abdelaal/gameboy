"""Step 1: pictures of the source model with a measuring grid (lines every 0.2 m).
tools/blender/run_blender.sh pipeline/kurama/look.py <out dir>"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as c

out = sys.argv[sys.argv.index("--") + 1]
o = c.load()
v = c.points(o)
print("SIZE", v.min(0), v.max(0))
cam = c.Camera((1400, 1400))
for name, deg, tilt in (("front", 0, 0), ("left", 90, 0), ("back", 180, 0), ("right", -90, 0), ("top", 0, 90)):
    c.save_sheet([[cam.shot((0, 0, 1.45), 3.6, deg, tilt, grid=0.0 if tilt else 0.2)]], os.path.join(out, name + ".png"))
cam2 = c.Camera((1200, 1200))
c.save_sheet([[cam2.shot((0, 0, 2.05), 1.4, 0, grid=0.1), cam2.shot((0, 0, 2.05), 1.4, 45, grid=0.1)]], os.path.join(out, "chest.png"))
