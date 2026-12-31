"""Turns the downloaded Honkai Impact 3rd pistol (Tranquil Arias: Rhapsody) into a small hand prop for Kiana.

Look at the raw file:  tools/blender/run_blender.sh tools/blender/make_kiana_pistol.py inspect <in.glb> <out folder>
Make the prop:         tools/blender/run_blender.sh tools/blender/make_kiana_pistol.py build <in.glb> assets/weapons/kiana_pistol.glb [preview.png]

The raw file is 81 MB: 23 materials with 56 pictures. The build joins it, thins it to about TRIANGLES, paints the 23 materials
onto one set of pictures (colour, metal and roughness, glow) and drops the bump pictures, which nobody can see on a hand prop.
Placing: the fist is at (0, 0, 0), the barrels point along Godot -Z (Blender +Y), up is up. The hand offset and
rotation that put the handle in her palm are in content/skins/kiana_default.tres (offhand_weapon_offset, offhand_weapon_rotation_degrees).
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
MODE, SOURCE, OUT = args[:3]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SOURCE)
scene = bpy.context.scene
meshes = [o for o in scene.objects if o.type == "MESH"]


def box(objects):
    points = [o.matrix_world @ Vector(c) for o in objects for c in o.bound_box]
    low = Vector(min(p[i] for p in points) for i in range(3))
    high = Vector(max(p[i] for p in points) for i in range(3))
    return low, high


def picture(path, direction, up_centre, size):
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = size * 1.1
    cam.data.clip_end = size * 20
    cam.location = up_centre + direction * size * 5
    cam.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    scene.camera = cam
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "TEXTURE"
    scene.render.resolution_x = scene.render.resolution_y = 700
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


if MODE == "inspect":
    for o in scene.objects:
        print("OBJ", o.name, o.type, o.parent.name if o.parent else "-",
              len(o.data.polygons) if o.type == "MESH" else "", [m.name for m in o.data.materials] if o.type == "MESH" else "",
              [tuple(round(v, 3) for v in b) for b in box([o])] if o.type == "MESH" else "")
    for image in bpy.data.images:
        print("IMG", image.name, tuple(image.size), image.packed_file.size if image.packed_file else 0)
    low, high = box(meshes)
    centre, size = (low + high) / 2, max(high - low)
    for name, d in {"x": (1, 0, 0), "minus_x": (-1, 0, 0), "y": (0, 1, 0), "minus_y": (0, -1, 0), "z": (0, 0, 1)}.items():
        picture(os.path.join(OUT, name + ".png"), Vector(d), centre, size)


GRIP = Vector((-0.46, 0.0, 3.6))    # the middle of the handle, in the raw file's own units
SCALE = 0.0165                      # raw units to metres: 0.51 m from the butt to the muzzle, as in the reference pictures
TRIANGLES = 14000
PICTURE = 1024


def source_of(bsdf, name):
    """What feeds this input: a link, or the plain value."""
    socket = bsdf.inputs[name]
    return socket.links[0].from_socket if socket.links else None


def bake(name, wire, colour):
    """Paints one new picture from all the old materials; wire(nodes, links, bsdf) returns the socket to paint."""
    image = bpy.data.images.new(name, PICTURE, PICTURE)
    image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
    for slot in gun.material_slots:
        tree = slot.material.node_tree
        bsdf = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
        output = next(n for n in tree.nodes if n.type == "OUTPUT_MATERIAL")
        light = tree.nodes.new("ShaderNodeEmission")
        what = wire(tree, bsdf)
        if hasattr(what, "links"):
            tree.links.new(what, light.inputs["Color"])
        else:
            light.inputs["Color"].default_value = what
        tree.links.new(light.outputs[0], output.inputs["Surface"])
        target = tree.nodes.new("ShaderNodeTexImage")
        target.image = image
        tree.nodes.active = target
    bpy.ops.object.bake(type="EMIT", margin=8)
    return image


def value(bsdf, name):
    v = bsdf.inputs[name].default_value
    return tuple(v) if hasattr(v, "__len__") else (v, v, v, 1.0)


def colour_of(tree, bsdf):
    return source_of(bsdf, "Base Color") or value(bsdf, "Base Color")


def glow_of(tree, bsdf):
    return source_of(bsdf, "Emission Color") or (0.0, 0.0, 0.0, 1.0)


def metal_of(tree, bsdf):    # glTF keeps roughness in green and metal in blue
    mix = tree.nodes.new("ShaderNodeCombineColor")
    mix.inputs["Red"].default_value = 1.0
    for channel, name in (("Green", "Roughness"), ("Blue", "Metallic")):
        found = source_of(bsdf, name)
        if found:
            tree.links.new(found, mix.inputs[channel])
        else:
            mix.inputs[channel].default_value = bsdf.inputs[name].default_value
    return mix.outputs[0]


if MODE == "build":
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.join()
    gun = bpy.context.view_layer.objects.active
    gun.name = gun.data.name = "KianaPistol"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    turn = Matrix.Rotation(math.radians(-90), 4, "Z")
    gun.data.transform(turn @ Matrix.Scale(SCALE, 4) @ Matrix.Translation(-GRIP))
    gun.data.calc_loop_triangles()
    before = len(gun.data.loop_triangles)
    thin = gun.modifiers.new("thin", "DECIMATE")
    thin.ratio = min(1.0, TRIANGLES / before)
    bpy.ops.object.modifier_apply(modifier=thin.name)
    # a second unwrapping, where no two parts share a place in the picture
    old_uv = gun.data.uv_layers[0].name
    for layer in list(gun.data.uv_layers)[1:]:
        gun.data.uv_layers.remove(layer)
    for slot in gun.material_slots:    # the old pictures keep reading the old unwrapping
        tree = slot.material.node_tree
        uv = tree.nodes.new("ShaderNodeUVMap")
        uv.uv_map = old_uv
        for n in [n for n in tree.nodes if n.type == "TEX_IMAGE" and not n.inputs["Vector"].links]:
            tree.links.new(uv.outputs[0], n.inputs["Vector"])
    fresh = gun.data.uv_layers.new(name="atlas")
    gun.data.uv_layers.active = fresh
    fresh.active_render = True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    metal = bake("kiana_pistol_metal", metal_of, False)
    glow = bake("kiana_pistol_glow", glow_of, True)
    base = bake("kiana_pistol_colour", colour_of, True)
    gun.data.uv_layers.remove(gun.data.uv_layers[old_uv])
    # one material made of the three new pictures
    mat = bpy.data.materials.new("kiana_pistol")
    mat.use_nodes = True
    tree = mat.node_tree
    bsdf = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")

    def picture_node(image):
        n = tree.nodes.new("ShaderNodeTexImage")
        n.image = image
        return n.outputs["Color"]

    tree.links.new(picture_node(base), bsdf.inputs["Base Color"])
    tree.links.new(picture_node(glow), bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.0
    split = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(picture_node(metal), split.inputs[0])
    tree.links.new(split.outputs["Green"], bsdf.inputs["Roughness"])
    tree.links.new(split.outputs["Blue"], bsdf.inputs["Metallic"])
    gun.data.materials.clear()
    gun.data.materials.append(mat)
    for poly in gun.data.polygons:
        poly.material_index = 0
    gun.data.calc_loop_triangles()
    low, high = box([gun])
    print("PISTOL %d triangles (was %d), low %s high %s" % (len(gun.data.loop_triangles), before,
          tuple(round(v, 3) for v in low), tuple(round(v, 3) for v in high)))
    bpy.ops.object.select_all(action="DESELECT")
    gun.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_image_format="JPEG",
                              export_image_quality=90)
    print("SAVED", OUT, os.path.getsize(OUT))
    if len(args) > 3:
        picture(args[3], Vector((-1, 0, 0)), (low + high) / 2, max(high - low))
