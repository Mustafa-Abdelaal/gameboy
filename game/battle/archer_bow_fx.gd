class_name ArcherBowFx
extends Node3D
## Archer's great bow in the fist of his bow hand, with the spiral sword as its arrow, for one move of an
## FxSchedule. Both are traced in (TracedWeapons). Every frame the bow is turned along the line from the
## drawing hand to the bow hand, the string is pulled to the drawing hand and the limbs bend with it; after
## the shot the arrow is gone, the string springs back and the bow breaks up. Presentation only.

const HANDS: Array[Array] = [[&"LeftHand", &"MiddleFinger1_L"], [&"RightHand", &"MiddleFinger1_R"]]
const NOCK := &"ArchB_01_JNT"
## Per limb: its four joints from the grip out, the string's end on it, and which way it turns to bend.
const LIMBS: Array[Dictionary] = [
	{"joints": [&"ArchAUp_00_JNT", &"ArchAUp_01_JNT", &"ArchAUp_02_JNT", &"ArchAUp_03_JNT"], "end": &"ArchC_01_JNT", "turn": -1.0},
	{"joints": [&"ArchADn_00_JNT", &"ArchADn_01_JNT", &"ArchADn_02_JNT", &"ArchADn_03_JNT"], "end": &"ArchD_01_JNT", "turn": 1.0},
]

@export var look: ArcherBowLook

var _body: Skeleton3D
var _traced: TracedWeapons
var _bow: Node3D
var _arrow: Node3D
var _strings: Skeleton3D  # the bow's own bones
var _t := 0.0
var _aim := Vector3.BACK
var _heat: ShaderMaterial  # this arrow's own copy
var _arrow_fx: Node3D


## What this look adds to the arrow, standing still, for the shader warm-up.
static func sample(from: ArcherBowLook) -> Node3D:
	var out := Node3D.new()
	if from.arrow_heat != null:
		var glowing := MeshInstance3D.new()
		glowing.mesh = BoxMesh.new()
		glowing.material_overlay = from.arrow_heat
		out.add_child(glowing)
	if from.arrow_fx != null:
		var hanging := from.arrow_fx.instantiate()
		hanging.set(&"warming", true)
		out.add_child(hanging)
	return out


## FxSchedulePlayer hands over the attacker before this enters the tree.
func set_fighter(actor: Node3D) -> void:
	for found: Skeleton3D in actor.find_children("*", "Skeleton3D", true, false):
		if found.find_bone(HANDS[0][0]) >= 0:
			_body = found
			return


func _ready() -> void:
	process_priority = 103  # after the fighter's clip and the schedule player  # tune-ok
	if look == null or look.pair == null or _body == null:
		return
	_traced = TracedWeapons.new()
	add_child(_traced)
	_traced.setup(look.pair, _body)
	_bow = _traced.weapon_of(TracedWeapons.Hand.LEFT)
	_arrow = _traced.weapon_of(TracedWeapons.Hand.RIGHT)
	if _bow != null:
		var bones := _bow.find_children("*", "Skeleton3D", true, false)
		_strings = bones[0] as Skeleton3D if not bones.is_empty() else null
	_aim = _body.global_basis.z.normalized()
	_body.skeleton_updated.connect(_place)


func _exit_tree() -> void:
	if _traced != null:
		if is_instance_valid(_body) and _body.skeleton_updated.is_connected(_place):
			_body.skeleton_updated.disconnect(_place)
		_traced.remove()


func _process(delta: float) -> void:
	if _traced == null:
		return
	var before := _t
	_t += delta
	if _passed(before, look.bow_at):
		_traced.trace(TracedWeapons.Hand.LEFT)
	if _passed(before, look.arrow_at):
		_traced.trace(TracedWeapons.Hand.RIGHT)
	if _passed(before, look.break_at):
		_traced.shatter(TracedWeapons.Hand.LEFT)
	_traced.tick(delta)
	_glow()
	_place()


## The arrow heats up, turns to its second colour and carries its own effect.
func _glow() -> void:
	if _arrow == null:
		return
	if look.arrow_fx != null and _arrow_fx == null and _t >= look.arrow_fx_at and _t < look.release_at:
		_arrow_fx = look.arrow_fx.instantiate()
		_arrow.add_child(_arrow_fx)
	if look.arrow_heat == null:
		return
	if _heat == null:
		_heat = look.arrow_heat.duplicate()
		for mesh: MeshInstance3D in _arrow.find_children("*", "MeshInstance3D", true, false):
			mesh.material_overlay = _heat
	_heat.set_shader_parameter(&"heat", smoothstep(look.heat_from, look.heat_full, _t))
	_heat.set_shader_parameter(&"cooled", smoothstep(look.cool_from, look.cool_full, _t))
	_heat.set_shader_parameter(&"seconds", _t)


