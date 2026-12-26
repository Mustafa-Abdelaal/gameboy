extends SceneTree
## Proof that FacePlayer works next to a playing body clip, the way the combatant view drives it
## (body clip advance, then FacePlayer.tick). Invisible capture only: tools/anim/face_live.sh.
## Args after "--": --model=res://x.tscn --skin=welt_default --steps=on_moment@ticks,... --out=<png>
##   e.g. --steps=idle@10,hit@6,ultimate@12,victory@20   (moment name, then frames to run before the picture)
## Instead of --steps: --changes=big_grin,surprised [--every=3] [--count=11] [--zoom=1.6]: one row per expression,
## the change from the idle face into it, one picture every so many frames (60 a second).
## Or --gaze=expression:look,...: one picture each, the eyes settled (look = ahead, left, right, down, up, camera
## or glance; left and right are her own).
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
	var steps: PackedStringArray = String(args.get("steps", "")).split(",", false)
	var changes: PackedStringArray = String(args.get("changes", "")).split(",", false)
	var every := int(args.get("every", 3))
	var count_shots := int(args.get("count", 11))
	var zoom := float(args.get("zoom", 1.0))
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
	var face := FacePlayer.create(model, [StringName(args["skin"])] as Array[StringName])
	if face == null:
		printerr("face_live: no face for the skin")
		quit(1)
		return
	var head := skel.find_bone("Head")
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	cam.current = true
	var gazes: PackedStringArray = String(args.get("gaze", "")).split(",", false)
	var columns := count_shots if not changes.is_empty() else maxi(steps.size(), gazes.size())
	var sheet := Image.create(CELL.x * columns, CELL.y * maxi(changes.size(), 1), false, Image.FORMAT_RGB8)
	for row in changes.size():
		face.set_expression(&"neutral", true)
		face.seed_blinks(row)
		face.expect_contacts(PackedFloat32Array([0.0]))
		face.set_swinging(true)  # no blink in the strip
		for c in count_shots:
			if c == 1:
				face.set_expression(StringName(changes[row]))
			for i in every if c > 0 else 1:
				body.advance(STEP / 2.0)
				face.tick(STEP / 2.0)
				skel.advance(STEP / 2.0)
			var at := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, 0.05, 0)
			cam.position = at + Vector3(0, 0, 1) * DISTANCE / zoom
			cam.look_at(at, Vector3.UP)
			await process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot := vp.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, row * CELL.y))
	face.set_swinging(false)
	if not gazes.is_empty():
		await _gaze_strip(gazes, vp, cam, sheet, body, skel, face, zoom)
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
	var was := false
	var count := 0
	var frames := int(float(args.get("blink-seconds", 60.0)) / STEP)
	for i in frames:
		body.advance(STEP)
		face.tick(STEP)
		skel.advance(STEP)
		if face.is_blinking() and not was:
			count += 1
		was = face.is_blinking()
	print("blinks in ", frames * STEP, " s: ", count)
	var err := sheet.save_png(String(args["out"]))
	print("face_live ", args["out"], " err=", err)
	quit(0 if err == OK else 1)


## One picture per "expression:look": the face held from neutral, the eyes moved by EyeGaze.
func _gaze_strip(gazes: PackedStringArray, vp: SubViewport, cam: Camera3D, sheet: Image, body: AnimationPlayer,
		skel: Skeleton3D, face: FacePlayer, zoom: float) -> void:
	var eyes := EyeGaze.create(face, skel)
	if eyes == null:
		printerr("face_live: no eyes for this skin")
		return
	skel.add_child(eyes)
	eyes.seed_glances(1)
	var head := skel.find_bone("Head")
	face.seed_blinks(1)
	face._blink_left = 1000.0  # only the eyes' own blinks
	for c in gazes.size():
		var expression := StringName(gazes[c].get_slice(":", 0))
		var look := gazes[c].get_slice(":", 1)
		var at := (skel.global_transform * skel.get_bone_global_pose(head)).origin + Vector3(0, 0.05, 0)
		var aside := 12.0 if look == "camera" else 0.0
		cam.position = at + Vector3(sin(deg_to_rad(aside)), 0, cos(deg_to_rad(aside))) * DISTANCE / zoom
		cam.look_at(at, Vector3.UP)
		var side: float = {"left": 1.0, "right": -1.0}.get(look, 0.0)
		var point := at + Vector3(side * 2.0, -0.05, 2.0 if side != 0.0 else 3.0)
		if look == "up":
			point += Vector3(0, 1.5, 0)
		eyes.target = func() -> Variant: return point
		var cue: StringName = &"target" if side != 0.0 or look == "up" else StringName(look)
		face.hold(&"neutral", true, 1.0, &"ahead")
		for i in 30:
			body.advance(STEP / 2.0)
			face.tick(STEP / 2.0)
			skel.advance(STEP / 2.0)
			await process_frame
		face.hold(expression, false, 1.0, &"ahead" if look == "glance" else cue)
		for i in 120 if look == "glance" else 40:
			body.advance(STEP / 2.0)
			face.tick(STEP / 2.0)
			skel.advance(STEP / 2.0)
			await process_frame
			if look == "glance" and eyes.is_glancing() and absf(eyes.angles().x) > 3.9:
				break
		print("gaze ", gazes[c], ": angles ", eyes.angles(), " iris ", eyes.iris_size(), " face share ", eyes.face_share())
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var shot := vp.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, 0))
