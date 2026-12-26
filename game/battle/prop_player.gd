class_name PropPlayer
extends Node3D
## Shows the things of `prop` cues: a spark in a hand that flies to the enemy, a bomb between two hands. What each
## does comes from its lines (PropPath), how from PropCueConfig, and when from a clock the CuePlayer hands over,
## so a flight lands on the frame of the blow. Several can run at once. `stop` removes them all at once (a skip,
## a restart, the end of the move). Presentation only.

## The smallest size a thing is drawn at: a scale of 0 breaks its transform.
const TINY := 0.001  # tune-ok

## One thing on the stage.
class Prop:
	var id: int
	var node: Node3D
	var own: PropScene  # what the scene wants done differently, or null
	var anim: AnimationPlayer
	var meshes: Array[GeometryInstance3D] = []
	var path: PropPath
	var config: PropCueConfig
	var clock: Callable  # the frame it is now, counted from the hit
	var actor: CombatantView
	var target: CombatantView
	var middle := Vector3.INF  # of the move's enemies, on the floor; INF = not told
	var line := -1
	var share := 0.0  # of the line that has passed
	var size := 0.0
	var turned := 0.0  # radians
	var from := Vector3.ZERO  # where the running flight began
	var way := Vector3.ZERO  # of the running flight, right now
	var held := 0.0  # frames a hit-stop held its clip in this line
	var last_frame := 0.0

## Returns true once the player pressed skip: everything goes.
var skipped := Callable()
## Height in metres of a CombatantView.
var height_of := Callable()

var _live: Array[Prop] = []
var _last_id := 0
var _skeletons: Array[Skeleton3D] = []


func _init() -> void:
	process_priority = 100  # after the camera and the fighters have moved this frame  # tune-ok


## Shows `scene` doing `path`. `clock` returns the frame it is now, counted from the hit. `middle` is the floor in the
## middle of the move's enemies (without it, `between_enemies` is the target's place). Returns its number.
func launch(scene: PackedScene, path: PropPath, config: PropCueConfig, clock: Callable, actor: CombatantView, target: CombatantView,
		middle := Vector3.INF) -> int:
	var prop := Prop.new()
	_last_id += 1
	prop.id = _last_id
	prop.path = path
	prop.config = config
	prop.clock = clock
	prop.actor = actor
	prop.target = target
	prop.middle = middle
	prop.node = Node3D.new()  # keeps the scene root's own transform
	add_child(prop.node)
	prop.node.add_child(scene.instantiate())
	prop.own = prop.node.get_child(0) as PropScene
	for mesh in prop.node.find_children("*", "GeometryInstance3D", true, false):
		prop.meshes.append(mesh as GeometryInstance3D)
	prop.anim = prop.node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if prop.anim != null:
		prop.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_live.append(prop)
	for skeleton: Skeleton3D in actor.find_children("*", "Skeleton3D", true, false):
		if not _skeletons.has(skeleton):
			_skeletons.append(skeleton)
			skeleton.skeleton_updated.connect(_follow_hands)
	_advance(prop, 0.0)
	return prop.id


func is_running(id: int) -> bool:
	return _live.any(func(p: Prop) -> bool: return p.id == id)


## Where thing `id` is now, null while it is not to be seen.
func spot_of(id: int) -> Variant:
	for prop in _live:
		if prop.id == id and prop.line >= 0:
			return prop.node.global_position
	return null


## Where the thing is that flies from `actor` to `target` right now, its +Z along the flight, or null: a ready-made
## projectile rides on it (FxSchedulePlayer).
func flying(actor: Node3D, target: Node3D) -> Variant:
	for prop in _live:
		if prop.line >= 0 and prop.path.verbs[prop.line] == PropPath.FLY and prop.actor == actor and prop.target == target:
			return prop.node.global_transform.orthonormalized() if prop.way.is_zero_approx() \
					else Transform3D(Basis.looking_at(prop.way, Vector3.UP, true), prop.node.global_position)
	return null


