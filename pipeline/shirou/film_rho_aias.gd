extends SceneTree
## Stills of Shirou's Rho Aias, beside the anime's own pictures. Start it like this:
##   CAPTURE_RES=1280x720 tools/heavy.sh tools/capture_clip_script.sh pipeline/shirou/film_rho_aias.gd --name=/abs/folder [--refs=/abs/references] [--only=front,battle]
## Saves <view>.png in that folder (and strip.png, in_battle.png); with --refs also compare.png (anime on the left, ours on the right).
## `battle` stands it in front of four heroes in the dirt arena (battle.png from the battle's camera, battle_side.png).

const SCENE := "res://assets/effects/shirou/rho_aias/rho_aias.tscn"
const DARK := Color(0.045, 0.012, 0.07)
const BRIGHT := Color(0.72, 0.82, 0.95)
## view: how far open, how far broken, camera from, background, how far the camera leans (degrees). The cameras stand as in the anime's shots.
const VIEWS := {
	front = [1.0, 0.0, Vector3(0, 0, 5.2), DARK, 0.0],
	side = [1.0, 0.0, Vector3(5.6, -1.0, 3.5), DARK, 24.0],
	behind = [1.0, 0.0, Vector3(0.0, -0.6, -6.0), DARK, 0.0],
	half = [0.5, 0.0, Vector3(0, 0, 6.0), DARK, 0.0],
	bright = [1.0, 0.0, Vector3(0, 0, 7.4), BRIGHT, 0.0],
}
## strip.png: these moments, in seconds after the start (`show_at`), six to a row
const MOMENTS: Array[float] = [0.1, 0.24, 0.42, 0.51, 0.6, 0.9, 1.1, 1.35, 1.7, 2.1, 2.27, 2.34]
## compare.png, a row each: reference file, the cut out of it, our view
const ROWS := [
	["d2_rho_aias_full_flower_large.jpg", Rect2i(0, 44, 854, 480), "front"],
	["d3_rho_aias_side_and_back_large.jpg", Rect2i(0, 44, 854, 480), "side"],
	["d3_rho_aias_side_and_back_large.jpg", Rect2i(854, 44, 854, 480), "behind"],
	["d1_rho_aias_opening_archer.jpg", Rect2i(1152, 296, 384, 200), "half"],
]
const CELL := Vector2i(854, 480)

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
	if only.is_empty():
		_sheet("strip", MOMENTS.map(func(at: float) -> String: return "at_%.2f" % at), 6, 380)
	if _args.has("refs"):
		_compare()
	if only.is_empty() or "battle" in only:
		await _battle()
	quit()


func _alone(only: PackedStringArray) -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	_light_like_battle(environment.environment)
	stage.add_child(environment)
	var camera := Camera3D.new()
	camera.fov = 36.0
	stage.add_child(camera)
	var shield: Node3D = (load(SCENE) as PackedScene).instantiate()
	stage.add_child(shield)
	for view: String in VIEWS:
		if not only.is_empty() and view not in only:
			continue
		var seen: Array = VIEWS[view]
		shield.set("open", seen[0])
		shield.set("broken", seen[1])
		environment.environment.background_color = seen[3]
		camera.look_at_from_position(seen[2], Vector3.ZERO)
		camera.rotate_object_local(Vector3.BACK, deg_to_rad(seen[4]))
		await _save(view, 20)
	if only.is_empty() or "strip" in only:
		environment.environment.background_color = DARK
		camera.look_at_from_position(Vector3(2.2, 0.3, 5.6), Vector3.ZERO)
		for at in MOMENTS:
			shield.call("show_at", at)
			await _save("at_%.2f" % at, 4)
	stage.queue_free()
	await process_frame


## The battle's own colours (AgX tone mapping) and glow, so a colour that is right here is right there.
func _light_like_battle(environment: Environment) -> void:
	var look: Resource = load("res://content/lighting/dirt_duel.tres")
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_agx_white = look.get("agx_white")
	environment.tonemap_agx_contrast = look.get("agx_contrast")
	environment.adjustment_enabled = true
	environment.adjustment_saturation = look.get("saturation")
	environment.glow_enabled = true
	for value: String in ["intensity", "strength", "bloom", "hdr_threshold"]:
		environment.set("glow_" + value, look.get("glow_" + value))


