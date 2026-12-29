extends GdUnitTestSuite
## The Flame Reaver's sink and drop (Sunken Star): only in his second phase, and its pieces hold together.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const Validator := preload("res://tools/validate_content.gd")
const SKIN := "res://content/skins/flame_reaver_default.tres"
const BOSS := "res://content/enemies/flame_reaver.tres"
const MOVE := &"flame_reaver_drop"
const DROP_CLIP := "imported/Ani_Skill05_Attack"
const LONGEST_SECONDS := 8.0
const TURNS := 400


func _timeline() -> MoveTimeline:
	return (load(SKIN) as SkinData).timeline_for(MOVE)


## Plays many turns with heroes who cannot die or hurt him. Returns the events of each use of the drop.
func _uses(in_phase_2: bool) -> Array:
	var party := []
	for id: StringName in [&"a", &"b", &"c"]:
		party.append(F.hero(id, 100000000, 1, 50, 100, 1000000))
	var sim := BattleSim.new(party, [load(BOSS)], F.balance(), 7)
	sim.start()
	var boss := sim.enemies[0]
	if in_phase_2:
		boss.hp = floori(boss.max_hp * 0.4)
	var found := []
	for turn in TURNS:
		var events := F.play_turn(sim)
		for event in events:
			if event.move != null and event.move.id == MOVE:
				found.append(events)
				break
		boss.hp = floori(boss.max_hp * (0.4 if in_phase_2 else 1.0))
	return found


func test_he_never_drops_in_his_first_phase() -> void:
	assert_array(_uses(false)).is_empty()


func test_he_drops_in_his_second_phase_and_hurts_the_marked_hero_most() -> void:
	var uses := _uses(true)
	assert_int(uses.size()).is_greater(5)
	for events: Array[BattleEvent] in uses:
		var hits := F.events_of(events, BattleEvent.Type.DAMAGE_DEALT)
		var taken := {}
		for hit in hits:
			assert_int(hit.amount).is_greater(0)
			taken[hit.target] = int(taken.get(hit.target, 0)) + hit.amount
		assert_int(taken.size()).is_equal(3)
		var sums: Array = taken.values()
		sums.sort()
		assert_int(sums[2]).is_greater(int(sums[1]))


func test_the_timeline_is_valid_and_short_enough() -> void:
	assert_array(_timeline().validate()).is_empty()
	assert_array(_timeline().warnings()).is_empty()
	assert_float(CuePlayer.seconds(_timeline().total_frames(), _timeline().fps)).is_less(LONGEST_SECONDS)


func test_every_named_effect_and_sound_exists() -> void:
	var keys := {}
	for entry in AudioMap.load_all().sounds:
		keys[entry.key] = true
	assert_array(Validator.cue_name_problems([_timeline()], [load("res://content/presentation/vfx.tres")], keys)).is_empty()


## Hidden under the floor he must come back, or the hero is hit by nobody and he stays away for the rest of the battle.
func test_he_is_shown_again_before_the_blow() -> void:
	var hidden := -1
	var shown := -1
	for cue in _timeline().cues:
		if cue.kind == &"hide":
			hidden = cue.frame
		elif cue.kind == &"show":
			shown = cue.frame
	assert_int(shown).is_greater(hidden)
	assert_int(shown).is_less(0)


## The clip changes its pace on the way, so its landing only meets the blow if the seconds of every stretch add up.
func test_he_lands_in_the_same_moment_as_the_blow() -> void:
	var at := 0.0
	var pace := 0.0
	var last := 0
	for cue in _timeline().cues:
		if cue.kind != &"clip" or cue.name != StringName(DROP_CLIP) or cue.frame >= 0:
			continue
		at += pace * (cue.frame - last) / _timeline().fps
		pace = cue.amount
		last = cue.frame
	at += pace * -last / _timeline().fps
	var marks := load("res://content/clip_marks/flame_reaver.tres") as ClipMarks
	assert_float((marks.marks[DROP_CLIP] as PackedFloat32Array)[0]).is_equal_approx(at, 0.03)


## The four heroes stand at different places, so without a `for` line he lands beside three of them.
func test_he_comes_down_on_the_marked_hero_wherever_that_hero_stands() -> void:
	var ways := 0
	for cue in _timeline().cues:
		if cue.kind != &"path" or cue.who != TimelineCue.Who.ACTOR or cue.path.is_empty():
			continue
		ways += 1
		var way := BodyPath.parse(cue.path)
		assert_array(way.problems).is_empty()
		assert_float(way.planned_gap).is_greater(0.0)
		assert_bool(way.fitted(way.planned_gap + 1.0).faces_other).is_true()
	assert_int(ways).is_equal(1)


## The blast reaches all four, but only the marked hero is thrown off her feet and has to get up again.
func test_only_the_marked_hero_is_thrown_into_the_air() -> void:
	var thrown := 0
	for cue in _timeline().cues:
		if cue.name in [&"launch", &"get_up"] or (cue.kind == &"path" and "rise" in "/".join(cue.path)):
			thrown += 1
			assert_bool(cue.marked_only).is_true()
	assert_int(thrown).is_equal(3)
