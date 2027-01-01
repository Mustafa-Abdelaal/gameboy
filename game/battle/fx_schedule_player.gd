class_name FxSchedulePlayer
extends Node3D
## Plays one FxSchedule: each entry's scene appears at its second, follows its attach point and goes
## after its time. Time is the engine's scaled delta, so slow motion stretches it and a pause stops it.
## `stop` removes everything and shows the arena again at once (skip, restart, next move).
## Presentation only.

## What hangs on the attacker or the camera: it goes on while time stands still.
const OWN: Array[FxScheduleEntry.Attach] = [FxScheduleEntry.Attach.ACTOR, FxScheduleEntry.Attach.BONE, FxScheduleEntry.Attach.WEAPON, FxScheduleEntry.Attach.MOUTH, FxScheduleEntry.Attach.CAMERA]

## The schedule is over, or was stopped.
signal finished

## Returns true once the player pressed skip: the schedule stops.
var skipped := Callable()
## Height in metres of a fighter, for the size of ready-made effects. Unset = the reference height.
var height_of := Callable()
## How bright ready-made effects may flash right now (0 to 1; the player can switch flashes off). Unset = full.
var flash_strength := Callable()
## The flights of the move's own things (`prop` cues), as start and end in seconds from the blow: `func() -> Array[Vector2]`.
## A ready-made projectile that would fly at the same time rides on the thing instead. Unset = none.
var thing_flights := Callable()
## Where the thing flying from the attacker to the target is now: `func(actor, target) -> Variant` (Transform3D, null = none).
var thing_spot := Callable()
## Where the thing in the attacker's hands is now: `func(actor) -> Variant` (Transform3D, null = none). What a ready-made
## effect would do in the hand happens around the thing instead (a charge gathers in the bomb, not in the wrist). Unset = none.
var thing_held := Callable()
## True while the ready-made effects of the blow have to wait (the impact drawing shows): `func() -> bool`. They then come
## as much later. What starts before the blow, or flies to it, never waits. Unset = never.
var held := Callable()
## Stopped time: what stands at the enemies or on the stage hangs still in it. null = time always runs.
var world_stop: WorldStop
## How a projectile rides on a thing.
var thing_config: PropCueConfig
## The owner of the battle's light, for a schedule with a `backdrop`. Null = that backdrop leaves the light alone.
var lighting: LightingDirector
## Ready-made effects look the same every time (the test bench).
var repeatable := false
## How fast ready-made effects run up to the blow: 0.5 = in half the time, still ending on it. What starts on the blow or
## after it keeps its own time.
var windup_pace := 1.0
## Plays one schedule and frees itself once that is over and nothing of it lies on the floor any more.
var one_off := false

var _schedule: FxSchedule
var _t := 0.0
var _length := 0.0
var _contact := 0.0  # the second of the blow
var _waiting: Array[FxScheduleEntry] = []
var _live: Array[Dictionary] = []  # {holder, anchor, local, end, on_skeleton, flight?, lies?}
var _lying: Array[Dictionary] = []  # {holder, left}: what the last move left on the floor (FxPreset.after_seconds)
var _skeletons: Array[Skeleton3D] = []  # their poses move what BONE and WEAPON entries follow
var _actor: Node3D
var _target: Node3D
var _enemies: Array[Node3D] = []
var _camera: Camera3D
var _hidden: Array[GeometryInstance3D] = []
var _backdrop: BackdropPlayer
var _warned := {}


func _init() -> void:
	process_priority = 101  # after the camera, the fighters and the things (PropPlayer) have moved this frame  # tune-ok


func is_playing() -> bool:
	return _schedule != null


