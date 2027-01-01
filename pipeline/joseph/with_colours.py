# tools/storm/blender.sh ../../pipeline/dio/with_colours.py <look.py|export.py|batch.py> [that script's args...]
# A copy of pipeline/josuke/with_colours.py. JoJo keeps a model's pictures in a second file (<code>col0.xfbin beside
# <code>bod1.xfbin). This loads that colour file before every model and then runs the unchanged tools/storm script.
import os
import runpy
import sys

import bpy
from mathutils import Matrix

MOST = 2048

storm = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools', 'storm')
sys.path.insert(0, storm)
import common

i = sys.argv.index('--')
script = sys.argv[i + 1]
del sys.argv[i + 1]
read = common.read


def place_loose_parts(imp):
    # DIO's body file holds small effect skeletons beside the body, and some of its parts hang from a bone of another
    # one: the add-on then finds no resting place for them and stops. They get "no offset".
    make = imp.XfbinImporter.make_objects
    if getattr(make, 'placed', False):
        return

    def make_objects(self, clump, armature_obj, context):
        for model in list(clump.model_chunks) + [m for g in clump.model_groups for m in g.model_chunks]:
            node = getattr(getattr(model, 'coord_chunk', None), 'node', None)
            if node is not None and getattr(node, 'matrix', None) is None:
                node.matrix = Matrix()
        return make(self, clump, armature_obj, context)

    make_objects.placed = True
    imp.XfbinImporter.make_objects = make_objects


def body_first():
    # The tools take the first skeleton by name as the body. The small effect skeletons must stay (the clip files do not
    # load without them), so they are renamed to sort after it.
    arms = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    body = max(arms, key=lambda a: len(a.data.bones))
    for a in arms:
        if a is not body and not a.name.startswith('zz_'):
            a.name = 'zz_' + a.name


def fill_pictures():
    # Where a material names a picture the colour file stores under another name, the add-on puts a pink "ERROR"
    # picture. The material's own name says which one it wants.
    def find(*words):
        found = [i for i in bpy.data.images if all(w in i.name for w in words) and not i.name.startswith('error')]
        return sorted(found, key=lambda i: ('#x' in i.name, i.name))[0] if found else None

    for m in bpy.data.materials:
        for n in (m.node_tree.nodes if m.node_tree else []):
            if n.type == 'TEX_IMAGE' and n.image and n.image.name.startswith('error'):
                part = next((p for p in ('face', 'hair') if p in m.name), None)
                img = find('iris') if 'eye' in m.name else (part and find(part, '_d')) or find('body', '_d')
                if img:
                    print('PICTURE', m.name, img.name)
                    n.image = img


def read_with_colours(imp, failed, path, anim_only):
    place_loose_parts(imp)
    if not anim_only:
        read(imp, failed, path.replace('bod1', 'col0'), False)
    read(imp, failed, path, anim_only)
    if not anim_only:
        body_first()
        fill_pictures()
        for img in bpy.data.images:  # the colour pictures are 8192 wide: far more than a battle shows
            if img.size[0] > MOST:
                img.scale(MOST, img.size[1] * MOST // img.size[0])
                img.pack()
        drop_outlines()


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
