extends SceneTree
## Renders a contact sheet of one clip of Kiana: N evenly spaced frames, one row per view.
## Needs a display. Use tools/anim_sheet.sh (it converts paths on WSL).
## Args after "--": --clip=custom/Kiana_Idle --out=<png> [--frames=8] [--views=front,side]
## [--model=<res scene>] [--lib=<res AnimationLibrary>, added as "custom"]
## Views: front, side (camera on her right), sideL (her left), back, three (3/4 front-left).

var zoom := 1.0
const CELL := Vector2i(360, 520)


func _initialize() -> void:
	_run.call_deferred()


func _args() -> Dictionary:
	var r := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var p := a.substr(2).split("=", true, 1)
			r[p[0]] = p[1]
	return r


func _run() -> void:
	var args := _args()
	var clip: String = args.get("clip", "Idle")
	var out: String = args.get("out", "user://sheet.png")
	var frames := int(args.get("frames", 8))
	var t_from := float(args.get("from", 0.0))
	var t_to := float(args.get("to", -1.0))
	zoom = float(args.get("zoom", 1.0))
	var views: PackedStringArray = String(args.get("views", "front,side")).split(",")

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
	light.light_energy = 1.0
	vp.add_child(light)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.28, 0.3, 0.34)
	plane.material = fm
	vp.add_child(floor_mesh)
	var model: Node3D = load(String(args.get("model", "res://assets/characters/kiana_model.tscn"))).instantiate()
	vp.add_child(model)
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	if args.has("lib"):
		if ap.has_animation_library(&"custom"):
			ap.remove_animation_library(&"custom")
		ap.add_animation_library(&"custom", load(String(args["lib"])))
	if not ap.has_animation(clip):
		printerr("no clip ", clip, " in ", ap.get_animation_list())
		quit(1)
		return
	var anim := ap.get_animation(clip)
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	cam.current = true

	var sheet := Image.create(CELL.x * frames, CELL.y * views.size(), false, Image.FORMAT_RGB8)
	for f in frames:
		var span := (anim.length if t_to < 0.0 else t_to) - t_from
		var t := t_from + span * float(f) / float(max(frames - 1, 1))
		if anim.loop_mode == Animation.LOOP_LINEAR and t_to < 0.0:
			t = t_from + span * float(f) / float(frames)
		ap.play(clip)
		ap.seek(t, true)
		ap.pause()
		for v in views.size():
			_place_cam(cam, views[v])
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(f * CELL.x, v * CELL.y))
	var err := sheet.save_png(out)
	print("sheet ", out, " err=", err, " len=", anim.length)
	quit(0 if err == OK else 1)


func _place_cam(cam: Camera3D, view: String) -> void:
	var center := Vector3(0, 1.0, 0)
	var dist := 4.8 / zoom
	var dir := Vector3(0, 0, 1)
	match view:
		"front": dir = Vector3(0, 0, 1)
		"side": dir = Vector3(-1, 0, 0)
		"sideL": dir = Vector3(1, 0, 0)
		"back": dir = Vector3(0, 0, -1)
		"three": dir = Vector3(0.6, 0.1, 0.8).normalized()
	cam.position = center + dir * dist
	cam.look_at(center, Vector3.UP)
