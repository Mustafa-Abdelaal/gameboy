extends GdUnitTestSuite
## ArenaJolt (a `jolt` cue): the floor and the things around it shake, and stand exactly where they stood afterwards.


func _node(at: Vector3) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	auto_free(node)
	node.position = at
	return node


func _jolt() -> ArenaJolt:
	var jolt := ArenaJolt.new()
	add_child(jolt)
	auto_free(jolt)
	jolt.set_process(false)  # stepped by hand
	return jolt


func _config() -> StageCueConfig:
	return load("res://content/presentation/stage_cues.tres") as StageCueConfig


func test_things_leave_their_place_and_come_back_exactly() -> void:
	var ground := _node(Vector3.ZERO)
	var lamp := _node(Vector3(20, 1, 3))
	var jolt := _jolt()
	jolt.start(_config(), 1.0, 1.0, [ground] as Array[Node3D], [lamp] as Array[Node3D])
	var highest := 0.0
	var moved := 0.0
	for i in 30:
		jolt._process(1.0 / 60.0)
		moved = maxf(moved, lamp.position.distance_to(Vector3(20, 1, 3)))
		highest = maxf(highest, ground.position.y)
	assert_float(moved).is_greater(0.05)
	assert_float(highest).is_less_equal(0.0)  # a floor that rose would swallow the feet
	for i in 40:
		jolt._process(1.0 / 60.0)
	assert_bool(jolt.is_running()).is_false()
	assert_bool(lamp.transform == Transform3D(Basis.IDENTITY, Vector3(20, 1, 3))).is_true()
	assert_bool(ground.transform == Transform3D.IDENTITY).is_true()


func test_a_skip_puts_everything_back_at_once_and_a_freed_thing_is_no_error() -> void:
	var lamp := _node(Vector3(1, 0, 0))
	var gone := Node3D.new()
	add_child(gone)
	var jolt := _jolt()
	jolt.start(_config(), 1.0, 1.0, [] as Array[Node3D], [lamp, gone] as Array[Node3D])
	jolt._process(0.1)
	gone.free()
	jolt.skipped = func() -> bool: return true
	jolt._process(0.1)
	assert_bool(lamp.position == Vector3(1, 0, 0)).is_true()
	assert_bool(jolt.is_running()).is_false()


func test_the_camera_gets_the_shake_with_a_second_kick() -> void:
	var seen: Array[float] = []
	var jolt := _jolt()
	jolt.shake_camera = func(least: float) -> void: seen.append(least)
	jolt.start(_config(), 1.0, 1.0, [] as Array[Node3D], [] as Array[Node3D])
	for i in 50:
		jolt._process(1.0 / 60.0)
	assert_float(seen[0]).is_equal_approx(_config().jolt_camera, 0.01)
	assert_float(seen[20]).is_greater(seen[15])  # the second kick


func test_the_data_and_the_cue_are_checked() -> void:
	var config := _config()
	assert_array(config.validate()).is_empty()
	var cue := TimelineCue.new()
	cue.kind = &"jolt"
	cue.amount = 9.0
	cue.frames = 10
	assert_str(" | ".join(config.cue_problems(cue))).contains("strength")
