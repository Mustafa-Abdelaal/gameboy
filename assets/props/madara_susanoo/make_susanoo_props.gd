extends SceneTree
## Makes the game's prop scene of Madara's Susanoo from madara_susanoo.glb (make_susanoo.py, beside this file):
##   tools/godot.sh headless --script res://assets/props/madara_susanoo/make_susanoo_props.gd
## Writes meshes, materials and clips into assets/props/madara_susanoo/ and the scene
## content/presentation/props/madara_susanoo.tscn. Clips are named like the prop verbs: appear, hover, fade;
## sign is the pose with hand signs and no blades. Look numbers only.

const DIR := "res://assets/props/madara_susanoo"
const GLB := DIR + "/madara_susanoo.glb"
const SCENE := "res://content/presentation/props/madara_susanoo.tscn"
const PROP := DIR + "/susanoo_prop.gd"
## A prop cue shows it at this "size": the giant is built in metres, so the scene shrinks it by this.
const SIZE := 5.0
## Where PropPlayer puts a thing "behind_hero": metres behind the hero and up (content/presentation/prop_cues.tres).
const ANCHOR_BACK := 0.7
const ANCHOR_UP := 1.2
## How far behind the hero the middle of its waist stands, metres.
const STAND_BACK := 4.6
const ARMS: Array[String] = ["FrontL", "FrontR", "BackL", "BackR"]
## mesh name: shader, the order it is drawn in
const LOOKS := {
	"Halo": ["halo", -4],
	"Body": ["body", -3],
	"Torn": ["torn", -2],
	"Blade": ["blade", -2],
	"Outline": ["outline", -1],
	"Lines": ["line", 0],
	"Ribs": ["ribs", 1],
	"Eyes": ["eyes", 2],
	"Motes": ["motes", 3],
}


func _initialize() -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	_check(document.append_from_file(ProjectSettings.globalize_path(GLB), state), GLB)
	var made := document.generate_scene(state)
	var root := (load(PROP) as GDScript).new() as Node3D
	root.name = "MadaraSusanoo"
	root.set("turns_itself", true)
	var stand := Node3D.new()
	stand.name = "Stand"
	stand.scale = Vector3.ONE / SIZE
	stand.position = Vector3(0.0, -ANCHOR_UP, -(STAND_BACK - ANCHOR_BACK)) / SIZE
	root.add_child(stand)
	stand.owner = root
	var skeleton := made.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bones := Skeleton3D.new()
	bones.name = "Skeleton3D"
	for i in skeleton.get_bone_count():
		bones.add_bone(skeleton.get_bone_name(i))
	for i in skeleton.get_bone_count():
		bones.set_bone_parent(i, skeleton.get_bone_parent(i))
		bones.set_bone_rest(i, skeleton.get_bone_rest(i))
		bones.set_bone_pose(i, skeleton.get_bone_rest(i))
	stand.add_child(bones)
	bones.owner = root
	var total := 0
	for node: Node in made.find_children("*", "", true, false):
		var key := String(node.name)
		if not LOOKS.has(key):
			continue
		var source := _mesh_of(node)
		var skin: Skin = node.get("skin")
		var mesh := _save_mesh(source, key)
		total += mesh.surface_get_array_index_len(0) / 3 * (ARMS.size() if key == "Blade" else 1)
		if key == "Blade":
			for arm in ARMS:
				var hand := BoneAttachment3D.new()
				hand.name = arm + "Blade"
				bones.add_child(hand)
				hand.owner = root
				hand.bone_name = arm + "_Blade"
				_piece(hand, root, "Blade", mesh)
		else:
			var piece := _piece(bones, root, key, mesh)
			if skin != null:
				var path := "%s/%s_skin.res" % [DIR, key.to_lower()]
				_check(ResourceSaver.save(skin, path, ResourceSaver.FLAG_COMPRESS), path)
				piece.skin = load(path)
				piece.skeleton = NodePath("..")
	_player(root, made.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer)
	made.free()
	# the pose it has when nothing plays
	var player := root.get_node("AnimationPlayer") as AnimationPlayer
	var ready := player.get_animation(&"hover")
	for track in ready.get_track_count():
		var path := ready.track_get_path(track)
		if ready.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			bones.set_bone_pose_rotation(bones.find_bone(path.get_subname(0)), ready.track_get_key_value(track, 0))
	var packed := PackedScene.new()
	_check(packed.pack(root), SCENE)
	_check(ResourceSaver.save(packed, SCENE), SCENE)
	print("WROTE ", SCENE, " triangles ", total, " bones ", bones.get_bone_count())
	root.free()
	quit()


