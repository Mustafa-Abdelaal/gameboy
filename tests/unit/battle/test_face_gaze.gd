extends GdUnitTestSuite
## The eyes (EyeGaze) and the life of a held face: limits, one direction for both eyes, the lids that follow,
## iris size, the glance, the head's slow swing and a hit-stop.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const HEAD_LOOK_PATH := "res://content/presentation/head_look.tres"
const STEP := 1.0 / 60.0


func _view(who := "alice") -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false  # this test drives the clock
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % who), 0), load(CONFIG_PATH))
	view._face.set_process(false)
	view._face.seed_blinks(1)
	view._face._blink_left = 1000.0  # no blink unless the eyes ask for one
	return view


## The view's eyes, taken off the skeleton's own run: the test moves them.
func _eyes(view: CombatantView) -> EyeGaze:
	for child in view._skeleton.get_children():
		if child is EyeGaze:
			(child as EyeGaze).active = false
			(child as EyeGaze).seed_glances(1)
			return child
	return null


func _tick(view: CombatantView, eyes: EyeGaze, frames: int) -> void:
	for i in frames:
		view._face.tick(STEP)
		eyes.advance(STEP)


## A world point `degrees` (x = her left, y = up) from the eyes of the resting head.
func _point(eyes: EyeGaze, degrees: Vector2) -> Vector3:
	var sk := eyes.get_skeleton()
	var middle := (sk.get_bone_global_pose(eyes.eyes[0]).origin + sk.get_bone_global_pose(eyes.eyes[1]).origin) * 0.5
	var local := eyes._ahead.rotated(Vector3.UP, deg_to_rad(degrees.x))
	local = local.rotated(local.cross(Vector3.UP).normalized(), deg_to_rad(degrees.y))
	return sk.global_transform * (middle + eyes._head_turn(sk) * local * 3.0)


func _aim(eyes: EyeGaze, degrees: Vector2) -> void:
	var point := _point(eyes, degrees)
	eyes.target = func() -> Variant: return point


func _camera_at(view: CombatantView, metres: float) -> Camera3D:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.fov = 30.0
	var head := view.head_position(view.chest_position())
	camera.global_position = head + view.head_forward() * metres
	camera.look_at(head, Vector3.UP)
	camera.current = true
	return camera


func _shape(view: CombatantView, shape: String) -> float:
	for c in view._face._channels:
		if c.type == Animation.TYPE_BLEND_SHAPE and String(c.key) == shape:
			return (c.node as MeshInstance3D).get_blend_shape_value(c.index)
	fail("no shape " + shape)
	return 0.0


func test_each_side_stops_at_its_limit_and_both_eyes_go_one_way() -> void:
	var view := _view()
	var eyes := _eyes(view)
	assert_object(eyes).is_not_null()
	# wanted -> left eye, right eye
	for case: Array in [[Vector2(40, 0), Vector2(10, 0), Vector2(6, 0)], [Vector2(-40, 0), Vector2(-6, 0), Vector2(-10, 0)],
			[Vector2(0, 40), Vector2(0, 5), Vector2(0, 5)], [Vector2(0, -40), Vector2(0, -8), Vector2(0, -8)],
			[Vector2(3, 2), Vector2(3, 2), Vector2(3, 2)]]:
		_aim(eyes, case[0])
		view.hold_face(&"neutral", false, 1.0, &"target")
		_tick(view, eyes, 30)
		assert_vector(eyes.eye_angles(0)).is_equal_approx(case[1], Vector2(0.3, 0.3))
		assert_vector(eyes.eye_angles(1)).is_equal_approx(case[2], Vector2(0.3, 0.3))


func test_the_bones_turn_the_way_that_was_asked() -> void:
	var view := _view()
	var eyes := _eyes(view)
	eyes.active = true
	_aim(eyes, Vector2(40, 0))
	view.hold_face(&"neutral", false, 1.0, &"target")
	var sk := view._skeleton
	var bone := eyes.eyes[0]
	var ahead_in_bone := sk.get_bone_global_rest(bone).basis.orthonormalized().inverse() * eyes._ahead
	var turned := {}
	sk.skeleton_updated.connect(func() -> void:
		turned.side = (eyes._head_turn(sk).inverse() * (sk.get_bone_global_pose(bone).basis.orthonormalized() * ahead_in_bone)).dot(eyes._side))
	for i in 30:
		view.tick(STEP)
		await get_tree().process_frame
	assert_float(turned.side).is_equal_approx(sin(deg_to_rad(10.0)), 0.03)


