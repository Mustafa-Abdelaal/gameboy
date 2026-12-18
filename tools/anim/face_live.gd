extends SceneTree
## Proof that FacePlayer works next to a playing body clip, the way the combatant view drives it
## (body clip advance, then FacePlayer.tick). Invisible capture only: tools/anim/face_live.sh.
## Args after "--": --model=res://x.tscn --skin=welt_default --steps=on_moment@ticks,... --out=<png>
##   e.g. --steps=idle@10,hit@6,ultimate@12,victory@20   (moment name, then frames to run before the picture)
## Also prints how many times the blink started over --blink-seconds=<n> of idle (default 60).

const FOV := 18.0
const DISTANCE := 1.0
const CELL := Vector2i(300, 360)
const STEP := 1.0 / 30.0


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
	var steps: PackedStringArray = String(args["steps"]).split(",")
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
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25, 20, 0)
	vp.add_child(light)
	var model: Node3D = (load(String(args["model"])) as PackedScene).instantiate()
	vp.add_child(model)
	var body := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	body.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skel.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var idle := StringName(args.get("body", "imported/Ani_StandBy"))
	if not body.has_animation(idle):
		printerr("face_live: no body clip ", idle, " in ", body.get_animation_list())
		quit(1)
		return
	body.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
	body.play(idle)
	var face := FacePlayer.create(model, StringName(args["skin"]))
	if face == null:
		printerr("face_live: no face for the skin")
		quit(1)
		return
	var head := skel.find_bone("Head")
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var sheet := Image.create(CELL.x * steps.size(), CELL.y, false, Image.FORMAT_RGB8)
	for c in steps.size():
		var moment := StringName(steps[c].get_slice("@", 0))
		var ticks := int(steps[c].get_slice("@", 1))
		face.on_moment(moment)
		for i in ticks:
			body.advance(STEP)
			face.tick(STEP)
			skel.advance(STEP)
		print("moment ", moment, " after ", ticks, " frames: expression ", face.current_expression())
		var center := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, 0.03, 0)
		cam.position = center + Vector3(0, 0, 1) * DISTANCE / 1.3
		cam.look_at(center, Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, 0))
	# blinks over a stretch of idle: count how often the blink player starts
	face.on_moment(&"idle")
	var blink := model.find_child("FaceBlinkPlayer", true, false) as AnimationPlayer
	var was := false
	var count := 0
	var frames := int(float(args.get("blink-seconds", 60.0)) / STEP)
	for i in frames:
		body.advance(STEP)
		face.tick(STEP)
		skel.advance(STEP)
		if blink.is_playing() and not was:
			count += 1
		was = blink.is_playing()
	print("blinks in ", frames * STEP, " s: ", count)
	var err := sheet.save_png(String(args["out"]))
	print("face_live ", args["out"], " err=", err)
	quit(0 if err == OK else 1)