## Starts `schedule` (a running one stops first). `arena` holds the nodes whose meshes and particles
## hide with `hide_arena`; its lights stay. A missing fighter or camera skips the entries on it.
## `contact_in`: seconds from now to the blow, for the entries that are timed by it (ready-made effects).
## `allies`: whom EACH_ALLY entries stand at.
func play(schedule: FxSchedule, actor: Node3D, target: Node3D, enemies: Array[Node3D], camera: Camera3D, arena: Array[Node], contact_in := 0.0, allies: Array[Node3D] = []) -> void:
	stop()
	_schedule = schedule
	_t = 0.0
	_actor = actor
	_target = target
	_enemies = enemies.duplicate()
	_camera = camera
	_length = 0.0
	_contact = contact_in
	for e in schedule.entries:
		if e != null and e.preset != &"":
			e = _resolve(e, contact_in)
		elif e != null and e.scene == null:
			_length = maxf(_length, e.start + e.seconds)
			continue
		if e != null and e.attach == FxScheduleEntry.Attach.EACH_ALLY:
			_wait_for_each(e, allies)
		elif e != null:
			_waiting.append(e)
			_length = maxf(_length, e.start + e.seconds)
	if schedule.hide_arena:
		_hide(arena)
	if schedule.backdrop != null:
		sweep()
		_backdrop = BackdropPlayer.new()
		_backdrop.backdrop = schedule.backdrop
		_backdrop.lighting = lighting
		_backdrop.arena = arena
		_backdrop.actor = actor
		_backdrop.target = target
		_backdrop.camera = camera
		add_child(_backdrop)
	_advance()


## One copy of an EACH_ALLY entry per fighter, later the farther he stands from the attacker.
func _wait_for_each(e: FxScheduleEntry, allies: Array[Node3D]) -> void:
	for ally in allies:
		var own := e.duplicate() as FxScheduleEntry
		own.ally = ally
		if is_instance_valid(_actor):
			own.start += _actor.global_position.distance_to(ally.global_position) * e.delay_per_metre
		_waiting.append(own)
		_length = maxf(_length, own.start + own.seconds)


## What the move before left on the floor stays (it fades by itself); `sweep` takes that away.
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
	if _backdrop != null:
		_backdrop.leave()
		_backdrop.queue_free()
		_backdrop = null
	finished.emit()


## Clears the floor of what an earlier move left there (a restart, the next wave, an arena that hides).
func sweep() -> void:
	for item in _lying:
		_remove(item["holder"])
	_lying.clear()


## The move is over, but this does not go with it: it lies on, fades by its own curves and is then taken away.
func _leave_lying() -> void:
	for i in range(_live.size() - 1, -1, -1):
		var left: float = _live[i].get("lies", 0.0) - _t
		if left > 0.0:
			_lying.append({"holder": _live[i]["holder"], "left": left})
			_live.remove_at(i)


func _process(delta: float) -> void:
	var stopped := world_stop != null and world_stop.is_on()
	for i in range(_lying.size() - 1, -1, -1):
		if stopped:
			break
		_lying[i]["left"] -= delta
		if _lying[i]["left"] <= 0.0:
			_remove(_lying[i]["holder"])
			_lying.remove_at(i)
	if _schedule == null:
		if one_off and _lying.is_empty():
			queue_free()
		return
	if skipped.is_valid() and skipped.call():
		stop()
		return
	_t += delta
	if _t > _contact and _is_held():
		var waited := minf(delta, _t - _contact)
		for e in _waiting:
			if e.made.has("on_blow"):
				e.start += waited
		_length += waited
	_hang(delta if stopped else 0.0)
	_advance()


## While time stands still (`delta` above 0) what is not the attacker's own opens and then hangs: it stays that much
## longer. With 0 everything goes on.
func _hang(delta: float) -> void:
	var hung := false
	for item in _live:
		if item["own"]:
			continue
		var hangs: bool = delta > 0.0 and _t - item["start"] >= world_stop.opens_for(item["end"] - item["start"])
		item["holder"].process_mode = PROCESS_MODE_DISABLED if hangs else PROCESS_MODE_INHERIT
		if hangs:
			hung = true
			for time in ["start", "end", "lies"]:
				if item.has(time):
					item[time] += delta
	if hung:
		_length += delta


