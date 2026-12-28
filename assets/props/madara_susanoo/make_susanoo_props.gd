extends SceneTree
## Makes the game's prop scene of Madara's Susanoo from madara_susanoo.glb (make_susanoo.py, beside this file):
##   tools/godot.sh headless --script res://assets/props/madara_susanoo/make_susanoo_props.gd
## Writes meshes, materials and clips into assets/props/madara_susanoo/ and the scene
## content/presentation/props/madara_susanoo.tscn. Clips are named like the prop verbs: appear, hover, fade;
## sign is the pose with hand signs and no blades, raise holds all four blades up, four_blades is his whole heavy attack in
## real seconds (make_four_blades.py works it out and writes four_blades.json). The blades and the torn flames are
## made here: plain flat sheets on the arm bones, drawn by susanoo_blade / susanoo_flame.gdshader. Look numbers only.

const DIR := "res://assets/props/madara_susanoo"
const GLB := DIR + "/madara_susanoo.glb"
const SCENE := "res://content/presentation/props/madara_susanoo.tscn"
const BLOWS := DIR + "/four_blades.json"
const PROP := DIR + "/susanoo_prop.gd"
## A prop cue shows it at this "size": the giant is built in metres, so the scene shrinks it by this.
const SIZE := 5.0
## Where PropPlayer puts a thing "behind_hero": metres behind the hero and up (content/presentation/prop_cues.tres).
const ANCHOR_BACK := 0.7
const ANCHOR_UP := 1.2
## How far behind the hero the middle of its waist stands, metres.
const STAND_BACK := 4.6
## How far it is lifted out of the ground, metres, so that its waist shows.
const LIFT := 1.3
const ARMS: Array[String] = ["FrontL", "FrontR", "BackL", "BackR"]
## mesh name: shader, the order it is drawn in
const LOOKS := {
	"Halo": ["halo", -4],
	"Body": ["body", -3],
	"Flame": ["flame", -2],
	"Outline": ["outline", -1],
	"Lines": ["line", 0],
	"Ribs": ["ribs", 1],
	"Eyes": ["eyes", 2],
	"Blade": ["blade", 3],
	"Trails": ["trail", 2],
	"Motes": ["motes", 4],
}
## The torn flames on each arm, metres. bone, bone at its other end: from, to (shares of that length), half width.
const ARM_FLAMES := {
	"ForeArm": ["Hand", -0.25, 2.35, 2.7],
	"UpperArm": ["ForeArm", -0.05, 1.10, 2.0],
}
## The loose scraps beside the waist, metres: sideways, from, to, half width.
const WAIST_FLAMES: Array[Array] = [[3.0, 0.2, 5.4, 1.2], [-3.0, 0.0, 4.8, 1.3]]
## The torn flames that stand on its shoulders, metres from the chest bone: sideways, from, to, half width.
const SHOULDER_FLAMES: Array[Array] = [[3.5, 0.9, 4.7, 1.25], [-3.5, 0.8, 4.4, 1.25], [2.1, 1.5, 4.0, 0.8], [-2.3, 1.5, 4.2, 0.8]]
## The flames of the back pair of arms are this much of the front pair's width.
const BACK_FLAMES := 0.5
## The eyes fill the outlined rings drawn round them: this much bigger than the model's own.
const EYE_SIZE := 1.24
## How many steps a blade's sheet has along it, so that it can bend.
const BLADE_STEPS := 40
## How big the flames round the arms are while it holds blades (1 = the big ones of the hand signs).
const ARMED_FLAMES := 0.50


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
	stand.position = Vector3(0.0, LIFT - ANCHOR_UP, -(STAND_BACK - ANCHOR_BACK)) / SIZE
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
		var arrays := source.surface_get_arrays(0)
		if key == "Eyes":
			_grow_eyes(arrays)
		var mesh := _save_mesh(arrays, key, key.to_lower())
		total += _triangles(mesh)
		var piece := _piece(bones, root, key, mesh)
		if skin != null:
			var path := "%s/%s_skin.res" % [DIR, key.to_lower()]
			_check(ResourceSaver.save(skin, path, ResourceSaver.FLAG_COMPRESS), path)
			piece.skin = load(path)
			piece.skeleton = NodePath("..")
	total += _sheets(root, stand, bones)
	var blows: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BLOWS))
	# beside the stand, not in it: the giant glides forward in a blow and the light it leaves stays
	var trails := Node3D.new()
	trails.name = "Trails"
	trails.transform = stand.transform
	root.add_child(trails)
	trails.owner = root
	var light := _save_mesh(_swept(blows["trails"]), "Trails", "trails")
	_piece(trails, root, "Trails", light)
	total += _triangles(light)
	_player(root, blows, stand.position, made.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer)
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


