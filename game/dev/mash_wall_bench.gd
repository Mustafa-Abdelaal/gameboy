extends Node3D
## Shows Mash's barrier and castle (content/presentation/fx_schedules/mash_ultimate_wall.tres) round four heroes in the
## golden battle's arena, from about the cameras of her ultimate, and saves a picture of each moment. Invisible capture only:
## tools/screenshot.sh <folder>/last.png res://game/dev/mash_wall_bench.tscn 100000 --out=<folder> [--moments=full_1,far_3] [--sheet=<png>]

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var schedule: FxSchedule
@export var heroes: Array[PackedScene] = []
## Which of them casts it, counted from 0.
@export var caster := 1

## Name -> [seconds after the blow, camera]. A camera: [degrees round her (180 = in front), metres, height, look height, view angle].
const FULL := [110.0, 3.4, 1.3, 1.2, 40.0]
const FAR := [160.0, 14.0, 1.6, 4.0, 51.0]
const HOME := []
const MOMENTS := {
	"full_1": [0.2, FULL], "full_2": [0.55, FULL],
	"far_0": [0.6, FAR], "far_1": [1.0, FAR], "far_2": [1.2, FAR], "far_3": [1.6, FAR], "far_4": [1.9, FAR], "far_5": [2.03, FAR],
	"home_1": [0.7, HOME], "home_2": [2.15, HOME]}

var _camera := Camera3D.new()
var _bodies: Array[Node3D] = []


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=")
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
	add_child(_camera)
	_camera.make_current()
	var ahead := battle.party_slot_spacing.cross(Vector3.DOWN).normalized()
	for i in heroes.size():
		var body: Node3D = heroes[i].instantiate()
		add_child(body)
		body.position = battle.party_center + battle.party_slot_spacing * (i - (heroes.size() - 1) * 0.5)
		body.rotation.y = atan2(ahead.x, ahead.z)
		var player := body.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player != null:
			for clip in player.get_animation_list():
				if clip.ends_with("_idle"):
					player.play(clip)
					break
		_bodies.append(body)
	_run(args)


func _run(args: Dictionary) -> void:
	var out: String = args.get("out", "user://mash_wall")
	DirAccess.make_dir_recursive_absolute(out)
	var wanted: PackedStringArray = args.get("moments", ",".join(MOMENTS.keys())).split(",")
	for moment in wanted:
		_look(MOMENTS[moment][1])
		var player := FxSchedulePlayer.new()
		add_child(player)
		for i in 5:
			await get_tree().process_frame
		player.play(schedule, _bodies[caster], _bodies[0], [] as Array[Node3D], _camera, [] as Array[Node])
		for i in int(round(MOMENTS[moment][0] * 30.0)):
			await get_tree().process_frame
		player.process_mode = Node.PROCESS_MODE_DISABLED     # the moment stands still while it is drawn
		_draw(true)
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(moment + ".png"))
		_draw(false)
		player.queue_free()
		print("mash_wall_bench: %s" % moment)
	if args.has("sheet"):
		_sheet(out, wanted, args["sheet"])
	print("mash_wall_bench: RESULT ok")
	get_tree().quit()


## All the pictures on one, two beside each other.
func _sheet(folder: String, names: PackedStringArray, path: String) -> void:
	var size := Vector2i(960, 540)
	var sheet := Image.create(size.x * 2, size.y * ceili(names.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in names.size():
		var picture := Image.load_from_file(folder.path_join(names[i] + ".png"))
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		@warning_ignore("integer_division")
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(i % 2, i / 2) * size)
	sheet.save_png(path)


func _look(shot: Array) -> void:
	if shot.is_empty():
		_camera.fov = battle.camera_fov
		_camera.position = battle.camera_position
		_camera.look_at(battle.camera_look_at)
		return
	var at := _bodies[caster].position
	var way := (_bodies[caster].basis.z).rotated(Vector3.UP, deg_to_rad(shot[0] + 180.0))
	_camera.fov = shot[4]
	_camera.position = at + way * shot[1] + Vector3.UP * shot[2]
	_camera.look_at(at + Vector3.UP * shot[3])


func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
