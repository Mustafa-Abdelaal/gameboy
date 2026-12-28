extends GdUnitTestSuite
## A `steer` cue on the real Mash: her shield goes where a hold puts it, the fist stays on the grip, the shield never
## sinks into the floor, a freeze holds it, and it hangs in her hand again after the move, a skip or a restart.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const STEP := 1.0 / 60.0
const FPS := 30.0
const NEAR := 0.03  # metres
const ENEMY := Vector3(0.0, 0.0, -10.0)

var _seen: Dictionary = {}  # what the skeleton looked like when all helpers were done


func _hero(id: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % id), 0), load(CONFIG_PATH))
	view.place(Vector3.ZERO, ENEMY)
	if _holder(view) != null:
		view._skeleton.skeleton_updated.connect(_look.bind(view))
	return view


## The bone attachment whose weapon the hero's holds steer (WeaponHolds.hand), the right one without holds.
func _holder(view: CombatantView) -> Node3D:
	var holds := view._skin.weapon_holds
	return view._own_left_holder if holds != null and holds.hand == WeaponHolds.Hand.LEFT else view._own_right_holder


## The hero with holds of this test, so that tuning her own cannot break it.
func _mash(holds: Dictionary[StringName, WeaponHold]) -> CombatantView:
	var view := _hero("mash")
	var skin: SkinData = view._skin.duplicate()
	skin.weapon_holds = view._skin.weapon_holds.duplicate()
	skin.weapon_holds.holds = holds
	view._skin = skin
	return view


func _hold(place: Vector3, yaw := 0.0, tilt := 0.0, roll := 0.0) -> WeaponHold:
	var hold := WeaponHold.new()
	hold.place = place
	hold.yaw = yaw
	hold.tilt = tilt
	hold.roll = roll
	return hold


func _look(view: CombatantView) -> void:
	var sk := view._skeleton
	var here := view.global_transform.affine_inverse()
	var weapon: Node3D = _holder(view).get_child(0)
	var holds := view._skin.weapon_holds
	var turn := here * weapon.global_transform
	_seen.face = (turn.basis * holds.face).normalized() if holds != null else Vector3.ZERO
	_seen.long_end = (turn.basis * holds.long_end).normalized() if holds != null else Vector3.ZERO
	_seen.grip = turn * holds.grip if holds != null else Vector3.ZERO
	var left := holds != null and holds.hand == WeaponHolds.Hand.LEFT
	var bone := func(bone_name: String) -> Vector3: return here * sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone_name)).origin
	var side := "Left" if left else "Right"
	_seen.hand = bone.call(side + "Hand")
	_seen.elbow = bone.call(side + "LowerArm")
	_seen.shoulder = bone.call(side + "UpperArm")
	_seen.other_hand = bone.call("RightHand" if left else "LeftHand")
	_seen.lowest = INF
	for corner in WeaponSteer._outermost(weapon):
		_seen.lowest = minf(_seen.lowest, (turn * corner).y)
	_seen.hangs = weapon.transform


func _run(view: CombatantView, seconds: float) -> void:
	for i in roundi(seconds / STEP):
		view.tick(STEP)
		await get_tree().process_frame  # the skeleton runs its helpers at the end of a frame


func _path(lines: Array[String]) -> SteerPath:
	var path := SteerPath.parse(PackedStringArray(lines))
	assert_array(Array(path.problems)).is_empty()
	return path


func _assert_way(is_: Vector3, wanted: Vector3) -> void:
	assert_float(rad_to_deg(is_.angle_to(wanted))).is_less(1.0)