func stop() -> void:
	for prop in _live.duplicate():
		_remove(prop)


func _process(delta: float) -> void:
	if not _live.is_empty() and skipped.is_valid() and skipped.call():
		stop()
	for prop: Prop in _live.duplicate():
		_advance(prop, delta)


func _advance(prop: Prop, delta: float) -> void:
	if not is_instance_valid(prop.actor) or not is_instance_valid(prop.target):
		_remove(prop)
		return
	var path := prop.path
	var frame: float = prop.clock.call()
	var line := mini(path.line_at(frame), prop.line + 1)  # one long frame may shorten a line, never jump over it
	prop.node.visible = line >= 0
	if line < 0:
		return
	if line != prop.line and path.clips[line] != null:
		prop.held = 0.0
	elif line == prop.line and prop.actor.time_factor() <= 0.0:
		prop.held += frame - prop.last_frame
	prop.last_frame = frame
	if line == prop.line and path.in_hand(line) and prop.actor.time_factor() <= 0.0:
		return  # a hit-stop holds the hand and what is in it
	var end := path.end_of(line, prop.config.last_frames)
	if line == prop.line and frame >= end:  # only the last line can be over
		_remove(prop)
		return
	if line != prop.line and frame >= end:
		frame = path.frames[line]  # begun too late: its start still shows, for one picture
	if line != prop.line and (path.verbs[line] == PropPath.FLY or _glides(path, line)):
		prop.from = _spot(prop, path.places[line - 1], path.sizes_from[line])
	prop.line = line
	prop.share = clampf((frame - path.frames[line]) / (end - path.frames[line]), 0.0, 1.0)
	if prop.own == null or line == 0 or not path.verbs[line] in prop.own.keeps_size:
		prop.size = lerpf(path.sizes_from[line], path.sizes_to[line], ease(prop.share, prop.config.size_curve))
	if prop.own == null or not prop.own.turns_itself:
		prop.turned += prop.config.spin_turns.get(path.verbs[line], 0.0) * TAU * delta
	_place(prop)
	_dress(prop, path.verbs[line])
	if prop.own is CreatureProp:
		_move_creature(prop, frame, delta)
	else:
		_play_clip(prop, frame)


## A thing that grows at another place than it was before glides there.
func _glides(path: PropPath, line: int) -> bool:
	return line > 0 and path.verbs[line] == &"grow" and path.verbs[line - 1] != PropPath.FLY and path.places[line] != path.places[line - 1]


func _place(prop: Prop) -> void:
	var way := prop.target.home_position - prop.actor.home_position
	var turn := Basis(Vector3.UP, atan2(way.x, way.z) + prop.turned)
	prop.node.global_transform = Transform3D(turn.scaled(Vector3.ONE * maxf(prop.size, TINY)), _where(prop))


func _where(prop: Prop) -> Vector3:
	var config := prop.config
	var verb := prop.path.verbs[prop.line]
	if verb == PropPath.FLY:
		var to := _spot(prop, prop.path.landing_of(prop.line), prop.size)  # the target may move meanwhile
		var rise := Vector3.UP * config.arc_heights[prop.path.places[prop.line]]
		var share := ease(prop.share, config.flight_curves.get(prop.path.places[prop.line], 1.0))
		prop.way = to - prop.from + rise * PI * cos(share * PI)
		return prop.from.lerp(to, share) + rise * sin(share * PI)
	var spot := _spot(prop, prop.path.places[prop.line], prop.size)
	if _glides(prop.path, prop.line):
		spot = prop.from.lerp(spot, smoothstep(0.0, 1.0, prop.share))
	if verb == &"rattle":
		var beat: float = prop.clock.call() * config.rattle_rate
		# Three speeds that never meet, so it shakes instead of circling.
		spot += Vector3(sin(beat), sin(beat * 1.31), sin(beat * 0.73)) * lerpf(config.rattle_from, config.rattle_to, prop.share)  # tune-ok
	return spot


