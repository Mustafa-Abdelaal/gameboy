extends Node3D
## A plain test of a hero's hair and cloth: standing, head turn, sudden stop, body turn. Fixed cameras (front and back
## side by side), no effects, no display. Start it with tools/cloth_film.sh.
##   --hero=madara  --cloth=<res:// or absolute path of other cloth settings>  --parts=idle,head,stop,turn,travel
##   --clips=<clip>,<clip>   plays these clips instead of the parts (after them when --parts is given too)  --slow=0.25  the fighter's own clock
##   --table=<csv>  writes how far every chain is from its pose without springs, picture by picture
##   --breath=0     without the breathing layer (BreathLayer), 0.5 = at half strength
##   --stills=<folder> --heroes=a,b --shots=idle:2.5,basic:0.4  pictures instead of parts: each hero without and with cloth,
##     <hero>_<shot>_before.png and _after.png. After "idle:" stand seconds, after a move the share of its clip (0 to 1).
##     --old=<folder> with <hero>_cloth.tres: "before" wears those older settings instead of none. --skin=<res://> another skin
##   --jitter=1     uneven pictures, as in a stuttering live game (only for --table)

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const JITTER: Array[float] = [1.0 / 144.0, 1.0 / 75.0, 1.0 / 60.0, 1.0 / 50.0, 1.0 / 33.0]
const PARTS := "idle,head,stop,turn"
const HEAD_LOOK := preload("res://content/presentation/head_look.tres")

@export var battle: BattlePresentationConfig
@export var idle_seconds := 2.0
@export var rest_seconds := 1.4
@export_range(0.0, 180.0) var head_degrees := 60.0
@export var head_seconds := 0.25
@export var dash_metres := 0.9
@export var dash_seconds := 0.4
@export_range(0.0, 360.0) var turn_degrees := 180.0
@export var turn_seconds := 0.35
@export var travel_metres := 2.5
@export var travel_seconds := 0.4
@export var settle_seconds := 1.0

var _view: CombatantView
var _mover := BenchMover.new()
var _data: SkirtPhysicsData
var _args := {"hero": "madara", "slow": "1"}
var _plan: Array[Dictionary] = []  # one step after the other: part, seconds, and what moves from where to where
var _step := 0
var _t := 0.0
var _clock := 0.0
var _table: FileAccess
var _still: Array[Vector3] = []  # the tips without the springs, in the skeleton's space


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		_args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	seed(1)
	if _args.has("stills"):
		_take_stills()
		return
	var hero := load("res://content/characters/%s.tres" % _args["hero"]) as CharacterData
	if _args.has("cloth"):
		hero.default_skin.skirt_physics = ResourceLoader.load(_args["cloth"], "", ResourceLoader.CACHE_MODE_IGNORE)
	_data = hero.default_skin.skirt_physics
	_view = VIEW_SCENE.instantiate()
	_view.auto_tick = false
	add_child(_view)
	_view.setup(Combatant.from_character(hero, 0), battle)
	_view.place(Vector3.ZERO, Vector3.BACK)
	if _args.has("breath") and _view._breath != null:
		_view._breath.data = _view._breath.data.duplicate()
		_view._breath.data.strength = float(_args["breath"])
	var skeleton := _view._skeleton
	_mover.head = HeadLook.head_bone_in(skeleton, HEAD_LOOK)
	_mover.to_body = Transform3D(Basis(Vector3.UP, PI)) * _view.global_transform.affine_inverse() * skeleton.global_transform
	_view._add_bone_helper(skeleton, _mover, &"look_at")
	if _args.has("table"):
		_table = FileAccess.open(_args["table"], FileAccess.WRITE)
		_mover.posed.connect(func() -> void: _still = _tips())
		skeleton.skeleton_updated.connect(_write_row)
		var names := PackedStringArray(["t", "part"])
		for c in _data.chains:
			names.append(c["root"])
		_table.store_line(",".join(names))
	if _args.has("parts") or not _args.has("clips"):
		for part in String(_args.get("parts", PARTS)).split(","):
			_add_part(part)
	if _args.has("clips"):
		for clip in String(_args["clips"]).split(","):
			_plan.append({"part": clip.get_file(), "clip": clip, "seconds": _view._anim.get_animation(clip).length / float(_args["slow"])})
			_plan.append({"part": clip.get_file().right(9) + " end", "seconds": rest_seconds})
	for i in int(settle_seconds * Engine.physics_ticks_per_second):
		_view.tick(1.0 / Engine.physics_ticks_per_second)
	_begin()


