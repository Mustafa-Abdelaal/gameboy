extends Node
## Added by the screenshot tool to a movie run (tools/move_video.sh) when it gets `--plain=1` or `--moments=<path>`.
## Changes nothing in the game's files; everything here lasts only for that filming run.
##
## `--moments=<abs json>`: writes when the move starts, when each hit lands and when it is over, as film pictures, with
## the timeline's beats. tools/move_sheet.py cuts the contact sheet and the before/after film from it.
## `--stopafter=<s>`: ends the film this long after the move is over.
## Both also take the developer's text off the picture (the timeline strip, the key hints, the "Rehearsal" chip).
## `--plain=1`: the body alone. A still camera that keeps the whole hero (and his way to the enemy) in view, no
## effects, no bars or text, no screen shake, no lights or dimming. The clip, the walking, the hit freezes and the
## slow motion stay, so the body moves exactly as in the normal film. Weapons the effect files draw (Archer's bow) stay.
## The camera frames where the hero's chest went in an earlier run: `--frame-from=<its moments json>` (`lo`, `hi`).
## Without it, the hero's home.
## `--plain-yaw=<deg>` turns the camera (0 = from the side, 90 = from the enemy), `--plain-zoom=<x>` over 1 is closer.

const TIMELINES := "res://content/presentation/timelines"
const SCHEDULES := "user://plain_schedules"
## Cue kinds that only add a picture, a light, a camera or a shake. Every other kind moves a body or keeps time.
const DROPPED: Array[StringName] = [&"vfx", &"charge", &"burst", &"overlay", &"banner", &"hud", &"takeover", &"shake", &"flash",
		&"impact", &"light", &"dim", &"set", &"lights_up", &"jolt", &"tell", &"trail_on", &"trail_off", &"finisher",
		&"camera_shot", &"camera_move", &"circuits"]
const FOV := 32.0
const YAW := 30.0
const HEAD_PER_CHEST := 1.5  # the hero's height, from the height of his chest
const ROOM_UP := 1.5  # hero heights the picture holds, so raised arms and small jumps stay in
const ROOM_SIDE := 1.0  # hero heights added to each side of the way he goes

var args := {}
var _kept: Array[Resource] = []  # holds the trimmed timelines in the cache
var _camera: Camera3D
var _extent := AABB()  # where the hero's chest has been since the move began
var _banner_seen := false  # the move's name has been up; the move is over when it leaves
var _data := {"start": -1, "hits": [], "end": -1, "beats": [], "contact_frame": 0, "timeline_fps": 30}
var _fps := 30


func _ready() -> void:
	process_priority = 1000  # after the game, so what it shows this picture can still be hidden
	_fps = int(args.get("filmfps", "30"))
	if args.has("plain"):
		_trim_timelines()
		_trim_schedules()
		# The move can start before the first _process here, so the player is redirected as it joins the tree.
		get_tree().node_added.connect(func(n: Node) -> void:
			if n is CuePlayer:
				n.schedule_dir = SCHEDULES)
		get_tree().root.canvas_cull_mask = 0  # every bar, banner, subtitle and screen effect


func _process(_delta: float) -> void:
	var battle := get_tree().current_scene
	if battle == null or not "views" in battle or battle.sim == null or battle.views.is_empty() or battle._cues == null:
		return
	var hero: CombatantView = battle.views.get(battle.sim.party[0].key)
	if hero == null:
		return
	if args.has("plain"):
		if _camera == null or _camera.get_parent() != battle:
			_set_up_plain(battle, hero)
		_camera.make_current()
		_hide_effects(battle)
		for view: CombatantView in battle.views.values():
			view._ring.visible = false
	_hide_debug_text(battle)
	_watch(battle, hero)


func _watch(battle: Node, hero: CombatantView) -> void:
	var frame := Engine.get_process_frames()
	var cues: CuePlayer = battle._cues
	var changed := false
	if _data["start"] < 0:
		if cues.active == null:
			return
		var timeline: MoveTimeline = cues.active
		_data["start"] = frame
		_data["contact_frame"] = timeline.contact_frame
		_data["timeline_fps"] = timeline.fps
		for beat in timeline.beats:
			_data["beats"].append([String(beat.name), beat.start_frame, beat.end_frame])
		changed = true
	elif _data["end"] < 0:
		var chest := hero.chest_position()
		_extent = AABB(chest, Vector3.ZERO) if not _data.has("lo") else _extent.expand(chest)
		_data["lo"] = [_extent.position.x, _extent.position.y, _extent.position.z]
		_data["hi"] = [_extent.end.x, _extent.end.y, _extent.end.z]
		for i in cues._stamps.size():
			if cues._stamps[i] >= 0.0 and i >= _data["hits"].size():
				_data["hits"].append(frame)
				changed = true
		# Rehearsal offers no next turn, so the move's name leaving the screen is the end.
		_banner_seen = _banner_seen or battle._move_banner_up
		if battle._choosing or (_banner_seen and not battle._move_banner_up):
			_data["end"] = frame
			changed = true
	elif args.has("stopafter") and frame >= _data["end"] + int(float(args["stopafter"]) * _fps):
		get_tree().quit()
	if changed and args.has("moments"):
		_data["fps"] = _fps
		var file := FileAccess.open(args["moments"], FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(_data))


