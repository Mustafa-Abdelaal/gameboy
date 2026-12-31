extends GdUnitTestSuite
## Recorded camera tracks (CameraTrack, a Star Rail ultimate camera) and how CameraDirector.play_track
## plays them: cuts stay cuts, the body offset reaches the hero and goes back, the validator's checks.

const V := Vector3(0.001, 0.001, 0.001)
const A := Vector3(0, 2, 3)
const B := Vector3(5, 1, -2)


## Four frames at 10 fps: A, A, then a cut to B, B. Looks along -Z, then +X.
func _track() -> CameraTrack:
	var t := CameraTrack.new()
	t.id = &"test"
	t.fps = 10
	t.positions = PackedVector3Array([A, A, B, B])
	t.looks = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD, Vector3.RIGHT, Vector3.RIGHT])
	t.rolls = PackedFloat32Array([0, 0, 10, 10])
	t.fovs = PackedFloat32Array([40, 40, 30, 30])
	t.cuts = PackedInt32Array([2])
	t.body_offsets = PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, -50, 0), Vector3(0, -50, 0)])
	return t


func _director() -> Array:
	var cam := Camera3D.new()
	add_child(cam)
	auto_free(cam)
	var dir := CameraDirector.new()
	add_child(dir)
	auto_free(dir)
	dir.setup(cam, load("res://content/presentation/camera/camera_rig.tres") as CameraRig)
	dir.set_sway(false)
	return [dir, cam]


func test_a_cut_holds_the_frame_before_and_never_blends() -> void:
	var t := _track()
	assert_vector(t.pose_at(0.15).position).is_equal_approx(A, V)  # between frame 1 and the cut frame 2
	assert_float(t.pose_at(0.15).fov).is_equal_approx(40.0, 0.001)
	assert_vector(t.pose_at(0.2).position).is_equal_approx(B, V)
	assert_float(t.pose_at(0.2).roll).is_equal_approx(10.0, 0.001)
	assert_vector(t.body_offset_at(0.15)).is_equal_approx(Vector3(0, 0, 1), V)


func test_between_two_frames_without_a_cut_it_blends() -> void:
	var t := _track()
	t.cuts = PackedInt32Array()
	var mid := t.pose_at(0.15)
	assert_vector(mid.position).is_equal_approx(A.lerp(B, 0.5), V)
	assert_float(mid.fov).is_equal_approx(35.0, 0.001)


func test_the_world_pose_follows_the_heros_frame() -> void:
	var frame := Transform3D(Basis(Vector3.UP, PI), Vector3(10, 0, 0))  # turned round, standing at x 10
	var pose := _track().world_pose(frame, 0.0)
	assert_vector(pose.position).is_equal_approx(Vector3(10, 2, -3), V)
	assert_vector((pose.look - pose.position).normalized()).is_equal_approx(Vector3.BACK, V)


func test_the_director_jumps_onto_the_track_and_cuts_with_it() -> void:
	var d := _director()
	var dir: CameraDirector = d[0]
	var cam: Camera3D = d[1]
	var shot := CameraShot.new()
	shot.back = 4.0
	shot.height = 2.0
	shot.fov = 50.0
	shot.blend_time = 1.0
	dir.cut_to(shot, CameraDirector.Context.make(Vector3(-20, 0, 0), Vector3(10, 0, 0)))
	var clock := [0.0]
	assert_bool(dir.play_track(_track(), Transform3D.IDENTITY, func() -> float: return clock[0])).is_true()
	assert_bool(dir.is_tracking()).is_true()
	assert_bool(dir.is_holding()).is_true()
	assert_vector(cam.global_position).is_equal_approx(A, V)  # no blend in from the shot before
	assert_float(cam.fov).is_equal_approx(40.0, 0.001)
	clock[0] = 0.15
	dir.advance(0.15)
	assert_vector(cam.global_position).is_equal_approx(A, V)
	clock[0] = 0.2
	dir.advance(0.05)
	assert_vector(cam.global_position).is_equal_approx(B, V)  # the cut frame: there at once
	assert_float(cam.fov).is_equal_approx(30.0, 0.001)


