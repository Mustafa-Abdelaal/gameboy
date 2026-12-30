extends GdUnitTestSuite
## The camera's trauma shake (B11): one capped value, mostly rotation, total roll capped.

const Measure := preload("res://tools/measure_shake.gd")
const RIG_PATH := "res://content/presentation/camera/camera_rig.tres"

# Today's crit (timeline shake plus the crit punch stacked), measured with tools/measure_shake.gd
# before B11 on 2026-12-15. They are test limits, not game numbers: the new crit may not be
# bigger on screen than this.
const OLD_CRIT_FOCUS_DEGREES := 1.016  # tune-ok
const OLD_CRIT_EDGE_DEGREES := 0.762  # tune-ok


func _director(shot_roll := -1.0) -> Array:
	var rig := load(RIG_PATH) as CameraRig
	var made := Measure.make_director(self, rig)
	auto_free(made[0])
	auto_free(made[1])
	if shot_roll >= 0.0:
		var shot := rig.shot(&"actor_idle").duplicate() as CameraShot
		shot.roll_degrees = shot_roll
		made[0].cut_to(shot, CameraDirector.Context.make(Vector3.ZERO, Vector3(8, 0, 0)))
	return made


func test_a_crit_is_no_bigger_on_screen_than_the_old_stacked_crit() -> void:
	var p: Dictionary = Measure.scenario(self, "crit")
	assert_float(p["focus"]).is_less_equal(OLD_CRIT_FOCUS_DEGREES)
	assert_float(p["edge"]).is_less_equal(OLD_CRIT_EDGE_DEGREES)
	assert_float(p["focus"]).is_greater(0.3)  # still strong


func test_a_heavy_is_clearly_smaller_than_a_crit() -> void:
	var crit: Dictionary = Measure.scenario(self, "crit")
	var heavy: Dictionary = Measure.scenario(self, "heavy")
	var light: Dictionary = Measure.scenario(self, "light")
	assert_float(heavy["focus"]).is_less(crit["focus"] * 0.8)
	assert_float(light["focus"]).is_less(heavy["focus"])


func test_trauma_never_goes_above_the_cap() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	for i in 50:
		dir.add_trauma(0.7, Vector2.RIGHT)
	assert_float(dir.trauma()).is_equal(dir.rig.trauma_max)


func test_trauma_drains_to_nothing() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.add_trauma(1.0)
	dir.advance(0.1)
	assert_float(dir.trauma()).is_less(1.0)
	for i in 120:
		dir.advance(1.0 / 60.0)
	assert_float(dir.trauma()).is_equal(0.0)
	assert_float(Measure.view_angle(dir.base_pose(), dir.final_pose(), dir.base_pose().look)).is_less(0.001)


func test_the_final_roll_never_passes_the_cap() -> void:
	var made := _director(7.5)  # a shot roll near the cap
	var dir: CameraDirector = made[0]
	dir.set_sway(true)
	dir.add_trauma(1.0)
	var cap := dir.rig.max_total_roll_degrees
	for i in 90:
		dir.advance(1.0 / 60.0)
		assert_float(absf(dir.final_pose().roll)).is_less_equal(cap + 0.0001)


func test_fast_mode_adds_no_trauma() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.fast = true
	dir.add_trauma(0.5, Vector2.RIGHT)
	assert_float(dir.trauma()).is_equal(0.0)


func test_reset_clears_trauma_and_the_kick() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	dir.add_trauma(0.5, Vector2.RIGHT)
	dir.reset()
	assert_float(dir.trauma()).is_equal(0.0)
	dir.advance(0.01)
	assert_float(Measure.view_angle(dir.base_pose(), dir.final_pose(), dir.base_pose().look)).is_less(0.001)


func test_a_tier_adds_its_trauma_from_the_library() -> void:
	var made := _director()
	var dir: CameraDirector = made[0]
	var lib := load("res://content/presentation/feedback.tres") as FeedbackLibrary
	dir.shake_tier(lib, FeedbackLibrary.Tier.HEAVY, Vector3.ZERO, 1.0)
	assert_float(dir.trauma()).is_equal_approx(lib.heavy_trauma, 0.0001)


## L28: "Jotaro's basic leaves the picture shifted by about 5 pixels". The knock leaves nothing behind: with the idle
## sway running, a camera that was knocked ends exactly where one that was not does. What moves is the sway itself.
func test_a_knock_leaves_the_picture_where_it_would_have_been() -> void:
	var knocked: CameraDirector = _director()[0]
	var calm: CameraDirector = _director()[0]
	for dir: CameraDirector in [knocked, calm]:
		dir.set_sway(true)
	knocked.add_trauma(0.32, Vector2.RIGHT)
	for i in 60:
		knocked.advance(1.0 / 30.0)
		calm.advance(1.0 / 30.0)
	assert_vector(knocked.final_pose().position).is_equal_approx(calm.final_pose().position, Vector3.ONE * 0.00001)
	assert_vector(knocked.final_pose().look).is_equal_approx(calm.final_pose().look, Vector3.ONE * 0.00001)
	assert_float(knocked.final_pose().roll).is_equal_approx(calm.final_pose().roll, 0.00001)
