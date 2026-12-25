extends SceneTree
## Makes the game's prop scenes of the Ashen Warden from the parts and poses of make_warden.py (beside this file):
##   tools/godot.sh headless --script res://assets/props/madara_warden/make_warden_props.gd
## Writes meshes and materials into assets/props/madara_warden/ and five scenes into content/presentation/props/:
## the body (madara_warden) and one per arm with its cleaver (madara_warden_arm1 .. arm4), so that each blade can
## strike by itself. All five share one zero point and are shown at the same place with the same size.
## Clips are named like the prop verbs: appear, hover, fade for all, and lock (the strike, contact on its last
## moment) and held (the blade stays in, then draws back) for the arms. Look numbers only.

const DIR := "res://assets/props/madara_warden"
const GLB := DIR + "/madara_warden.glb"
const RIG := "res://pipeline/madara/work/warden_rig.json"
const SCENES := "res://content/presentation/props"
## A prop cue shows it at this "size": the parts are built in metres, so the scene shrinks them by this.
const SIZE := 5.0
## Where PropPlayer puts a thing "behind_hero": metres behind the hero and up (content/presentation/prop_cues.tres).
const ANCHOR_BACK := 0.7
const ANCHOR_UP := 1.2
## material name in the glb: core colour, rim colour, core alpha, rim alpha, glow, shading, flow, dissolve
## (the same colours as MATERIALS in make_warden.py)
const LOOKS := {
	"plate": [Color(0.19, 0.070, 0.045), Color(0.95, 0.30, 0.07), 0.94, 0.98, 1.0, 1.0, 0.0, Vector2.ZERO],
	"skirt": [Color(0.19, 0.070, 0.045), Color(1.0, 0.36, 0.08), 0.90, 0.98, 1.0, 1.0, 0.0, Vector2(1.0, 3.9)],
	"trim": [Color(0.56, 0.28, 0.11), Color(0.98, 0.62, 0.24), 0.97, 1.0, 1.1, 0.8, 0.0, Vector2.ZERO],
	"skirt_trim": [Color(0.56, 0.28, 0.11), Color(0.98, 0.62, 0.24), 0.95, 1.0, 1.1, 0.8, 0.0, Vector2(1.1, 4.0)],
	"mask": [Color(0.50, 0.41, 0.34), Color(1.0, 0.62, 0.36), 0.98, 1.0, 1.0, 0.85, 0.0, Vector2.ZERO],
	"ember": [Color(0.62, 0.07, 0.02), Color(1.0, 0.48, 0.10), 0.42, 0.88, 1.05, 0.0, 0.3, Vector2.ZERO],
	"glow": [Color(1.0, 0.56, 0.12), Color(1.0, 0.88, 0.50), 1.0, 1.0, 1.6, 0.0, 0.0, Vector2.ZERO],
	"flame": [Color(1.0, 0.27, 0.02), Color(0.75, 0.05, 0.0), 0.55, 0.0, 1.2, 0.0, 0.5, Vector2.ZERO],
	"smoke": [Color(0.10, 0.045, 0.04), Color(0.20, 0.05, 0.02), 0.45, 0.0, 1.0, 0.0, 0.35, Vector2.ZERO],
}
## these are drawn with warden_ember.gdshader, the rest with warden_plate.gdshader
const SEE_THROUGH: Array[String] = ["ember", "flame", "smoke"]
const ARM_NODES: Array[String] = ["Shoulder", "Shoulder/Elbow", "Shoulder/Elbow/Wrist"]
const BLADE := "Shoulder/Elbow/Wrist/Blade"

var _meshes := {}
var _hilt := 0.45


func _initialize() -> void:
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RIG))
	_load_meshes()
	var back: float = rig["behind_hero"] - ANCHOR_BACK
	_save(_body(rig["body"], back), "madara_warden")
	for arm: Dictionary in rig["arms"]:
		_save(_arm(arm, rig["upper_arm"], rig["fore_arm"], back), "madara_warden_%s" % arm["name"])
	quit()


func _load_meshes() -> void:
	var materials := {}
	for key: String in LOOKS:
		var look: Array = LOOKS[key]
		var material := ShaderMaterial.new()
		material.shader = load("%s/warden_%s.gdshader" % [DIR, "ember" if key in SEE_THROUGH else "plate"])
		var names := ["core_color", "rim_color", "core_alpha", "rim_alpha", "glow", "shading", "flow_strength", "dissolve"]
		for i in names.size():
			material.set_shader_parameter(names[i], look[i])
		var path := "%s/warden_%s.tres" % [DIR, key]
		_check(ResourceSaver.save(material, path), path)
		materials[key] = load(path)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	_check(document.append_from_file(ProjectSettings.globalize_path(GLB), state), GLB)
	var made := document.generate_scene(state)
	for node: Node in made.find_children("*", "", true, false):
		var source: Mesh = null
		if node is ImporterMeshInstance3D:
			source = (node as ImporterMeshInstance3D).mesh.get_mesh()
		elif node is MeshInstance3D:
			source = (node as MeshInstance3D).mesh
		if source == null:
			continue
		var mesh := ArrayMesh.new()
		for i in source.get_surface_count():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(i))
			mesh.surface_set_material(i, materials[source.surface_get_material(i).resource_name])
		var path := "%s/%s.res" % [DIR, node.name]
		_check(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS), path)
		mesh.take_over_path(path)
		_meshes[String(node.name)] = mesh
	made.free()