func test_a_move_is_eased_and_a_big_one_hides_under_a_blink() -> void:
	var view := _view()
	var eyes := _eyes(view)
	view.hold_face(&"neutral")
	_tick(view, eyes, 2)
	_aim(eyes, Vector2(40, 0))
	view.hold_face(&"neutral", false, 1.0, &"target")
	_tick(view, eyes, 2)
	assert_float(eyes.angles().x).is_between(0.1, 5.0)
	assert_bool(view._face.is_blinking()).is_true()
	_tick(view, eyes, 12)
	assert_float(eyes.angles().x).is_equal_approx(10.0, 0.3)


func test_the_lids_follow_on_top_and_let_go_cleanly() -> void:
	var view := _view()
	var eyes := _eyes(view)
	view.hold_face(&"neutral")
	_tick(view, eyes, 40)
	var tired := _shape(view, "Eye_Tired")
	var lower := _shape(view, "Eye_Lowereyelid")
	view.hold_face(&"neutral", false, 1.0, &"down")
	_tick(view, eyes, 30)
	assert_float(_shape(view, "Eye_Tired")).is_equal_approx(tired + 0.8, 0.02)
	assert_float(_shape(view, "Eye_Lowereyelid")).is_equal_approx(lower - 0.8, 0.02)
	for c in view._face._channels:
		if String(c.key) == "Eye_Tired":
			assert_float(c.shown).is_equal_approx(tired, 0.001)  # not remembered as part of the face
	view.hold_face(&"neutral", false, 1.0, &"ahead")
	_tick(view, eyes, 30)
	assert_float(_shape(view, "Eye_Tired")).is_equal_approx(tired, 0.001)
	assert_float(_shape(view, "Eye_Lowereyelid")).is_equal_approx(lower, 0.001)


func test_looking_up_never_lifts_the_lid_above_its_limit() -> void:
	var view := _view()
	var eyes := _eyes(view)
	_aim(eyes, Vector2(0, 40))
	view.hold_face(&"surprised", false, 1.0, &"target")
	_tick(view, eyes, 30)
	assert_float(_shape(view, "Eye_Ha")).is_less_equal(0.3501)


func test_the_iris_has_the_size_of_the_expression() -> void:
	var view := _view()
	var eyes := _eyes(view)
	view.hold_face(&"surprised")
	_tick(view, eyes, 4)
	assert_float(eyes.iris_size()).is_between(0.76, 0.99)  # on the way, at the face's own pace
	_tick(view, eyes, 10)
	assert_float(eyes.iris_size()).is_equal_approx(0.75, 0.001)
	view.hold_face(&"angry")
	_tick(view, eyes, 40)
	assert_float(eyes.iris_size()).is_equal_approx(0.9, 0.001)
	view.hold_face(&"neutral")
	_tick(view, eyes, 40)
	assert_float(eyes.iris_size()).is_equal_approx(1.0, 0.001)


