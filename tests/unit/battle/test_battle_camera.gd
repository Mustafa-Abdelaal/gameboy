extends GdUnitTestSuite
## Who is on screen in the HSR-style battle, and that the camera ends up behind the actor.


func test_only_actor_and_touched_front_row_heroes_show() -> void:
	assert_bool(BattleCamera.party_visible(true, false, true, false)).is_true()
	assert_bool(BattleCamera.party_visible(true, false, false, false)).is_false()
	assert_bool(BattleCamera.party_visible(true, false, false, true)).is_true()
	assert_bool(BattleCamera.party_visible(true, true, true, true)).is_false()  # back row never shows
	assert_bool(BattleCamera.party_visible(false, true, false, false)).is_true()  # old view: everyone


func test_camera_stands_behind_the_actor_looking_at_the_enemies() -> void:
	var cfg := BattlePresentationConfig.new()
	cfg.cam_back = 4.0
	cfg.cam_height = 2.0
	cfg.cam_side = 1.0
	cfg.cam_look_share = 0.5
	cfg.cam_look_height = 1.0
	var framing := BattleCamera.frame(Vector3.ZERO, Vector3(10, 0, 0), Vector3.ZERO, false, 0.0, 0.0, cfg)
	assert_vector(framing[0]).is_equal_approx(Vector3(-4, 2, 1), Vector3(0.001, 0.001, 0.001))
	assert_vector(framing[1]).is_equal_approx(Vector3(5, 1, 0), Vector3(0.001, 0.001, 0.001))
