extends SceneTree
## Stills of Madara's two meteors, beside the anime's own pictures. Start it like this:
##   CAPTURE_GPU=0 CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/madara/film_meteor.gd --name=/abs/folder [--only=far,close]
## Saves <view>.png in that folder.

const PLACE := "res://assets/effects/madara/meteor/"
const UP := Vector3(0.0, 0.25, 0.0)
## view: rock name -> [middle, then the values that are not the usual ones], camera [from, to, opening angle]
const VIEWS := {
	anime_1353 = {second = [Vector3(0, 68, 0), {stream = UP, haze = 0.42}], clouds = [Vector3.ZERO, {open = 1.0, radius = 85.0}], first = [Vector3(-19, -150, 45), {trail = 0.0, day = 0.7}],
		cam = [Vector3(0, -150, 180), Vector3(0, -17, 0), 36.0]},
	far = {first = [Vector3(0, 150, 0), {stream = UP}], cam = [Vector3(0, 0, 230), Vector3(0, 120, 0), 45.0]},
	below = {first = [Vector3(0, 80, 0), {stream = UP}], cam = [Vector3(6, 0, 14), Vector3(0, 60, 0), 70.0]},
	close = {first = [Vector3.ZERO, {trail = 0.0}], cam = [Vector3(-34, 20, 62), Vector3(-20, 16, 50), 45.0]},
	both = {first = [Vector3(-6, -61, 0), {}], second = [Vector3(6, 87, 0), {}], cam = [Vector3(0, -4, 78), Vector3(0, 0, 0), 42.0]},
	second_below = {second = [Vector3(0, 110, 0), {stream = UP}], cam = [Vector3(-10, 0, 20), Vector3(0, 90, 0), 70.0]},
	cracks = {first = [Vector3(-6, -61, 0), {crack = 0.45}], second = [Vector3(6, 82, 0), {}], cam = [Vector3(0, -4, 78), Vector3(0, -6, 0), 42.0]},
	broken_a = {first = [Vector3.ZERO, {crack = 1.0, broken = 0.12}], cam = [Vector3(-60, 20, 170), Vector3.ZERO, 45.0]},
	broken_b = {first = [Vector3.ZERO, {crack = 1.0, broken = 0.6}], cam = [Vector3(-60, 20, 200), Vector3.ZERO, 45.0]},
	broken_near = {first = [Vector3.ZERO, {crack = 1.0, broken = 0.7}], cam = [Vector3(-70, 60, 110), Vector3(10, 10, 0), 50.0]},
	second_broken = {second = [Vector3.ZERO, {crack = 1.0, broken = 0.4}], cam = [Vector3(60, -30, 270), Vector3.ZERO, 45.0]},
	clouds_a = {clouds = [Vector3.ZERO, {open = 0.0}], cam = [Vector3(0, -100, 160), Vector3(0, 0, 0), 48.0]},
	clouds_b = {first = [Vector3(0, 57, 0), {stream = UP}], clouds = [Vector3.ZERO, {open = 0.12}], cam = [Vector3(0, -100, 160), Vector3(0, 0, 0), 48.0]},
	clouds_c = {first = [Vector3(0, 48, 0), {stream = UP}], clouds = [Vector3.ZERO, {open = 0.6}], cam = [Vector3(0, -100, 160), Vector3(0, 0, 0), 48.0]},
	clouds_d = {first = [Vector3(0, 10, 0), {stream = UP, haze = 0.12}], clouds = [Vector3.ZERO, {open = 1.0}], cam = [Vector3(0, -100, 160), Vector3(0, -10, 0), 48.0]},
}

var _args := {}


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	var out: String = _args.get("name", "user://")
	DirAccess.make_dir_recursive_absolute(out)
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.10, 0.33, 0.74)
	sky.sky_horizon_color = Color(0.42, 0.65, 0.93)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.sky_top_color
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_SKY
	environment.environment.sky = Sky.new()
	environment.environment.sky.sky_material = sky
	root.add_child(environment)
	var camera := Camera3D.new()
	camera.far = 2000.0
	root.add_child(camera)
	var things := {}
	for thing: String in ["first", "second", "clouds"]:
		if ResourceLoader.exists(PLACE + thing + "_bumps.jpg") or thing == "clouds":
			things[thing] = (load(PLACE + "meteor_%s.tscn" % thing) as PackedScene).instantiate()
			root.add_child(things[thing])
	var usual := {crack = 0.0, broken = 0.0, haze = 0.0, day = 1.0, trail = 1.0, stream = Vector3(0, -0.08, 0), open = 0.0}
	RenderingServer.render_loop_enabled = false
	var only: PackedStringArray = _args.get("only", "").split(",", false)
	for view: String in VIEWS:
		if not only.is_empty() and view not in only:
			continue
		var seen: Dictionary = VIEWS[view]
		for thing: String in things:
			things[thing].visible = seen.has(thing)
			if not seen.has(thing):
				continue
			things[thing].position = seen[thing][0]
			for key: String in usual:
				if key in things[thing]:
					things[thing].set(key, seen[thing][1].get(key, usual[key]))
			if thing == "clouds":
				things[thing].radius = seen[thing][1].get("radius", 60.0)
		camera.look_at_from_position(seen.cam[0], seen.cam[1])
		camera.fov = seen.cam[2]
		# only the last frames are drawn: on the processor each one takes seconds
		for i in 30:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var picture := root.get_texture().get_image()
		picture.save_png(out.path_join(view + ".png"))
		print("film_meteor: saved ", view, " ", picture.get_size())
	quit()
