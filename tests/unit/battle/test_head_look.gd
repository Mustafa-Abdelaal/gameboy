extends GdUnitTestSuite
## The head turn (HeadLook): its angle limits, its blend times and its data.

const CONFIG_PATH := "res://content/presentation/head_look.tres"


func _cfg() -> HeadLookConfig:
	var cfg := HeadLookConfig.new()
	cfg.head_bones = [&"Head"]
	cfg.weight = 1.0
	cfg.max_yaw_degrees = 30.0
	cfg.max_pitch_degrees = 10.0
	cfg.notice_yaw_degrees = 50.0
	cfg.notice_pitch_degrees = 40.0
	cfg.give_up_degrees = 120.0
	cfg.blend_in = 0.2
	cfg.hold = 0.5
	cfg.blend_out = 0.4
	return cfg


func test_shipped_data_is_valid() -> void:
	assert_array(Array((load(CONFIG_PATH) as HeadLookConfig).validate())).is_empty()


func test_angles_are_limited_and_a_target_behind_is_ignored() -> void:
	var forward := Vector3.FORWARD
	var left := HeadLook.wanted_angles(forward, Vector3(-5, 5, -1), _cfg())
	assert_float(rad_to_deg(left.x)).is_equal_approx(30.0, 0.001)
	assert_float(rad_to_deg(left.y)).is_equal_approx(10.0, 0.001)
	var right := HeadLook.wanted_angles(forward, Vector3(1, 0, -10), _cfg())
	assert_float(right.x).is_between(-0.11, -0.09)
	assert_that(HeadLook.wanted_angles(forward, Vector3(0.1, 0, 5), _cfg())).is_equal(Vector2.ZERO)


func test_turns_in_holds_and_eases_back() -> void:
	var head: HeadLook = auto_free(HeadLook.new())
	head.settings = _cfg()
	var wanted := Vector2(0.4, 0.0)
	head.look(Vector3.ZERO)
	head.advance(0.1, wanted)
	assert_float(head.angles().x).is_equal_approx(0.2, 0.001)
	head.advance(0.1, wanted)
	assert_float(head.angles().x).is_equal_approx(0.4, 0.001)
	head.advance(0.5, wanted)  # the hold is over: easing back starts here
	head.advance(0.2, wanted)
	assert_float(head.angles().x).is_between(0.001, 0.399)
	head.advance(0.3, wanted)
	assert_float(head.angles().x).is_equal(0.0)


func test_a_skeleton_without_a_head_bone_is_skipped() -> void:
	var skeleton: Skeleton3D = auto_free(Skeleton3D.new())
	skeleton.add_bone("Root")
	assert_int(HeadLook.head_bone_in(skeleton, _cfg())).is_equal(-1)


func test_a_noticed_thing_may_turn_the_head_farther_up_than_a_passing_look() -> void:
	var up := HeadLook.wanted_angles(Vector3.FORWARD, Vector3(0, 5, -2), _cfg(), true)
	assert_float(rad_to_deg(up.y)).is_equal_approx(40.0, 0.001)


## A look cue (follow): the head waits while the thing is not there, turns when it comes, and lets go at the end.
func test_a_followed_thing_turns_the_head_only_while_it_is_there() -> void:
	var head: HeadLook = auto_free(HeadLook.new())
	head.settings = _cfg()
	var there := [null]
	head.follow(func() -> Variant: return there[0], 1.0)
	head._see()
	head.advance(0.3, Vector2(0.4, 0.0))
	assert_float(head.angles().x).is_equal(0.0)
	there[0] = Vector3.ONE
	head._see()
	head.advance(0.2, Vector2(0.4, 0.0))
	assert_float(head.angles().x).is_equal_approx(0.4, 0.001)
	head.advance(0.6, Vector2(0.4, 0.0))
	assert_bool(head.is_following()).is_false()
	head.advance(0.5, Vector2(0.4, 0.0))
	assert_float(head.angles().x).is_equal(0.0)
