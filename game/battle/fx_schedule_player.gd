class_name FxSchedulePlayer
extends Node3D
## Plays one FxSchedule: each entry's scene appears at its second, follows its attach point and goes
## after its time. Time is the engine's scaled delta, so slow motion stretches it and a pause stops it.
## `stop` removes everything and shows the arena again at once (skip, restart, next move).
## Presentation only.

## The schedule is over, or was stopped.
signal finished

## Returns true once the player pressed skip: the schedule stops.
var skipped := Callable()

var _schedule: FxSchedule
var _t := 0.0
var _waiting: Array[FxScheduleEntry] = []
var _live: Array[Dictionary] = []  # {holder, anchor, local, end}
var _actor: Node3D
var _target: Node3D
var _enemies: Array[Node3D] = []
var _camera: Camera3D
var _hidden: Array[GeometryInstance3D] = []
var _warned := {}


func _init() -> void:
	process_priority = 100  # after the camera and the fighters have moved this frame  # tune-ok


func is_playing() -> bool:
	return _schedule != null


## Starts `schedule` (a running one stops first). `arena` holds the nodes whose meshes and particles
## hide with `hide_arena`; its lights stay. A missing fighter or camera skips the entries on it.
func play(schedule: FxSchedule, actor: Node3D, target: Node3D, enemies: Array[Node3D], camera: Camera3D, arena: Array[Node]) -> void:
	stop()
	_schedule = schedule
	_t = 0.0
	_actor = actor
	_target = target
	_enemies = enemies.duplicate()
	_camera = camera
	for e in schedule.entries:
		if e != null and e.scene != null:
			_waiting.append(e)
	if schedule.hide_arena:
		_hide(arena)
	_advance()


func stop() -> void:
	if _schedule == null:
		return
	_schedule = null
	_waiting.clear()
	for item in _live:
		_remove(item["holder"])
	_live.clear()
	for mesh in _hidden:
		if is_instance_valid(mesh):
			mesh.visible = true
	_hidden.clear()
	finished.emit()


func _process(delta: float) -> void:
	if _schedule == null:
		return
	if skipped.is_valid() and skipped.call():
		stop()
		return
	_t += delta
	_advance()


func _advance() -> void:
	for i in range(_live.size() - 1, -1, -1):
		if _t >= _live[i]["end"]:
			_remove(_live[i]["holder"])
			_live.remove_at(i)
		else:
			_place(_live[i])
	for e: FxScheduleEntry in _waiting.duplicate():
		if _t >= e.start:
			_waiting.erase(e)
			_spawn(e)
	if _t >= _schedule.length():
		stop()


func _spawn(e: FxScheduleEntry) -> void:
	for anchor in _anchors(e):
		var holder := Node3D.new()  # keeps the scene root's own transform
		add_child(holder)
		var item := {"holder": holder, "anchor": anchor, "local": Transform3D(Basis.from_scale(Vector3.ONE * e.scale), e.offset), "end": e.start + e.seconds}
		_place(item)
		holder.add_child(e.scene.instantiate())
		_live.append(item)


## One Callable per place the entry appears at; each returns that point's transform, or null once it is gone.
func _anchors(e: FxScheduleEntry) -> Array[Callable]:
	var out: Array[Callable] = []
	match e.attach:
		FxScheduleEntry.Attach.ACTOR:
			if is_instance_valid(_actor):
				out.append(_feet.bind(_actor))
		FxScheduleEntry.Attach.TARGET:
			if is_instance_valid(_target):
				out.append(_feet.bind(_target))
		FxScheduleEntry.Attach.EACH_ENEMY:
			for enemy in _enemies:
				if is_instance_valid(enemy):
					out.append(_feet.bind(enemy))
		FxScheduleEntry.Attach.ENEMY_CENTRE:
			if _enemies.any(is_instance_valid):
				out.append(_middle.bind(_enemies))
		FxScheduleEntry.Attach.STAGE_CENTRE:
			out.append(func() -> Variant: return Transform3D.IDENTITY)
		FxScheduleEntry.Attach.BONE:
			var skeletons: Array[Node] = _actor.find_children("*", "Skeleton3D", true, false) if is_instance_valid(_actor) else []
			for skeleton: Skeleton3D in skeletons:
				var index := skeleton.find_bone(e.bone)
				if index >= 0:
					out.append(_bone.bind(skeleton, index))
					break
			if out.is_empty() and not _warned.has(e.bone):
				_warned[e.bone] = true
				push_warning("fx schedule: the attacker has no bone '%s', entry skipped" % e.bone)
		FxScheduleEntry.Attach.CAMERA:
			if is_instance_valid(_camera):
				out.append(_view_of.bind(_camera))
	return out


# The anchors take untyped arguments: a freed node cannot be passed as a typed one.
func _feet(node) -> Variant:
	return Transform3D(Basis.IDENTITY, node.global_position) if is_instance_valid(node) else null


func _middle(nodes: Array) -> Variant:
	var sum := Vector3.ZERO
	var count := 0
	for node in nodes:
		if is_instance_valid(node):
			sum += (node as Node3D).global_position
			count += 1
	return Transform3D(Basis.IDENTITY, sum / count) if count > 0 else null


func _bone(skeleton, index: int) -> Variant:
	if not is_instance_valid(skeleton):
		return null
	return (skeleton.global_transform * skeleton.get_bone_global_pose(index)).orthonormalized()


func _view_of(camera) -> Variant:
	return camera.global_transform if is_instance_valid(camera) else null


func _place(item: Dictionary) -> void:
	var at: Variant = (item["anchor"] as Callable).call()
	if at != null:  # a gone anchor leaves the scene where it was
		(item["holder"] as Node3D).global_transform = (at as Transform3D) * (item["local"] as Transform3D)


func _remove(holder: Node3D) -> void:
	remove_child(holder)
	holder.queue_free()


func _hide(arena: Array[Node]) -> void:
	for root in arena:
		if not is_instance_valid(root):
			continue
		var meshes := root.find_children("*", "GeometryInstance3D", true, false)
		meshes.append(root)
		for node in meshes:
			var mesh := node as GeometryInstance3D
			if mesh != null and mesh.visible:
				mesh.visible = false
				_hidden.append(mesh)