func _is_held() -> bool:
	return held.is_valid() and held.call()


func _advance() -> void:
	if _backdrop != null:
		_backdrop.step(_t)
	for i in range(_live.size() - 1, -1, -1):
		if _t >= maxf(_live[i]["end"], _live[i].get("lies", 0.0)):
			_remove(_live[i]["holder"])
			_live.remove_at(i)
		else:
			_place(_live[i])
	for e: FxScheduleEntry in _waiting.duplicate():
		if _t >= e.start and not (e.made.has("on_blow") and _is_held()):
			_waiting.erase(e)
			_spawn(e)
	if _t >= _length:
		_leave_lying()
		stop()


func _spawn(e: FxScheduleEntry) -> void:
	for anchor in _anchors(e):
		var holder := Node3D.new()  # keeps the scene root's own transform
		add_child(holder)
		if e.upright or e.face_enemies:
			anchor = _turned.bind(anchor, e.face_enemies)
		var item := {"holder": holder, "anchor": anchor, "local": Transform3D(Basis.from_scale(Vector3.ONE * e.scale), e.offset), "end": e.start + e.seconds, "on_skeleton": e.attach == FxScheduleEntry.Attach.BONE or e.attach == FxScheduleEntry.Attach.WEAPON or e.attach == FxScheduleEntry.Attach.MOUTH}
		item["start"] = e.start
		item["own"] = e.attach in OWN
		if not e.made.is_empty() and e.attach != FxScheduleEntry.Attach.CAMERA:
			item["in_hand"] = e.made.get("in_hand", false)
			item["anchor"] = _toward_target.bind(_around_thing.bind(anchor, {}) if e.made.get("in_hand", false) else anchor)
		if e.made.has("reach"):
			item["anchor"] = _toward_enemies.bind(anchor)
			item["local"] = _reaching(item["local"], anchor, e.made)
		if e.made.has("on_body"):
			item["on_skeleton"] = true
		if e.fly_seconds > 0.0 and is_instance_valid(_target):
			_launch(item, e)
		if e.stretch_to_target and is_instance_valid(_target):
			item["beam_to"] = _target.global_position + e.fly_to
		_place(item)
		if e.made.has("lies"):
			item["lies"] = e.start + e.made["lies"]
		if e.made.has("stays"):
			item["anchor"] = _still.bind(holder.global_transform)
			item["local"] = Transform3D.IDENTITY
		var shown: Node = e.scene.instantiate() if e.made.is_empty() else _effect(e.made)
		if shown.has_method(&"set_fighter") and is_instance_valid(_actor):
			shown.call(&"set_fighter", _actor)  # a scene that works on the attacker's own body (ArcherBowFx)
		if shown.has_method(&"set_target") and is_instance_valid(_target):
			shown.call(&"set_target", _target)  # a scene that goes from the attacker to the enemy (ThrownBlades)
		if shown.has_method(&"set_ally") and is_instance_valid(e.ally):
			shown.call(&"set_ally", e.ally)  # a scene that works on the hero its copy stands at (MarkArrival)
		holder.add_child(shown)
		_live.append(item)