func _save(view: String, frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.save_png(_out.path_join(view + ".png"))
	print("film_rho_aias: saved ", view, " ", picture.get_size())


## Puts views together into one picture, `across` to a row.
func _sheet(sheet_name: String, names: Array, across: int, wide := 0) -> void:
	var first := Image.load_from_file(_out.path_join(names[0] + ".png"))
	var size := first.get_size() / across if wide == 0 else Vector2i(wide, wide * first.get_height() / first.get_width())
	var sheet := Image.create(size.x * across, size.y * ceili(float(names.size()) / across), false, Image.FORMAT_RGB8)
	for i in names.size():
		var picture := Image.load_from_file(_out.path_join(names[i] + ".png"))
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(i % across, i / across) * size)
	sheet.save_png(_out.path_join(sheet_name + ".png"))


func _compare() -> void:
	var sheet := Image.create(CELL.x * 2 + 8, (CELL.y + 8) * ROWS.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for i in ROWS.size():
		var ref := Image.load_from_file(String(_args["refs"]).path_join(ROWS[i][0])).get_region(ROWS[i][1])
		var ours := Image.load_from_file(_out.path_join(ROWS[i][2] + ".png"))
		var pictures := [ref, ours]
		for side in 2:
			var picture: Image = pictures[side]
			picture.convert(Image.FORMAT_RGB8)
			var fit := minf(float(CELL.x) / picture.get_width(), float(CELL.y) / picture.get_height())
			picture.resize(roundi(picture.get_width() * fit), roundi(picture.get_height() * fit), Image.INTERPOLATE_LANCZOS)
			var at := Vector2i(side * (CELL.x + 8), i * (CELL.y + 8)) + (CELL - picture.get_size()) / 2
			sheet.fill_rect(Rect2i(Vector2i(side * (CELL.x + 8), i * (CELL.y + 8)), CELL), Color.BLACK)
			sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), at)
	sheet.save_png(_out.path_join("compare.png"))
	print("film_rho_aias: saved compare")


func _battle() -> void:
	var golden: Resource = load("res://content/encounters/golden.tres")
	golden.set("stage", load("res://content/stages/dirt_duel.tres"))  # daylight; in memory only
	var setup: GDScript = load("res://game/run/run_setup.gd")
	setup.set("fixed_encounter", &"golden")
	var squad: Array[CharacterData] = []
	for hero: String in ["shirou", "saber", "archer", "mydei"]:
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
	for key: Variant in views:
		var view := views[key] as Node3D
		view.visible = true  # the battle hides the others while one hero picks a target
	var party := Vector3.ZERO
	var foes := Vector3.ZERO
	var count := Vector2.ZERO
	for unit: Object in battle.get("sim").get("party"):
		if views.has(unit.get("key")) and not unit.get("in_back_row"):
			party += (views[unit.get("key")] as Node3D).global_position
			count.x += 1.0
	for unit: Object in battle.get("sim").get("enemies"):
		if views.has(unit.get("key")):
			foes += (views[unit.get("key")] as Node3D).global_position
			count.y += 1.0
	party /= maxf(count.x, 1.0)
	foes /= maxf(count.y, 1.0)
	var way := (foes - party) * Vector3(1, 0, 1)
	way = way.normalized()
	var shield: Node3D = (load(SCENE) as PackedScene).instantiate()
	battle.add_child(shield)
	shield.global_position = party + way * 1.8 + Vector3.UP * 2.1
	shield.look_at(shield.global_position + way, Vector3.UP, true)
	shield.set("open", 1.0)
	print("film_rho_aias: party ", party, " foes ", foes, " heroes ", count.x)
	await _save("battle", 20)
	await _measure(shield)
	var camera := Camera3D.new()
	camera.fov = 45.0
	battle.add_child(camera)
	var side := way.cross(Vector3.UP)
	camera.look_at_from_position(party + side * 8.5 + way * 4.5 + Vector3.UP * 2.6, party + way * 1.0 + Vector3.UP * 1.6)
	camera.make_current()
	await _save("battle_side", 10)
	_sheet("in_battle", ["battle", "battle_side"], 1)


## Prints how long the graphics card needs for a picture (milliseconds, middle of 60) with and without the shield.
func _measure(shield: Node3D) -> void:
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	for shown: bool in [true, false, true, false]:
		shield.visible = shown
		var times: Array[float] = []
		for i in 70:
			await RenderingServer.frame_post_draw
			if i >= 10:
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		times.sort()
		print("film_rho_aias: shield ", "shown" if shown else "hidden", " %.2f ms at " % times[times.size() / 2], root.size)
	shield.visible = true