func _take_stills() -> void:
	%Part.visible = false
	for id in String(_args["heroes"]).split(","):
		var hero := load("res://content/characters/%s.tres" % id) as CharacterData
		var skin := (load(_args["skin"]) if _args.has("skin") else hero.default_skin) as SkinData
		hero.default_skin = skin
		var now := skin.skirt_physics
		var old_file := "%s/%s_cloth.tres" % [_args.get("old", ""), id]
		var old: SkirtPhysicsData = load(old_file) if FileAccess.file_exists(old_file) else null
		for state: String in ["before", "after"]:
			skin.skirt_physics = old if state == "before" else now
			for shot in String(_args.get("shots", "idle:2.5,basic:0.4")).split(","):
				var what := shot.split(":")
				_view = VIEW_SCENE.instantiate()
				_view.auto_tick = false
				add_child(_view)
				_view.setup(Combatant.from_character(hero, 0), battle)
				_view.place(Vector3.ZERO, Vector3.BACK)
				await get_tree().process_frame
				var seconds := float(what[1])
				for i in int(settle_seconds * Engine.physics_ticks_per_second):
					_view.tick(1.0 / Engine.physics_ticks_per_second)
				if what[0] != "idle":
					var clip: StringName = skin.move_anims[StringName("%s_%s" % [id, what[0]])][0]
					_view.play_now(clip)
					seconds *= _view._anim.get_animation(clip).length
				for i in int(seconds * Engine.physics_ticks_per_second):
					_view.tick(1.0 / Engine.physics_ticks_per_second)
				for i in 3:
					await RenderingServer.frame_post_draw
				var file := "%s/%s_%s_%s.png" % [_args["stills"], id, what[0], state]
				print("cloth_bench: still %s error %d" % [file, get_viewport().get_texture().get_image().save_png(file)])
				_view.free()
	print("cloth_bench: RESULT ok")
	get_tree().quit()


func _add_part(part: String) -> void:
	match part:
		"idle":
			_plan.append({"part": part, "seconds": idle_seconds})
		"head":
			var from := 0.0
			for to: float in [deg_to_rad(head_degrees), -deg_to_rad(head_degrees), 0.0]:
				_plan.append({"part": part, "seconds": head_seconds, "head": Vector2(from, to)})
				_plan.append({"part": part, "seconds": rest_seconds})
				from = to
		"stop":
			for to: float in [1.0, 0.0]:
				_plan.append({"part": part, "seconds": dash_seconds, "slide": Vector2(1.0 - to, to) * dash_metres})
				_plan.append({"part": part, "seconds": rest_seconds})
		"travel":  # the whole fighter goes, as in a dash of the battle
			for to: float in [1.0, 0.0]:
				_plan.append({"part": part, "seconds": travel_seconds, "travel": Vector2(1.0 - to, to) * travel_metres})
				_plan.append({"part": part, "seconds": rest_seconds})
		"turn":
			for to: float in [1.0, 0.0]:
				_plan.append({"part": part, "seconds": turn_seconds, "turn": Vector2(1.0 - to, to) * deg_to_rad(turn_degrees)})
				_plan.append({"part": part, "seconds": rest_seconds})


func _begin() -> void:
	%Part.text = "%s   %s" % [_args["hero"], _plan[_step]["part"]]
	if _plan[_step].has("clip"):
		_view.play_now(StringName(_plan[_step]["clip"]))


func _process(delta: float) -> void:
	if _step >= _plan.size():
		return
	if _args.has("jitter"):
		delta = JITTER.pick_random()
	_t += delta
	_clock += delta
	while _t >= _plan[_step]["seconds"]:
		_move(1.0)
		_t -= _plan[_step]["seconds"]
		_step += 1
		if _step >= _plan.size():
			print("cloth_bench: RESULT ok, %.2f seconds" % _clock)
			get_tree().quit()
			return
		_begin()
	_move(_t / _plan[_step]["seconds"])
	_view.set_time_factor(float(_args["slow"]))
	_view.tick(delta)


## The body at the share `u` of the step now: turns ease in and out, a dash speeds up and then stops dead.
func _move(u: float) -> void:
	var now := _plan[_step]
	if now.has("head"):
		_mover.head_turn = lerpf(now["head"].x, now["head"].y, smoothstep(0.0, 1.0, u))
	if now.has("turn"):
		_mover.turn = lerpf(now["turn"].x, now["turn"].y, smoothstep(0.0, 1.0, u))
	if now.has("travel"):
		_view.position = Vector3.BACK * lerpf(now["travel"].x, now["travel"].y, smoothstep(0.0, 1.0, u))
	if now.has("slide"):
		_mover.slide.z = lerpf(now["slide"].x, now["slide"].y, u * u)


## Where the tip of every chain is, seen from its root bone's parent place, in the turned body's own directions.
func _tips() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var skeleton := _view._skeleton
	for c in _data.chains:
		var bone := skeleton.find_bone(c["end"])
		var root := skeleton.get_bone_global_pose(skeleton.find_bone(c["root"])).origin
		out.append(skeleton.get_bone_global_pose(bone) * _data.tip_point(skeleton, bone, c) - root)
	return out


## One line of the table: per chain "angle from the pose without springs|sideways|up|forward", degrees and centimetres.
func _write_row() -> void:
	if _still.is_empty() or _step >= _plan.size():
		return
	var row := PackedStringArray(["%.4f" % _clock, _plan[_step]["part"]])
	var tips := _tips()
	var home := _mover.to_body.basis.rotated(Vector3.UP, -_mover.turn)
	for i in tips.size():
		var off := home * (tips[i] - _still[i]) * 100.0
		row.append("%.2f|%.2f|%.2f|%.2f" % [rad_to_deg(tips[i].angle_to(_still[i])), off.x, off.y, off.z])
	_table.store_line(",".join(row))