## A preset entry turned into a plain one (a copy; the file is not touched): when it starts and ends, where it
## sits and how big it is follow from its words. Null when the preset is missing (warned once).
func _resolve(e: FxScheduleEntry, contact_in: float) -> FxScheduleEntry:
	var picks := load(FxPicks.PATH) as FxPicks
	var problems := picks.problems_of(e)
	if not problems.is_empty():
		if not _warned.has(e.preset):
			_warned[e.preset] = true
			push_warning("fx schedule: preset entry skipped: %s" % ", ".join(problems))
		return null
	var preset := load(FxPreset.path_for(e.preset)) as FxPreset
	var weight: Vector3 = picks.weights[e.weight]
	var tall := _height(_target, picks)
	var out := FxScheduleEntry.new()
	var life := 1.0 if preset.keeps_time() else weight.y
	var offset := picks.offset_of(e.at, preset.lead_frames)
	if offset < 0.0:
		offset *= windup_pace
		life *= windup_pace
	out.start = maxf(contact_in + offset, 0.0)
	var chest := Vector3.UP * tall * picks.chest_share
	var place: FxPreset.Place = FxPreset.PLACES.get(e.on, preset.place)
	var rides := false
	if preset.fly_frames > 0:
		out.fly_seconds = preset.fly_frames / picks.fps
		var ride := _ride(out.start - contact_in, out.fly_seconds)
		rides = ride.y > ride.x
		if rides:
			out.start = maxf(contact_in + ride.x, 0.0)
			out.fly_seconds = maxf(contact_in + ride.y - out.start, 1.0 / picks.fps)
		elif e.at == "contact" and contact_in > 0.0:  # a short wind-up leaves less time to fly: it still lands on the blow
			out.fly_seconds = minf(out.fly_seconds, contact_in - out.start)
		life = out.fly_seconds * picks.fps / preset.fly_frames
		out.fly_to = chest
	out.seconds = (preset.seconds() - preset.after_seconds) * life
	if e.most_frames > 0:
		out.seconds = minf(out.seconds, e.most_frames / picks.fps)
	match place:
		FxPreset.Place.TARGET_CHEST, FxPreset.Place.TARGET_FEET:
			out.attach = FxScheduleEntry.Attach.EACH_ENEMY if e.attach == FxScheduleEntry.Attach.EACH_ENEMY else FxScheduleEntry.Attach.TARGET
			out.offset = chest if place == FxPreset.Place.TARGET_CHEST else Vector3.ZERO
		FxPreset.Place.ACTOR_FEET:
			out.attach = FxScheduleEntry.Attach.ACTOR
		FxPreset.Place.ACTOR_HAND:
			out.attach = FxScheduleEntry.Attach.BONE
			out.bone = e.bone if e.bone != &"" else _hand(picks)
		FxPreset.Place.TARGET_BODY:
			out.attach = FxScheduleEntry.Attach.EACH_ENEMY if e.attach == FxScheduleEntry.Attach.EACH_ENEMY else FxScheduleEntry.Attach.TARGET
		FxPreset.Place.ACTOR_GROUND, FxPreset.Place.ACTOR_BLADE:
			out.attach = FxScheduleEntry.Attach.ACTOR
		FxPreset.Place.LENS:
			out.attach = FxScheduleEntry.Attach.CAMERA
		FxPreset.Place.ACTOR_MOUTH:
			out.attach = FxScheduleEntry.Attach.MOUTH
	out.offset += e.offset
	var reaches := place == FxPreset.Place.ACTOR_MOUTH and preset.reach_metres > 0.0
	out.made = {
		"in_hand": place == FxPreset.Place.ACTOR_HAND and preset.fly_frames == 0,
		"look": preset.look,
		"palette": picks.palettes[e.palette],
		"size": picks.sizes[e.size] * weight.x * (1.0 if reaches else tall / picks.reference_height),
		"life": life,
		"count": weight.z,
		"aim": NAN if e.direction == FxPicks.AUTO else float(picks.directions[e.direction]),
	}
	if reaches:
		out.made["reach"] = preset.reach_metres
	if preset.stays:
		out.made["stays"] = true
	if preset.after_seconds > 0.0:
		out.made["lies"] = preset.seconds() * life
	if place == FxPreset.Place.TARGET_BODY:
		out.made["on_body"] = picks.chest_bones
		out.made["above_floor"] = chest
	elif place == FxPreset.Place.ACTOR_GROUND:
		out.made["on_body"] = picks.hip_bones
	elif place == FxPreset.Place.ACTOR_BLADE:
		out.made["blade"] = [e.bone] as Array[StringName] if e.bone != &"" else picks.blade_bones
	if preset.fly_frames == 0 and picks.offset_of(e.at, preset.lead_frames) >= 0.0:
		out.made["on_blow"] = true
	if rides:
		out.made["rides"] = true
		out.made["look"] = _without_body(preset.look)
	elif preset.fly_bow != Vector2.ZERO:
		out.made["bow"] = preset.fly_bow
	return out


