extends Node3D
## Shows a hero drawing the traced weapons of the skin (`traced_pair`) and breaking them, as a sheet of pictures. Invisible capture only:
## tools/screenshot.sh <folder>/last.png res://game/dev/trace_bench.tscn 100000 --out=<folder> [--hero=shirou] [--side=front|left|right|back]
##   [--clip=imported/x --time=0.5]  the pose, else the idle   [--moments=trace_0.10,trace_0.50,shatter_0.10]  seconds after the cue
## Writes one picture a moment and sheet.png.

const FPS := 60.0
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const MOMENTS := "trace_0.05,trace_0.15,trace_0.25,trace_0.35,trace_0.50,trace_1.00,shatter_0.03,shatter_0.10,shatter_0.20,shatter_0.35,shatter_0.55,shatter_0.80"
const SIDES := {"front": 25.0, "left": 90.0, "right": -90.0, "back": 200.0}

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var tile := Vector2i(640, 640)
@export var columns := 6
@export var camera_metres := 2.3
@export var camera_height := 1.15
@export var camera_fov := 40.0


func _ready() -> void:
	var args := {"hero": "shirou", "out": "user://trace_bench", "side": "front", "moments": MOMENTS}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	var root := Node3D.new()
	add_child(root)
	var env := WorldEnvironment.new()
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	StageBuilder.build(stage, root, env, sun)
	var light := LightingDirector.new()
	add_child(light)
	light.bind(env, sun, root)
	light.set_base(stage.lighting)
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = camera_fov
	camera.make_current()
	_run(args, camera)


func _run(args: Dictionary, camera: Camera3D) -> void:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % args["hero"]), 0), battle)
	view.place(battle.party_center, battle.party_center + Vector3.BACK)
	var turn := deg_to_rad(float(SIDES[args["side"]]))
	var middle := battle.party_center + Vector3.UP * camera_height
	camera.global_position = middle + Vector3(sin(turn), 0.1, cos(turn)) * camera_metres
	camera.look_at(middle)
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var pictures: Array[Image] = []
	var verb := ""
	var now := 0.0
	for moment in String(args["moments"]).split(","):
		var parts := moment.split("_")
		if parts[0] != verb:
			verb = parts[0]
			now = 0.0
			await _pose(view, args, 0.3)
			view.play_blades(StringName(verb), 0.0)
		while now < float(parts[1]) - 0.001:
			now += 1.0 / FPS
			view.tick(1.0 / FPS)
			await _pose(view, args, 0.0)
		_draw_now(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		_draw_now(false)
		picture.convert(Image.FORMAT_RGB8)
		var side := mini(picture.get_width(), picture.get_height())
		picture = picture.get_region(Rect2i((picture.get_width() - side) / 2, (picture.get_height() - side) / 2, side, side))
		picture.save_png(out.path_join(moment + ".png"))
		picture.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		pictures.append(picture)
	var sheet := Image.create(tile.x * mini(columns, pictures.size()), tile.y * ceili(pictures.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		sheet.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, tile), Vector2i(i % columns, i / columns) * tile)
	sheet.save_png(out.path_join("sheet.png"))
	print("trace_bench: RESULT ok")
	get_tree().quit()


## The body in the asked pose (its fingers and springs still run), or `settle` seconds of its idle.
func _pose(view: CombatantView, args: Dictionary, settle: float) -> void:
	for i in int(settle * FPS):
		view.tick(1.0 / FPS)
		await get_tree().process_frame
	if args.has("clip"):
		view._anim.play(args["clip"])
		view._anim.seek(float(args.get("time", "0")), true)
	await get_tree().process_frame


## The screenshot tool stops the drawing until its last frame, to save time; each picture turns it on for itself.
func _draw_now(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