func test_the_face_looks_where_the_hold_says() -> void:
	var view := _mash({
		&"bash": _hold(Vector3(0.1, -0.1, 0.35)),
		&"side": _hold(Vector3(0.3, -0.2, 0.1), 90.0),
		&"wheel": _hold(Vector3(0.1, -0.1, 0.35), 0.0, 0.0, 90.0),
		&"down": _hold(Vector3(0.1, 0.1, 0.35), 0.0, -90.0)})
	# the enemy is at -Z, so her right is +X
	for want: Array in [[&"bash", Vector3.FORWARD, Vector3.DOWN], [&"side", Vector3.RIGHT, Vector3.DOWN],
			[&"wheel", Vector3.FORWARD, Vector3.RIGHT], [&"down", Vector3.DOWN, Vector3.BACK]]:
		assert_bool(view.steer_weapon(_path(["1 %s" % want[0], "60 free"]), FPS)).is_true()
		await _run(view, 0.05)
		view._steer._t = 1.0 / FPS  # the hold itself, not the way back
		view._steer._path = _path(["1 %s cut" % want[0], "60 %s linear" % want[0], "61 free"])
		await _run(view, 0.05)
		_assert_way(_seen.face, want[1])
		_assert_way(_seen.long_end, want[2])


func test_the_fist_stays_on_the_grip_and_the_arm_keeps_its_length() -> void:
	var view := _mash({&"near": _hold(Vector3(0.15, -0.1, 0.35)), &"too_far": _hold(Vector3(0.1, 0.0, 3.0))})
	await _run(view, 0.05)
	var fist: float = (_seen.hand as Vector3).distance_to(_seen.grip)
	var upper: float = (_seen.shoulder as Vector3).distance_to(_seen.elbow)
	var lower: float = (_seen.elbow as Vector3).distance_to(_seen.hand)
	view.steer_weapon(_path(["1 near", "10 too_far", "20 too_far", "30 free"]), FPS)
	for i in 32:
		await _run(view, STEP * 2)
		assert_float((_seen.hand as Vector3).distance_to(_seen.grip)).is_equal_approx(fist, 0.005)
		assert_float((_seen.shoulder as Vector3).distance_to(_seen.elbow)).is_equal_approx(upper, 0.005)
		assert_float((_seen.elbow as Vector3).distance_to(_seen.hand)).is_equal_approx(lower, 0.005)


func test_the_shield_never_sinks_into_the_floor_and_can_stand_on_it() -> void:
	var stand := _hold(Vector3(0.1, 0.0, 0.5))
	stand.stands = true
	var view := _mash({&"low": _hold(Vector3(0.2, -0.6, 0.3)), &"stand": stand})
	view.steer_weapon(_path(["1 low", "10 low", "20 stand", "40 stand", "41 free"]), FPS)
	for i in 30:
		await _run(view, STEP * 2)
		if i > 0:
			assert_float(_seen.lowest).is_greater(-0.01)
	assert_float(_seen.lowest).is_equal_approx(0.0, 0.02)


func test_a_hold_that_lets_go_leaves_the_weapon_standing_and_the_arm_to_the_clip() -> void:
	var stand := _hold(Vector3(0.9, 0.0, 0.1))
	stand.stands = true
	stand.let_go = true
	var view := _mash({&"alone": stand})
	await _run(view, STEP)
	var hung: Vector3 = _seen.hand
	view.steer_weapon(_path(["6 alone", "40 alone", "50 free"]), FPS)
	await _run(view, 0.6)
	assert_float(_seen.lowest).is_equal_approx(0.0, 0.02)
	assert_float(absf(_seen.grip.x)).is_equal_approx(0.9, NEAR)
	assert_float(hung.distance_to(_seen.hand)).is_less(0.1)  # her own idle, not a reach for the shield
	await _run(view, 1.2)
	assert_float(_seen.hand.distance_to(_seen.grip)).is_less(0.2)  # in the hand again