## The flight of the move's own thing that overlaps `seconds` from `start` on (both counted from the blow), zero = none.
func _ride(start: float, seconds: float) -> Vector2:
	if thing_flights.is_valid() and thing_config != null:
		for flight: Vector2 in thing_flights.call():
			if flight.x < start + seconds and flight.y > start:
				return flight
	return Vector2.ZERO


## The thing is the body of the projectile: `look` without the layers that draw another one.
func _without_body(look: SceneFxLook) -> SceneFxLook:
	var out := look.duplicate() as SceneFxLook
	out.layers = look.layers.filter(func(l: SceneFxLayer) -> bool: return not l.name in thing_config.fx_body_layers)
	return out


func _height(who, picks: FxPicks) -> float:
	var tall: float = height_of.call(who) if height_of.is_valid() and is_instance_valid(who) else 0.0
	return tall if tall > 0.0 else picks.reference_height


func _hand(picks: FxPicks) -> StringName:
	if is_instance_valid(_actor):
		for skeleton: Skeleton3D in _actor.find_children("*", "Skeleton3D", true, false):
			for bone in picks.hand_bones:
				if skeleton.find_bone(bone) >= 0:
					return bone
	return picks.hand_bones[0]


func _effect(made: Dictionary) -> SceneFx:
	var fx := SceneFx.new()
	fx.process_priority = process_priority + 1  # after it was moved, or its trail ends a frame behind it  # tune-ok
	fx.look = made["look"]
	fx.palette = made["palette"]
	fx.size_scale = made["size"]
	fx.life_scale = made["life"]
	fx.count_scale = made["count"]
	fx.aim_degrees = made["aim"]
	fx.repeatable = repeatable
	if made.has("blade") and is_instance_valid(_actor):
		fx.blade = BladeHold.find(_actor, made["blade"])
	if flash_strength.is_valid():
		fx.strength = flash_strength.call()
	if is_instance_valid(_target):
		fx.floor_y = _target.global_position.y
	if is_instance_valid(_actor):
		fx.hero_at = _actor.global_position
	return fx


## The middle of the thing in the attacker's hands, or `hand` when they are empty. Null once the thing has left them:
## the effect ends where the thing was, it does not jump back to the hand. `seen` is one effect's memory of that.
func _around_thing(hand: Callable, seen: Dictionary) -> Variant:
	var thing: Variant = thing_held.call(_actor) if thing_held.is_valid() else null
	if thing != null:
		seen["thing"] = true
		return thing
	return null if seen.has("thing") else hand.call()


## `anchor`'s point, upright, its +Z the way from the attacker to the target.
func _toward_target(anchor: Callable) -> Variant:
	var at: Variant = anchor.call()
	if at == null:
		return null
	var ahead := Vector3.BACK
	if is_instance_valid(_actor) and is_instance_valid(_target):
		var way := _target.global_position - _actor.global_position
		if Vector2(way.x, way.z).length() > 0.01:  # tune-ok
			ahead = Vector3(way.x, 0.0, way.z).normalized()
	return Transform3D(Basis.looking_at(ahead, Vector3.UP, true), (at as Transform3D).origin)


## `anchor`'s point, upright, its +Z the way to the middle of the move's enemies (on the floor); the target without them.
func _toward_enemies(anchor: Callable) -> Variant:
	var at: Variant = anchor.call()
	if at == null:
		return null
	var from: Vector3 = (at as Transform3D).origin
	var way := _enemy_point(from) - from
	var ahead := Vector3(way.x, 0.0, way.z).normalized() if Vector2(way.x, way.z).length() > 0.01 else Vector3.BACK  # tune-ok
	return Transform3D(Basis.looking_at(ahead, Vector3.UP, true), from)


