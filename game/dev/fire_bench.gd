extends Node
## Shows the effects a hero breathes out (FxPreset place ACTOR_MOUTH) in a real battle: the golden battle's arena, camera,
## party places and enemies, with the hero in the last party place. No move is played; the effects start on a still battle.
## One picture per moment. Invisible capture only:
## tools/screenshot.sh <folder>/last.png res://game/dev/fire_bench.tscn 100000 --out=<folder>
##     [--plan=breath,wall,move] [--views=battle,front,close,move] [--at=0.1,0.3] [--hero=madara] [--nohud]
## --stage=<name in content/stages> = another arena. --cost prints the draw calls and the render time of each view with
## and without the effect (on the software renderer: only good for comparing).
## `side` and `wide` are far enough for a wall of fire. `battle` is the camera of a turn, `front` one from the side that shows the hero and the whole enemy line, `close` one at
## the hero's head, to see that the fire leaves the mouth.
## Writes one PNG per plan, view and moment into <folder>, and sheet_<plan>_<view>.png of each.

const BATTLE := "res://game/battle/battle.tscn"
## Name -> [seconds after the blow the effect starts, preset, size, direction, on each enemy]. `move` is what the light
## attack's form asks for, with the hits of its C rows.
const PLANS := {
	"breath": [[0.0, "twin_fire_breath", "M", "auto", false]],
	"wall": [[0.0, "fire_wall", "M", "auto", false]],
	"move": [[0.0, "twin_fire_breath", "M", "auto", false], [0.03, "hit_burst", "M", "up", true], [0.5, "hit_burst", "M", "up", true],
			[0.9, "fire_wall", "M", "auto", false], [0.97, "blast", "XL", "auto", false], [0.97, "dust_puff", "L", "auto", false],
			[1.0, "embers", "L", "auto", false]],
	# Madara's own wall of fire: a scene, not a preset. It runs as long as its look says.
	"tsunami": [[0.0, "res://assets/effects/madara/fire_tsunami.tscn", "M", "auto", false]],
}
## Seconds after the start at which a picture is taken, unless --at names them.
const MOMENTS := {"breath": [0.08, 0.2, 0.34, 0.62, 0.95], "wall": [0.08, 0.2, 0.34, 0.6, 1.0], "move": [0.1, 0.62, 1.0, 1.15, 1.4, 1.9],
		"tsunami": [0.3, 0.5, 0.8, 1.3, 1.9, 2.4]}
const SETTLE_SECONDS := 4.0

var _args := {}
var _battle: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=")
		_args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	_draw(false)
	var encounter := Content.registry.encounter(&"golden")
	var hero := Content.registry.character(StringName(_args.get("hero", "madara")))
	encounter.party[encounter.party.size() - 1] = hero  # in memory only: this process never saves content
	if _args.has("stage"):
		encounter.stage = load("res://content/stages/%s.tres" % _args["stage"])  # in memory only
	RunSetup.fixed_encounter = &"golden"
	_battle = (load(BATTLE) as PackedScene).instantiate()
	add_child(_battle)
	_run(hero.id)


