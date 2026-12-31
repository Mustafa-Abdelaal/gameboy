"""Writes the source mesh and its colour picture as numpy files, for quick looks and measuring without Blender.
tools/blender/run_blender.sh pipeline/kurama/dump.py <out dir>"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as c

out = sys.argv[sys.argv.index("--") + 1]
o = c.load()
m = o.data
im = c.base_image(o)
W, H = im.size
px = np.array(im.pixels[:], np.float32).reshape(H, W, 4)
n = len(m.polygons)
tri = np.empty(n * 3, np.int32)
m.loops.foreach_get("vertex_index", tri)
uv = np.empty(len(m.loops) * 2, np.float32)
m.uv_layers.active.data.foreach_get("uv", uv)
print("MESH", len(m.vertices), n, W, H, uv.min(), uv.max())
np.savez(os.path.join(out, "mesh.npz"), v=c.points(o).astype(np.float32), f=tri.reshape(n, 3),
         uv=uv.reshape(n, 3, 2), tex=(px[:, :, :3] * 255).astype(np.uint8))
