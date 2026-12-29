extends Node3D
## Stills of the scenery of Madara's ultimate, from its own cameras, in a real arena with Madara and three enemies.
## Invisible capture only:
##   tools/heavy.sh tools/screenshot.sh <folder>/last.png res://game/dev/tengai_bench.tscn 100000 --out=<folder> --moments=tilt_0.1,land_0.4
## A moment is <shot>_<share of it>, or <shot>_<share>_<x:y:z:look x:look y:look z:fov> to try another camera. --stage=<id>: another arena.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const HERO := "res://content/characters/madara.tres"
const ENEMY := "res://content/enemies/%s.tres"
const LIGHT := "res://content/lighting/madara_ultimate.tres"
const SET := "res://content/presentation/stage_sets/madara_tengai.tscn"

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var tile := Vector2i(960, 540)
@export var columns := 3

var _share := 0.0


func _ready() -> void:
	var args := {"out": "user://tengai", "moments": "tilt_0.1"}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	if args.has("stage"):
		stage = load("res://content/stages/%s.tres" % args["stage"])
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
	light.set_base(load(LIGHT))
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	_run(args, camera, root)


func _stand(who: Combatant, at: Vector3, to: Vector3) -> void:
	var view: CombatantView = VIEW_SCENE.instantiate()
	add_child(view)
	view.setup(who, battle)
	view.place(at, to)


func _run(args: Dictionary, camera: Camera3D, root: Node3D) -> void:
	_stand(Combatant.from_character(load(HERO), 0), battle.party_center, battle.enemy_center)
	for i in 3:
		var side := (i - 1) * 2.4
		_stand(Combatant.from_enemy(load(ENEMY % args.get("enemy", "aml_minion02")), i, i), battle.enemy_center + Vector3.RIGHT * side, battle.party_center + Vector3.RIGHT * side)
	var player := StageSetPlayer.new()
	add_child(player)
	var scene: PackedScene = load(SET)
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var pictures: Array[Image] = []
	for moment in String(args["moments"]).split(","):
		var parts := moment.split("_")
		player.stop()
		_share = 0.0
		player.launch(scene, SetPath.parse(PackedStringArray(["0>1000 %s" % parts[0]])), func() -> float: return _share * 1000.0,
				battle.enemy_center, battle.party_center, 0.0, [root] as Array[Node])
		_share = minf(float(parts[1]), 0.99)
		for i in 20:
			await get_tree().process_frame
		var pose := player.view(StringName(parts[0] + "_to"))
		if parts.size() > 2:  # another camera to try
			var n := parts[2].split_floats(":")
			pose = CameraPose.make(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), 0.0, n[6])
		camera.global_position = pose.position
		camera.look_at(pose.look)
		camera.fov = pose.fov
		_draw_now(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		_draw_now(false)
		picture.convert(Image.FORMAT_RGB8)
		print("bench: ", moment)
		picture.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		pictures.append(picture)
	var sheet := Image.create(tile.x * mini(columns, pictures.size()), tile.y * ceili(pictures.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		sheet.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, tile), Vector2i(i % columns, i / columns) * tile)
	sheet.save_png(out.path_join("sheet.png"))
	print("bench: RESULT ok")
	get_tree().quit()


func _draw_now(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