func _enemy_point(otherwise: Vector3) -> Vector3:
	var middle: Variant = _middle(_enemies)
	if middle != null:
		return (middle as Transform3D).origin
	return _target.global_position if is_instance_valid(_target) else otherwise


## `local` stretched along +Z, so that what is drawn `reach` metres ahead lands in the middle of the enemies.
func _reaching(local: Transform3D, mouth: Callable, made: Dictionary) -> Transform3D:
	var at: Variant = mouth.call()
	if at == null:
		return local
	var from: Vector3 = (at as Transform3D).origin
	var way := _enemy_point(from) - from
	var far := Vector2(way.x, way.z).length()
	var drawn: float = made["reach"] * made["size"] * (made["look"] as SceneFxLook).scale
	if far <= 0.01 or drawn <= 0.0:  # tune-ok
		return local
	local.basis = local.basis * Basis.from_scale(Vector3(1.0, 1.0, far / drawn))
	return local


## Where the attacker's mouth is (FxPicks.mouth_spots), its +Z out of the face. An invalid Callable: a body with none of
## those bones.
func _mouth() -> Callable:
	if not is_instance_valid(_actor):
		return Callable()
	var picks := load(FxPicks.PATH) as FxPicks
	var skeletons := _actor.find_children("*", "Skeleton3D", true, false)
	for bone: StringName in picks.mouth_spots:
		for skeleton: Skeleton3D in skeletons:
			var index := skeleton.find_bone(bone)
			if index >= 0:
				_follow(skeleton)
				return _mouth_at.bind(skeleton, index, picks.mouth_spots[bone] * (_height(_actor, picks) / picks.reference_height))
	return Callable()


## The lips: `offset` from the bone, in axes that turn as far as the head has turned from its rest pose. Rigs name and
## turn their bones differently, so the bone's own axes are not used.
func _mouth_at(skeleton, index: int, offset: Vector3) -> Variant:
	if not is_instance_valid(skeleton):
		return null
	var pose: Transform3D = skeleton.get_bone_global_pose(index)
	var turned: Basis = pose.basis.orthonormalized() * skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse()
	var face: Basis = (skeleton.global_basis.orthonormalized() * turned).orthonormalized()
	var at: Vector3 = skeleton.global_transform * pose.origin
	return Transform3D(face, at + face * offset)


## One Callable per place the entry appears at; each returns that point's transform, or null once it is gone.
func _anchors(e: FxScheduleEntry) -> Array[Callable]:
	var out: Array[Callable] = []
	match e.attach:
		FxScheduleEntry.Attach.ACTOR:
			if is_instance_valid(_actor):
				out.append(_standing(e, _actor))
		FxScheduleEntry.Attach.TARGET:
			if is_instance_valid(_target):
				out.append(_standing(e, _target))
		FxScheduleEntry.Attach.EACH_ENEMY:
			for enemy in _enemies:
				if is_instance_valid(enemy):
					out.append(_standing(e, enemy))
		FxScheduleEntry.Attach.EACH_ALLY:
			if is_instance_valid(e.ally):
				out.append(_standing(e, e.ally))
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
		FxScheduleEntry.Attach.MOUTH:
			var mouth := _mouth()
			if mouth.is_valid():
				out.append(mouth)
			elif not _warned.has(&"mouth"):
				_warned[&"mouth"] = true
				push_warning("fx schedule: the attacker has no head bone for its mouth, entry skipped")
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