func test_the_other_hand_comes_to_the_shield() -> void:
	var hold := _hold(Vector3(0.1, -0.1, 0.35))
	hold.left_hand = true
	hold.left_at = Vector2(-0.2, 0.1)
	var view := _mash({&"both": hold})
	view.steer_weapon(_path(["1 both", "20 both", "30 free"]), FPS)
	await _run(view, 0.3)
	var way: Vector3 = _seen.other_hand - _seen.grip
	assert_float(way.x).is_between(-0.45, -0.05)  # the shield is on the right arm: the left hand lies to the left of the grip
	assert_float(way.length()).is_less(0.45)


func test_a_weapon_that_turns_in_the_fist_leaves_the_arm_to_the_clip() -> void:
	var twirl := _hold(Vector3(5.0, 5.0, 5.0), 0.0, 0.0, 90.0)  # the place is not read
	twirl.in_fist = true
	twirl.slide = 0.2
	var free := _hero("mash")
	await _run(free, 0.2)
	var arm := [_seen.hand, _seen.elbow, _seen.grip]
	var view := _mash({&"twirl": twirl})
	view.steer_weapon(_path(["1 twirl cut", "30 twirl", "31 free"]), FPS)
	await _run(view, 0.2)
	_assert_way(_seen.face, Vector3.FORWARD)
	_assert_way(_seen.long_end, Vector3.RIGHT)
	assert_float((_seen.hand as Vector3).distance_to(arm[0])).is_less(0.005)
	assert_float((_seen.elbow as Vector3).distance_to(arm[1])).is_less(0.005)
	var slid: Vector3 = arm[2] - _seen.grip  # the fist is 0.2 m along the weapon, so the grip lies that far back
	assert_float(slid.distance_to(Vector3.RIGHT * 0.2)).is_less(0.01)


## How far the weapon's long end turns (degrees) in each 1/60 s of a path of three holds, 45 degrees apart.
func _turns_of(ease_name: String) -> PackedFloat32Array:
	var view := _mash({&"a": _hold(Vector3(0.1, -0.1, 0.35)), &"b": _hold(Vector3(0.1, -0.1, 0.35), 0.0, 0.0, 45.0),
		&"c": _hold(Vector3(0.1, -0.1, 0.35), 0.0, 0.0, 90.0)})
	view.steer_weapon(_path(["1 a cut", "11 b %s" % ease_name, "21 c %s" % ease_name, "40 c linear", "50 free"]), FPS)
	await _run(view, 1.5 / FPS)
	var out := PackedFloat32Array()
	var last: Vector3 = _seen.long_end
	for i in 40:
		await _run(view, STEP)
		out.append(rad_to_deg(last.angle_to(_seen.long_end)))
		last = _seen.long_end
	return out


func test_flow_lines_pass_a_hold_without_stopping_and_rest_at_the_ends() -> void:
	var flowing := await _turns_of("flow")
	var stopping := await _turns_of("in_out")
	var middle := 19  # the weapon is at the middle hold here, 11 frames into the path
	assert_float(stopping[middle]).is_less(0.7)
	assert_float(flowing[middle]).is_greater(2.0)
	assert_float(flowing[0]).is_less(1.0)  # it gets under way gently
	assert_float(flowing[38]).is_less(1.0)  # and comes to rest at the last flow line
	var total := 0.0
	for turn in flowing:
		total += turn
	assert_float(total).is_equal_approx(90.0, 2.0)  # never past a hold and back


func test_a_freeze_holds_the_shield() -> void:
	var view := _mash({&"a": _hold(Vector3(0.3, -0.3, 0.0), 90.0), &"b": _hold(Vector3(0.1, 0.0, 0.4))})
	view.steer_weapon(_path(["2 a", "12 b", "30 free"]), FPS)
	await _run(view, 0.2)
	view.freeze_body(0.2)
	await _run(view, STEP * 2)
	var before: Vector3 = _seen.face
	await _run(view, STEP * 6)
	_assert_way(_seen.face, before)


