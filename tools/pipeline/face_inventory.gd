extends SceneTree
## Read-only inventory of what a model offers for moving its face: every mesh with its surfaces and blend
## shapes, the face bones (and everything under the head bone) with how many vertices each one moves.
## Run: tools/godot.sh headless --script res://tools/pipeline/face_inventory.gd -- --model=res://a.glb,res://b.fbx
## `--model` takes a comma-separated list; `--list=<file>` takes one path per line. Loads .glb/.gltf/.fbx
## from disk (ignored folders too) and anything else (.tscn) as a resource.

const WORDS: Array[String] = ["jaw", "eye", "lid", "brow", "mouth", "lip", "teeth", "tooth", "tongue", "face",
	"iris", "pupil", "cheek", "chin", "目", "眉", "口", "舌", "歯", "まばたき", "あ", "瞳", "まぶた", "顎", "颚", "睫"]


func _init() -> void:
	var paths := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--model="):
			paths.append_array(arg.trim_prefix("--model=").split(",", false))
		elif arg.begins_with("--list="):
			paths.append_array(FileAccess.get_file_as_string(arg.trim_prefix("--list=")).split("\n", false))
	for path in paths:
		print("\n##### ", path)
		var scene := _load(path)
		if scene == null:
			print("LOAD FAILED")
			continue
		var moved := {}
		_meshes(scene, scene, moved)
		for node in scene.find_children("*", "Skeleton3D", true, false):
			_bones(node as Skeleton3D, moved)
		scene.free()
	quit()


func _load(path: String) -> Node:
	var ext := path.get_extension().to_lower()
	if ext in ["glb", "gltf", "fbx"]:
		var doc: GLTFDocument = FBXDocument.new() if ext == "fbx" else GLTFDocument.new()
		var state: GLTFState = FBXState.new() if ext == "fbx" else GLTFState.new()
		if doc.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
			return null
		return doc.generate_scene(state)
	var packed := load(path) as PackedScene
	return packed.instantiate() if packed != null else null


func _meshes(node: Node, root_node: Node, moved: Dictionary) -> void:
	for child in node.get_children():
		_meshes(child, root_node, moved)
	var mesh: Mesh = null
	var instance := node as MeshInstance3D
	if instance != null:
		mesh = instance.mesh
	elif node is ImporterMeshInstance3D and node.mesh != null:
		mesh = node.mesh.get_mesh()
	if mesh == null:
		return
	var surfaces := PackedStringArray()
	for s in mesh.get_surface_count():
		var material := mesh.surface_get_material(s)
		var label := "?"
		if material != null:
			label = material.resource_name
			if material is BaseMaterial3D and material.albedo_texture != null:
				label += "{" + material.albedo_texture.resource_name + "}"
		var arrays := mesh.surface_get_arrays(s)
		surfaces.append("%s:%dv" % [label, (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()])
		_weights(arrays, node, moved)
	var shape_count := 0
	if mesh is ArrayMesh:
		shape_count = mesh.get_blend_shape_count()
	print("MESH %s visible=%s shapes=%d surfaces=[%s]" % [node.name, node.get("visible"), shape_count, ", ".join(surfaces)])
	if shape_count == 0:
		return
	var reach := PackedFloat32Array()
	reach.resize(shape_count)
	var relative: bool = (mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	for s in mesh.get_surface_count():
		var base: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		var shapes := mesh.surface_get_blend_shape_arrays(s)
		for i in mini(shapes.size(), shape_count):
			var verts: PackedVector3Array = shapes[i][Mesh.ARRAY_VERTEX]
			for v in mini(verts.size(), base.size()):
				var delta := verts[v] if relative else verts[v] - base[v]
				reach[i] = maxf(reach[i], delta.length())
	var names := PackedStringArray()
	for i in shape_count:
		names.append("%s(%.4f)" % [(mesh as ArrayMesh).get_blend_shape_name(i), reach[i]])
	print("  SHAPES(furthest vertex move) ", " | ".join(names))


## Counts, per bone name, the vertices a bone moves by more than a twentieth.
func _weights(arrays: Array, node: Node, moved: Dictionary) -> void:
	var skin: Skin = node.get("skin")
	if skin == null or arrays[Mesh.ARRAY_BONES] == null:
		return
	var skeleton: Node = node.get_parent()
	if node is MeshInstance3D:
		skeleton = node.get_node_or_null(node.skeleton)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for k in bones.size():
		if weights[k] <= 0.05:
			continue
		var bind := bones[k]
		if bind >= skin.get_bind_count():
			continue
		var bone_name := String(skin.get_bind_name(bind))
		if bone_name.is_empty() and skeleton is Skeleton3D:
			bone_name = skeleton.get_bone_name(skin.get_bind_bone(bind))
		moved[bone_name] = moved.get(bone_name, 0) + 1


func _matches(bone_name: String) -> bool:
	var lower := bone_name.to_lower()
	for word in WORDS:
		if lower.contains(word):
			return true
	return false


func _bones(skeleton: Skeleton3D, moved: Dictionary) -> void:
	var face := PackedStringArray()
	var under_head := PackedStringArray()
	for i in skeleton.get_bone_count():
		var bone_name := skeleton.get_bone_name(i)
		var entry := "%s(%d)" % [bone_name, moved.get(bone_name, 0)]
		if _matches(bone_name):
			face.append(entry)
		var parent := skeleton.get_bone_parent(i)
		while parent >= 0:
			var above := skeleton.get_bone_name(parent).to_lower()
			if above.ends_with("head") or above.ends_with("head_m") or above == "頭":
				under_head.append(entry)
				break
			parent = skeleton.get_bone_parent(parent)
	print("SKELETON %s bones=%d" % [skeleton.name, skeleton.get_bone_count()])
	print("  FACE_BONES(vertices moved) %d: %s" % [face.size(), ", ".join(face)])
	print("  UNDER_HEAD %d: %s" % [under_head.size(), ", ".join(under_head)])
