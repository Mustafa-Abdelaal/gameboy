extends SceneTree
## Still pictures of one hero for a splash card: transparent background, the battle's look, any pose of any clip.
## Use tools/anim/render_splash.sh. Args after "--":
##   --skin=res://content/skins/x.tres  --shots=<json file>
## The json is {"defaults": {...}, "shots": [{...}, ...]}; a shot takes the defaults it does not set itself:
##   out (png path), clip ("custom/Name", one of the model's own libraries), t (seconds),
##   size (px, default 2048), yaw / pitch / roll (camera, degrees; yaw 0 = in front, pitch < 0 = from below),
##   fov, zoom, pan [x, y] (shares of the picture), face (expression id), face_the_camera (turns the head to the lens),
##   aim {"Name": [x, y, z]} (turns the bone so it points that way; +x = the picture's right seen from the front,
##   +z = towards the front; parents first), weapon_move [x, y, z] / weapon_turn [x, y, z] (metres and degrees: the
##   held weapon stays as the clip holds it, then moves by this, whatever the aimed arm does),
##   bones {"Name": [x, y, z]} (degrees added to the pose), hide / show ["node name" or "Holder/node" under the skeleton],
##   key [colour, energy, pitch, yaw], fill [...], rim [...] (rim yaw 180 = from behind), ambient,
##   toon (true: turns the model's plain materials into two-tone ones),
##   blades (true: the skin's traced pair is in its hands, fingers closed round the grips)

const PoseLib := preload("res://tools/anim/pose_lib.gd")
## The bones the picture is framed by.
const FRAME_BONES := ["Head", "Hips", "LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "LeftFoot", "RightFoot",
		"LeftToes", "RightToes", "LeftLowerLeg", "RightLowerLeg", "LeftShoulder", "RightShoulder"]
