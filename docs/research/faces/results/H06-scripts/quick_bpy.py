# Tested with Blender 5.3.1.  blender -b --python quick_bpy.py -- in.glb out.glb
import bpy, sys
src, dst = sys.argv[sys.argv.index('--')+1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
face = bpy.data.objects['Face']                      # Blender axes: x = character's left, z = up, -y = out of the face
keys = face.data.shape_keys.key_blocks
rest = [p.co.copy() for p in keys[0].data]           # keys[0] is the face at rest

def add(name, move):                                 # move(i) gives how far vertex i travels, in metres
    k = face.shape_key_add(name=name, from_mix=False)
    for i, r in enumerate(rest): k.data[i].co = r + move(i)
    k.value = 0
def of(name, i): return keys[name].data[i].co - rest[i]
def soft(t): t = max(0, min(1, t)); return t*t*(3-2*t)     # smooth falloff: 1 in the middle, 0 at the edge

add('Mouth_O', lambda i: of('Mouth_A01', i)*0.8 + of('Mouth_Line02', i)*0.8)             # mix
add('Mouth_Smile01_L', lambda i: of('Mouth_Smile01', i) * soft(.5 + rest[i].x/.016))     # left half, 8 mm fade each side
from mathutils import Vector, kdtree
tree = kdtree.KDTree(len(rest)); [tree.insert(p, i) for i, p in enumerate(rest)]; tree.balance()
def twin(i):                                         # the same spot on the other side of the face
    q = rest[i].copy(); q.x *= -1; return tree.find(q)[1]
def flipped(i): d = of('Mouth_Doya01', twin(i)); d.x *= -1; return d
add('Mouth_Doya01_M', flipped)                                                           # mirror
mid, size, go = Vector((.0137, -.1227, 1.5405)), Vector((.014, .020, .010)), Vector((.002, .0005, .004))
def push(i):
    d = rest[i] - mid; return go * soft(1 - Vector((d.x/size.x, d.y/size.y, d.z/size.z)).length)
add('Mouth_Corner_L', push)                                                              # move one spot, soft edge

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_apply=False,         # True would delete every shape
    export_morph=True, export_morph_normal=True, export_morph_tangent=False)