## The scene's root and the "Stand" that puts the metres of the parts onto the floor behind the hero.
func _root(name: String, back: float) -> Array[Node3D]:
	var root := PropScene.new()
	root.name = name
	root.turns_itself = true
	var stand := Node3D.new()
	stand.name = "Stand"
	stand.scale = Vector3.ONE / SIZE
	stand.position = Vector3(0.0, -ANCHOR_UP, -back) / SIZE
	root.add_child(stand)
	stand.owner = root
	return [root, stand]


func _node(parent: Node3D, owner_node: Node3D, name: String, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	node.name = name
	node.position = at
	parent.add_child(node)
	node.owner = owner_node
	return node


func _mesh(parent: Node3D, owner_node: Node3D, part: String, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = _meshes[part]
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.owner = owner_node
	return node


func _body(parts: Dictionary, back: float) -> Node3D:
	var pair := _root("MadaraWarden", back)
	var root := pair[0]
	var appear := {}
	var hover := {}
	var fade := {}
	for part: String in parts:
		var pivot := _vector(parts[part]["pivot"])
		var holder := _node(pair[1], root, part.trim_prefix("body_").capitalize(), pivot)
		_mesh(holder, root, part, -pivot)
		var path := "Stand/%s" % holder.name
		var from: float = parts[part]["span"][0]
		var to: float = parts[part]["span"][1]
		appear[path] = [[0.0, Vector3.ONE * 0.001], [from, Vector3.ONE * 0.001], [lerpf(from, to, 0.75), Vector3.ONE * 1.07], [to, Vector3.ONE]]
		if to >= 1.0:  # tune-ok
			appear[path] = [[0.0, Vector3.ONE * 0.001], [from, Vector3.ONE * 0.001], [lerpf(from, to, 0.75), Vector3.ONE * 1.07], [1.0, Vector3.ONE]]
		var breath := Vector3(1.0, 1.015, 1.015)
		if part == "body_smoke":
			breath = Vector3(0.96, 1.16, 0.96)
		hover[path] = [[0.0, Vector3.ONE], [0.25, breath], [0.5, Vector3.ONE], [0.75, breath], [1.0, Vector3.ONE]]
		var gone := Vector3(0.9, 1.05, 0.9)
		if part == "body_smoke":
			gone = Vector3(0.6, 0.15, 0.6)
		fade[path] = [[0.0, Vector3.ONE], [1.0, gone]]
	_player(root, {"appear": _animation({}, appear), "hover": _animation({}, hover), "fade": _animation({}, fade)})
	return root


func _arm(arm: Dictionary, upper: float, fore: float, back: float) -> Node3D:
	var pair := _root("MadaraWardenArm", back)
	var root := pair[0]
	var shoulder := _node(pair[1], root, "Shoulder", _vector(arm["shoulder"]))
	var elbow := _node(shoulder, root, "Elbow", Vector3(0.0, 0.0, upper))
	var wrist := _node(elbow, root, "Wrist", Vector3(0.0, 0.0, fore))
	var blade := _node(wrist, root, "Blade", Vector3(0.0, 0.0, _hilt))
	_mesh(shoulder, root, "arm_upper")
	_mesh(elbow, root, "arm_fore")
	_mesh(wrist, root, "arm_hand")
	_mesh(wrist, root, "arm_grip")
	_mesh(blade, root, "arm_blade")
	var clips := {}
	for clip: String in arm["clips"]:
		var turns := {}
		var scales := {}
		for key: Dictionary in arm["clips"][clip]:
			for node in ARM_NODES:
				var q: Array = key["rotation"][node]
				turns.get_or_add("Stand/" + node, []).append([key["at"], Quaternion(q[0], q[1], q[2], q[3]).normalized()])
			for node: String in ["Shoulder", BLADE]:
				scales.get_or_add("Stand/" + node, []).append([key["at"], _vector(key["scale"][node])])
		clips[clip] = _animation(turns, scales)
	# the pose it has when nothing plays
	var waiting: Animation = clips["hover"]
	_player(root, clips)
	for track in waiting.get_track_count():
		var node := root.get_node(NodePath(String(waiting.track_get_path(track)))) as Node3D
		if waiting.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			node.quaternion = waiting.track_get_key_value(track, 0)
		else:
			node.scale = waiting.track_get_key_value(track, 0)
	return root


func _animation(turns: Dictionary, scales: Dictionary) -> Animation:
	var animation := Animation.new()
	animation.length = 1.0
	for set_of: Array in [[turns, Animation.TYPE_ROTATION_3D], [scales, Animation.TYPE_SCALE_3D]]:
		for path: String in set_of[0]:
			var track := animation.add_track(set_of[1])
			animation.track_set_path(track, NodePath(path))
			for key: Array in set_of[0][path]:
				if set_of[1] == Animation.TYPE_ROTATION_3D:
					animation.rotation_track_insert_key(track, key[0], key[1])
				else:
					animation.scale_track_insert_key(track, key[0], key[1])
	return animation


func _player(root: Node3D, clips: Dictionary) -> void:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	player.owner = root
	var library := AnimationLibrary.new()
	for clip: String in clips:
		library.add_animation(clip, clips[clip])
	player.add_animation_library(&"", library)


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _save(root: Node3D, name: String) -> void:
	var packed := PackedScene.new()
	_check(packed.pack(root), name)
	var path := "%s/%s.tscn" % [SCENES, name]
	_check(ResourceSaver.save(packed, path), path)
	print("WROTE ", path)
	root.free()


func _check(error: int, what: String) -> void:
	if error != OK:
		push_error("make_warden_props: %s failed with error %d" % [what, error])
		quit(1)
