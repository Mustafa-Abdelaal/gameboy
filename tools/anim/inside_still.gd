extends SceneTree
## Still pictures of inside-the-body faults (inside_check.gd): the hero at the worst moment, a red ball where the
## deepest point is, seen from two sides. One Godot start for all of them. Needs a renderer:
##   tools/heavy.sh tools/capture_clip_script.sh tools/anim/inside_still.gd --cases=/abs/cases.json --out=/abs/folder
## cases: [{"hero", "clip", "time", "at": [x,y,z] (from clip_check.py --report), "name": "file name", "text"}]

const PoseLib := preload("res://tools/anim/pose_lib.gd")
const CELL := Vector2i(640, 800)


func _initialize() -> void:
	_run.call_deferred()


func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return ""


func _run() -> void:
	var cases: Array = JSON.parse_string(FileAccess.get_file_as_string(_arg("cases")))
	var vp := SubViewport.new()
	vp.size = CELL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.55, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 25, 0)
	vp.add_child(light)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var dot := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.022
	ball.height = 0.044
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(1, 0.05, 0.05)
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.no_depth_test = true
	red.render_priority = 100
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = red
	dot.mesh = ball
	vp.add_child(dot)
	for c: Dictionary in cases:
		var cid := String(c["hero"])
		var model := (load("res://assets/characters/%s/%s_model.tscn" % [cid, cid]) as PackedScene).instantiate() as Node3D
		vp.add_child(model)
		var skel: Skeleton3D = PoseLib.find_skeleton(model)
		_weapons(cid, String(c["clip"]), float(c["time"]), skel)
		for ap: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
			if ap.has_animation(String(c["clip"])):
				ap.play(String(c["clip"]))
				ap.seek(float(c["time"]), true)
				ap.pause()
		for i in 3:
			await process_frame
		var at := Vector3(c["at"][0], c["at"][1], c["at"][2])
		var mark := skel.global_transform * at
		dot.global_position = mark
		var hips := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Hips")).origin
		var mid := Vector3(hips.x, 0.9, hips.z)
		var side := 1.0 if mark.x >= hips.x else -1.0
		var sheet := Image.create(CELL.x * 2, CELL.y, false, Image.FORMAT_RGBA8)
		# whole body from the front quarter, then close up from further round that side
		var views := [[mid, 30.0 * side, 3.9, 0.15], [mark, 55.0 * side, 1.5, 0.3]]
		for v in views.size():
			var target: Vector3 = views[v][0]
			var dir := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(float(views[v][1])))
			cam.position = target + dir * float(views[v][2]) + Vector3.UP * float(views[v][3])
			cam.look_at(target)
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var shot := vp.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * v, 0))
		var path := "%s/%s.png" % [_arg("out"), c["name"]]
		sheet.save_png(path)
		print("STILL ", path, " ", c.get("text", ""))
		model.free()
	quit(0)


## The skin's weapons, hung in the hands as inside_check.gd measures them.
func _weapons(cid: String, clip: String, time: float, skel: Skeleton3D) -> void:
	var skin: Resource = load("res://content/skins/%s_default.tres" % cid)
	var only: Array = skin.get("weapon_shown_in")
	if not only.is_empty() and not StringName(clip) in only:
		return
	for row: Array in [["weapon_scene", "weapon_offset", "weapon_rotation_degrees", "RightHand"],
			["offhand_weapon_scene", "offhand_weapon_offset", "offhand_weapon_rotation_degrees", "LeftHand"]]:
		var scene: PackedScene = skin.get(row[0])
		if scene == null:
			continue
		var holder := BoneAttachment3D.new()
		holder.bone_name = row[3]
		skel.add_child(holder)
		var node := scene.instantiate() as Node3D
		holder.add_child(node)
		node.position = skin.get(row[1])
		node.rotation_degrees = skin.get(row[2])
		# an idle variation that puts the right weapon away (on the back) for this moment
		for v: Resource in skin.get("idle_variations"):
			if row[3] != "RightHand" or String(v.get("clip")) != clip or v.get("weapon_bone") == &"":
				continue
			if time >= float(v.get("weapon_from")) and time < float(v.get("weapon_until")):
				holder.bone_name = v.get("weapon_bone")
				node.position = v.get("weapon_offset")
				node.rotation_degrees = v.get("weapon_rotation_degrees")