func _spot(prop: Prop, place: StringName, size: float) -> Vector3:
	var creature := prop.own as CreatureProp
	if creature == null:
		return _thing_spot(prop, place, size)
	var spot := _thing_spot(prop, place, 0.0)
	if place in [&"behind_hero", &"beside_hero"]:
		var hero := prop.actor.global_position + prop.actor.path_offset()
		spot += ((spot - hero) * Vector3(1.0, 0.0, 1.0)).normalized() * creature.room * size
	elif place == &"front_of_target":
		spot += (prop.actor.home_position - prop.target.home_position).normalized() * creature.room * size
	if place in PropPath.GROUND:
		spot.y = prop.actor.home_position.y
	return spot


func _thing_spot(prop: Prop, place: StringName, size: float) -> Vector3:
	var config := prop.config
	var target_feet := prop.target.global_position + prop.target.path_offset()
	match place:
		&"R_hand":
			return _hand(prop, config.right_hand_bones, config.right_finger_bones, size)
		&"L_hand":
			return _hand(prop, config.left_hand_bones, config.left_finger_bones, size)
		&"between_hands":
			var ahead := (prop.target.home_position - prop.actor.home_position).normalized()
			return _hand(prop, config.right_hand_bones, config.right_finger_bones, 0.0).lerp(
					_hand(prop, config.left_hand_bones, config.left_finger_bones, 0.0), 0.5) + ahead * size * config.between_push  # tune-ok
		&"above_target":
			return target_feet + Vector3.UP * (_height(prop.target) + config.above_height)
		&"around_target":
			return target_feet + Vector3.UP * _height(prop.target) * config.around_share
		&"floor":
			return prop.target.global_position + Vector3.UP * config.floor_height
		&"between_enemies":
			return (prop.middle if prop.middle.is_finite() else prop.target.global_position) + Vector3.UP * config.floor_height
		&"above_enemies":
			return (prop.middle if prop.middle.is_finite() else prop.target.global_position) + Vector3.UP * config.above_enemies_height
		&"beside_hero":
			var side := Vector3.UP.cross(prop.target.home_position - prop.actor.home_position).normalized()  # the cameras of an attack stand on the other one
			var half := size * 0.5  # from its edge to its middle  # tune-ok
			return prop.actor.global_position + prop.actor.path_offset() + side * (config.beside_gap + half) \
					+ Vector3.UP * (config.beside_height + half)
		&"front_of_target":
			var near := (prop.actor.home_position - prop.target.home_position).normalized()
			return target_feet + near * config.front_distance + Vector3.UP * config.floor_height
		&"above_hero":
			return prop.actor.global_position + prop.actor.path_offset() + Vector3.UP * (_height(prop.actor) + config.above_hero_height)
		&"behind_hero":
			var back := (prop.actor.home_position - prop.target.home_position).normalized()
			return prop.actor.global_position + prop.actor.path_offset() + back * config.behind_distance + Vector3.UP * config.behind_height
	# on_target: the point the ready-made effects hit (FxSchedulePlayer), so a thing and its burst meet.
	return target_feet + Vector3.UP * _height(prop.target) * (load(FxPicks.PATH) as FxPicks).chest_share


## Just beyond the fingers of one hand, so a big thing does not sit inside the arm. A body without such a bone
## holds it where its shots leave.
func _hand(prop: Prop, hands: Array[StringName], fingers: Array[StringName], size: float) -> Vector3:
	for skeleton in _skeletons:
		if not is_instance_valid(skeleton) or not prop.actor.is_ancestor_of(skeleton):
			continue
		var hand := _first_bone(skeleton, hands)
		if hand < 0:
			continue
		var at := (skeleton.global_transform * skeleton.get_bone_global_pose(hand)).origin
		var finger := _first_bone(skeleton, fingers)
		if finger < 0:
			return at
		var along := (skeleton.global_transform * skeleton.get_bone_global_pose(finger)).origin - at
		return at + along.normalized() * (prop.config.hand_reach + size * prop.config.hand_size_share)
	return prop.actor.muzzle_position()