func test_it_hangs_in_the_hand_again_afterwards() -> void:
	var view := _mash({&"bash": _hold(Vector3(0.1, -0.1, 0.35))})
	await _run(view, 0.05)
	var hangs: Transform3D = _seen.hangs
	view.steer_weapon(_path(["2 bash", "8 free"]), FPS)
	await _run(view, 0.1)
	assert_bool((_seen.hangs as Transform3D).is_equal_approx(hangs)).is_false()
	await _run(view, 0.4)
	assert_bool(_seen.hangs == hangs).is_true()
	assert_bool(view._steer.is_steering()).is_false()
	view.steer_weapon(_path(["2 bash", "90 free"]), FPS)
	await _run(view, 0.1)
	view.end_body_cues()  # the move broke off
	await _run(view, view._skin.weapon_holds.leave_seconds + 0.05)
	assert_bool(_seen.hangs == hangs).is_true()
	view.steer_weapon(_path(["2 bash", "90 free"]), FPS)
	await _run(view, 0.1)
	view.place(Vector3.ZERO, ENEMY)  # a restart
	assert_bool((_holder(view).get_child(0) as Node3D).transform == hangs).is_true()


func test_a_hero_without_holds_is_left_alone() -> void:
	var view := _hero("saber")
	assert_bool(view.steer_weapon(_path(["1 bash", "2 free"]), FPS)).is_false()
	assert_object(view._steer).is_null()


func test_her_shield_is_on_the_right_arm_and_that_is_what_is_steered() -> void:
	var view := _mash({&"a": _hold(Vector3(0.1, -0.1, 0.35))})
	assert_str((view._own_right_holder as BoneAttachment3D).bone_name).is_equal("RightHand")
	assert_str(view._own_right_holder.get_child(0).name).is_equal("MashWeapon")
	assert_object(view._own_left_holder).is_null()  # no sword in her hand
	assert_bool(view.steer_weapon(_path(["1 a", "2 free"]), FPS)).is_true()
	assert_object(view._steer._weapon).is_same(view._own_right_holder.get_child(0))


func test_holds_that_name_the_left_hand_steer_the_left_hands_weapon() -> void:
	var view := _hero("mash")
	var skin: SkinData = view._skin.duplicate()
	skin.offhand_weapon_scene = skin.weapon_scene
	skin.weapon_scene = null
	skin.weapon_holds = skin.weapon_holds.duplicate()
	skin.weapon_holds.hand = WeaponHolds.Hand.LEFT
	var character: CharacterData = load("res://content/characters/mash.tres").duplicate()
	var fighter := Combatant.from_character(character, 0)
	fighter.skin = skin
	var other: CombatantView = VIEW_SCENE.instantiate()
	other.auto_tick = false
	add_child(other)
	auto_free(other)
	other.setup(fighter, load(CONFIG_PATH))
	assert_bool(other.steer_weapon(_path(["1 bash", "2 free"]), FPS)).is_true()
	assert_object(other._steer._weapon).is_same(other._own_left_holder.get_child(0))
	assert_str((other._own_left_holder as BoneAttachment3D).bone_name).is_equal("LeftHand")


func test_holds_that_name_no_hand_steer_the_right_hands_weapon_as_before() -> void:
	assert_int(WeaponHolds.new().hand).is_equal(WeaponHolds.Hand.RIGHT)


func test_steer_lines_that_cannot_be_played_are_told() -> void:
	for lines: Array in [["1 bash"], ["x bash", "2 free"], ["5 bash", "5 free"], ["1 bash slowly", "2 free"], []]:
		assert_array(Array(SteerPath.parse(PackedStringArray(lines)).problems)).is_not_empty()


func test_every_steer_line_of_mash_names_a_hold_she_has() -> void:
	var skin: SkinData = load("res://content/skins/mash_default.tres")
	assert_array(Array(skin.weapon_holds.validate())).is_empty()
	assert_array(Array(skin.weapon_holds.missing(SteerPath.parse(PackedStringArray(["1 nowhere", "2 free"]))))).has_size(1)
