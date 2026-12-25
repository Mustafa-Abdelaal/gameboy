extends GdUnitTestSuite
## The Flame Reaver's telegraphed big move (Falling Pyre): the swoop, its recorded camera and its stage hold together.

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


func test_the_recorded_camera_stops_when_the_blow_lands() -> void:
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
	for entry in (load("res://content/audio/audio.tres") as AudioMap).sounds:
		keys[entry.key] = true
	assert_array(Validator.cue_name_problems(_skin().timelines.values(), [load("res://content/presentation/vfx.tres")], keys)).is_empty()


## The recorded camera needs his own stage: the heroes' one shows a hero's face panel and a spotlight.
func test_his_stage_has_no_hero_face_panel() -> void:
	var stage := _skin().ultimate_takeover
	assert_object(stage).is_not_null()
	assert_object(stage.face_cutin).is_null()
	assert_float(stage.spot_energy).is_equal(0.0)
