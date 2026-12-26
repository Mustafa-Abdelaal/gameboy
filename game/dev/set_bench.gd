extends Node3D
## Shows a set (content/presentation/stage_sets/) in the golden battle's arena with its hero standing in it, from the set's
## own views, as pictures and one sheet. Invisible capture only:
## tools/screenshot.sh <folder>/last.png res://game/dev/set_bench.tscn 100000 --out=<folder> --set=unlimited_blade_works --hero=shirou
##   [--cost=200]   also the mean frame time, draw calls and triangles with the set closed and open, from one camera
##   [--moments=open_0.2_horizon,open_0.5_horizon,idle_1.0_wide]   state, share of it (seconds for one that loops), view

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const FPS := 60.0

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var tile := Vector2i(960, 540)
@export var columns := 2

var _share := 0.0


func _ready() -> void:
	var args := {"out": "user://set_bench", "set": "unlimited_blade_works", "hero": "shirou", "moments": "idle_1.0_wide"}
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
	camera.make_current()
	_run(args, camera, root)


func _run(args: Dictionary, camera: Camera3D, root: Node3D) -> void:
	var view: CombatantView = VIEW_SCENE.instantiate()
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % args["hero"]), 0), battle)
	view.place(battle.party_center, battle.enemy_center)
	var player := StageSetPlayer.new()
	add_child(player)
	var scene: PackedScene = load(StageSet.scene_path(StringName(args["set"]), StringName(args["hero"])))
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var pictures: Array[Image] = []
	for moment in String(args["moments"]).split(","):
		var parts := moment.split("_")
		player.stop()
		_share = 0.0
		var loops := parts[0] == "idle"
		var lines := PackedStringArray(["0>1000 %s" % parts[0]])
		player.launch(scene, SetPath.parse(lines), func() -> float: return _share * 1000.0, battle.enemy_center, battle.party_center, 0.0, [root] as Array[Node])
		_share = 0.5 if loops else float(parts[1])
		var pose := player.view(StringName(parts[2] + "_to"))
		camera.global_position = pose.position
		camera.look_at(pose.look)
		camera.fov = pose.fov
		for i in int(float(parts[1]) * FPS) if loops else 20:
			await get_tree().process_frame
		_draw_now(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		_draw_now(false)
		picture.convert(Image.FORMAT_RGB8)
		picture.save_png(out.path_join(moment + ".png"))
		print("set_bench: %s, %d draw calls, %d triangles" % [moment, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		picture.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		pictures.append(picture)
	var sheet := Image.create(tile.x * mini(columns, pictures.size()), tile.y * ceili(pictures.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		sheet.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, tile), Vector2i(i % columns, i / columns) * tile)
	sheet.save_png(out.path_join("sheet.png"))
	if args.has("cost"):
		player.stop()
		await _cost("closed", int(args["cost"]))
		player.launch(scene, SetPath.parse(PackedStringArray(["0>1000 idle"])), func() -> float: return _share * 1000.0,
				battle.enemy_center, battle.party_center, 0.0, [root] as Array[Node])
		_share = 0.5  # tune-ok
		await _cost("open", int(args["cost"]))
	print("set_bench: RESULT ok")
	get_tree().quit()


## What `frames` frames cost from where the camera stands now. Software rendering: compare the two lines, not the ms.
func _cost(label: String, frames: int) -> void:
	_draw_now(true)
	for i in 20:  # tune-ok
		await RenderingServer.frame_post_draw
	var from := Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
	print("set_bench: cost %s, %.2f ms a frame over %d frames, %d draw calls, %d triangles" % [label,
			(Time.get_ticks_usec() - from) / 1000.0 / maxi(frames, 1), frames,  # tune-ok
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	_draw_now(false)


## The screenshot tool stops the drawing until its last frame, to save time; each picture turns it on for itself.
func _draw_now(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