## The frames (from the hold on) on which a glance began, and how long each lasted.
func _glances(view: CombatantView, eyes: EyeGaze, frames: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var was := false
	for i in frames:
		_tick(view, eyes, 1)
		if eyes.is_glancing() and not was:
			out.append(Vector2i(i + 1, 0))
		if eyes.is_glancing():
			out[-1].y += 1
		was = eyes.is_glancing()
	return out


func test_a_held_face_glances_after_45_frames_then_every_few_seconds() -> void:
	var view := _view()
	var eyes := _eyes(view)
	_camera_at(view, 0.8)
	assert_float(eyes.face_share()).is_greater(0.12)
	view.hold_face(&"neutral")
	var seen := _glances(view, eyes, 600)
	assert_int(seen.size()).is_greater_equal(3)
	assert_int(seen[0].x).is_between(45, 47)
	for i in seen.size():
		assert_int(seen[i].y).is_between(18, 31)
		if i > 0:
			assert_int(seen[i].x - seen[i - 1].x).is_between(119, 182)


func test_the_glance_is_small_and_comes_back() -> void:
	var view := _view()
	var eyes := _eyes(view)
	_camera_at(view, 0.8)
	view.hold_face(&"neutral")
	_tick(view, eyes, 55)
	assert_float(absf(eyes.angles().x)).is_equal_approx(4.0, 0.01)
	_tick(view, eyes, 40)
	assert_float(eyes.angles().x).is_equal_approx(0.0, 0.01)


func test_no_glance_where_it_is_not_allowed() -> void:
	var view := _view()
	var eyes := _eyes(view)
	var camera := _camera_at(view, 0.8)
	assert_int(_glances(view, eyes, 200).size()).is_equal(0)  # not held
	view.hold_face(&"eyes_shut_happy")
	assert_int(_glances(view, eyes, 200).size()).is_equal(0)
	var face_set := view._face.face_set()
	face_set.stare = [&"angry"]
	view.hold_face(&"angry")
	var staring := _glances(view, eyes, 200)
	face_set.stare = []
	assert_int(staring.size()).is_equal(0)
	view.release_face()
	view.hold_face(&"neutral")
	view.expect_face_contacts(PackedFloat32Array([1.0]))
	var around := _glances(view, eyes, 75)  # the blow lands at frame 60; quiet from 40 to 70
	assert_int(around.size()).is_greater(0)
	for g in around:
		assert_bool(g.x + g.y <= 41 or g.x >= 70).is_true()
	view.expect_face_contacts(PackedFloat32Array())
	camera.global_position = view.head_position(Vector3.ZERO) + view.head_forward() * 12.0
	view.hold_face(&"smug")
	assert_int(_glances(view, eyes, 200).size()).is_equal(0)  # too small on screen


func test_the_head_swings_at_most_2_degrees_and_stops_on_release() -> void:
	var head: HeadLook = auto_free(HeadLook.new())
	head.settings = load(HEAD_LOOK_PATH)
	head.living = true
	var most := 0.0
	for i in 3000:
		head.advance_life(STEP)
		var life := head.life()
		most = maxf(most, rad_to_deg(Basis.from_euler(Vector3(life.y, life.x, life.z)).get_rotation_quaternion().get_angle()))
	assert_float(most).is_between(0.5, 2.0)
	head.living = false
	for i in 31:
		head.advance_life(STEP)
	assert_vector(head.life()).is_equal(Vector3.ZERO)


func test_only_a_held_face_gives_the_head_life() -> void:
	var view := _view()
	view.tick(STEP)
	assert_bool(view._head_look.living).is_false()
	view.hold_face(&"neutral")
	view.tick(STEP)
	assert_bool(view._head_look.living).is_true()


func test_a_hit_stop_holds_eyes_and_head() -> void:
	var view := _view()
	var eyes := _eyes(view)
	eyes.active = true
	_aim(eyes, Vector2(40, 0))
	view.hold_face(&"neutral", false, 1.0, &"target")
	for i in 4:
		view.tick(STEP)
		await get_tree().process_frame
	var angles := eyes.angles()
	var life := view._head_look.life()
	assert_float(angles.x).is_greater(0.0)
	view.freeze_body(1.0)
	for i in 20:
		view.tick(STEP)
		await get_tree().process_frame
	assert_vector(eyes.angles()).is_equal(angles)
	assert_vector(view._head_look.life()).is_equal(life)
	eyes.advance(0.0)
	assert_vector(eyes.angles()).is_equal(angles)


func test_welt_moves_his_eyes_only_when_a_cue_says_where() -> void:
	var view := _view("welt")
	var eyes := _eyes(view)
	assert_object(eyes).is_not_null()
	view.hold_face(&"grin")
	_tick(view, eyes, 30)
	assert_vector(eyes.angles()).is_equal(Vector2.ZERO)
	_aim(eyes, Vector2(40, 0))
	view.hold_face(&"grin", false, 1.0, &"target")
	_tick(view, eyes, 30)
	assert_float(eyes.angles().x).is_equal_approx(30.0, 0.5)


func test_a_hero_without_eye_data_gets_no_helper() -> void:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/gintoki.tres"), 0), load(CONFIG_PATH))
	assert_object(_eyes(view)).is_null()
	view.tick(STEP)
