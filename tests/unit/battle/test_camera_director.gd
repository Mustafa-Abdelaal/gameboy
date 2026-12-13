extends GdUnitTestSuite
## The camera director's layering maths: roll, shake fade, field-of-view kick, blend ends.

const V := Vector3(0.001, 0.001, 0.001)


func _shot(roll: float) -> CameraShot:
	var s := CameraShot.new()
	s.back = 4.0
	s.height = 2.0
	s.side = 1.0
	s.look_share = 0.5
	s.look_height = 1.0
	s.roll_degrees = roll
	s.fov = 40.0
	s.blend_time = 0.5
	return s


func _ctx() -> CameraDirector.Context:
	return CameraDirector.Context.make(Vector3.ZERO, Vector3(10, 0, 0))


func test_a_shot_pose_carries_its_roll_and_fov() -> void:
	var pose := CameraDirector.pose_for(_shot(5.0), _ctx())
	assert_vector(pose.position).is_equal_approx(Vector3(-4, 2, 1), V)
	assert_float(pose.roll).is_equal(5.0)
	assert_float(pose.fov).is_equal(40.0)


func test_a_blend_gives_the_start_at_zero_and_the_end_at_one() -> void:
	var shot := _shot(7.0)
	var a := CameraDirector.pose_for(_shot(0.0), _ctx())
	var b := CameraDirector.pose_for(shot, CameraDirector.Context.make(Vector3(2, 0, 0), Vector3(10, 0, 3)))
	for ease_kind in CameraShot.Ease.values():
		shot.ease = ease_kind
		var start := CameraDirector.blended(a, b, shot, 0.0, 0.5)
		var end := CameraDirector.blended(a, b, shot, 0.5, 0.5)
		assert_vector(start.position).is_equal_approx(a.position, V)
		assert_float(start.roll).is_equal_approx(a.roll, 0.001)
		assert_vector(end.position).is_equal_approx(b.position, V)
		assert_vector(end.look).is_equal_approx(b.look, V)
		assert_float(end.roll).is_equal_approx(7.0, 0.001)


func test_roll_reaches_the_cameras_transform() -> void:
	var base := CameraDirector.pose_for(_shot(5.0), _ctx())
	var final := CameraDirector.compose(base, Vector3.ZERO, Vector2.ZERO, 0.0, 0.0)
	var t := BattleCamera.transform_for(final.position, final.look, final.roll)
	assert_float(absf(t.basis.x.y)).is_equal_approx(sin(deg_to_rad(5.0)), 0.001)


func test_a_shake_fades_to_zero() -> void:
	var early := CameraDirector.shake_offset(0.02, 0.2, 0.3, 10.0, Vector2.RIGHT, 0.0, 2.0)
	var late := CameraDirector.shake_offset(0.19, 0.2, 0.3, 10.0, Vector2.RIGHT, 0.0, 2.0)
	assert_float(early.length()).is_greater(late.length())
	assert_vector(CameraDirector.shake_offset(0.2, 0.2, 0.3, 10.0, Vector2.RIGHT, 0.0, 2.0)).is_equal(Vector2.ZERO)


func test_a_light_shake_goes_sideways_and_a_heavy_one_vertically() -> void:
	var sideways := Vector2.ZERO
	var rumble := Vector2.ZERO
	for i in 20:
		var age := 0.01 * float(i)
		sideways = sideways.max(CameraDirector.shake_offset(age, 0.3, 1.0, 12.0, Vector2.RIGHT, 0.0, 1.0).abs())
		rumble = rumble.max(CameraDirector.shake_offset(age, 0.3, 1.0, 12.0, Vector2.RIGHT, 1.0, 1.0).abs())
	assert_float(sideways.y).is_equal(0.0)
	assert_float(sideways.x).is_greater(0.1)
	assert_float(rumble.x).is_equal(0.0)
	assert_float(rumble.y).is_greater(0.1)


func test_the_director_shake_dies_out_and_the_fov_kick_returns_to_base() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	var rig := load("res://content/presentation/camera/camera_rig.tres") as CameraRig
	var dir := CameraDirector.new()
	add_child(dir)
	auto_free(dir)
	dir.setup(cam, rig)
	dir.set_sway(false)
	dir.cut_to(_shot(5.0), _ctx())
	var rest_pos := cam.global_position
	var rest_fov := cam.fov
	dir.shake(0.5, 0.2)
	dir.fov_kick(-4.0, 0.2)
	dir.advance(0.05)
	assert_bool(cam.global_position.is_equal_approx(rest_pos)).is_false()
	assert_float(cam.fov).is_less(rest_fov)
	dir.advance(0.5)
	assert_vector(cam.global_position).is_equal_approx(rest_pos, V)
	assert_float(cam.fov).is_equal_approx(rest_fov, 0.001)


func test_blending_moves_the_camera_and_the_end_matches_the_shot() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	var rig := load("res://content/presentation/camera/camera_rig.tres") as CameraRig
	var dir := CameraDirector.new()
	add_child(dir)
	auto_free(dir)
	dir.setup(cam, rig)
	dir.set_sway(false)
	dir.cut_to(_shot(0.0), _ctx())
	var start := cam.global_position
	var shot := _shot(6.0)
	shot.back = 6.0
	dir.blend_to(shot, _ctx())
	assert_vector(cam.global_position).is_equal_approx(start, V)  # t = 0
	dir.advance(0.25)
	assert_bool(cam.global_position.is_equal_approx(start)).is_false()
	dir.advance(0.5)
	assert_vector(cam.global_position).is_equal_approx(CameraDirector.pose_for(shot, _ctx()).position, V)
	assert_bool(dir.is_blending()).is_false()
