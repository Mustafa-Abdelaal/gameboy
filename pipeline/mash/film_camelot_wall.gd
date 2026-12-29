extends SceneTree
## Stills of the Lord Camelot wall beside the reference pictures. Start it like this:
##   CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/mash/film_camelot_wall.gd --name=/abs/folder --refs=/abs/stills [--only=front,arena]
## Saves <view>.png, compare.png (reference left, ours right) and arena.png (the wall in the dirt arena behind four heroes).

const DIR := "res://assets/effects/mash/camelot/"
## view: reference file, camera from, looks at, up-and-down angle of the lens (degrees), sky
const VIEWS := {
	front = ["wall_front_flat.jpg", Vector3(1.76, 6.31, 20.1), Vector3(1.76, 6.31, 0.0), 12.0, Color(0.27, 0.47, 0.53)],
	below = ["wall_from_below_depth.jpg", Vector3(-2.8, 0.9, 8.6), Vector3(3.8, 6.2, 0.0), 44.0, Color(0.45, 0.62, 0.72)],
	long = ["wall_long_side_view.jpg", Vector3(-9.0, 9.0, 27.0), Vector3(5.5, 10.4, 0.0), 34.0, Color(0.06, 0.06, 0.07)],
	gate = ["gate_and_magic_circle.jpg", Vector3(0.0, 3.0, 9.2), Vector3(0.0, 5.15, 0.0), 45.0, Color(0.012, 0.012, 0.018)],
	corridor = ["game_gate_corridor.jpg", Vector3(0.0, 3.2, 8.0), Vector3(0.0, 4.25, 0.0), 50.0, Color(0.02, 0.022, 0.07)],
	close = ["", Vector3(1.3, 6.2, 3.4), Vector3(0.45, 6.35, 0.0), 32.0, Color(0.27, 0.47, 0.53)],  # no reference: is the paint sharp
}
const CELL := Vector2i(854, 480)
const BAY := 3.2

var _args := {}
var _out := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_args[arg.get_slice("=", 0).trim_prefix("--")] = arg.substr(arg.find("=") + 1)
	_run.call_deferred()


func _run() -> void:
	_out = _args.get("name", "user://")
	DirAccess.make_dir_recursive_absolute(_out)
	var only: PackedStringArray = _args.get("only", "").split(",", false)
	await _alone(only)
	if _args.has("refs") and only.is_empty():
		_compare()
	if only.is_empty() or "arena" in only:
		await _arena()
	quit()


func _alone(only: PackedStringArray) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var look: Resource = load("res://content/lighting/dirt_duel.tres")
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.65, 0.85)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = look.get("agx_white")
	environment.tonemap_agx_contrast = look.get("agx_contrast")
	environment.glow_enabled = true
	for value: String in ["intensity", "strength", "bloom", "hdr_threshold"]:
		environment.set("glow_" + value, look.get("glow_" + value))
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -52, 0)
	sun.light_color = Color(0.93, 0.97, 1.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	stage.add_child(sun)
	var camera := Camera3D.new()
	stage.add_child(camera)
	for view: String in VIEWS:
		if not only.is_empty() and view not in only:
			continue
		var seen: Array = VIEWS[view]
		var model := _model(view)
		stage.add_child(model)
		environment.background_color = seen[4]
		camera.fov = seen[3]
		camera.look_at_from_position(seen[1], seen[2])
		await _save(view, 8)
		model.queue_free()
		await process_frame
	stage.queue_free()
	await process_frame


## The whole scene for the two gate views; a plain run of bays for the other three.
func _model(view: String) -> Node3D:
	if view in ["gate", "corridor"]:
		var whole: Node3D = (load(DIR + "camelot_wall.tscn") as PackedScene).instantiate()
		(whole.get_node("MagicCircle") as Node3D).visible = view == "gate"
		return whole
	var run := Node3D.new()
	var one := load(DIR + "camelot_bay.tscn") as PackedScene
	for i in range(-3, 12):
		var bay: Node3D = one.instantiate()
		bay.position.x = BAY * i
		run.add_child(bay)
	return run


func _save(view: String, frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.save_png(_out.path_join(view + ".png"))
	print("film_camelot_wall: saved ", view, " ", picture.get_size())


func _compare() -> void:
	var sheet := Image.create(CELL.x * 2 + 8, (CELL.y + 8) * (VIEWS.size() - 1) - 8, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	var row := 0
	for view: String in VIEWS:
		if VIEWS[view][0] == "":
			continue
		var pictures := [Image.load_from_file(String(_args["refs"]).path_join(VIEWS[view][0])),
				Image.load_from_file(_out.path_join(view + ".png"))]
		for side in 2:
			var picture: Image = pictures[side]
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, CELL), Vector2i(side * (CELL.x + 8), row * (CELL.y + 8)))
		row += 1
	sheet.save_png(_out.path_join("compare.png"))
	print("film_camelot_wall: saved compare")


func _arena() -> void:
	var golden: Resource = load("res://content/encounters/golden.tres")
	golden.set("stage", load("res://content/stages/dirt_duel.tres"))  # daylight; in memory only
	var setup: GDScript = load("res://game/run/run_setup.gd")
	setup.set("fixed_encounter", &"golden")
	var squad: Array[CharacterData] = []
	for hero: String in ["mash", "saber", "archer", "mydei"]:
		squad.append(load("res://content/characters/%s.tres" % hero) as CharacterData)
	setup.set("squad", squad)
	setup.set("picked_squad", true)
	var battle: Node = (load("res://game/battle/battle.tscn") as PackedScene).instantiate()
	root.add_child(battle)
	current_scene = battle
	RenderingServer.render_loop_enabled = false
	for i in 150:
		await process_frame
	var views: Dictionary = battle.get("views")
	for layer in battle.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var party := Vector3.ZERO
	var foes := Vector3.ZERO
	var count := Vector2.ZERO
	var mash: Node3D = null
	for unit: Object in battle.get("sim").get("party"):
		if views.has(unit.get("key")) and not unit.get("in_back_row"):
			var view := views[unit.get("key")] as Node3D
			view.visible = true
			if mash == null:
				mash = view
			party += view.global_position
			count.x += 1.0
	for unit: Object in battle.get("sim").get("enemies"):
		if views.has(unit.get("key")):
			foes += (views[unit.get("key")] as Node3D).global_position
			count.y += 1.0
	party /= maxf(count.x, 1.0)
	foes /= maxf(count.y, 1.0)
	var way := ((foes - party) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	var wall: Node3D = (load(DIR + "camelot_wall.tscn") as PackedScene).instantiate()
	battle.add_child(wall)
	wall.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)), party - way * 3.0)
	(wall.get_node("Corridor") as Node3D).visible = false
	# Mash stands at the foot of the tower, for scale
	mash.global_position = wall.to_global(Vector3(3.0, 0.0, 0.95))
	print("film_camelot_wall: party ", party, " foes ", foes, " heroes ", count.x)
	var camera := Camera3D.new()
	camera.fov = 50.0
	battle.add_child(camera)
	var middle := wall.global_position
	camera.look_at_from_position(middle + way * 15.0 + side * 6.0 + Vector3.UP * 2.6, middle + Vector3.UP * 3.6)
	camera.make_current()
	await _save("arena", 10)
