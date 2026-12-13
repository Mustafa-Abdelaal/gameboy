extends GdUnitTestSuite
## Who is on screen in the HSR-style battle, and that the camera ends up behind the actor.


func test_only_actor_and_touched_front_row_heroes_show() -> void:
	assert_bool(BattleCamera.party_visible(true, false, true, false)).is_true()
	assert_bool(BattleCamera.party_visible(true, false, false, false)).is_false()
	assert_bool(BattleCamera.party_visible(true, false, false, true)).is_true()
	assert_bool(BattleCamera.party_visible(true, true, true, true)).is_false()  # back row never shows
	assert_bool(BattleCamera.party_visible(false, true, false, false)).is_true()  # old view: everyone


func test_camera_stands_behind_the_actor_looking_at_the_enemies() -> void:
	var cfg := CameraShot.new()
	cfg.back = 4.0
	cfg.height = 2.0
	cfg.side = 1.0
	cfg.look_share = 0.5
	cfg.look_height = 1.0
	var framing := BattleCamera.frame(Vector3.ZERO, Vector3(10, 0, 0), Vector3.ZERO, false, cfg)
	assert_vector(framing[0]).is_equal_approx(Vector3(-4, 2, 1), Vector3(0.001, 0.001, 0.001))
	assert_vector(framing[1]).is_equal_approx(Vector3(5, 1, 0), Vector3(0.001, 0.001, 0.001))


func test_roll_tilts_the_camera_around_its_view_axis() -> void:
	var flat := BattleCamera.transform_for(Vector3(-4, 2, 0), Vector3(5, 1, 0), 0.0)
	assert_float(flat.basis.x.y).is_equal_approx(0.0, 0.0001)
	var tilted := BattleCamera.transform_for(Vector3(-4, 2, 0), Vector3(5, 1, 0), 5.0)
	assert_float(absf(tilted.basis.x.y)).is_equal_approx(sin(deg_to_rad(5.0)), 0.001)
	assert_vector(-tilted.basis.z).is_equal_approx(-flat.basis.z, Vector3(0.0001, 0.0001, 0.0001))  # same view direction
