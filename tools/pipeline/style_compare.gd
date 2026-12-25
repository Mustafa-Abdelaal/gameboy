extends Node3D
## Pictures for tools/pipeline/style_fit.py: one character standing in Idle on a plain stage, full body
## and head, same camera and light every time. Run through tools/pipeline/style_compare.sh.
##   --mode=original   keep pictures of the hero as he is now (run BEFORE style_fit)
##   --mode=compare    original | styled | Welt, side by side, saved to --out

const VIEW := preload("res://game/battle/combatant_view.tscn")
const BATTLE := "res://content/presentation/battle_presentation.tres"
const CELL := Vector2i(640, 1080)
const HEAD := Vector2i(640, 640)
const FOV := 25.0
const SETTLE := 6

var _args := {}
var _camera: Camera3D


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() == 2:
			_args[parts[0]] = parts[1]
	var stage := load("res://content/stages/%s.tres" % _args.get("stage", "dirt_duel")) as StageData
	var root := Node3D.new()
	var env := WorldEnvironment.new()
	var sun := DirectionalLight3D.new()
	add_child(root)
	add_child(env)
	add_child(sun)
	StageBuilder.build(stage, root, env, sun)
	var light := LightingDirector.new()
	add_child(light)
	light.bind(env, sun, root)
	light.set_base(stage.lighting)
	_camera = Camera3D.new()
	_camera.fov = FOV
	add_child(_camera)
	_camera.make_current()
	_run.call_deferred()


func _run() -> void:
	var id: String = _args["id"]
	var parts: String = _args["parts"]
	if _args.get("mode", "compare") == "original":
		var shots := await _shots(id)
		shots[0].save_png("%s/%s_original_full.png" % [parts, id])
		shots[1].save_png("%s/%s_original_head.png" % [parts, id])
	else:
		var columns := [
			[Image.load_from_file("%s/%s_original_full.png" % [parts, id]), Image.load_from_file("%s/%s_original_head.png" % [parts, id])],
			await _shots(id),
			await _shots("welt"),
		]
		var sheet := Image.create(CELL.x * columns.size(), CELL.y + HEAD.y, false, Image.FORMAT_RGB8)
		for i in columns.size():
			var full: Image = columns[i][0]
			var head: Image = columns[i][1]
			full.convert(Image.FORMAT_RGB8)
			head.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(full, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * i, 0))
			sheet.blit_rect(head, Rect2i(Vector2i.ZERO, HEAD), Vector2i(CELL.x * i, CELL.y))
		sheet.save_png(_args["out"])
	get_tree().quit(0)


## [full body, head close-up] of one hero in his default skin.
func _shots(id: String) -> Array[Image]:
	var view: CombatantView = VIEW.instantiate()
	view.auto_tick = false
	add_child(view)
	var character := "res://content/characters/%s.tres" % id
	var unit: Combatant
	if ResourceLoader.exists(character):
		unit = Combatant.from_character(load(character) as CharacterData, 0)
	else:  # a model with a skin but no hero entry yet
		unit = Combatant.new()
		unit.key = StringName(id)
		unit.skin = load("res://content/skins/%s_default.tres" % id)
	view.setup(unit, load(BATTLE) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3(0, 0, 5))
	for i in SETTLE:
		view.tick(0.1)
		await get_tree().process_frame
	var full := await _shot(Vector3(0, 1.0, 0), 2.3, CELL)
	var skeleton := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var bone := skeleton.find_bone("Head")
	var head_at := skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	var head := await _shot(head_at + Vector3(0, 0.07, 0), 0.55, HEAD)
	view.queue_free()
	await get_tree().process_frame
	return [full, head]


func _shot(look: Vector3, height: float, size: Vector2i) -> Image:
	var window := Vector2(get_viewport().get_visible_rect().size)
	# `height` metres fill the cut-out, which is size.y of the window's height
	var distance := height * window.y / size.y / (2.0 * tan(deg_to_rad(FOV) / 2.0))
	_camera.position = look + Vector3(0, 0, distance).rotated(Vector3.UP, deg_to_rad(float(_args.get("yaw", "20"))))
	_camera.look_at(look)
	for i in SETTLE:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	return image.get_region(Rect2i((image.get_size() - size) / 2, size))
