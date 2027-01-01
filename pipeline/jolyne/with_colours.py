# tools/storm/blender.sh ../../pipeline/jolyne/with_colours.py <look.py|export.py> <colour.xfbin> [that script's args...]
# JoJo keeps a model's pictures in a second file (<code>col0.xfbin), where Storm has them in the body file. This loads
# the colour file first and then runs the unchanged tools/storm script.
import os
import runpy
import sys

import bpy
import numpy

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
        show_irises()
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


def show_irises():
    # An eye is a white disc with a second picture on it, the iris, placed by the disc's second UV map. export.py
    # keeps one picture and the first UV map per material, so the iris becomes that picture, on that map. The iris
    # picture is see-through around the iris, so it is flattened onto white first: the white of the eye.
    iris = next((i for i in bpy.data.images if '_iris' in i.name), None)
    if iris:
        iris = on_white(iris)
    for o in bpy.data.objects:
        if not iris or o.type != 'MESH' or not o.data.materials or len(o.data.uv_layers) < 2:
            continue
        mat = o.data.materials[0]
        if not mat.name.rsplit('.', 1)[0].endswith(('eye_l', 'eye_r')):
            continue
        first, second = o.data.uv_layers[0], o.data.uv_layers[1]
        for a, b in zip(first.data, second.data):
            a.uv = b.uv
        next(n for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE').image = iris
        print('IRIS', o.name, mat.name, iris.name)


def on_white(img):
    px = numpy.empty(img.size[0] * img.size[1] * 4, numpy.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    px[:, :3] = px[:, :3] * px[:, 3:] + (1 - px[:, 3:])
    px[:, 3] = 1
    flat = bpy.data.images.new('eye_iris', img.size[0], img.size[1], alpha=True)
    flat.pixels.foreach_set(px.ravel())
    flat.pack()
    return flat


def drop_outlines():
    # The game's black outline shells hide the model, and our toon look draws its own. They are the pieces painted pure
    # black. Emptied, not removed: the clip files fail to load without the object.
    pixels = {}
    for o in list(bpy.data.objects):
        if o.type != 'MESH' or not o.data.materials or not o.data.uv_layers or ' face ' in o.name:
            continue  # a black piece of the face is not an outline: Jolyne's is her eyelashes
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