func test_the_body_offset_reaches_the_hero_and_goes_back_when_the_clip_ends() -> void:
	var d := _director()
	var dir: CameraDirector = d[0]
	var clock := [0.0]
	var got: Array[Vector3] = []
	dir.play_track(_track(), Transform3D.IDENTITY, func() -> float: return clock[0], func(v: Vector3) -> void: got.append(v))
	clock[0] = 0.25
	dir.advance(0.25)
	assert_vector(got.back()).is_equal_approx(Vector3(0, -50, 0), V)
	clock[0] = INF  # the clip is over
	dir.advance(0.1)
	assert_bool(dir.is_tracking()).is_false()
	assert_vector(got.back()).is_equal_approx(Vector3.ZERO, V)
	assert_vector(dir.camera.global_position).is_equal_approx(B, V)  # holds the last pose


func test_a_new_shot_stops_the_track_and_puts_the_body_back() -> void:
	var d := _director()
	var dir: CameraDirector = d[0]
	var got: Array[Vector3] = []
	dir.play_track(_track(), Transform3D.IDENTITY, func() -> float: return 0.25, func(v: Vector3) -> void: got.append(v))
	dir.advance(0.01)
	var shot := CameraShot.new()
	shot.back = 4.0
	shot.height = 2.0
	dir.cut_to(shot, CameraDirector.Context.make(Vector3.ZERO, Vector3(10, 0, 0)))
	assert_bool(dir.is_tracking()).is_false()
	assert_vector(got.back()).is_equal_approx(Vector3.ZERO, V)


func test_fast_mode_and_a_broken_track_keep_the_old_camera() -> void:
	var d := _director()
	var dir: CameraDirector = d[0]
	var empty := CameraTrack.new()
	assert_bool(dir.play_track(empty, Transform3D.IDENTITY, func() -> float: return 0.0)).is_false()
	dir.fast = true
	assert_bool(dir.play_track(_track(), Transform3D.IDENTITY, func() -> float: return 0.0)).is_false()
	assert_bool(dir.is_tracking()).is_false()


func test_the_validator_catches_a_broken_track_and_a_missing_clip() -> void:
	assert_array(_track().problems()).is_empty()
	var bad := _track()
	bad.fovs = PackedFloat32Array([40])
	bad.cuts = PackedInt32Array([0, 9])
	bad.body_offsets = PackedVector3Array([Vector3.ZERO])
	assert_int(bad.problems().size()).is_equal(4)
	var skin := SkinData.new()
	skin.clip_cameras = {&"lib/Here": _track(), &"lib/Gone": _track(), &"lib/Wrong": Resource.new()}
	var has_clip := func(clip: StringName) -> bool: return clip != &"lib/Gone"
	var problems := skin.clip_camera_problems(has_clip)
	assert_int(problems.size()).is_equal(2)
	assert_object(skin.clip_camera(&"lib/Here")).is_not_null()
	assert_object(skin.clip_camera(&"lib/Wrong")).is_null()


func test_ultimates_filmed_by_a_recorded_camera_link_it_to_the_body_clip() -> void:
	for hero in ["saber", "archer", "mydei"]:
		var skin := load("res://content/skins/%s_default.tres" % hero) as SkinData
		var track := skin.clip_camera(&"imported/Ani_Skill03_Full")
		assert_object(track).override_failure_message("%s has no ultimate camera" % hero).is_not_null()
		assert_array(track.problems()).is_empty()
		assert_float(track.duration()).is_greater(0.5)
		var clips: Array[StringName] = []
		for cue in skin.timeline_for(StringName("%s_ultimate" % hero)).cues:
			if cue.kind == &"clip":
				clips.append(cue.name)
		assert_array(clips).contains_exactly([&"imported/Ani_Skill03_Ready", &"imported/Ani_Skill03_Full"])


