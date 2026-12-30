extends GdUnitTestSuite
## A run-in entrance (queue row L43): it starts behind the hero's place and ends on the idle's first pose, so
## nothing jumps when the idle takes over.

const HEROES: Array[String] = ["welt", "archer"]


func test_the_run_in_starts_behind_and_ends_on_the_idle() -> void:
	for hero in HEROES:
		var skin := load("res://content/skins/%s_default.tres" % hero) as SkinData
		assert_str(String(skin.moment_clip(&"entrance"))).is_equal("imported/Run_In")
		var clips := load("res://assets/characters/%s/%s_imported.res" % [hero, hero]) as AnimationLibrary
		var run_in := clips.get_animation(&"Run_In")
		var idle := clips.get_animation(&"Ani_StandBy")
		var hips_seen := false
		for track in run_in.get_track_count():
			var path := run_in.track_get_path(track)
			var other := idle.find_track(path, run_in.track_get_type(track))
			if other < 0:
				continue
			if run_in.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				var last := run_in.rotation_track_interpolate(track, run_in.length)
				assert_float(last.angle_to(idle.rotation_track_interpolate(other, 0.0))).is_less(0.02)
			elif run_in.track_get_type(track) == Animation.TYPE_POSITION_3D and String(path).ends_with(":Hips"):
				hips_seen = true
				var home := idle.position_track_interpolate(other, 0.0)
				assert_float(run_in.position_track_interpolate(track, run_in.length).distance_to(home)).is_less(0.005)
				assert_float(home.z - run_in.position_track_interpolate(track, 0.0).z).is_greater(1.5)
		assert_bool(hips_seen).is_true()