func _triangles(mesh: Mesh) -> int:
	return mesh.surface_get_array_index_len(0) / 3


## Hangs the blades and the torn flames on the arms. Gives back how many triangles that is.
func _sheets(root: Node3D, stand: Node3D, bones: Skeleton3D) -> int:
	var total := 0
	var blade := _save_mesh(_sheet(Vector3.ZERO, Vector3.ZERO, 0.0, BLADE_STEPS, 0.9, true), "Blade", "blade")
	for arm in ARMS:
		_piece(_hand(bones, root, arm + "_Blade", arm + "Blade"), root, "Blade", blade)
		total += _triangles(blade)
	for part: String in ARM_FLAMES:
		var look: Array = ARM_FLAMES[part]
		var far := bones.get_bone_rest(bones.find_bone("%s_%s" % [ARMS[0], look[0]])).origin.length()
		for pair: String in ["Front", "Back"]:
			var wide: float = look[3] * (BACK_FLAMES if pair == "Back" else 1.0)
			var mesh := _save_mesh(_sheet(Vector3(0.0, far * look[1], 0.0), Vector3(0.0, far * look[2], 0.0), wide, 8, 0.8, false), "Flame", "flame_%s_%s" % [pair.to_lower(), part.to_lower()])
			for side: String in ["L", "R"]:
				_piece(_hand(bones, root, "%s%s_%s" % [pair, side, part], "%s%s%sFlame" % [pair, side, part]), root, "Flame", mesh)
				total += _triangles(mesh)
	for i in WAIST_FLAMES.size():
		var look: Array = WAIST_FLAMES[i]
		var mesh := _save_mesh(_sheet(Vector3(look[0], look[1], 0.0), Vector3(look[0], look[2], 0.0), look[3], 8, 0.3, false), "Flame", "flame_waist%d" % i)
		_piece(stand, root, "WaistFlame%d" % i, mesh)
		total += _triangles(mesh)
	for i in SHOULDER_FLAMES.size():
		var look: Array = SHOULDER_FLAMES[i]
		var mesh := _save_mesh(_sheet(Vector3(look[0], look[1], -0.6), Vector3(look[0] * 1.15, look[2], -0.9), look[3], 8, 0.6, false), "Flame", "flame_shoulder%d" % i)
		_piece(_hand(bones, root, "Chest", "ShoulderFlame%d" % i), root, "ShoulderFlame%d" % i, mesh)
		total += _triangles(mesh)
	return total


func _hand(bones: Skeleton3D, root: Node3D, bone: String, title: String) -> BoneAttachment3D:
	var hand := BoneAttachment3D.new()
	hand.name = title
	bones.add_child(hand)
	hand.owner = root
	hand.bone_name = bone
	return hand


## A flat strip whose points all lie on its middle line; its shader spreads it. What each value means is in the shaders.
func _sheet(from: Vector3, to: Vector3, half_width: float, steps: int, birth: float, burst: bool) -> Array:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var births := PackedVector2Array()
	var faces := PackedInt32Array()
	for i in steps + 1:
		for across in 2:
			points.append(from.lerp(to, float(i) / steps))
			colors.append(Color(across, float(i) / steps, half_width / 8.0))
	for i in steps:
		var a := i * 2
		faces.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	if burst:
		var a := points.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			points.append(from)
			colors.append(Color(corner.x, corner.y, 1.0))
		faces.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	uvs.resize(points.size())
	uvs.fill(Vector2(absf(from.x) + half_width, 0.0))
	births.resize(points.size())
	births.fill(Vector2(0.0, birth))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = births
	arrays[Mesh.ARRAY_INDEX] = faces
	return arrays


## Each of the four eyes grows about its own middle: left or right, front or back.
func _grow_eyes(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var boxes := {}
	for p in points:
		var eye := Vector2(signf(p.x), signf(p.z))
		boxes[eye] = (boxes[eye] as AABB).expand(p) if boxes.has(eye) else AABB(p, Vector3.ZERO)
	for i in points.size():
		var middle := (boxes[Vector2(signf(points[i].x), signf(points[i].z))] as AABB).get_center()
		points[i] = Vector3(lerpf(middle.x, points[i].x, EYE_SIZE), lerpf(middle.y, points[i].y, EYE_SIZE), points[i].z)
	arrays[Mesh.ARRAY_VERTEX] = points


func _save_mesh(arrays: Array, key: String, file: String) -> ArrayMesh:
	var look: Array = LOOKS[key]
	var material := ShaderMaterial.new()
	material.shader = load("%s/susanoo_%s.gdshader" % [DIR, look[0]])
	material.render_priority = look[1]
	var material_path := "%s/susanoo_%s.tres" % [DIR, look[0]]
	_check(ResourceSaver.save(material, material_path), material_path)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, load(material_path))
	# arms and blades reach far from the rest pose: never cut the giant away at the picture's edge
	mesh.custom_aabb = AABB(Vector3(-14.0, -4.0, -14.0), Vector3(28.0, 24.0, 28.0))
	var path := "%s/%s.res" % [DIR, file]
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