func _first_bone(skeleton: Skeleton3D, names: Array[StringName]) -> int:
	for bone in names:
		var index := skeleton.find_bone(bone)
		if index >= 0:
			return index
	return -1


func _height(view: CombatantView) -> float:
	return height_of.call(view) if height_of.is_valid() else view.chest_position().y - view.global_position.y


func _dress(prop: Prop, verb: StringName) -> void:
	if prop.own is CreatureProp:
		return
	# Only its last line makes a thing see-through: what bursts and then fades is still there in between.
	var last := prop.line == prop.path.verbs.size() - 1
	var gone := prop.share if last and verb in prop.config.fading_verbs else 0.0
	for mesh in prop.meshes:
		if mesh is MeshInstance3D and (mesh as MeshInstance3D).get_active_material(0) is ShaderMaterial:
			mesh.set_instance_shader_parameter(&"fade", gone)  # our own shaders do it themselves
		else:
			mesh.transparency = gone
	if prop.anim != null and prop.path.clips[prop.line] == null and prop.anim.has_animation(verb):
		prop.anim.play(verb)
		prop.anim.seek(prop.share * prop.anim.get_animation(verb).length, true)


## The clip a line names, on a thing that is no creature.
func _play_clip(prop: Prop, frame: float) -> void:
	var words := prop.path.clips[prop.line]
	if words == null or prop.anim == null:
		return
	var clip := ClipWords.full_name(words.name, prop.anim.get_animation_list())
	if clip.is_empty():
		return
	var moving := prop.anim.get_animation(clip)
	prop.anim.play(clip)
	prop.anim.seek(maxf(words.second_at(frame - prop.held, prop.path.frames[prop.line], moving.length, moving.loop_mode != Animation.LOOP_NONE), 0.0), true)


## A creature plays the clip of its line, or goes on with the one before (its idle clip when there is none), and dissolves in
## while it appears and out while its last line makes it vanish.
func _move_creature(prop: Prop, frame: float, delta: float) -> void:
	var body := (prop.own as CreatureProp).body
	if body == null:
		return
	var path := prop.path
	var verb := path.verbs[prop.line]
	if prop.line == path.verbs.size() - 1 and verb in prop.config.fading_verbs:
		body.set_gone(prop.share)
	else:
		body.set_gone(1.0 - prop.share if verb == &"appear" else 0.0)
	var step := 0.0 if prop.actor.time_factor() <= 0.0 else delta
	var from := path.clip_line(prop.line)
	while from >= 0:
		var words := path.clips[from]
		if not body.clip_named(words.name).is_empty():
			var second := words.second_at(frame - prop.held, path.frames[from], body.length_of(words.name), body.loops(words.name))
			if second >= 0.0 or path.clip_line(from - 1) < 0:  # not begun yet: the one before goes on, the first one waits in its first pose
				body.show_clip(words.name, step, prop.config.clip_blend, maxf(second, 0.0))
				return
		from = path.clip_line(from - 1)
	body.show_clip(body.look.idle_clip, step, prop.config.clip_blend)


## Bone modifiers (cloth, blends) pose the skeleton after _process, so what is in a hand is placed again then.
func _follow_hands() -> void:
	for prop in _live:
		if prop.line >= 0 and prop.path.in_hand(prop.line) and is_instance_valid(prop.actor) and is_instance_valid(prop.target):
			_place(prop)


func _remove(prop: Prop) -> void:
	_live.erase(prop)
	remove_child(prop.node)
	prop.node.queue_free()
	if _live.is_empty():
		for skeleton in _skeletons:
			if is_instance_valid(skeleton):
				skeleton.skeleton_updated.disconnect(_follow_hands)
		_skeletons.clear()
