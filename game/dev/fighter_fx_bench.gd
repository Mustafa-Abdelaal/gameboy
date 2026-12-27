extends Node3D
## The fighters' effects bench: real heroes, a real clip and ready-made effects in the golden battle's arena, saved as one
## strip of frames. Run through tools/fighter_fx_bench.sh (invisible capture), which explains the arguments.

const VIEW := preload("res://game/battle/combatant_view.tscn")
const SETTLE_FRAMES := 6

@export var stage: StageData
@export var battle: BattlePresentationConfig
@export var target_at := Vector3(0.6, 0.0, -1.6)
## The way from the attacker to the target, as in fx_bench.
@export var way := Vector3(3.3, 0.0, 0.4)
@export var camera_fov := 37.5
@export var columns := 4
## Frames of the clip that play before the first picture, so blends and cloth are in.
@export var run_in := 30

var _args := {}
var _actor: CombatantView
var _target: CombatantView
var _camera: Camera3D
var _started := false
var _most := Vector3i.ZERO  # drawn layers, bits, lamps


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var cut := a.trim_prefix("--").split("=", true, 1)
		_args[cut[0]] = cut[1] if cut.size() > 1 else "1"
	_build()
	_run()


func _number(key: String, otherwise: float) -> float:
	return float(_args.get(key, otherwise))


func _build() -> void:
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
	var from := target_at - way.normalized() * _number("gap", 1.6)
	_target = _hero(_args.get("target", "phainon"), target_at, from)
	_actor = _hero(_args.get("hero", "gintoki"), from, target_at)
	_camera = Camera3D.new()
	_camera.fov = camera_fov
	add_child(_camera)
	_camera.make_current()
	var look := from.lerp(target_at, _number("share", 0.6)) + Vector3.UP * _number("up", 1.0)
	var back := (battle.camera_position - battle.camera_look_at).normalized().rotated(Vector3.UP, deg_to_rad(_number("yaw", 0.0)))
	_camera.position = look + back * _number("distance", 6.5)
	_camera.look_at(look)


func _hero(id: String, at: Vector3, toward: Vector3) -> CombatantView:
	var view: CombatantView = VIEW.instantiate()
	add_child(view)
	var unit := Combatant.new()
	unit.key = StringName(id)
	unit.skin = load("res://content/skins/%s_default.tres" % id)
	view.setup(unit, battle)
	view.place(at, toward)
	return view


## `file` = a clip library made by the pipeline (absolute path).
func _start_clip(view: CombatantView, file: String, contact: float, before: float) -> void:
	if file.is_empty():
		return
	var clip := file.get_file().get_basename()
	view._anim.add_animation_library(&"bench", load(file) as AnimationLibrary)
	var names := (load(file) as AnimationLibrary).get_animation_list()
	view._anim.play("bench/" + (clip if clip in names else String(names[0])), 0.0)
	view._anim.seek(maxf(contact - before, 0.0) / 60.0, true)


func _run() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	var first := _number("from", -5.0)
	var step := _number("step", 1.0)
	var count := int(_number("count", 12.0))
	var contact := _number("contact", 60.0)
	var before := minf(contact, maxf(run_in, run_in - first))
	if _args.has("schedule"):
		before = maxf(before, _number("schedule-lead", contact))
	_start_clip(_actor, _args.get("move", ""), contact, before)
	if _args.has("play"):
		_actor._anim.play(_args["play"], 0.0)
		_actor._anim.seek((contact - before) / 60.0, true)
	_start_clip(_target, _args.get("target-clip", ""), _number("target-contact", 0.0), before)
	var schedule := FxSchedule.new()
	for words in (_args.get("fx", "") as String).split("|", false):
		var w := words.split(",")
		var e := FxScheduleEntry.new()
		e.preset = w[0]
		e.size = w[1]
		e.at = w[2]
		e.direction = w[3]
		e.palette = w[4]
		e.weight = w[5]
		if w.size() > 6:
			e.bone = w[6]
		schedule.entries.append(e)
	var player := FxSchedulePlayer.new()
	player.repeatable = true
	player.height_of = func(who: Node3D) -> float: return (who as CombatantView).number_anchor().y - who.global_position.y if _args.has("real-height") else 0.0
	add_child(player)
	if _args.has("schedule"):
		schedule = load(_args["schedule"])
	else:
		player.play(schedule, _actor, _target, [_target] as Array[Node3D], _camera, [] as Array[Node], before / 60.0)
	var lead := _number("schedule-lead", contact)
	var shots: Array[Image] = []
	var now := -before
	while shots.size() < count:
		_script_bodies(now)
		if _args.has("schedule") and not player.is_playing() and now >= -lead and not _started:
			_started = true
			player.play(schedule, _actor, _target, [_target] as Array[Node3D], _camera, [] as Array[Node], -now / 60.0)
		await RenderingServer.frame_post_draw
		_count(player)
		if now >= first + shots.size() * step - 0.01:
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			shots.append(img)
		await get_tree().process_frame
		now += get_process_delta_time() * 60.0
	_sheet(shots).save_png(_args["out"])
	print("fighter_fx_bench: RESULT ok, at most %d draws, %d bits, %d lamps" % [_most.x, _most.y, _most.z])
	get_tree().quit()


## --hide=<from>:<to> hides the attacker, --run=<from>:<to>:<metres> brings him in, --throw=<from>:<to>:<up>:<far> throws the target.
func _script_bodies(now: float) -> void:
	if _args.has("hide"):
		var h: PackedFloat64Array = (_args["hide"] as String).split_floats(":")
		_actor.set_cue_hidden(now >= h[0] and now < h[1])
	if _args.has("run"):
		var r: PackedFloat64Array = (_args["run"] as String).split_floats(":")
		var left := 1.0 - clampf((now - r[0]) / (r[1] - r[0]), 0.0, 1.0)
		_actor._set_path_offset(-way.normalized() * r[2] * left)
	if _args.has("throw"):
		var t: PackedFloat64Array = (_args["throw"] as String).split_floats(":")
		var f := clampf((now - t[0]) / (t[1] - t[0]), 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - f, 2.0)
		_target._set_path_offset(Vector3.UP * t[2] * eased + way.normalized() * t[3] * eased)


func _count(player: FxSchedulePlayer) -> void:
	var now := Vector3i.ZERO
	for node in player.find_children("*", "Node3D", true, false):
		if not (node as Node3D).visible:
			continue
		if node is CPUParticles3D:
			now += Vector3i(1, (node as CPUParticles3D).amount, 0)
		elif node is MeshInstance3D:
			now.x += 1
		elif node is OmniLight3D:
			now.z += 1
	if now.x + now.y > _most.x + _most.y:
		_most = now


func _sheet(shots: Array[Image]) -> Image:
	var size := (_args.get("cell", "520x430") as String).split("x")
	var cell := Vector2i(int(size[0]), int(size[1]))
	var cols := int(_number("columns", columns))
	var rows := ceili(shots.size() / float(cols))
	var out := Image.create(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	for i in shots.size():
		var from := (shots[i].get_size() - cell) / 2
		out.blit_rect(shots[i], Rect2i(from, cell), Vector2i(i % cols, i / cols) * cell)
	return out