func _mesh_of(node: Node) -> Mesh:
	if node is ImporterMeshInstance3D:
		return (node as ImporterMeshInstance3D).mesh.get_mesh()
	return (node as MeshInstance3D).mesh


func _save_mesh(source: Mesh, key: String) -> ArrayMesh:
	var look: Array = LOOKS[key]
	var material := ShaderMaterial.new()
	material.shader = load("%s/susanoo_%s.gdshader" % [DIR, look[0]])
	material.render_priority = look[1]
	var material_path := "%s/susanoo_%s.tres" % [DIR, look[0]]
	_check(ResourceSaver.save(material, material_path), material_path)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(0))
	mesh.surface_set_material(0, load(material_path))
	# arms and blades reach far from the rest pose: never cut the giant away at the picture's edge
	mesh.custom_aabb = AABB(Vector3(-14.0, -4.0, -14.0), Vector3(28.0, 24.0, 28.0))
	var path := "%s/%s.res" % [DIR, key.to_lower()]
	_check(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS), path)
	mesh.take_over_path(path)
	return mesh


func _piece(parent: Node3D, owner_node: Node3D, key: String, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = key
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.owner = owner_node
	return node


func _player(root: Node3D, source: AnimationPlayer) -> void:
	var library := AnimationLibrary.new()
	var hover := _pose_clip(source.get_animation(&"hover"))
	library.add_animation(&"hover", hover)
	library.add_animation(&"sign", _pose_clip(source.get_animation(&"sign")))
	library.add_animation(&"appear", _knob(_still(hover), {"build": [[0.0, 0.0], [0.92, 1.0], [1.0, 1.0]], "dissolve": [[0.0, 0.0]]}))
	library.add_animation(&"fade", _knob(_still(hover), {"build": [[0.0, 1.0]], "dissolve": [[0.0, 0.0], [1.0, 1.0]]}))
	for held: StringName in [&"hover", &"sign"]:
		_knob(library.get_animation(held), {"build": [[0.0, 1.0]], "dissolve": [[0.0, 0.0]]})
	var path := DIR + "/susanoo_clips.res"
	_check(ResourceSaver.save(library, path, ResourceSaver.FLAG_COMPRESS), path)
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	player.owner = root
	player.add_animation_library(&"", load(path))


## A clip of the glb with its times squeezed into 0..1 (the prop player seeks by share) and the paths of our scene.
func _pose_clip(source: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = 1.0
	clip.loop_mode = Animation.LOOP_LINEAR
	for track in source.get_track_count():
		var type := source.track_get_type(track)
		if type != Animation.TYPE_ROTATION_3D:
			continue
		var made := clip.add_track(type)
		clip.track_set_path(made, NodePath("Stand/Skeleton3D:" + source.track_get_path(track).get_subname(0)))
		var count := source.track_get_key_count(track)
		for key in count:
			if key % 8 == 0 or key == count - 1:
				clip.rotation_track_insert_key(made, source.track_get_key_time(track, key) / source.length, source.track_get_key_value(track, key))
	return clip


func _still(source: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = 1.0
	for track in source.get_track_count():
		if source.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var made := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(made, source.track_get_path(track))
			clip.rotation_track_insert_key(made, 0.0, source.track_get_key_value(track, 0))
	return clip


func _knob(clip: Animation, knobs: Dictionary) -> Animation:
	for knob: String in knobs:
		var track := clip.add_track(Animation.TYPE_VALUE)
		clip.track_set_path(track, NodePath(".:" + knob))
		for key: Array in knobs[knob]:
			clip.track_insert_key(track, key[0], key[1])
	return clip


func _check(error: int, what: String) -> void:
	if error != OK:
		push_error("make_susanoo_props: %s failed with error %d" % [what, error])
		quit(1)