func _passed(before: float, at: float) -> bool:
	return _t >= at and (before < at or is_zero_approx(before))


func _place() -> void:
	if not is_instance_valid(_body) or _bow == null:
		return
	var grip := _fist(HANDS[0])
	var hook := _fist(HANDS[1])
	if _t < look.release_at:
		var line := grip - hook
		var ahead := _body.global_basis.z.normalized()
		# Hands close together say nothing about the aim.
		_aim = ahead.slerp(line.normalized(), clampf((line.length() - 0.2) / 0.3, 0.0, 1.0))  # tune-ok
	var side := Vector3.UP.cross(_aim).normalized()
	var turned := Basis(side, _aim.cross(side), _aim).rotated(_aim, deg_to_rad(look.cant_degrees))
	_bow.global_transform = Transform3D(turned * Basis.from_scale(Vector3.ONE * look.bow_scale), grip)

	var drawn := clampf((_t - look.draw_from) / look.draw_seconds, 0.0, 1.0)
	if _t >= look.release_at:
		drawn = 1.0 - clampf((_t - look.release_at) / look.snap_seconds, 0.0, 1.0)
	var pull := 0.0
	var nock_at := grip
	if _strings != null:
		pull = _string(drawn, minf((grip - hook).length(), look.max_draw), hook)
		var nock := _strings.find_bone(NOCK)
		if nock >= 0:
			nock_at = _strings.global_transform * _strings.get_bone_global_pose(nock).origin
	if _arrow != null:
		_arrow.visible = _t < look.release_at
		var along := Basis(side, _aim, side.cross(_aim))
		_arrow.global_transform = Transform3D(along * Basis.from_scale(Vector3(look.arrow_thickness, 1.0, look.arrow_thickness) * look.arrow_scale), nock_at - _aim * look.arrow_back)


## Pulls the string `drawn` of the way to the hand `reach` metres behind the grip and bends the limbs with it.
func _string(drawn: float, reach: float, hook: Vector3) -> float:
	var nock := _strings.find_bone(NOCK)
	if nock < 0:
		return 0.0
	var bend := deg_to_rad(look.bend_degrees) * drawn * clampf(reach / look.max_draw, 0.0, 1.0)
	for limb: Dictionary in LIMBS:
		for joint: StringName in limb["joints"]:
			_turn(joint, bend * limb["turn"])
	for limb: Dictionary in LIMBS:
		_carry(limb["end"], limb["joints"].back())
	# The string's middle: from its rest toward the drawing hand.
	var rest := _strings.get_bone_global_rest(nock).origin
	var in_hand := _strings.global_transform.affine_inverse() * hook
	_move(nock, rest.lerp(in_hand, drawn))
	return reach * drawn


## Turns a limb joint by `angle` around the bow's sideways axis, from its rest.
func _turn(joint: StringName, angle: float) -> void:
	var bone := _strings.find_bone(joint)
	if bone < 0:
		return
	var rest := _strings.get_bone_global_rest(bone).basis.orthonormalized()
	var local := rest.inverse() * Basis(Vector3.RIGHT, angle) * rest
	_strings.set_bone_pose_rotation(bone, _strings.get_bone_rest(bone).basis.get_rotation_quaternion() * local.get_rotation_quaternion())


## Keeps the string's end on the limb tip it hangs from.
func _carry(end: StringName, tip: StringName) -> void:
	var at_end := _strings.find_bone(end)
	var at_tip := _strings.find_bone(tip)
	if at_end < 0 or at_tip < 0:
		return
	var held := _strings.get_bone_global_rest(at_tip).affine_inverse() * _strings.get_bone_global_rest(at_end).origin
	_move(at_end, _strings.get_bone_global_pose(at_tip) * held)


## Puts a bone's joint at `at` (skeleton space).
func _move(bone: int, at: Vector3) -> void:
	var parent := _strings.get_bone_parent(bone)
	var from := _strings.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
	_strings.set_bone_pose_position(bone, from.affine_inverse() * at)


func _fist(bones: Array) -> Vector3:
	var wrist := _body.find_bone(bones[0])
	if wrist < 0:
		return _body.global_position
	var at := _body.global_transform * _body.get_bone_global_pose(wrist).origin
	var finger := _body.find_bone(bones[1])
	if finger >= 0:
		at = at.lerp(_body.global_transform * _body.get_bone_global_pose(finger).origin, look.grip_share)
	return at
