extends Node3D
## One check sheet for a Raiden Mei skin, as the battle shows it (a real combatant view, cloth moving):
## top row front, her left and three-quarter back after 3 seconds; bottom row the sword hand, then the back after 1 and 2 seconds.
## Run: CAPTURE_GPU=1 tools/heavy.sh tools/screenshot.sh <out.png> res://pipeline/raiden_mei/look_shots.tscn 200 --skin=<skin id>
## The film copy of the project leaves out pipeline/: first copy look_shots.* into <copy>/pipeline/raiden_mei/, and add --skipdraw=0.

const VIEW := preload("res://game/battle/combatant_view.tscn")
const BATTLE := "res://content/presentation/battle_presentation.tres"
const STAGE := "res://content/stages/dirt_duel.tres"
const CHARACTER := "res://content/characters/raiden_mei.tres"
const FOV := 25.0
const WIDE := Vector2i(640, 720)
const SMALL := Vector2i(640, 360)
const EYE_ABOVE := 0.25  # the camera looks slightly down, never up

var _camera: Camera3D
var _sheet: CanvasLayer
var _clock := 0.0


func _ready() -> void:
	var skin_id := "raiden_mei_default"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin_id = arg.trim_prefix("--skin=")
	var stage := load(STAGE) as StageData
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
	_sheet = CanvasLayer.new()
	_sheet.visible = false
	add_child(_sheet)
	var view: CombatantView = VIEW.instantiate()
	add_child(view)
	var unit := Combatant.from_character(load(CHARACTER) as CharacterData, 0)
	unit.skin = load("res://content/skins/%s.tres" % skin_id)
	view.setup(unit, load(BATTLE) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3(0, 0, 5))
	_run.call_deferred(view)


func _process(delta: float) -> void:
	_clock += delta


func _run(view: CombatantView) -> void:
	var body := Vector3(0, 0.9, 0)
	await _until(1.0)
	await _cell(body, 2.1, 160.0, SMALL, Vector2i(640, 720))
	await _until(2.0)
	await _cell(body, 2.1, 200.0, SMALL, Vector2i(1280, 720))
	await _until(3.0)
	await _cell(body, 2.1, 0.0, WIDE, Vector2i(0, 0))
	await _cell(body, 2.1, 90.0, WIDE, Vector2i(640, 0))
	await _cell(body, 2.1, 135.0, WIDE, Vector2i(1280, 0))
	var skeleton := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("LeftHand")).origin
	await _cell(hand, 0.55, 55.0, SMALL, Vector2i(0, 720))
	_sheet.visible = true


func _until(seconds: float) -> void:
	while _clock < seconds:
		await get_tree().process_frame


## `height` metres fill a cell; `yaw` 0 is in front of her, 90 is her left.
func _cell(look: Vector3, height: float, yaw: float, size: Vector2i, at: Vector2i) -> void:
	_sheet.visible = false
	var window := Vector2(get_viewport().get_visible_rect().size)
	var distance := height * window.y / size.y / (2.0 * tan(deg_to_rad(FOV) / 2.0))
	_camera.position = look + Vector3(0, EYE_ABOVE, distance).rotated(Vector3.UP, deg_to_rad(yaw))
	_camera.look_at(look)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var scale := image.get_height() / window.y
	var cut := Vector2i(Vector2(size) * scale)
	var part := image.get_region(Rect2i((image.get_size() - cut) / 2, cut))
	part.resize(size.x, size.y)
	var rect := TextureRect.new()
	rect.texture = ImageTexture.create_from_image(part)
	rect.position = at
	_sheet.add_child(rect)
