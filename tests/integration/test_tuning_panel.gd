extends GdUnitTestSuite
## The rehearsal tuning panel (spec 07 job 5) through its own code path: change the light hit-stop
## from 3 to 6 frames, replay, the battle uses 6; Save writes 6 into feedback.tres; Reset reloads.
## The shipped file is put back after the test.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const FEEDBACK := "res://content/presentation/feedback.tres"

var _original := ""


func before_test() -> void:
	_original = FileAccess.get_file_as_string(FEEDBACK)


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	Engine.time_scale = 1.0
	if FileAccess.get_file_as_string(FEEDBACK) != _original:
		var file := FileAccess.open(FEEDBACK, FileAccess.WRITE)
		file.store_string(_original)
		file.close()
	ResourceLoader.load(FEEDBACK, "", ResourceLoader.CACHE_MODE_REPLACE)


func _battle() -> Node3D:
	RunSetup.rehearse_hero = &"welt"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	return battle


func test_edit_replay_save_and_reset() -> void:
	var battle := _battle()
	var panel: TuningPanel = battle._tuning
	assert_object(panel).is_not_null()  # needs developer mode (the editor build counts)
	var fb: FeedbackLibrary = battle.config.feedback
	assert_int(fb.hitstop_frames(FeedbackLibrary.Tier.LIGHT)).is_equal(3)

	panel.edit(fb, fb, "light_frames", 6.0)
	assert_bool(panel.has_unsaved()).is_true()
	battle._rehearsal_run("basic")  # what R does: rebuilds the battle but keeps the loaded resources
	assert_object(battle.config.feedback).is_same(fb)
	assert_int(battle.config.feedback.hitstop_frames(FeedbackLibrary.Tier.LIGHT)).is_equal(6)

	panel.save()
	assert_bool(panel.has_unsaved()).is_false()
	assert_bool(FileAccess.get_file_as_string(FEEDBACK).contains("light_frames = 6")).is_true()

	panel.edit(fb, fb, "light_frames", 9.0)
	panel.reset()
	assert_int(fb.light_frames).is_equal(6)  # back to the saved file, in the same object
	assert_bool(panel.has_unsaved()).is_false()