func _player(root: Node3D, blows: Dictionary, stand: Vector3, source: AnimationPlayer) -> void:
	var library := AnimationLibrary.new()
	var hover := _pose_clip(source.get_animation(&"hover"))
	library.add_animation(&"hover", hover)
	library.add_animation(&"sign", _pose_clip(source.get_animation(&"sign")))
	library.add_animation(&"raise", _pose_clip(source.get_animation(&"raise")))
	library.add_animation(&"appear", _still(hover))
	library.add_animation(&"fade", _still(hover))
	var whole := {"build": [[0.0, 1.0]], "dissolve": [[0.0, 0.0]], "blades": [[0.0, 1.0]], "flames": [[0.0, ARMED_FLAMES]], "moment": [[0.0, -10.0]]}
	_knobs(library.get_animation(&"hover"), whole, {})
	_knobs(library.get_animation(&"raise"), whole, {})
	_knobs(library.get_animation(&"sign"), whole, {"blades": [[0.0, 0.0]], "flames": [[0.0, 1.0]]})
	_knobs(library.get_animation(&"appear"), whole, {"build": [[0.0, 0.0], [0.92, 1.0], [1.0, 1.0]]})
	_knobs(library.get_animation(&"fade"), whole, {"dissolve": [[0.0, 0.0], [1.0, 1.0]]})
	library.add_animation(&"four_blades", _blows_clip(blows, stand))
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


## The heavy attack: every bone at every frame, the glide of the whole giant, and the sliders.
func _blows_clip(blows: Dictionary, stand: Vector3) -> Animation:
	var clip := Animation.new()
	var fps: float = blows["fps"]
	clip.length = blows["length"]
	var glide := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(glide, NodePath("Stand"))
	for i in (blows["glide"] as Array).size():
		clip.position_track_insert_key(glide, i / fps, stand + Vector3(0.0, 0.0, blows["glide"][i]) / SIZE)
	for bone: String in blows["bones"]:
		_turns(clip, bone, blows["bones"][bone], fps)
	for bone: String in blows["held"]:
		_turns(clip, bone, [blows["held"][bone]], fps)
	_knobs(clip, blows["knobs"], {})
	_knobs(clip, {"moment": [[0.0, 0.0], [clip.length, clip.length]]}, {})
	return clip


func _turns(clip: Animation, bone: String, keys: Array, fps: float) -> void:
	var track := clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(track, NodePath("Stand/Skeleton3D:" + bone))
	for i in keys.size():
		var q: Array = keys[i]
		clip.rotation_track_insert_key(track, i / fps, Quaternion(q[0], q[1], q[2], q[3]).normalized())


## The surfaces the falling blades sweep. UV: the second of the clip, and the share along the blade. UV2: seconds since the trail began.
func _swept(trails: Array) -> Array:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var since := PackedVector2Array()
	var faces := PackedInt32Array()
	for trail: Array in trails:
		var wide: int = (trail[0][1] as Array).size()
		var first := points.size()
		for row in trail.size():
			for k in wide:
				var p: Array = trail[row][1][k]
				points.append(Vector3(p[0], p[1], p[2]))
				uvs.append(Vector2(trail[row][0], float(k) / (wide - 1)))
				since.append(Vector2(trail[row][0] - trail[0][0], 0.0))
		for row in trail.size() - 1:
			for k in wide - 1:
				var a := first + row * wide + k
				faces.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = since
	arrays[Mesh.ARRAY_INDEX] = faces
	return arrays


func _still(source: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = 1.0
	for track in source.get_track_count():
		if source.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var made := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(made, source.track_get_path(track))
			clip.rotation_track_insert_key(made, 0.0, source.track_get_key_value(track, 0))
	return clip


## One track per slider of susanoo_prop.gd: what `own` says, and what `usual` says for the others.
func _knobs(clip: Animation, usual: Dictionary, own: Dictionary) -> void:
	for knob: String in usual:
		var track := clip.add_track(Animation.TYPE_VALUE)
		clip.track_set_path(track, NodePath(".:" + knob))
		for key: Array in own.get(knob, usual[knob]):
			clip.track_insert_key(track, key[0], key[1])


func _check(error: int, what: String) -> void:
	if error != OK:
		push_error("make_susanoo_props: %s failed with error %d" % [what, error])
		quit(1)
