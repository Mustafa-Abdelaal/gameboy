extends GdUnitTestSuite
## Who is on screen in the HSR-style battle, and that the camera ends up behind the actor.


func test_only_actor_and_touched_front_row_heroes_show() -> void:
	assert_bool(BattleCamera.party_visible(true, false, true, false)).is_true()
	assert_bool(BattleCamera.party_visible(true, false, false, false)).is_false()
	assert_bool(BattleCamera.party_visible(true, false, false, true)).is_true()
	assert_bool(BattleCamera.party_visible(true, true, true, true)).is_false()  # back row never shows
	assert_bool(BattleCamera.party_visible(false, true, false, false)).is_true()  # old view: everyone


func test_the_whole_front_row_shows_outside_a_single_heros_turn() -> void:
	assert_bool(BattleCamera.party_visible(true, false, false, false, false)).is_true()
	assert_bool(BattleCamera.party_visible(true, true, false, false, false)).is_false()  # back row never shows


## In a real battle: everyone at the start, only the actor on a hero's turn (plus a touched ally),
## everyone again on an enemy's turn and between waves.
func test_who_is_on_screen_through_the_turns_of_a_battle() -> void:
	var battle: Node3D = load("res://game/battle/battle.tscn").instantiate()
	battle.autoplay_actions = -1
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	await get_tree().process_frame
	var front: Array = battle.sim.party.filter(func(u: Combatant) -> bool: return not u.in_back_row)
	assert_int(front.size()).is_greater(1)
	battle._choosing = false
	battle._stage_set_actor(null)
	assert_array(_on_screen(battle, front)).contains_exactly(front)
	battle._stage_set_actor(front[1])
	assert_array(_on_screen(battle, front)).contains_exactly([front[1]])
	battle._stage_reveal(front[0])  # an ally healed or shielded by the move
	assert_array(_on_screen(battle, front)).contains_exactly([front[0], front[1]])
	battle._stage_set_actor(battle.sim.enemies[0])
	assert_array(_on_screen(battle, front)).contains_exactly(front)


func _on_screen(battle: Node3D, units: Array) -> Array:
	return units.filter(func(u: Combatant) -> bool: return battle.views[u.key].visible)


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
