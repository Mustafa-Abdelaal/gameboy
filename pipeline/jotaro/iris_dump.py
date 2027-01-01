# tools/storm/blender.sh ../../pipeline/jotaro/iris_dump.py <3jtr01bod1.xfbin> <out.png>
# Saves the iris picture of the Part 3 body, which export.py leaves out (an eye keeps only one picture).
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools', 'storm'))
import common

path, out = sys.argv[sys.argv.index('--') + 1:][:2]
imp, failed = common.load_addon()
bpy.ops.wm.read_homefile(use_empty=True)
common.read(imp, failed, path, False)
print('IMAGES', [(i.name, tuple(i.size)) for i in bpy.data.images])
iris = next(i for i in bpy.data.images if '_iris' in i.name)
iris.filepath_raw = out
iris.file_format = 'PNG'
iris.save()
print('SAVED', out)
