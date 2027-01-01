extends GdUnitTestSuite
## Three things a move's cues can do to the sound and the camera: the music drops out and comes back, one
## sound plays muffled, and the arena shakes before the hit. The music must come back however the move ends.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const TEMPLATE := "res://content/presentation/timelines/ultimate_template.tres"
const GIVE_UP := 3000  # frames
const SAVE_FILE := "user://test_sound_cues_tmp.cfg"
const NEVER := 100000  # frames: longer than any move


func before_test() -> void:
	SaveStore.path_override = SAVE_FILE


func after_test() -> void:
	var hub := AudioHub.existing()
	if hub != null:
		hub.return_music(0.0)
	RunSetup.rehearse_hero = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE_FILE)
	SaveStore.path_override = ""


## A battle with an ultimate on its way: the dark and the camera are up, no blow has landed.
func _in_an_ultimate() -> Node3D:
	RunSetup.rehearse_hero = &"raiden_mei"  # her ultimate has the plain opening
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	battle._rehearsal_fire("ultimate")
	for i in GIVE_UP:
		await get_tree().process_frame
		if battle._takeover.is_on():
			break
	return battle


func _cue(kind: StringName, frame: int, frames: int, path: Array[String] = []) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.frame = frame
	cue.frames = frames
	cue.path = PackedStringArray(path)
	if kind == &"music":
		cue.name = TimelineCue.MUSIC_OUT
	return cue


func _fire(battle: Node3D, cue: TimelineCue) -> void:
	battle._cues._fire(cue, battle._cues.action(), 0)


func _music_db() -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioHub.MUSIC_BUS))


func test_the_music_is_away_until_the_hit() -> void:
	var battle := await _in_an_ultimate()
	var numbers: int = battle._number_layer.get_child_count()
	var before := _music_db()
	_fire(battle, _cue(&"music", -30, 30, ["fade 0", "back 0"]))
	assert_bool(battle._hub.is_music_silenced()).is_true()
	assert_float(_music_db()).is_less(before - 40.0)
	for i in GIVE_UP:
		await get_tree().process_frame
		if not battle._hub.is_music_silenced():
			break
	assert_bool(battle._hub.is_music_silenced()).is_false()
	assert_float(_music_db()).is_greater(before - 40.0)
	assert_float(battle._cues._clock()).is_greater_equal(battle._cues._contacts[0])  # not before the hit
	for i in GIVE_UP:
		await get_tree().process_frame
		if battle._number_layer.get_child_count() > numbers:
			break
	assert_int(battle._number_layer.get_child_count()).is_greater(numbers)


func test_the_music_is_restored_after_a_skip() -> void:
	var battle := await _in_an_ultimate()
	_fire(battle, _cue(&"music", -30, NEVER, ["fade 0", "back 0"]))
	await get_tree().process_frame
	assert_bool(battle._hub.is_music_silenced()).is_true()
	battle._pace.skip()
	for i in 5:
		await get_tree().process_frame
	assert_bool(battle._hub.is_music_silenced()).is_false()


func test_the_music_is_restored_by_a_restart_and_by_leaving_the_battle() -> void:
	var battle := await _in_an_ultimate()
	_fire(battle, _cue(&"music", -30, NEVER, ["fade 0", "back 0"]))
	battle.restart()
	assert_bool(battle._hub.is_music_silenced()).is_false()
	battle = await _in_an_ultimate()
	_fire(battle, _cue(&"music", -30, NEVER, ["fade 0", "back 0"]))
	assert_bool(battle._hub.is_music_silenced()).is_true()
	var hub: AudioHub = battle._hub
	remove_child(battle)
	assert_bool(hub.is_music_silenced()).is_false()


func test_the_arena_shakes_before_the_hit() -> void:
	var battle := await _in_an_ultimate()
	_fire(battle, _cue(&"jolt", -30, 20))
	assert_bool(battle._cues.arena_jolt.is_running()).is_true()


func test_only_the_muffled_sound_goes_through_the_filter() -> void:
	var hub := AudioHub.new()
	add_child(hub)
	auto_free(hub)
	hub.play_sfx(&"hit_heavy", true)
	hub.play_sfx(&"ui_click")
	var buses: Array[StringName] = []
	for p in hub.get_children():
		if p is AudioStreamPlayer and p.playing:
			buses.append(p.bus)
	assert_array(buses).contains([AudioHub.MUFFLED_BUS, &"UI"])
	var muffled := AudioServer.get_bus_index(AudioHub.MUFFLED_BUS)
	assert_str(String(AudioServer.get_bus_send(muffled))).is_equal("SFX")
	var filter := AudioServer.get_bus_effect(muffled, 0) as AudioEffectLowPassFilter
	assert_float(filter.cutoff_hz).is_equal(hub.map.muffled_cutoff_hz)


func test_wrong_music_and_muffled_cues_are_reported() -> void:
	var cases := {
		"'muffled' belongs to sfx cues": _cue(&"charge", -50, 0),
		"'frames' above 0": _cue(&"music", -50, 0),
		"fade": _cue(&"music", -50, 30, ["fade soon"]),
	}
	cases["'muffled' belongs to sfx cues"].muffled = true
	for problem: String in cases:
		var tl := (load(TEMPLATE) as MoveTimeline).duplicate(true)
		tl.cues.append(cases[problem])
		assert_str("\n".join(tl.validate())).contains(problem)
