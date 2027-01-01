# tools/storm/blender.sh ../../pipeline/josuke/iris_read.py <4jsk01col0.xfbin> <4jsk01bod1.xfbin>
# Takes Josuke's own iris picture out of the download (pipeline/josuke/source/eye_iris.png) and prints where the game
# lays it on the eye (source/eye_uv.json: each triangle of the left eye disc in its first and second UV map). iris.py
# paints from these two files.
import json
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'storm'))
import common

colours, body = sys.argv[sys.argv.index('--') + 1:][:2]
imp, failed = common.load_addon()[0], []
common.read(imp, failed, colours, False)
common.read(imp, failed, body, False)
print('FAILED', failed)
img = next(i for i in bpy.data.images if '4jsk01_iris' in i.name)
img.filepath_raw = os.path.join(HERE, 'source', 'eye_iris.png')
img.file_format = 'PNG'
img.save()
print('PICTURE', img.name, tuple(img.size))
eye = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('4jsk01t0 eye_l') and 'lod' not in o.name)
first, second = eye.data.uv_layers[0], eye.data.uv_layers[1]
eye.data.calc_loop_triangles()
triangles = []
for t in eye.data.loop_triangles:
    corners = [[round(c, 5) for c in (*first.data[i].uv, *second.data[i].uv)] for i in t.loops]
    if min(c[3] for c in corners) >= 0:  # the other corners belong to the eye's hidden pieces, far off the picture
        triangles.append(corners)
with open(os.path.join(HERE, 'source', 'eye_uv.json'), 'w') as f:
    json.dump(triangles, f)
print('TRIANGLES', len(triangles))