## Welt's ultimate has a camera of its own for each shot, and one body clip per shot.
func test_welts_ultimate_names_a_camera_that_exists_for_each_shot() -> void:
	var skin := load("res://content/skins/welt_default.tres") as SkinData
	assert_object(skin.clip_camera(&"imported/Ani_Skill03_Full")).is_null()
	var shots := 0
	for cue in skin.timeline_for(&"welt_ultimate").cues:
		if cue.kind != &"camera_move":
			continue
		shots += 1
		var path := "res://content/presentation/camera/moves/%s.tres" % cue.name
		assert_bool(ResourceLoader.exists(path)).override_failure_message("no camera %s" % cue.name).is_true()
	assert_int(shots).is_greater(1)


func test_an_end_frame_stops_the_track_early_and_holds_that_frame() -> void:
	var t := _track()
	t.end_frame = 1
	assert_float(t.duration()).is_equal_approx(0.1, 0.0001)
	assert_array(t.problems()).is_empty()
	var d := _director()
	var dir: CameraDirector = d[0]
	var clock := [0.0]
	dir.play_track(t, Transform3D.IDENTITY, func() -> float: return clock[0])
	clock[0] = 0.25  # past the end frame, the clip still plays
	dir.advance(0.25)
	assert_bool(dir.is_tracking()).is_false()
	assert_vector(dir.camera.global_position).is_equal_approx(A, V)
	t.end_frame = 4
	assert_array(t.problems()).is_not_empty()


func test_a_skipped_stretch_shows_the_next_shot_early() -> void:
	var t := _track()
	t.skips = PackedInt32Array([1, 2])  # frame 1 left out: from 0.1 s the camera is on the shot at frame 2
	assert_array(t.problems()).is_empty()
	assert_vector(t.pose_at(0.05).position).is_equal(A)  # before the skip, no blend toward it
	assert_vector(t.pose_at(0.1).position).is_equal(B)
	assert_vector(t.pose_at(0.15).position).is_equal(B)
	t.skips = PackedInt32Array([1, 3])  # frame 3 is no cut
	assert_int(t.problems().size()).is_equal(1)
	t.skips = PackedInt32Array([2])
	assert_int(t.problems().size()).is_equal(1)


func test_a_track_measured_from_the_enemies_moves_camera_and_body_to_them_at_its_cut() -> void:
	var t := _track()
	t.at_enemies_from = 2
	assert_array(t.problems()).is_empty()
	var frame := Transform3D(Basis(Vector3.UP, PI), Vector3(10, 0, 0))
	var to_enemies := Vector3(1, 0, 20)  # in the hero's own space
	var clock := [0.0]
	var seen := {"body": Vector3.ZERO}
	var d := _director()
	var dir: CameraDirector = d[0]
	dir.play_track(t, frame, func() -> float: return clock[0], func(v: Vector3) -> void: seen["body"] = v, to_enemies)
	assert_vector(dir.camera.global_position).is_equal_approx(frame * A, V)
	clock[0] = 0.21
	dir.advance(0.21)
	assert_vector(dir.camera.global_position).is_equal_approx(frame * (B + to_enemies), V)
	assert_vector(seen["body"]).is_equal_approx(Vector3(0, -50, 0) + to_enemies, V)
	clock[0] = INF
	dir.advance(0.1)
	assert_vector(seen["body"]).is_equal_approx(Vector3.ZERO, V)
	t.at_enemies_from = 1
	assert_array(t.problems()).is_not_empty()


## The cameras the Star Rail import bakes (tools/pipeline/hsr_cameras.py): loadable and sound, wired or not.
func test_the_imported_star_rail_cameras_are_sound() -> void:
	var dir := "res://content/presentation/camera/tracks/hsr/"
	var files := DirAccess.get_files_at(dir)
	assert_int(files.size()).is_greater(0)
	for f in files:
		var track := load(dir + f) as CameraTrack
		assert_object(track).is_not_null()
		assert_array(track.problems()).is_empty()
