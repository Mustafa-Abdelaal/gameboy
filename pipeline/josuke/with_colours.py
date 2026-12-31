# tools/storm/blender.sh ../../pipeline/josuke/with_colours.py <look.py|export.py> <colour.xfbin> [that script's args...]
# JoJo keeps a model's pictures in a second file (<code>col0.xfbin), where Storm has them in the body file. This loads
# the colour file first and then runs the unchanged tools/storm script.
import os
import runpy
import sys

import bpy

MOST = 2048

storm = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools', 'storm')
sys.path.insert(0, storm)
import common

i = sys.argv.index('--')
script, colours = sys.argv[i + 1:i + 3]
del sys.argv[i + 1:i + 3]
read = common.read


def read_with_colours(imp, failed, path, anim_only):
    if not anim_only:
        read(imp, failed, colours, False)
    read(imp, failed, path, anim_only)
    if not anim_only:
        for img in bpy.data.images:  # the colour pictures are 8192 wide: far more than a battle shows
            if img.size[0] > MOST:
                img.scale(MOST, img.size[1] * MOST // img.size[0])
                img.pack()
        for o in list(bpy.data.objects):  # the game's black outline shell: it hides him, and our toon look draws its own
            if o.type == 'MESH' and '[blackcloth]' in o.name:
                bpy.data.objects.remove(o)


common.read = read_with_colours
runpy.run_path(os.path.join(storm, script), run_name='__main__')
