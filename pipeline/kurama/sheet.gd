extends SceneTree
## Stills of the imported model: tools/heavy.sh tools/capture_clip_script.sh pipeline/kurama/sheet.gd --out=/abs/folder
## Writes kurama_body.png (waiting clip above, resting pose below; front, side, back) and kurama_balls.png.

var _out := ""


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
	_run()


func _run() -> void:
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
	for n in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var error := body.get_texture().get_image().save_png(_out.path_join("kurama_body.png"))
	error = maxi(error, balls.get_texture().get_image().save_png(_out.path_join("kurama_balls.png")))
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
