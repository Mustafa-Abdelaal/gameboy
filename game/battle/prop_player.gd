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
	var anim: AnimationPlayer
	var meshes: Array[GeometryInstance3D] = []
	var path: PropPath
	var config: PropCueConfig
	var clock: Callable  # the frame it is now, counted from the hit
	var actor: CombatantView
	var target: CombatantView
	var line := -1
	var share := 0.0  # of the line that has passed
	var size := 0.0
	var turned := 0.0  # radians
	var from := Vector3.ZERO  # where the running flight began

## Returns true once the player pressed skip: everything goes.
var skipped := Callable()
## Height in metres of a CombatantView.
var height_of := Callable()

var _live: Array[Prop] = []
var _last_id := 0
var _skeletons: Array[Skeleton3D] = []


func _init() -> void:
	process_priority = 100  # after the camera and the fighters have moved this frame  # tune-ok


## Shows `scene` doing `path`. `clock` returns the frame it is now, counted from the hit. Returns its number.
func launch(scene: PackedScene, path: PropPath, config: PropCueConfig, clock: Callable, actor: CombatantView, target: CombatantView) -> int:
	var prop := Prop.new()
	_last_id += 1
	prop.id = _last_id
	prop.path = path
	prop.config = config
	prop.clock = clock
	prop.actor = actor
	prop.target = target
	prop.node = Node3D.new()  # keeps the scene root's own transform
	add_child(prop.node)
	prop.node.add_child(scene.instantiate())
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
	var line := path.line_at(frame)
	prop.node.visible = line >= 0
	if line < 0:
		return
	if line == prop.line and path.in_hand(line) and prop.actor.time_factor() <= 0.0:
		return  # a hit-stop holds the hand and what is in it
	var end := path.end_of(line, prop.config.last_frames)
	if frame >= end:  # only the last line can be over
		_remove(prop)
		return
	if line != prop.line and path.verbs[line] == PropPath.FLY:
		prop.from = _spot(prop, path.places[line - 1], path.sizes_from[line])
	prop.line = line
	prop.share = clampf((frame - path.frames[line]) / (end - path.frames[line]), 0.0, 1.0)
	prop.size = lerpf(path.sizes_from[line], path.sizes_to[line], ease(prop.share, prop.config.size_curve))
	prop.turned += prop.config.spin_turns.get(path.verbs[line], 0.0) * TAU * delta
	_place(prop)
	_dress(prop, path.verbs[line])


func _place(prop: Prop) -> void:
	var way := prop.target.home_position - prop.actor.home_position
	var turn := Basis(Vector3.UP, atan2(way.x, way.z) + prop.turned)
	prop.node.global_transform = Transform3D(turn.scaled(Vector3.ONE * maxf(prop.size, TINY)), _where(prop))


func _where(prop: Prop) -> Vector3:
	var config := prop.config
	var verb := prop.path.verbs[prop.line]
	if verb == PropPath.FLY:
		var to := _spot(prop, prop.path.landing_of(prop.line), prop.size)  # the target may move meanwhile
		return prop.from.lerp(to, prop.share) + Vector3.UP * config.arc_heights[prop.path.places[prop.line]] * sin(prop.share * PI)
	var spot := _spot(prop, prop.path.places[prop.line], prop.size)
	if verb == &"rattle":
		var beat: float = prop.clock.call() * config.rattle_rate
		# Three speeds that never meet, so it shakes instead of circling.
		spot += Vector3(sin(beat), sin(beat * 1.31), sin(beat * 0.73)) * lerpf(config.rattle_from, config.rattle_to, prop.share)  # tune-ok
	return spot


func _spot(prop: Prop, place: StringName, size: float) -> Vector3:
	var config := prop.config
	var target_feet := prop.target.global_position + prop.target.path_offset()
	match place:
		&"R_hand":
			return _hand(prop, config.right_hand_bones, config.right_finger_bones, size)
		&"L_hand":
			return _hand(prop, config.left_hand_bones, config.left_finger_bones, size)
		&"between_hands":
			return _hand(prop, config.right_hand_bones, config.right_finger_bones, 0.0).lerp(
					_hand(prop, config.left_hand_bones, config.left_finger_bones, 0.0), 0.5)  # tune-ok
		&"above_target":
			return target_feet + Vector3.UP * (_height(prop.target) + config.above_height)
		&"around_target":
			return target_feet + Vector3.UP * _height(prop.target) * config.around_share
		&"floor":
			return prop.target.global_position + Vector3.UP * config.floor_height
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
	var gone := prop.share if verb in prop.config.fading_verbs else 0.0
	for mesh in prop.meshes:
		if mesh is MeshInstance3D and (mesh as MeshInstance3D).get_active_material(0) is ShaderMaterial:
			mesh.set_instance_shader_parameter(&"fade", gone)  # our own shaders do it themselves
		else:
			mesh.transparency = gone
	if prop.anim != null and prop.anim.has_animation(verb):
		prop.anim.play(verb)
		prop.anim.seek(prop.share * prop.anim.get_animation(verb).length, true)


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
