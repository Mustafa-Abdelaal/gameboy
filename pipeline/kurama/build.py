"""Builds Kurama's game files from the source model: tools/heavy.sh tools/blender/run_blender.sh pipeline/kurama/build.py"""
import os
import sys
import traceback

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
import geo
import rig

FPS = 30
BODY = os.path.join(common.ROOT, "assets/characters/kurama/kurama.glb")


def make(name, v, f, uv, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(v.tolist(), [], f.tolist())
    layer = mesh.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", uv.astype(np.float32).ravel())
    mesh.materials.append(material)
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()
    o = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(o)
    return o


def export(path, objects, animated):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animations=animated,
                              export_image_format="JPEG", export_jpeg_quality=92)


def armature(v, w, skin):
    data = bpy.data.armatures.new("Skeleton")
    arm = bpy.data.objects.new("Armature", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail, _ in rig.BONES:
        b = data.edit_bones.new(name)
        b.head, b.tail = Vector(head), Vector(tail)
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, name in enumerate(rig.NAMES):
        group = skin.vertex_groups.new(name=name)
        for p in np.nonzero(w[:, i] > 0.001)[0].tolist():
            group.add([p], float(w[p, i]), "REPLACE")
    skin.parent = arm
    skin.modifiers.new("Armature", "ARMATURE").object = arm
    return arm


def animate(arm, name, seconds, pose_at):
    """Keys every bone from rig's poses, a key every fourth frame."""
    bpy.context.scene.render.fps = FPS
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions.new(name)
    frames = int(seconds * FPS)
    rest = {b.name: b.matrix_local for b in arm.data.bones}
    before = {}
    for frame in range(0, frames + 1, 4):
        posed = {n: Matrix(m.tolist()) @ rest[n] for n, m in rig.matrices(pose_at(frame / FPS)).items()}
        for pb in arm.pose.bones:
            n, p = pb.name, pb.parent
            local_rest = rest[p.name].inverted() @ rest[n] if p else rest[n]
            local = posed[p.name].inverted() @ posed[n] if p else posed[n]
            where, turn, size = (local_rest.inverted() @ local).decompose()
            if n in before:
                turn.make_compatible(before[n])
            before[n] = turn
            pb.location, pb.rotation_quaternion, pb.scale = where, turn, size
            for path in ("location", "rotation_quaternion", "scale"):
                pb.keyframe_insert(path, frame=frame)
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 0, frames


def main():
    source = common.load()
    image = common.base_image(source)
    tex = np.array(image.pixels, np.float32).reshape(image.size[1], image.size[0], 4)[:, :, :3]
    tex = (tex * 255).astype(np.uint8)
    mesh = source.data
    mesh.calc_loop_triangles()
    f = np.array([t.vertices for t in mesh.loop_triangles])
    loops = np.array([t.loops for t in mesh.loop_triangles])
    uv = np.array([d.uv for d in mesh.uv_layers.active.data])[loops]
    material = mesh.materials[0]
    v, f = geo.weld(common.points(source), f)
    v, f, uv, _ = geo.whole_hands(v, f, uv, tex)
    v, uv = geo.repaint(v, f, uv, tex)
    bpy.data.objects.remove(source)

    w = rig.weights(v, f)
    skin = make("Kurama", v, f, uv, material)
    arm = armature(v, w, skin)
    # "-loop" makes Godot repeat the clip
    animate(arm, "Kurama_Idle-loop", rig.IDLE_SECONDS, rig.idle)
    export(BODY, [arm, skin], True)
    print("BUILT bones", len(rig.BONES), "points", len(v), "faces", len(f), "holes", len(geo.holes(f)))


try:
    main()
except Exception:
    traceback.print_exc()
    sys.exit(1)