## For "aim": the joint a bone points at (part of its name -> the same part of the next one's).
const NEXT_JOINT := [["UpperArm", "LowerArm"], ["LowerArm", "Hand"], ["Hand", "MiddleProximal"], ["UpperLeg", "LowerLeg"],
		["LowerLeg", "Foot"], ["Proximal", "Intermediate"], ["Intermediate", "Distal"], ["Metacarpal", "Proximal"]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			args[p[0]] = p[1]
	var skin := load(String(args.get("skin", ""))) as SkinData
	skin = skin.worn() if skin != null else null
	var spec = JSON.parse_string(FileAccess.get_file_as_string(String(args.get("shots", ""))))
	if skin == null or not spec is Dictionary:
		printerr("render_splash: need --skin=<skin.tres> and --shots=<json>")
		quit(1)
		return
	var failed := false
	for shot: Dictionary in spec["shots"]:
		var s: Dictionary = (spec.get("defaults", {}) as Dictionary).duplicate()
		s.merge(shot, true)
		failed = not await _shot(skin, s) or failed
	quit(1 if failed else 0)


func _shot(skin: SkinData, s: Dictionary) -> bool:
	var size := int(s.get("size", 2048))
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var ambient := float(s.get("ambient", 0.55))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = ambient
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key := _light(vp, s.get("key", ["#fff6ee", 1.0, -30, 25]))
	_light(vp, s.get("fill", ["#aab4ff", 0.25, -5, -60]))
	var rim := _light(vp, s.get("rim", ["#ffd070", 2.0, -20, 150]))
	key.shadow_enabled = true
	# the toon shaders read the stage's rim and ambient from these
	var rim_color := rim.light_color.srgb_to_linear()
	RenderingServer.global_shader_parameter_set(&"toon_rim_color", Vector4(rim_color.r, rim_color.g, rim_color.b, rim.light_energy))
	RenderingServer.global_shader_parameter_set(&"toon_rim_dir", rim.basis.z.normalized())
	RenderingServer.global_shader_parameter_set(&"toon_ambient", Vector3.ONE * ambient * 0.5)

	var model := skin.model_scene.instantiate() as Node3D
	vp.add_child(model)
	var skel := PoseLib.find_skeleton(model)
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var clip := StringName(s.get("clip", skin.anim_idle))
	if player == null or not player.has_animation(clip):
		printerr("render_splash: no clip '", clip, "'; the model has ", player.get_animation_list() if player else [])
		vp.queue_free()
		return false
	var weapon: Node3D = null
	if skin.weapon_scene != null:
		var holder := BoneAttachment3D.new()
		holder.bone_name = "RightHand"
		skel.add_child(holder)
		weapon = skin.weapon_scene.instantiate() as Node3D
		weapon.position = skin.weapon_offset
		weapon.rotation_degrees = skin.weapon_rotation_degrees
		holder.add_child(weapon)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if skin.toon_preset != null:
		ToonLook.apply(meshes, skin.toon_preset, skin.recolour)
	elif bool(s.get("toon", false)):
		_two_tone(meshes)
	player.play(clip)
	player.seek(float(s.get("t", 0.0)), true)
	player.pause()
	var face := FacePlayer.create(model, skin.lineage_ids())
	if face != null and s.has("face"):
		face.set_expression(StringName(s["face"]), true)
		face.tick(0.02)
	await process_frame  # the weapon takes the clip's place before any arm is turned
	var held := weapon.global_transform if weapon != null else Transform3D.IDENTITY
	var aim: Dictionary = s.get("aim", {})
	for bone: String in aim:
		_aim(skel, bone, _vector(aim[bone]).normalized())
	if weapon != null and (s.has("weapon_move") or s.has("weapon_turn")):
		var degrees := _vector(s.get("weapon_turn", [0, 0, 0]))
		weapon.top_level = true
		weapon.global_transform = Transform3D(Basis.from_euler(degrees * (PI / 180.0)) * held.basis,
				held.origin + _vector(s.get("weapon_move", [0, 0, 0])))
	var bones: Dictionary = s.get("bones", {})
	for bone: String in bones:
		var i := skel.find_bone(bone)
		if i < 0:
			printerr("render_splash: no bone ", bone)
			continue
		var r: Array = bones[bone]
		var turn := Quaternion.from_euler(Vector3(deg_to_rad(r[0]), deg_to_rad(r[1]), deg_to_rad(r[2])))
		skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i) * turn)
	for names in ["hide", "show"]:
		for n: String in s.get(names, []):
			# a path under the skeleton ("Holder/thing"), else every node of that name
			var found: Array = [skel.get_node(n)] if skel.has_node(n) else model.find_children(n, "Node3D", true, false)
			for node in found:
				(node as Node3D).visible = names == "show"
	if bool(s.get("blades", false)) and skin.traced_pair != null:
		_hold_blades(skel, player, skin.traced_pair)
	await process_frame
	# face shading follows the head
	var head := skel.find_bone("Head")
	var turned := (skel.global_transform.basis * skel.get_bone_global_pose(head).basis
			* skel.get_bone_global_rest(head).basis.inverse() * skel.global_transform.basis.inverse()).orthonormalized()
	for mesh: MeshInstance3D in meshes:
		mesh.set_instance_shader_parameter("head_forward", turned * Vector3.BACK)
		mesh.set_instance_shader_parameter("head_right", turned * Vector3.LEFT)

	var cam := Camera3D.new()
	cam.fov = float(s.get("fov", 30.0))
	vp.add_child(cam)
	cam.current = true
	var dir := Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(float(s.get("pitch", -8.0)))) \
			.rotated(Vector3.UP, deg_to_rad(float(s.get("yaw", 25.0))))
	var basis := Basis.looking_at(-dir, Vector3.UP)
	basis = basis.rotated(dir, deg_to_rad(float(s.get("roll", 0.0))))
	# fit: the bones (and a bit above the head) as seen by the camera fill the picture
	var points: Array[Vector3] = []
	for name: String in FRAME_BONES:
		var i := skel.find_bone(name)
		if i >= 0:
			points.append(skel.global_transform * skel.get_bone_global_pose(i).origin)
	points.append(skel.global_transform * skel.get_bone_global_pose(head).origin + turned * Vector3.UP * 0.25)
	var mid := Vector3.ZERO
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for p in points:
		var q := Vector2(p.dot(basis.x), p.dot(basis.y))
		low = low.min(q)
		high = high.max(q)
		mid += p / points.size()
	var centre := mid + basis.x * ((low.x + high.x) * 0.5 - mid.dot(basis.x)) + basis.y * ((low.y + high.y) * 0.5 - mid.dot(basis.y))
	var half := maxf(high.x - low.x, high.y - low.y) * 0.5
	var dist := half / tan(deg_to_rad(cam.fov) * 0.5) * 1.15 / float(s.get("zoom", 1.0))
	var pan: Array = s.get("pan", [0, 0])
	var span := 2.0 * dist * tan(deg_to_rad(cam.fov) * 0.5)
	centre -= basis.x * float(pan[0]) * span - basis.y * float(pan[1]) * span
	cam.global_transform = Transform3D(basis, centre + dir * dist)

	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	DirAccess.make_dir_recursive_absolute(String(s["out"]).get_base_dir())
	var err := img.save_png(String(s["out"]))
	print("render_splash ", s["out"], " err=", err)
	vp.queue_free()
	await process_frame
	return err == OK


