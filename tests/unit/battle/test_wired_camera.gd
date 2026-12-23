extends GdUnitTestSuite
## tools/anim/wired_camera.gd: the camera under the third row of the `try` pictures is the battle's own.

const WiredCamera := preload("res://tools/anim/wired_camera.gd")
const CONFIG_PATH := "res://content/presentation/battle_presentation.tres"
const TIMES := "release 14,hit 21,home 25"
const START := 0.1
const LENGTH := 1.6


func _args(more := {}) -> Dictionary:
	var args := {"cam-move": "cast_front_follow", "cam-times": TIMES, "cam-start": str(START)}
	args.merge(more, true)
	return args


func _home(height: float) -> CameraPose:
	var config := load(CONFIG_PATH) as BattlePresentationConfig
	var gap := config.enemy_center - config.party_center
	var ctx := CameraDirector.Context.make(Vector3.ZERO, Vector3(0, 0, Vector2(gap.x, gap.z).length()))
	ctx.size = config.camera_rig.size_scale(height)
	return CameraDirector.pose_for(config.camera_rig.shot(CameraRig.IDLE_NAME), ctx)


func test_it_starts_at_the_battle_view_goes_round_to_the_front_and_comes_back() -> void:
	var poses := WiredCamera.poses(_args(), 1.9, LENGTH)
	assert_int(poses.size()).is_equal(ceili(LENGTH * WiredCamera.RATE) + 1)
	var home := _home(1.9)
	assert_vector(poses[0].position).is_equal_approx(home.position, Vector3.ONE * 0.01)
	assert_vector(poses[-1].position).is_equal_approx(home.position, Vector3.ONE * 0.1)
	assert_float(poses[0].position.z).is_less(0.0)  # behind a hero who looks along +Z
	var release := poses[roundi((START + 14.0 / 30.0) * WiredCamera.RATE) - 4]
	assert_float(release.position.z).is_greater(0.0)


func test_no_move_is_the_resting_view_and_an_unknown_one_is_nothing() -> void:
	var poses := WiredCamera.poses({"cam-move": ""}, 1.7, 0.5)
	for pose in poses:
		assert_vector(pose.position).is_equal_approx(_home(1.7).position, Vector3.ONE * 0.001)
	assert_array(WiredCamera.poses({"cam-move": "no_such_move"}, 1.7, 0.5)).is_empty()


func test_a_hero_who_runs_to_the_enemy_is_seen_from_where_he_is() -> void:
	var still := WiredCamera.poses(_args(), 1.7, LENGTH)
	var runs := WiredCamera.poses(_args({"cam-dash": "0.3,0.8,0.5"}), 1.7, LENGTH)
	assert_vector(runs[0].position).is_equal_approx(still[0].position, Vector3.ONE * 0.001)
	var hit := roundi(0.8 * WiredCamera.RATE)
	var config := load(CONFIG_PATH) as BattlePresentationConfig
	var gap := config.enemy_center - config.party_center
	assert_float(still[hit].position.z - runs[hit].position.z).is_equal_approx(Vector2(gap.x, gap.z).length() * 0.5, 0.01)
	assert_vector(runs[-1].position).is_equal_approx(still[-1].position, Vector3.ONE * 0.01)
