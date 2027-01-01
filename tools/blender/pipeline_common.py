"""Shared helpers for the Blender pipeline scripts (inspect_model, prep_for_mixamo,
attach_extras_to_rig). Not run on its own; the scripts do `import pipeline_common`.

Piece numbers: every script lists the model's mesh pieces in the same order
(the order Blender imports them), so "piece 5" means the same piece everywhere.
"""
import os
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

TARGET_HEIGHT = 1.8   # metres, the size Mixamo and the prep step use
BACK_RATIO = 0.10     # a piece is "far behind" when it reaches this fraction of the model's height past the body's back plane
SIDE_RATIO = 0.60     # a piece is "far to the side" when it reaches this fraction of the height from the centre
FLOAT_RATIO = 0.04    # a piece is "below the feet" when it sinks this fraction of the height under the lowest body piece


def script_args(usage):
    """Arguments after the lone `--`; exits with the usage line if there are none."""
    if "--" not in sys.argv:
        sys.exit(usage)
    return sys.argv[sys.argv.index("--") + 1:]


def allow_fbx_without_inbetween_shapes():
    """Blender's FBX importer raises 'FBX in-between Shapes are not currently supported' on models with
    facial morph targets (Honkai: Star Rail exports). Make it skip the morphs instead of failing."""
    try:
        from io_scene_fbx import import_fbx
    except ImportError:
        return
    original = import_fbx.blen_read_shapes
    if getattr(original, "_tolerant", False):
        return

    def tolerant(*a, **k):
        try:
            return original(*a, **k)
        except RuntimeError:
            return {}
    tolerant._tolerant = True
    import_fbx.blen_read_shapes = tolerant


def allow_fbx_unbound_mesh():
    """A file with two bone sets (Jingliu's two swords) can list a mesh under a bone set it was never bound to, and
    Blender's importer then stops with a KeyError. Give such a pair the mesh's other binding instead."""
    try:
        from io_scene_fbx import import_fbx
    except ImportError:
        return
    node = import_fbx.FbxImportHelperNode
    original = node.link_hierarchy
    if getattr(original, "_tolerant", False):
        return

    def tolerant(self, *a, **k):
        if self.is_armature and self.meshes:
            for mesh in self.meshes:
                if self not in mesh.armature_setup:
                    other = next(iter(mesh.armature_setup.values()), None)
                    mesh.armature_setup[self] = other or (mesh.get_world_matrix(), None)
        return original(self, *a, **k)
    tolerant._tolerant = True
    node.link_hierarchy = tolerant


def import_model(path):
    """Import .glb/.gltf/.fbx/.vrm into an empty scene, or open a .blend. Exits with a clear message on bad input."""
    if not os.path.isfile(path):
        sys.exit("ERROR: file not found: " + path)
    ext = os.path.splitext(path)[1].lower()
    if ext == ".blend":
        bpy.ops.wm.open_mainfile(filepath=path)
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try:
        if ext in (".glb", ".gltf"):
            bpy.ops.import_scene.gltf(filepath=path)
        elif ext == ".fbx":
            allow_fbx_without_inbetween_shapes()
            allow_fbx_unbound_mesh()
            bpy.ops.import_scene.fbx(filepath=path)
        elif ext == ".vrm":
            if hasattr(bpy.ops.import_scene, "vrm"):
                bpy.ops.import_scene.vrm(filepath=path)
            else:
                sys.exit("ERROR: .vrm needs the VRM add-on in Blender; convert the file to .glb first")
        else:
            sys.exit("ERROR: unsupported file type '%s' (use .glb .gltf .fbx .blend .vrm)" % ext)
    except RuntimeError as e:
        sys.exit("ERROR: Blender could not read %s: %s" % (path, str(e).strip()[:200]))
    bpy.context.view_layer.update()


def mesh_pieces(scene=None):
    """The model's mesh objects. Blender's glTF importer adds an unskinned helper sphere called 'Icosphere'
    as the bone display shape of a rigged model; it is not part of the character, so it is skipped."""
    objs = [o for o in (scene or bpy.context.scene).objects if o.type == "MESH"]
    has_rig = any(o.type == "ARMATURE" for o in (scene or bpy.context.scene).objects)

    def is_bone_shape(o):
        return (has_rig and o.name.startswith("Icosphere") and not o.vertex_groups
                and not any(m.type == "ARMATURE" for m in o.modifiers))
    return [o for o in objs if not is_bone_shape(o)]


def bbox(o):
    """World-space (low, high) corners of an object's bounding box."""
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return (Vector([min(p[i] for p in pts) for i in range(3)]),
            Vector([max(p[i] for p in pts) for i in range(3)]))


def median(values):
    s = sorted(values)
    return s[len(s) // 2]


def analyse_pieces(pieces):
    """Measure each piece and decide which ones stick out behind (+Y is the back).

    Returns (info, summary). info has one dict per piece: index, name, verts, low, high,
    far_back, far_side, below_feet. All the limits are fractions of the model's full height,
    so the rule works at any scale. The body's back plane is the median of the pieces' back edges.
    """
    boxes = [bbox(o) for o in pieces]
    height = max(h.z for _, h in boxes) - min(l.z for l, _ in boxes)
    back_plane = median([h.y for _, h in boxes])
    centre_x = median([(l.x + h.x) / 2 for l, h in boxes])
    info = []
    for i, (o, (lo, hi)) in enumerate(zip(pieces, boxes)):
        info.append({
            "index": i, "name": o.name, "verts": len(o.data.vertices),
            "low": [round(v, 4) for v in lo], "high": [round(v, 4) for v in hi],
            "far_back": hi.y - back_plane > BACK_RATIO * height,
            "far_side": max(hi.x - centre_x, centre_x - lo.x) > SIDE_RATIO * height,
            "below_feet": False,
        })
    near = [p for p in info if not p["far_back"]] or info
    feet = min(p["low"][2] for p in near)
    for p in info:
        p["below_feet"] = feet - p["low"][2] > FLOAT_RATIO * height
    return info, {"height": height, "back_plane": back_plane, "feet_z": feet,
                  "far_limit": back_plane + BACK_RATIO * height}


def body_size(info, keep_far=False):
    """Height, width (x span) and depth of the pieces that are not far behind."""
    use = [p for p in info if keep_far or not p["far_back"]] or info
    lo = [min(p["low"][i] for p in use) for i in range(3)]
    hi = [max(p["high"][i] for p in use) for i in range(3)]
    return {"height": hi[2] - lo[2], "width": hi[0] - lo[0], "depth": hi[1] - lo[1], "low": lo, "high": hi}


def guess_pose(size):
    """T-pose / A-pose / arms-down from how wide the body is compared with its height."""
    ratio = size["width"] / size["height"] if size["height"] else 0
    if ratio >= 0.85:
        return "T-pose", ratio
    if ratio >= 0.55:
        return "A-pose", ratio
    return "arms-down-or-other", ratio


def count_triangles(pieces):
    n = 0
    for o in pieces:
        o.data.calc_loop_triangles()
        n += len(o.data.loop_triangles)
    return n
