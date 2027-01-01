# tools/storm/blender.sh ../../pipeline/jolyne/with_colours.py <look.py|export.py> <colour.xfbin> [that script's args...]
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
        mend_thread()
        drop_outlines()
        # this pack also brings the rigs of effect pieces, which sort before the body's: export.py takes the first rig
        for o in bpy.data.objects:
            if o.type == 'ARMATURE' and '_eff' in o.name:
                o.name = 'zz ' + o.name


def mend_thread():
    # Stone Free's thread-skin material comes in with the add-on's magenta "missing" picture first; the colour file
    # holds its real one (t_6stf01_ito2_d).
    thread = next((i for i in bpy.data.images if '_ito' in i.name and '_d_' in i.name and 'stf' in i.name), None)
    for mat in bpy.data.materials:
        node = next((n for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.image), None) if mat.node_tree else None
        if node and node.image.name.startswith('error') and thread:
            print('THREAD', mat.name, thread.name)
            node.image = thread


def drop_outlines():
    # The game's black outline shells hide the model, and our toon look draws its own. They are the pieces painted pure
    # black. Emptied, not removed: the clip files fail to load without the object.
    pixels = {}
    for o in list(bpy.data.objects):
        if o.type != 'MESH' or not o.data.materials or not o.data.uv_layers:
            continue
        nodes = o.data.materials[0].node_tree.nodes
        img = next((n.image for n in nodes if n.type == 'TEX_IMAGE' and n.image), None)
        if not img:
            continue
        if img.name not in pixels:
            pixels[img.name] = img.pixels[:]
        w, h = img.size
        brightest = 0.0
        for d in o.data.uv_layers.active.data:
            i = (int(d.uv.y % 1.0 * h) % h * w + int(d.uv.x % 1.0 * w) % w) * 4
            brightest += max(pixels[img.name][i:i + 3])
        if brightest < 0.02 * len(o.data.uv_layers.active.data):
            print('OUTLINE', o.name)
            o.data.clear_geometry()


common.read = read_with_colours
done = runpy.run_path(os.path.join(storm, script), run_name='__main__')

# After an export: at which frame (30 a second) each clip's hand reaches furthest forward. That is where a punch lands,
# which the timelines need ("clip heavy hit 14").
if script == 'export.py':
    arm, pose = done['arm'], done['pose']
    for name in done['plan']['clips']:
        act = next(a for a in bpy.data.actions if a.name.split('_Armature')[0] == name or a.name == name)
        first, last = (int(f) for f in act.frame_range)
        reach = []
        for frame in range(first, last + 1):
            pose(act, frame)
            hips = (arm.matrix_world @ arm.pose.bones['pelvis'].head).y
            reach.append(hips - min((arm.matrix_world @ arm.pose.bones[side + ' hand'].head).y for side in 'lr'))
        print('REACH', name, 'frames', last - first, 'peak', reach.index(max(reach)), round(max(reach), 2))
