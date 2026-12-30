extends GdUnitTestSuite
## Cloth that swings the same at 30, 60 and 144 pictures a second (ClothPace) and may not turn too fast
## (SkirtPhysicsData.reference_rate and max_turn_speed). With both at 0 a hero's springs are left alone.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const RATE := 60.0
const UNEVEN: Array[float] = [1.0 / 144.0, 1.0 / 33.0, 1.0 / 60.0, 1.0 / 75.0, 1.0 / 50.0]


## The engine's own step for one joint that hangs `length` from its bone, after the bone turned by `angle` at once.
## Returns how far it swings past its new rest, as a share of the turn.
func _swing_past(steps: Array[float], paced: bool) -> float:
	var pull := 0.4
	var drag := 0.14
	var length := 0.3
	var angle := 0.5
	var forward := Vector2(sin(angle), cos(angle))
	var tail := Vector2(0.0, length)
	var before := tail
	var last := 0.0
	var past := 0.0
	var seconds := 0.0
	var i := 0
	while seconds < 2.0:
		var dt := steps[i % steps.size()]
		var n := dt * RATE
		var now := ClothPace.at_step(pull, 1.0 - drag, length, RATE, n, last if last > 0.0 else n) if paced else Vector2(1.0, 1.0 - drag)
		last = n
		var next := (tail + (tail - before) * now.y + forward * pull * now.x * dt).normalized() * length
		before = tail
		tail = next
		past = maxf(past, atan2(tail.x, tail.y) - angle)
		seconds += dt
		i += 1
	return past / angle


func test_at_the_reference_rate_the_numbers_are_the_data_s_own() -> void:
	for pull: float in [0.3, 1.2, 2.6]:
		assert_vector(ClothPace.at_step(pull, 0.7, 0.1, RATE, 1.0, 1.0)).is_equal_approx(Vector2(1.0, 0.7), Vector2.ONE * 0.001)


func test_the_swing_is_the_same_at_every_picture_rate() -> void:
	var wanted := _swing_past([1.0 / RATE], true)
	assert_float(wanted).is_between(0.05, 0.25)
	for steps: Array[float] in [[1.0 / 30.0] as Array[float], [1.0 / 144.0] as Array[float], [1.0 / 300.0] as Array[float], UNEVEN]:
		assert_float(_swing_past(steps, true)).is_equal_approx(wanted, 0.02)
	# and the engine's own way does not do that
	assert_float(_swing_past([1.0 / 30.0], false) - _swing_past([1.0 / 144.0], false)).is_greater(0.1)


## How far (radians) the same joint trails behind when its bone slides at `speed` and has done so for a while.
func _trails(step: float, speed: float, paced: bool) -> float:
	var pull := 2.6
	var drag := 0.4
	var length := 0.09
	var n := step * RATE
	var now := ClothPace.at_step(pull, 1.0 - drag, length, RATE, n, n)
	var push := speed * step * ClothPace.trail(pull, 1.0 - drag, length, RATE, n, n, now) if paced else 0.0
	var root := Vector2.ZERO
	var tail := Vector2(0.0, length)
	var before := tail
	for i in int(1.0 / step):
		root.x += speed * step
		var next := tail + (tail - before) * now.y + Vector2(push, pull * now.x * step)
		before = tail
		tail = root + (next - root).normalized() * length
	return atan2(root.x - tail.x, tail.y)


func test_a_moving_body_is_trailed_equally_far_at_every_picture_rate() -> void:
	var wanted := _trails(1.0 / RATE, 1.0, true)
	assert_float(wanted).is_greater(0.1)
	assert_float(ClothPace.trail(2.6, 0.6, 0.09, RATE, 1.0, 1.0, Vector2(1.0, 0.6))).is_equal_approx(0.0, 0.0001)
	for step: float in [1.0 / 30.0, 1.0 / 144.0]:
		assert_float(_trails(step, 1.0, true)).is_equal_approx(wanted, 0.03)
	# without the push the two rates are far apart
	assert_float(_trails(1.0 / 144.0, 1.0, false) - _trails(1.0 / 30.0, 1.0, false)).is_greater(0.1)


func test_odd_numbers_stay_finite() -> void:
	for pull: float in [0.0, 0.5, 9.0]:
		for keeps: float in [0.0, 0.5, 1.0]:
			for n: float in [0.01, 1.0, 1.7, 30.0]:
				for m: float in [0.01, 1.0, 30.0]:
					var now := ClothPace.at_step(pull, keeps, 0.1, RATE, n, m)
					assert_bool(now.is_finite()).is_true()
					assert_bool(now.x >= 0.0 and now.y >= 0.0).is_true()


func _view_of(hero: String) -> CombatantView:
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(load("res://content/characters/%s.tres" % hero) as CharacterData, 0),
			load(CONFIG_PATH) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3.BACK)
	return view


func test_a_hero_without_the_settings_keeps_godot_s_own_springs() -> void:
	var view := _view_of("saber")
	assert_object(view._cloth_sim).is_not_null()
	assert_object(view._cloth_pace).is_null()
	assert_object(view._cloth_limit).is_null()
	assert_bool(view._cloth_sim.is_config_individual(0)).is_false()


func test_madara_s_hair_and_capes_are_paced_and_limited() -> void:
	var view := _view_of("madara")
	var data := view._skin.skirt_physics
	assert_array(data.validate()).is_empty()
	assert_object(view._cloth_pace).is_not_null()
	assert_float(view._cloth_limit.max_angular_velocity).is_equal_approx(deg_to_rad(data.max_turn_speed), 0.001)
	assert_int(view._cloth_limit.get_index()).is_greater(view._cloth_sim.get_index())
	assert_int(view._cloth_pace.get_index()).is_less(view._cloth_sim.get_index())
	view.tick(1.0 / RATE)
	await get_tree().process_frame  # the skeleton's helpers run at the end of the frame
	assert_int(view._cloth_pace._joints.size()).is_greater(data.chains.size())
	assert_float(view._cloth_sim.get_joint_stiffness(0, 0)).is_equal_approx(data.chains[0]["stiffness"], 0.001)
	view.tick(1.0 / 30.0)
	await get_tree().process_frame
	assert_float(view._cloth_sim.get_joint_stiffness(0, 0)).is_greater(data.chains[0]["stiffness"])


func test_a_chain_can_be_left_alone_by_the_body_shapes() -> void:
	var view := _view_of("madara")
	var chains := view._skin.skirt_physics.chains
	for i in chains.size():
		assert_bool(view._cloth_sim.are_all_child_collisions_enabled(i)).is_equal(chains[i].get("collide", true))


func test_the_check_flags_negative_settings() -> void:
	var data := load("res://content/presentation/madara_cloth.tres").duplicate() as SkirtPhysicsData
	data.max_turn_speed = -1.0
	assert_int(data.validate().size()).is_equal(1)
	data.max_turn_speed = 0.0
	data.reference_rate = -60.0
	assert_int(data.validate().size()).is_equal(1)
