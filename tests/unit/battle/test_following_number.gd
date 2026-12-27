extends GdUnitTestSuite
## A damage number that stays with its fighter when the camera cuts (CameraMove.numbers_follow).

const PLACE := Vector3(0.0, 1.0, -8.0)


func _camera() -> Camera3D:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.make_current()
	return camera


func test_it_moves_with_the_place_and_hides_behind_the_camera() -> void:
	var camera := _camera()
	var holder: FollowingNumber = auto_free(FollowingNumber.new(Label.new(), camera, PLACE))
	add_child(holder)
	var before := camera.unproject_position(PLACE)
	camera.position.x = 2.0
	holder._process(0.0)
	assert_bool(holder.visible).is_true()
	assert_vector(holder.position).is_equal_approx(camera.unproject_position(PLACE) - before, Vector2.ONE * 0.01)
	assert_float(absf(holder.position.x)).is_greater(1.0)
	camera.rotation.y = PI
	holder._process(0.0)
	assert_bool(holder.visible).is_false()


func test_it_goes_when_its_number_goes() -> void:
	var label := Label.new()
	var holder := FollowingNumber.new(label, _camera(), PLACE)
	add_child(holder)
	label.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(is_instance_valid(holder)).is_false()


func test_other_moves_keep_their_numbers_on_the_screen() -> void:
	assert_bool(CameraMove.new().numbers_follow).is_false()