func _trim_timelines() -> void:
	for file in DirAccess.get_files_at(TIMELINES):
		var timeline := load("%s/%s" % [TIMELINES, file.trim_suffix(".remap")]) as MoveTimeline
		if timeline == null:
			continue
		timeline.cues = timeline.cues.filter(func(c: TimelineCue) -> bool: return c != null and not DROPPED.has(c.kind))
		_kept.append(timeline)


func _hide_debug_text(battle: Node) -> void:
	for wanted in ["RehearsalHint", "TimelineStrip"]:
		var item := battle.find_child(wanted, true, false) as CanvasItem
		if item != null:
			item.modulate.a = 0.0
	battle._banner.self_modulate.a = 1.0 if battle._move_banner_up else 0.0
	battle._wave_label.modulate.a = 0.0


## Effect schedules cut down to the entries that are a thing in the hero's hands.
func _trim_schedules() -> void:
	DirAccess.make_dir_recursive_absolute(SCHEDULES)
	for file in DirAccess.get_files_at(FxSchedule.DIR):
		var path := "%s/%s" % [FxSchedule.DIR, file.trim_suffix(".remap")]
		var schedule := load(path) as FxSchedule
		if schedule == null:
			continue
		var copy := schedule.duplicate() as FxSchedule
		copy.entries = schedule.entries.filter(_is_held_thing)
		copy.hide_arena = false
		copy.backdrop = null
		ResourceSaver.save(copy, "%s/%s" % [SCHEDULES, path.get_file()])


func _is_held_thing(entry: FxScheduleEntry) -> bool:
	if entry == null or entry.scene == null:
		return false
	var node := entry.scene.instantiate()
	var held := node is ArcherBowFx or node is ThrownBlades
	node.free()
	return held


## A still camera from the hero's side, turned a little toward the enemy, far enough for the whole of him.
func _set_up_plain(battle: Node, hero: CombatantView) -> void:
	var from := hero.home_position
	var chest := hero.chest_position().y - from.y
	var height := chest * HEAD_PER_CHEST
	var foe: CombatantView = battle.views.get(battle.sim.enemies[0].key)
	var way := Vector3.BACK
	if foe != null:
		way = ((foe.home_position - from) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	if side.x < 0.0:
		side = -side  # the side the battle camera looks from, so no scenery is in the way
	var yaw := deg_to_rad(float(args.get("plain-yaw", YAW)))
	var back := (side * cos(yaw) + way * sin(yaw)).normalized()
	var went := _went(AABB(from + Vector3.UP * chest, Vector3.ZERO))
	var across := back.cross(Vector3.UP).normalized()
	var wide := absf(went.size.x * across.x) + absf(went.size.z * across.z) + 2.0 * ROOM_SIDE * height
	var tall := maxf(ROOM_UP * height, went.end.y - from.y + (ROOM_UP - 1.0 / HEAD_PER_CHEST) * height)
	var half := tan(deg_to_rad(FOV) * 0.5)
	var size := get_viewport().get_visible_rect().size
	var distance := maxf(tall / (2.0 * half), wide / (2.0 * half * size.x / size.y)) / float(args.get("plain-zoom", 1.0))
	var middle := went.get_center()
	middle.y = from.y + tall * 0.4
	_camera = Camera3D.new()
	_camera.fov = FOV
	battle.add_child(_camera)
	_camera.look_at_from_position(middle + (back + Vector3.UP * 0.08).normalized() * distance, middle)


## Where the chest went in the run `--frame-from` names, together with `home`.
func _went(home: AABB) -> AABB:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(args.get("frame-from", ""))) if args.has("frame-from") else null
	if not data is Dictionary or not data.has("lo"):
		return home
	var lo: Array = data["lo"]
	var hi: Array = data["hi"]
	return home.expand(Vector3(lo[0], lo[1], lo[2])).expand(Vector3(hi[0], hi[1], hi[2]))


func _hide_effects(node: Node) -> void:
	if node is GPUParticles3D or node is CPUParticles3D or node is Label3D or node is AuraFx or node is WeaponTrail \
			or node is ImpactFrame or node is SceneFx or node is EffectsPlayer:
		(node as Node3D).visible = false
		return
	for child in node.get_children():
		_hide_effects(child)
