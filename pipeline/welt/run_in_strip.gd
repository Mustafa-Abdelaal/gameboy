extends SceneTree
## A side view of a hero's battle entrance, one row per moment, the camera standing still, with a floor line marked
## every half metre: the way to see that the planted foot does not move. Run through the capture route:
##   tools/heavy.sh tools/capture_clip_script.sh pipeline/welt/run_in_strip.gd --hero=welt --out=/abs/strip.png

const TIMES: Array[float] = [0.0, 0.17, 0.34, 0.5, 0.66, 0.82, 0.95, 1.07, 1.19, 1.35, 1.55, 1.9]
const COLUMNS := 2
const METRES_HIGH := 2.3
const CENTRE_Z := -1.3


var _frames := 0


func _initialize() -> void:
	_run.call_deferred()


## Ends the program when a script error stopped _run before its quit().
func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 600:
		quit(1)
	return false


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var hero: String = args.get("--hero", "")
	var dir := "res://assets/characters/%s/%s_" % [hero, hero]
	var model := (load(dir + "model.tscn") as PackedScene).instantiate()
	root.add_child(model)
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	if not player.has_animation_library(&"imported"):
		player.add_animation_library(&"imported", load(dir + "imported.res"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 60.0, 0.0)
	root.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.55, 0.57, 0.62)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color.WHITE
	air.environment.ambient_light_energy = 0.5
	root.add_child(air)
	for i in range(-8, 5):
		var mark := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.6, 0.005, 0.02)
		mark.mesh = box
		mark.position = Vector3(0.0, 0.0, i * 0.5)
		root.add_child(mark)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = METRES_HIGH
	camera.position = Vector3(-6.0, METRES_HIGH * 0.45, CENTRE_Z)
	camera.rotation_degrees = Vector3(0.0, -90.0, 0.0)  # looks along +x: the hero runs to the right
	root.add_child(camera)
	camera.make_current()
	var sheet: Image
	for n in TIMES.size():
		player.play(&"imported/Run_In")
		player.seek(TIMES[n], true)
		player.pause()
		for wait in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(shot.get_width() / 2, shot.get_height() / 2)
		if sheet == null:
			sheet = Image.create(shot.get_width() * COLUMNS, shot.get_height() * ceili(TIMES.size() / float(COLUMNS)), false, Image.FORMAT_RGB8)
		sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()),
				Vector2i(shot.get_width() * (n % COLUMNS), shot.get_height() * (n / COLUMNS)))
	sheet.save_png(args["--out"])
	print("run_in_strip: ", args["--out"])
	quit()
