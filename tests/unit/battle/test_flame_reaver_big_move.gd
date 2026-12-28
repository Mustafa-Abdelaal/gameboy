extends GdUnitTestSuite
## The Flame Reaver's telegraphed big move (Falling Pyre): the flight, its camera and its stage hold together.

const SKIN := "res://content/skins/flame_reaver_default.tres"
const MOVE := &"flame_reaver_heavy"
const CLIP := &"imported/Ani_Skill06C"
const LONGEST_SECONDS := 8.0
const Validator := preload("res://tools/validate_content.gd")


func _skin() -> SkinData:
	return load(SKIN) as SkinData


func test_the_timeline_is_valid_and_short_enough() -> void:
	var timeline := _skin().timeline_for(MOVE)
	assert_array(timeline.validate()).is_empty()
	assert_array(timeline.warnings()).is_empty()
	assert_float(CuePlayer.seconds(timeline.total_frames(), timeline.fps)).is_less(LONGEST_SECONDS)


func test_the_camera_stops_when_the_blow_lands() -> void:
	var skin := _skin()
	var timeline := skin.timeline_for(MOVE)
	var track := skin.clip_camera(CLIP)
	assert_object(track).is_not_null()
	assert_array(track.problems()).is_empty()
	assert_float(track.duration()).is_equal_approx(CuePlayer.seconds(timeline.contact_frame, timeline.fps), 0.02)
	var marks := load("res://content/clip_marks/flame_reaver.tres") as ClipMarks
	assert_float((marks.marks[String(CLIP)] as PackedFloat32Array)[0]).is_equal_approx(track.duration(), 0.02)


func test_every_named_effect_and_sound_exists() -> void:
	var keys := {}
	for entry in AudioMap.load_all().sounds:
		keys[entry.key] = true
	assert_array(Validator.cue_name_problems(_skin().timelines.values(), [load("res://content/presentation/vfx.tres")], keys)).is_empty()


## His flight needs his own stage: the heroes' one shows a hero's face panel and a spotlight.
func test_his_stage_has_no_hero_face_panel() -> void:
	var stage := _skin().ultimate_takeover
	assert_object(stage).is_not_null()
	assert_object(stage.face_cutin).is_null()
	assert_float(stage.spot_energy).is_equal(0.0)


## The clip jumps to a new pose on these frames; without a cut there the camera would slide between two places far apart.
func test_the_camera_cuts_where_the_clip_changes_its_pose() -> void:
	var track := _skin().clip_camera(CLIP)
	for frame: int in [99, 168, 202]:
		assert_bool(track.cuts.has(frame)).is_true()


func test_a_frozen_copy_stands_on_its_own_spot() -> void:
	var stage := auto_free(load("res://assets/effects/flame_reaver/fr_copies.tscn").instantiate()) as Node3D
	add_child(stage)
	assert_int(stage.get_child_count()).is_equal(2)
	for copy: FrozenCopy in stage.get_children():
		var skeleton := copy.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hips := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(copy.centre_bone)).origin
		assert_float(hips.distance_to(copy.global_position)).is_less(0.01)
