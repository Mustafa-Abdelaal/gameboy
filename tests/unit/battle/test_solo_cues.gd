extends GdUnitTestSuite
## A move on all allies by a hero standing alone has nobody to aim at: its voice lines, sounds and camera still play,
## and the cues that need someone to hit are dropped without harm.

const BATTLE_SCENE := "res://game/battle/battle.tscn"
const GIVE_UP := 3000  # frames
const SAVE_FILE := "user://test_solo_cues_tmp.cfg"


func before_test() -> void:
	SaveStore.path_override = SAVE_FILE


func after_test() -> void:
	RunSetup.rehearse_hero = &""
	FlashLimiter.reset_for_test()
	Engine.time_scale = 1.0
	DirAccess.remove_absolute(SAVE_FILE)
	SaveStore.path_override = ""


func _mash_ultimate() -> Node3D:
	RunSetup.rehearse_hero = &"mash"
	var battle: Node3D = load(BATTLE_SCENE).instantiate()
	add_child(battle)
	auto_free(battle)
	await get_tree().process_frame
	battle._hub._last_played.clear()
	battle._rehearsal_fire("ultimate")
	return battle


func test_her_ultimate_alone_speaks_both_lines_and_moves_the_camera() -> void:
	var battle := await _mash_ultimate()
	var camera: Camera3D = battle._camera
	var from := camera.global_position
	var furthest := 0.0
	for i in GIVE_UP:
		await get_tree().process_frame
		furthest = maxf(furthest, camera.global_position.distance_to(from))
		if battle._hub._last_played.has(&"mash_vo_ult_name") and furthest > 1.0:
			break
	assert_bool(battle._hub._last_played.has(&"mash_vo_ult")).is_true()
	assert_bool(battle._hub._last_played.has(&"mash_vo_ult_name")).is_true()
	assert_float(furthest).is_greater(1.0)


func test_every_kind_of_cue_is_safe_with_nobody_to_aim_at() -> void:
	var battle := await _mash_ultimate()
	for i in GIVE_UP:
		await get_tree().process_frame
		if battle._cues.action() != null:
			break
	var action: BattleEvent = battle._cues.action()
	assert_object(battle._cues._aimed_at(action)).is_same(action.source)  # alone, her shield is aimed at herself
	for kind in TimelineCue.KINDS:
		for place in TimelineCue.Place.values():
			var cue := TimelineCue.new()
			cue.kind = kind
			cue.place = place
			cue.name = &"mash_vo_ult" if kind == &"sfx" else &""
			battle._cues._fire(cue, action, 0)  # a script error here fails the test


## A hide cue with `allies`: her own side without her. Alone there is nobody, and she herself stays.
func test_hiding_the_allies_never_hides_the_hero_herself() -> void:
	var battle := await _mash_ultimate()
	for i in GIVE_UP:
		await get_tree().process_frame
		if battle._cues.action() != null:
			break
	var action: BattleEvent = battle._cues.action()
	var cue := TimelineCue.new()
	cue.kind = &"hide"
	cue.allies = true
	var actor: CombatantView = battle.views[action.source.key]
	var bodies: Array[CombatantView] = battle._cues._bodies(cue, action, 0, actor, null)
	assert_int(bodies.size()).is_equal(battle.sim.party.size() - 1)
	assert_array(bodies).not_contains([actor])
