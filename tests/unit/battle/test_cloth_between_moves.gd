extends GdUnitTestSuite
## What the cloth feels besides its own pose: a leap of the body at the end of a move (SkirtPhysicsData.top_speed), the
## hero's own travel (travel_share), and the push of a gust cue. Shown on the capes of Madara, with his own numbers.

const VIEW_SCENE := preload("res://game/battle/combatant_view.tscn")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const RATE := 60.0
const CAPE := "L_backcape_bone2"
const HOLDS := "L_backcape_bone1"
const MOVE := &"custom/Madara_Basic_GunbaiStrike"
## Test limits, not game numbers.
const DASH_M := 2.5
const DASH_FRAMES := 24
const TELEPORT_M := 10.0
const REST_FRAMES := 90
const SWITCH_FRAMES := 40
const LEAP_FRAMES := 20
const TOP_SPEED := 3.0

var _tip := Vector3.ZERO  # of the cape, seen from the bone it hangs from, in centimetres


func _view_with(changes: Dictionary) -> CombatantView:
	var hero := (load("res://content/characters/madara.tres") as CharacterData).duplicate() as CharacterData
	var skin := hero.default_skin.duplicate() as SkinData
	var data := skin.skirt_physics.duplicate() as SkirtPhysicsData
	for key: String in changes:
		data.set(key, changes[key])
	assert_array(data.validate()).is_empty()
	skin.skirt_physics = data
	hero.default_skin = skin
	var view: CombatantView = VIEW_SCENE.instantiate()
	view.auto_tick = false
	add_child(view)
	auto_free(view)
	view.setup(Combatant.from_character(hero, 0), load(CONFIG_PATH) as BattlePresentationConfig)
	view.place(Vector3.ZERO, Vector3.BACK)
	view._skeleton.skeleton_updated.connect(_look.bind(view._skeleton))
	return view


func _look(skeleton: Skeleton3D) -> void:
	var from := skeleton.get_bone_global_pose(skeleton.get_bone_parent(skeleton.find_bone(HOLDS)))
	_tip = from.affine_inverse() * skeleton.get_bone_global_pose(skeleton.find_bone(CAPE)).origin * 100.0


## Runs `frames` pictures and returns how far the tip got from `home`.
func _run(view: CombatantView, frames: int, home: Vector3, each := Callable()) -> float:
	var far := 0.0
	for f in frames:
		if each.is_valid():
			each.call(f)
		view.tick(1.0 / RATE)
		await get_tree().process_frame
		far = maxf(far, _tip.distance_to(home))
	return far


## How far the cape gets from its rest from just before the leap home that ends the move until the idle stands.
func _swing_round_the_switch(top_speed: float) -> float:
	var view := _view_with({"top_speed": top_speed, "travel_share": 0.0})
	await _run(view, REST_FRAMES, Vector3.ZERO)
	var home := _tip
	view.play_now(MOVE)
	await _run(view, int(view._anim.get_animation(MOVE).length * RATE) - LEAP_FRAMES, home)
	var far := await _run(view, LEAP_FRAMES + SWITCH_FRAMES, home)
	view.queue_free()
	await get_tree().process_frame
	return far


func test_the_cape_stays_down_when_a_move_leaps_home_into_the_idle() -> void:
	var wild := await _swing_round_the_switch(0.0)
	var calm := await _swing_round_the_switch(TOP_SPEED)
	print("cape round the end of the basic: %.1f cm without top_speed, %.1f cm with it" % [wild, calm])
	assert_float(calm).is_less(wild * 0.6)


func _dash(share: float, frames: int, metres: float) -> float:
	var view := _view_with({"travel_share": share, "top_speed": TOP_SPEED})
	await _run(view, REST_FRAMES, Vector3.ZERO)
	var far := await _run(view, frames + DASH_FRAMES, _tip, func(f: int) -> void:
		view.position.z = metres * minf(float(f + 1) / frames, 1.0))
	view.queue_free()
	await get_tree().process_frame
	return far


func test_the_cape_feels_its_share_of_the_travel_and_a_teleport_does_not_fling_it() -> void:
	var none := await _dash(0.0, DASH_FRAMES, DASH_M)
	var some := await _dash(0.25, DASH_FRAMES, DASH_M)
	var more := await _dash(0.5, DASH_FRAMES, DASH_M)
	var jump := await _dash(0.25, 1, TELEPORT_M)
	print("cape in a dash: %.1f cm at share 0, %.1f at 0.25, %.1f at 0.5; a 10 m jump at 0.25: %.1f cm" % [none, some, more, jump])
	assert_float(some).is_greater(none + 2.0)
	assert_float(more).is_greater(some)
	assert_float(jump).is_less(some)


func test_a_push_swings_the_cape_waits_in_a_hit_stop_and_takes_longer_in_slow_motion() -> void:
	var view := _view_with({})
	await _run(view, REST_FRAMES, Vector3.ZERO)
	var home := _tip
	view.gust(Vector3.LEFT * 3.0, 0.4, 0.2)
	assert_float(await _run(view, 10, home)).is_greater(2.0)
	var held := _tip
	view.freeze_body(1.0)
	assert_float(await _run(view, 30, held)).is_equal_approx(0.0, 0.001)
	view._end_freeze()
	view.set_time_factor(0.25)
	await _run(view, 40, home)  # ten pictures of its own time
	assert_array(view._gusts).is_not_empty()
	view.set_time_factor(1.0)
	await _run(view, REST_FRAMES, home)
	assert_array(view._gusts).is_empty()
	assert_float(_tip.distance_to(home)).is_less(1.5)


func test_the_check_flags_settings_that_cannot_work() -> void:
	var data := load("res://content/presentation/madara_cloth.tres").duplicate() as SkirtPhysicsData
	data.travel_share = 0.3
	data.top_speed = 0.0
	assert_int(data.validate().size()).is_equal(1)
	data.top_speed = TOP_SPEED
	assert_array(data.validate()).is_empty()
	data.travel_share = 1.5
	assert_int(data.validate().size()).is_equal(1)
	data.travel_share = 0.0
	data.center = &"world"
	assert_int(data.validate().size()).is_equal(1)
	data.center = &"character"
	data.reference_rate = 0.0
	assert_int(data.validate().size()).is_equal(1)
