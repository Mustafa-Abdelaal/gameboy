extends SceneTree
## Stills of the imported model: tools/heavy.sh tools/capture_clip_script.sh pipeline/kurama/sheet.gd --out=/abs/folder
## Writes kurama_body.png (waiting clip above, resting pose below; front, side, back) kurama_balls.png
## and kurama_hands.png (all six hands: palms above, backs below).

## Per hand: its middle, where the palm looks, where the fingers point (three left arms, then three right ones).
const HANDS := [
	[Vector3(0.655, 2.45, -0.183), Vector3(0.6, -0.75, 0.28), Vector3(0.088, 0.173, 0.009)],
	[Vector3(0.956, 2.09, -0.183), Vector3(-0.63, 0.29, 0.72), Vector3(0.174, 0.085, 0.016)],
	[Vector3(1.04, 1.94, -0.045), Vector3(-0.44, 0.47, -0.77), Vector3(0.139, 0.093, 0.068)],
	[Vector3(-0.437, 2.58, -0.218), Vector3(-0.92, -0.27, 0.3), Vector3(0.015, 0.191, -0.031)],
	[Vector3(-0.981, 2.1, 0.414), Vector3(0.85, 0.53, 0), Vector3(-0.13, 0.084, 0.068)],
	[Vector3(-1.19, 2.17, -0.253), Vector3(0.85, 0.5, 0.2), Vector3(-0.156, 0.115, 0.001)],
]

var _out := ""
var _frames := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	_run.call_deferred()


## A script error stops _run without ending Godot, so give up after 20 seconds of film time.
func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 600:
		quit(1)
	return false


func _run() -> void:
	await process_frame
	var body := _stage(Vector2i(1800, 1100), Vector3(0, 0, 0), 6.6)
	for row in 2:
		for i in 3:
			var model: Node3D = load("res://assets/characters/kurama/kurama_model.tscn").instantiate()
			model.position = Vector3((i - 1) * 3.6, 0.2 if row == 0 else -3.1, 0)
			model.rotation_degrees.y = [0.0, 90.0, 180.0][i]
			body.add_child(model)
			var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
			if row == 0 and i == 0:
				for clip in player.get_animation_list():
					print("CLIP ", clip, " loop=", player.get_animation(clip).loop_mode)
				print("BONES ", (model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).get_bone_count())
			if row == 0 and player.has_animation(&"Kurama_Idle"):
				player.play(&"Kurama_Idle")
				player.seek(1.0, true)
				player.pause()
	var balls := _stage(Vector2i(1600, 800), Vector3(0, 0, 0), 2.6)
	var names := ["gold", "black"]
	for i in 4:
		var ball: Node3D = load("res://content/presentation/props/kurama_ball_%s.tscn" % names[i / 2]).instantiate()
		ball.position = Vector3(-1.95 + i * 1.3, 0, 0)
		ball.rotation_degrees.y = 0.0 if i % 2 == 0 else 55.0
		balls.add_child(ball)
	var hands: Array[SubViewport] = []
	for i in HANDS.size():
		for back in 2:
			var view := _stage(Vector2i(420, 480), Vector3.ZERO, 0.5)
			var camera: Camera3D = view.get_children().back()
			view.add_child(load("res://assets/characters/kurama/kurama_model.tscn").instantiate())
			camera.near = 0.01
			var side: Vector3 = HANDS[i][1].normalized() * (0.45 if back == 0 else -0.45)
			camera.transform = Transform3D(Basis.looking_at(-side, HANDS[i][2]), HANDS[i][0] + side)
			hands.append(view)
	for n in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := body.get_texture().get_image().save_png(_out.path_join("kurama_body.png"))
	error = maxi(error, balls.get_texture().get_image().save_png(_out.path_join("kurama_balls.png")))
	var sheet := Image.create(420 * HANDS.size(), 960, false, Image.FORMAT_RGBA8)
	for i in hands.size():
		var shot := hands[i].get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(shot, Rect2i(0, 0, 420, 480), Vector2i(420 * (i / 2), 480 * (i % 2)))
	error = maxi(error, sheet.save_png(_out.path_join("kurama_hands.png")))
	print("SHEET ", error)
	quit(error)


## A viewport of its own with a flat grey world, one sun and a flat (no perspective) camera.
func _stage(size: Vector2i, centre: Vector3, height: float) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.32, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 0.8
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = height
	camera.position = centre + Vector3(0, 0, 20)
	view.add_child(camera)
	camera.current = true
	return view