## Where `who` stands, or for a preset that wants it (`on_body`) where the body really is now.
func _standing(e: FxScheduleEntry, who: Node3D) -> Callable:
	if not e.made.has("on_body"):
		return _feet.bind(who)
	var on_floor: bool = not e.made.has("above_floor")
	for skeleton: Skeleton3D in who.find_children("*", "Skeleton3D", true, false):
		for bone: StringName in e.made["on_body"]:
			var index := skeleton.find_bone(bone)
			if index >= 0:
				_follow(skeleton)
				return _body_at.bind(who, skeleton, index, on_floor)
	return _moved_feet.bind(who, e.made.get("above_floor", Vector3.ZERO))


func _body_at(who, skeleton, index: int, on_floor: bool) -> Variant:
	if not is_instance_valid(who) or not is_instance_valid(skeleton):
		return null
	var at: Vector3 = (skeleton.global_transform * skeleton.get_bone_global_pose(index)).origin
	if on_floor:
		at.y = who.global_position.y
	return Transform3D(Basis.IDENTITY, at)


## A body without the bones: its place, moved along with what a path does to the picture (CombatantView.path_offset).
func _moved_feet(who, above: Vector3) -> Variant:
	if not is_instance_valid(who):
		return null
	var moved: Vector3 = who.path_offset() if who.has_method("path_offset") else Vector3.ZERO
	return Transform3D(Basis.IDENTITY, who.global_position + moved + above)


func _still(at: Transform3D) -> Variant:
	return at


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
	item["flight"] = {"from": from, "to": to, "start": e.start, "seconds": e.fly_seconds, "rides": e.made.has("rides")}
	if e.made.has("bow"):
		var right := (to - from).cross(Vector3.UP).normalized()
		item["flight"]["bow"] = right * e.made["bow"].x + Vector3.UP * e.made["bow"].y
	item["basis"] = Basis.looking_at(to - from, Vector3.UP, true).scaled(Vector3.ONE * e.scale)
	item["on_skeleton"] = false


func _place(item: Dictionary) -> void:
	if item.has("flight"):
		var flight: Dictionary = item["flight"]
		var share := clampf((_t - flight["start"]) / flight["seconds"], 0.0, 1.0)
		var spot := (flight["from"] as Vector3).lerp(flight["to"], share)
		if flight.has("bow"):  # a bowed path, and the effect points along it
			spot += flight["bow"] * sin(share * PI)
			var ahead: Vector3 = (flight["to"] - flight["from"]) + flight["bow"] * PI * cos(share * PI)
			item["basis"] = Basis.looking_at(ahead, Vector3.UP, true)
		if flight.get("rides", false):
			var thing: Variant = thing_spot.call(_actor, _target)
			if thing != null:
				var way := (thing as Transform3D).basis
				item["basis"] = way.scaled(Vector3.ONE * (item["local"] as Transform3D).basis.get_scale().x)
				spot = (thing as Transform3D).origin - way.z * thing_config.fx_behind
		(item["holder"] as Node3D).global_transform = Transform3D(item["basis"], spot)
		return
	var at: Variant = (item["anchor"] as Callable).call()
	if at == null:  # a gone anchor leaves the scene where it was
		if item.get("in_hand", false):
			_fade_in_place(item)
		return
	var placed := (at as Transform3D) * (item["local"] as Transform3D)
	if item.has("beam_to"):
		placed = _beam(placed.origin, item["beam_to"], (item["local"] as Transform3D).basis.get_scale().x)
	(item["holder"] as Node3D).global_transform = placed


## What gathered around a thing in the hands shrinks away once the thing has left them.
func _fade_in_place(item: Dictionary) -> void:
	var holder: Node3D = item["holder"]
	var fade := thing_config.fx_leave_seconds if thing_config != null else 0.0
	if not item.has("left_at"):
		item["left_at"] = _t
		item["left_size"] = holder.scale
		item["end"] = minf(item["end"], _t + fade)
	if fade > 0.0:
		holder.scale = (item["left_size"] as Vector3) * maxf(1.0 - (_t - item["left_at"]) / fade, 0.01)  # not 0: a flat scale has no inverse  # tune-ok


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
	sweep()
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
