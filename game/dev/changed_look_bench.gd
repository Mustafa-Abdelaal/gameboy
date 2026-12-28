extends Node3D
## Shows how a hero looks before and after the move that changes it for good (SkinData.changed_look), as a sheet of stills.
## Invisible capture only: tools/screenshot.sh <folder>/last.png res://game/dev/changed_look_bench.tscn 100000 --out=<folder>
##   --shots=<shot>,<shot>,... [--hero=shirou] [--columns=4]
## A shot: name+before|after|flare+front|left|right|back+body|arm|hands[+clip+second[+blade verb]]. Without a clip: the idle.

const FPS := 60.0
const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const SHOTS := "before+before+front+body,after+after+front+body,arm+flare+right+arm"
const SIDES := {"front": 25.0, "left": 90.0, "right": -90.0, "back": 200.0}

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var tile := Vector2i(640, 640)
@export var body_metres := 2.6
@export var arm_metres := 0.85
@export var body_height := 0.95
@export var camera_fov := 40.0
@export var settle_seconds := 1.2


func _ready() -> void:
	var args := {"hero": "shirou", "out": "user://changed_look", "shots": SHOTS, "columns": "4"}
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
	camera.near = 0.02
	camera.make_current()
	_run(args, camera)


func _run(args: Dictionary, camera: Camera3D) -> void:
	var out := String(args["out"])
	DirAccess.make_dir_recursive_absolute(out)
	var pictures: Array[Image] = []
	for shot in String(args["shots"]).split(","):
		pictures.append(await _shoot(shot.split("+"), String(args["hero"]), camera, out))
	var columns := mini(int(args["columns"]), pictures.size())
	var sheet := Image.create(tile.x * columns, tile.y * ceili(pictures.size() / float(columns)), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		sheet.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, tile), Vector2i(i % columns, i / columns) * tile)
	sheet.save_png(out.path_join("sheet.png"))
	print("changed_look_bench: RESULT ok")
	get_tree().quit()


## A fresh fighter for every shot, so nothing of the one before is left on it.
func _shoot(shot: PackedStringArray, hero: String, camera: Camera3D, out: String) -> Image:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % hero), 0), battle)
	view.place(battle.party_center, battle.party_center + Vector3.BACK)
	view.set_changed(shot[1] != "before", true)
	if shot.size() > 6:
		view.play_blades(StringName(shot[6]), 0.0)
	if shot[1] == "flare":
		view.flare_circuits(1.0, settle_seconds * 2.0)
	for i in int(settle_seconds * FPS):
		view.tick(1.0 / FPS)
		await get_tree().process_frame
	if shot.size() > 5:
		view._anim.play(shot[4])
		view._anim.seek(float(shot[5]), true)
		await get_tree().process_frame
		for i in 20:  # the hand closes and the clip switch fades out while the pose stays
			view._anim.seek(float(shot[5]), true)
			view.tick(0.02)
			view._anim.seek(float(shot[5]), true)
	_aim(camera, view, shot[2], shot[3])
	_draw_now(true)
	for i in 4:
		await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_draw_now(false)
	picture.convert(Image.FORMAT_RGB8)
	var side := mini(picture.get_width(), picture.get_height())
	picture = picture.get_region(Rect2i((picture.get_width() - side) / 2, (picture.get_height() - side) / 2, side, side))
	picture.save_png(out.path_join(shot[0] + ".png"))
	picture.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
	view.queue_free()
	return picture


func _aim(camera: Camera3D, view: CombatantView, side: String, what: String) -> void:
	var turn := deg_to_rad(float(SIDES[side]))
	var middle := battle.party_center + Vector3.UP * body_height
	var metres := body_metres
	if what != "body":
		var bones := view._skeleton
		middle = bones.global_transform * bones.get_bone_global_pose(bones.find_bone("RightHand")).origin
		metres = arm_metres * (0.5 if what == "hands" else 1.0)
	camera.global_position = middle + Vector3(sin(turn), 0.12, cos(turn)) * metres
	camera.look_at(middle)


## The screenshot tool stops the drawing until its last frame, to save time; each picture turns it on for itself.
func _draw_now(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
