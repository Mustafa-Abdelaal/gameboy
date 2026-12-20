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
var _live: Array[Dictionary] = []  # {holder, anchor, local, end, on_skeleton, flight?}
var _skeletons: Array[Skeleton3D] = []  # their poses move what BONE and WEAPON entries follow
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
	for skeleton in _skeletons:
		if is_instance_valid(skeleton):
			skeleton.skeleton_updated.disconnect(_place_on_skeleton)
	_skeletons.clear()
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
		if e.upright or e.face_enemies:
			anchor = _turned.bind(anchor, e.face_enemies)
		var item := {"holder": holder, "anchor": anchor, "local": Transform3D(Basis.from_scale(Vector3.ONE * e.scale), e.offset), "end": e.start + e.seconds, "on_skeleton": e.attach == FxScheduleEntry.Attach.BONE or e.attach == FxScheduleEntry.Attach.WEAPON}
		if e.fly_seconds > 0.0 and is_instance_valid(_target):
			_launch(item, e)
		if e.stretch_to_target and is_instance_valid(_target):
			item["beam_to"] = _target.global_position + e.fly_to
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
					_follow(skeleton)
					out.append(_bone.bind(skeleton, index))
					break
			if out.is_empty() and not _warned.has(e.bone):
				_warned[e.bone] = true
				push_warning("fx schedule: the attacker has no bone '%s', entry skipped" % e.bone)
		FxScheduleEntry.Attach.WEAPON:
			var weapon := _held_weapon()
			if weapon != null:
				out.append(_node_at.bind(weapon))
			elif not _warned.has(&"weapon"):
				_warned[&"weapon"] = true
				push_warning("fx schedule: the attacker holds no weapon, entry skipped")
		FxScheduleEntry.Attach.CAMERA:
			if is_instance_valid(_camera):
				out.append(_view_of.bind(_camera))
	return out


## The right-hand weapon scene under its BoneAttachment3D (CombatantView names it Weapon_<bone>,
## the right hand first), or null.
func _held_weapon() -> Node3D:
	if not is_instance_valid(_actor):
		return null
	for holder in _actor.find_children("Weapon_*", "BoneAttachment3D", true, false):
		if holder.get_child_count() > 0 and holder.get_parent() is Skeleton3D:
			_follow(holder.get_parent() as Skeleton3D)
			return holder.get_child(0) as Node3D
	return null


## Bone modifiers (blends, cloth) pose the skeleton after _process, so what follows it is placed again then.
func _follow(skeleton: Skeleton3D) -> void:
	if not _skeletons.has(skeleton):
		_skeletons.append(skeleton)
		skeleton.skeleton_updated.connect(_place_on_skeleton)


func _place_on_skeleton() -> void:
	for item in _live:
		if item["on_skeleton"]:
			_place(item)


## `anchor`'s point, standing upright and facing where the attacker does (+Z is the model's front), or
## the middle of the enemies.
func _turned(anchor: Callable, to_enemies: bool) -> Variant:
	var at: Variant = anchor.call()
	if at == null:
		return null
	var origin := (at as Transform3D).origin
	var ahead := Vector3.BACK
	var middle: Variant = _middle(_enemies) if to_enemies else null
	if middle != null:
		ahead = (middle as Transform3D).origin - origin
	elif is_instance_valid(_actor):
		var skeletons := _actor.find_children("*", "Skeleton3D", true, false)
		var body := skeletons[0] as Node3D if not skeletons.is_empty() else _actor
		ahead = body.global_basis.z
	return Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), origin)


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


func _node_at(node) -> Variant:
	return (node as Node3D).global_transform.orthonormalized() if is_instance_valid(node) else null


func _view_of(camera) -> Variant:
	return camera.global_transform if is_instance_valid(camera) else null


## Turns `item` into a projectile: its start is taken once, so the hand it left does not drag it.
func _launch(item: Dictionary, e: FxScheduleEntry) -> void:
	var at: Variant = (item["anchor"] as Callable).call()
	if at == null:
		return
	var from: Vector3 = ((at as Transform3D) * (item["local"] as Transform3D)).origin
	var to := _target.global_position + e.fly_to
	if from.is_equal_approx(to):
		return
	item["flight"] = {"from": from, "to": to, "start": e.start, "seconds": e.fly_seconds}
	item["basis"] = Basis.looking_at(to - from, Vector3.UP, true).scaled(Vector3.ONE * e.scale)
	item["on_skeleton"] = false


func _place(item: Dictionary) -> void:
	if item.has("flight"):
		var flight: Dictionary = item["flight"]
		var share := clampf((_t - flight["start"]) / flight["seconds"], 0.0, 1.0)
		(item["holder"] as Node3D).global_transform = Transform3D(item["basis"], (flight["from"] as Vector3).lerp(flight["to"], share))
		return
	var at: Variant = (item["anchor"] as Callable).call()
	if at == null:  # a gone anchor leaves the scene where it was
		return
	var placed := (at as Transform3D) * (item["local"] as Transform3D)
	if item.has("beam_to"):
		placed = _beam(placed.origin, item["beam_to"], (item["local"] as Transform3D).basis.get_scale().x)
	(item["holder"] as Node3D).global_transform = placed


## A beam's transform: it stands at `from`, its +Z turned to `to` and stretched to the distance.
func _beam(from: Vector3, to: Vector3, wide: float) -> Transform3D:
	if from.is_equal_approx(to):
		return Transform3D(Basis.IDENTITY, from)
	var turn := Basis.looking_at(to - from, Vector3.UP, true)
	return Transform3D(turn * Basis.from_scale(Vector3(wide, wide, from.distance_to(to))), from)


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