func _run(hero_id: StringName) -> void:
	await get_tree().create_timer(SETTLE_SECONDS, true, false, false).timeout
	var actor: CombatantView
	var foes: Array[Node3D] = []
	for unit: Combatant in _battle.sim.party:
		if unit.data.id == hero_id:
			actor = _battle.views[unit.key]
			# as on the hero's own turn: only they are on the floor, the camera behind them
			_battle._stage_actor = unit
			_battle._stage_refresh()
			_battle._director.show_actor(unit, _battle._director.idle_shot_name(), false)
	await get_tree().process_frame
	for unit: Combatant in _battle.sim.enemies:
		foes.append(_battle.views[unit.key])
	if _args.has("nohud"):
		_battle.get_node("HUD").visible = false
	var cameras := {"battle": _battle._camera, "front": _front_camera(actor, foes), "close": _close_camera(actor, foes), "side": _side_camera(actor, foes),
			"wide": _wide_camera(actor, foes), "move": _move_camera()}
	var views: PackedStringArray = String(_args.get("views", "battle,front")).split(",")
	var out: String = _args.get("out", "user://fire_bench")
	DirAccess.make_dir_recursive_absolute(out)
	for plan: String in String(_args.get("plan", "breath,wall,move")).split(","):
		var moments: Array = MOMENTS[plan]
		if _args.has("at"):
			moments = Array(String(_args["at"]).split(",")).map(func(s: String) -> float: return s.to_float())
		var players: Array[FxSchedulePlayer] = []
		var waiting: Array = PLANS[plan].duplicate()
		var shots := {}
		var t := 0.0
		for moment: float in moments:
			while waiting.size() > 0 or t < moment - 0.001:
				for item: Array in waiting.duplicate():
					if t >= item[0] - 0.001:
						waiting.erase(item)
						players.append(_play(item, actor, foes, cameras["battle"]))
				if t >= moment - 0.001:
					break
				await get_tree().process_frame
				t += get_process_delta_time()
			if "move" in views:
				_pose_move(moment, actor, foes, cameras["move"])
			for view: String in views:
				(cameras[view] as Camera3D).make_current()
				_draw(true)
				await RenderingServer.frame_post_draw
				var path := out.path_join("%s_%s_%03d.png" % [plan, view, roundi(moment * 100.0)])
				get_viewport().get_texture().get_image().save_png(path)
				if _args.has("cost"):
					await _cost("%s %.2fs" % [view, moment], players)
				_draw(false)
				t += get_process_delta_time()
				if not shots.has(view):
					shots[view] = PackedStringArray()
				shots[view].append(path)
				print("fire_bench: %s" % path)
			(cameras["battle"] as Camera3D).make_current()
		for view: String in shots:
			_sheet(shots[view], out.path_join("sheet_%s_%s.png" % [plan, view]))
		for player in players:
			player.stop()
			player.sweep()
			player.queue_free()
		await get_tree().process_frame
	print("fire_bench: RESULT ok")
	get_tree().quit()