func _vector(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


## The next joint down a limb or finger, else the bone's first child.
func _next_joint(skel: Skeleton3D, bone: String, i: int) -> int:
	for pair: Array in NEXT_JOINT:
		if pair[0] in bone:
			var next := skel.find_bone(bone.replace(pair[0], pair[1]))
			if next >= 0:
				return next
	var children := skel.get_bone_children(i)
	return -1 if children.is_empty() else children[0]


## Turns `bone` so the line to its next joint points along `way` (the picture's space, not the bone's).
func _aim(skel: Skeleton3D, bone: String, way: Vector3) -> void:
	var i := skel.find_bone(bone)
	var next := _next_joint(skel, bone, i) if i >= 0 else -1
	if next < 0:
		printerr("render_splash: cannot aim bone ", bone)
		return
	var pose := skel.get_bone_global_pose(i)
	var now := (skel.get_bone_global_pose(next).origin - pose.origin).normalized()
	var want := (skel.global_transform.basis.inverse() * way).normalized()
	var parent := skel.get_bone_parent(i)
	var above := skel.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	var local := above.inverse() * (Basis(Quaternion(now, want)) * pose.basis)
	skel.set_bone_pose_rotation(i, local.get_rotation_quaternion())


## The traced weapons as the battle fits them (TracedWeapons), with the grip hands' finger shape.
func _hold_blades(skel: Skeleton3D, player: AnimationPlayer, pair: TracedPair) -> void:
	for hand: Array in [["RightHand", pair.right_weapon, pair.right_offset, pair.right_rotation_degrees],
			["LeftHand", pair.left_weapon, pair.left_offset, pair.left_rotation_degrees]]:
		if hand[1] == null:
			continue
		var holder := BoneAttachment3D.new()
		holder.bone_name = hand[0]
		skel.add_child(holder)
		var weapon := (hand[1] as PackedScene).instantiate() as Node3D
		weapon.position = hand[2]
		weapon.rotation_degrees = hand[3]
		holder.add_child(weapon)
	if pair.grip_clip != &"" and player.has_animation(pair.grip_clip):
		var grip := GripHands.new()
		skel.add_child(grip)
		grip.learn(skel, player.get_animation(pair.grip_clip), pair.grip_clip_second)
		for side in GripHands.SIDES:
			grip.close(side, true, 0.0)
		grip.snap()


## [colour, energy, pitch, yaw]; yaw 0 shines from the front.
func _light(vp: SubViewport, spec: Array) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.light_color = Color(String(spec[0]))
	light.light_energy = float(spec[1])
	light.rotation_degrees = Vector3(float(spec[2]), float(spec[3]), 0)
	vp.add_child(light)
	return light


func _two_tone(meshes: Array) -> void:
	for mesh: MeshInstance3D in meshes:
		if mesh.mesh == null:
			continue
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i) as BaseMaterial3D
			if mat == null:
				continue
			mat = mat.duplicate()
			mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mat.roughness = 0.25    # a narrow step between light and shade
			mat.metallic = 0.0
			mesh.set_surface_override_material(i, mat)