## Three still frames with the effects shown and three with them hidden.
func _cost(label: String, players: Array[FxSchedulePlayer]) -> void:
	var rid := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var scenes := get_tree().root.find_children("*", "Node3D", true, false).filter(
			func(n: Node) -> bool: return (n as Node3D).scene_file_path.ends_with("fire_tsunami.tscn"))
	# The effects' clocks stop too, or the later stills are taken late.
	for player in players:
		player.process_mode = Node.PROCESS_MODE_DISABLED
	var line := PackedStringArray()
	for shown: bool in [true, false]:
		for scene: Node3D in scenes:
			scene.process_mode = Node.PROCESS_MODE_DISABLED
			scene.visible = shown
		var ms := 0.0
		for i in 4:
			await RenderingServer.frame_post_draw
			if i > 0:
				ms += (RenderingServer.viewport_get_measured_render_time_gpu(rid) + RenderingServer.viewport_get_measured_render_time_cpu(rid)) / 3.0
		line.append("%s %.1f ms %d draws" % ["with" if shown else "without", ms,
				RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
	for node: Variant in scenes:
		if is_instance_valid(node):
			(node as Node3D).process_mode = Node.PROCESS_MODE_INHERIT
			(node as Node3D).visible = true
	for player in players:
		player.process_mode = Node.PROCESS_MODE_INHERIT
	print("fire_bench cost: %s (%d players): %s" % [label, players.size(), " | ".join(line)])


func _play(item: Array, actor: CombatantView, foes: Array[Node3D], camera: Camera3D) -> FxSchedulePlayer:
	var e := FxScheduleEntry.new()
	if String(item[1]).begins_with("res://"):
		e.scene = load(item[1])
		e.attach = FxScheduleEntry.Attach.MOUTH
		e.face_enemies = true
		e.seconds = (load("res://content/presentation/madara_fire_tsunami.tres") as MadaraFireLook).total_seconds
	else:
		e.preset = item[1]
	e.palette = &"fire"
	e.size = item[2]
	e.direction = item[3]
	if item[4]:
		e.attach = FxScheduleEntry.Attach.EACH_ENEMY
	var schedule := FxSchedule.new()
	schedule.entries = [e]
	var player := FxSchedulePlayer.new()
	player.height_of = _battle._cues._height_of
	player.repeatable = true
	_battle.add_child(player)
	player.play(schedule, actor, foes[0], foes, camera, [] as Array[Node], 0.0)
	return player


func _move_camera() -> Camera3D:
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	add_child(camera)
	before.make_current()
	return camera


## The view `move`: the hero in his clip and the camera of the light, `t` seconds after its effect started. The stop on the hit is added.
func _pose_move(t: float, actor: CombatantView, foes: Array[Node3D], camera: Camera3D) -> void:
	var look := load("res://content/presentation/madara_fire_tsunami.tres") as MadaraFireLook
	var held := look.hold_seconds if t > look.arrive else 0.0
	var start := (load("res://content/presentation/fx_schedules/madara_light.tres") as FxSchedule).entries[0].start
	actor._anim.play(&"custom/Madara_Light_GreatFire")
	actor._anim.seek(start + t, true)
	actor._anim.pause()
	var path := load("res://content/presentation/camera/moves/madara_light.tres") as CameraMove
	var middle := Vector3.ZERO
	for foe in foes:
		middle += foe.global_position / foes.size()
	var points := {CameraKey.Anchor.ACTOR: actor.global_position, CameraKey.Anchor.TARGET: foes[0].global_position,
			CameraKey.Anchor.ENEMIES_CENTRE: middle, CameraKey.Anchor.TARGETS_CENTRE: middle, CameraKey.Anchor.PARTY_CENTRE: actor.global_position}
	var poses: Array[CameraPose] = []
	var pivots: Array[Vector3] = []
	for key in path.keys:
		poses.append(key.pose_for(points[key.anchor], points[key.look_at], (middle - actor.global_position).normalized()))
		pivots.append(points[key.anchor])
	var pose := CameraMove.sample(path.keys, poses, pivots, poses[0], start + t + held, path.fps)
	camera.global_position = pose.position
	camera.look_at(pose.look)
	camera.fov = pose.fov


## From in front of the fighters and to the side, the hero and the whole enemy line in one picture.
func _front_camera(actor: CombatantView, foes: Array[Node3D]) -> Camera3D:
	var middle := Vector3.ZERO
	for foe in foes:
		middle += foe.global_position / foes.size()
	var way := (middle - actor.global_position) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP)
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	camera.global_position = actor.global_position + way * 0.45 + side * 13.0 + Vector3.UP * 2.6
	camera.look_at(actor.global_position + way * 0.52 + Vector3.UP * 1.3)
	before.make_current()
	return camera


## At the hero's head, a little in front of it and to the side.
func _close_camera(actor: CombatantView, foes: Array[Node3D]) -> Camera3D:
	var middle := Vector3.ZERO
	for foe in foes:
		middle += foe.global_position / foes.size()
	var ahead := ((middle - actor.global_position) * Vector3(1, 0, 1)).normalized()
	var head := actor.global_position + Vector3.UP * 1.6
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = 40.0
	add_child(camera)
	camera.global_position = head + ahead * 1.3 + ahead.cross(Vector3.UP) * 3.0
	camera.look_at(head + ahead * 0.7)
	before.make_current()
	return camera


## Far enough to the side to see a wall of fire from the mouth to past the enemy line, all its height.
func _side_camera(actor: CombatantView, foes: Array[Node3D]) -> Camera3D:
	return _camera_at(actor, foes, 0.55, 24.0, -6.0, 4.0, 0.55, 3.8, 50.0)


## Behind the hero and higher than the turn camera, pulled back to show the whole wall.
func _wide_camera(actor: CombatantView, foes: Array[Node3D]) -> Camera3D:
	return _camera_at(actor, foes, -0.62, -3.5, 0.0, 2.2, 0.75, 4.0, 62.0)


## `along` and `look_along` are shares of the way from the hero to the enemies, `aside` metres to the right of it.
func _camera_at(actor: CombatantView, foes: Array[Node3D], along: float, aside: float, back: float, up: float, look_along: float,
		look_up: float, fov: float) -> Camera3D:
	var middle := Vector3.ZERO
	for foe in foes:
		middle += foe.global_position / foes.size()
	var way := (middle - actor.global_position) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP)
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.fov = fov
	add_child(camera)
	camera.global_position = actor.global_position + way * along + way.normalized() * back + side * aside + Vector3.UP * up
	camera.look_at(actor.global_position + way * look_along + Vector3.UP * look_up)
	before.make_current()
	return camera


## All the pictures on one, two beside each other.
func _sheet(names: PackedStringArray, path: String) -> void:
	var size := Vector2i(960, 540)
	var sheet := Image.create(size.x * 2, size.y * ceili(names.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in names.size():
		var picture := Image.load_from_file(names[i])
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		@warning_ignore("integer_division")
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(i % 2, i / 2) * size)
	sheet.save_png(path)


func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
