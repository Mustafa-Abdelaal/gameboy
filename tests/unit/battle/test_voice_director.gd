extends GdUnitTestSuite
## VoiceDirector: chance, cooldown, which moment wins, and never two lines at once.

const F := preload("res://tests/helpers/combat_fixtures.gd")

var _now := 0.0
var _sounding := &""
var _played: Array[StringName] = []


func before_test() -> void:
	_now = 100.0
	_sounding = &""
	_played = []


func _rule(moment: StringName, rank: int, chance := 1.0, cooldown := 0.0, wait := 5.0, cuts := false) -> VoiceMomentRule:
	var row := VoiceMomentRule.new()
	row.moment = moment
	row.rank = rank
	row.chance = chance
	row.cooldown = cooldown
	row.wait = wait
	row.cuts = cuts
	return row


func _director(rows: Array[VoiceMomentRule]) -> VoiceDirector:
	var director: VoiceDirector = auto_free(VoiceDirector.new())
	director.rules = VoiceRules.new()
	director.rules.moments = rows
	director.rules.gap = 0.5
	director.rng.seed = 7
	director.now = func() -> float: return _now
	director.speaking = func() -> StringName: return _sounding
	director.play = func(key: StringName) -> void:
		_played.append(key)
		_sounding = key
	return director


func _hero(key: String, moments: Array[StringName]) -> Combatant:
	var unit := Combatant.from_character(F.hero(StringName(key)), 0)
	var skin := SkinData.new()
	for moment in moments:
		skin.moment_voice_sounds[moment] = StringName("%s_%s" % [key, moment])
	unit.skin = skin
	return unit


func test_a_hero_without_the_line_stays_quiet() -> void:
	var director := _director([_rule(&"turn_start", 1)])
	assert_bool(director.offer(&"turn_start", _hero("a", []))).is_false()
	director.step()
	assert_array(_played).is_empty()


func test_chance() -> void:
	var never := _director([_rule(&"turn_start", 1, 0.0)])
	var hero := _hero("a", [&"turn_start"])
	for i in 50:
		assert_bool(never.offer(&"turn_start", hero)).is_false()
	var sometimes := _director([_rule(&"turn_start", 1, 0.35)])
	var said := 0
	for i in 400:
		sometimes.reset()
		said += int(sometimes.offer(&"turn_start", hero))
	assert_int(said).is_between(100, 180)


func test_cooldown() -> void:
	var director := _director([_rule(&"turn_start", 1, 1.0, 10.0)])
	var hero := _hero("a", [&"turn_start"])
	director.offer(&"turn_start", hero)
	director.step()
	_sounding = &""
	_now += 9.0
	assert_bool(director.offer(&"turn_start", hero)).is_false()
	_now += 2.0
	assert_bool(director.offer(&"turn_start", hero)).is_true()


func test_the_higher_rank_wins_the_wait() -> void:
	var director := _director([_rule(&"turn_start", 1), _rule(&"weakness_break", 5)])
	var hero := _hero("a", [&"turn_start", &"weakness_break"])
	_sounding = &"a_move"
	director.offer(&"turn_start", hero)
	director.offer(&"weakness_break", hero)
	assert_bool(director.offer(&"turn_start", hero)).is_false()
	_sounding = &""
	director.step()
	assert_array(_played).contains_exactly([&"a_weakness_break"])


func test_never_two_at_once_and_a_gap_after_its_own_line() -> void:
	var director := _director([_rule(&"healed", 2), _rule(&"revived", 9)])
	var hero := _hero("a", [&"healed", &"revived"])
	director.offer(&"healed", hero)
	director.step()
	director.offer(&"revived", hero)
	director.step()
	assert_array(_played).contains_exactly([&"a_healed"])
	_sounding = &""
	director.step()
	_now += 0.4
	director.step()
	assert_int(_played.size()).is_equal(1)
	_now += 0.2
	director.step()
	assert_array(_played).contains_exactly([&"a_healed", &"a_revived"])


func test_a_move_line_is_never_cut_and_a_late_line_is_dropped() -> void:
	var director := _director([_rule(&"battle_won", 9, 1.0, 0.0, 3.0, true)])
	director.offer(&"battle_won", _hero("a", [&"battle_won"]))
	_sounding = &"a_ult"
	director.step()
	_now += 4.0
	director.step()
	_sounding = &""
	director.step()
	assert_array(_played).is_empty()


func test_victory_cuts_a_lower_moment_line() -> void:
	var director := _director([_rule(&"turn_start", 1), _rule(&"battle_won", 9, 1.0, 0.0, 3.0, true)])
	var hero := _hero("a", [&"turn_start", &"battle_won"])
	director.offer(&"turn_start", hero)
	director.step()
	director.offer(&"battle_won", hero)
	director.step()
	assert_array(_played).contains_exactly([&"a_turn_start", &"a_battle_won"])


func test_a_fallen_hero_says_nothing() -> void:
	var director := _director([_rule(&"turn_start", 1)])
	var hero := _hero("a", [&"turn_start"])
	director.offer(&"turn_start", hero)
	hero.hp = 0
	director.step()
	assert_array(_played).is_empty()


func _answer_rule(moment: StringName, answers: StringName, line: StringName, pause := 0.5) -> VoiceMomentRule:
	var row := _rule(moment, 55)
	row.answers = answers
	row.line_moment = line
	row.pause = pause
	return row


func _exchange_director() -> VoiceDirector:
	var director := _director([_rule(&"battle_start", 60), _answer_rule(&"opening_answer", &"battle_start", &"battle_start"),
		_answer_rule(&"boss_answer", &"entrance", &"battle_start"), _rule(&"turn_start", 1)])
	director.stop = func() -> void: _sounding = &""
	return director


## Looks every tenth of a second; a line ends after one second.
func _run(director: VoiceDirector, seconds: float) -> void:
	var left := 1.0
	for i in int(seconds * 10.0):
		var before := _played.size()
		director.step()
		if _played.size() > before:
			left = 1.0
		_now += 0.1
		left -= 0.1
		if left <= 0.0:
			_sounding = &""


func test_the_second_hero_answers_after_the_first() -> void:
	var director := _exchange_director()
	var units: Array[Combatant] = [_hero("a", [&"battle_start"]), _hero("b", [&"battle_start"])]
	director.offer_exchange(&"battle_start", units)
	director.step()
	var first := _sounding
	assert_bool(director.offer(&"turn_start", _hero("c", [&"turn_start"]))).is_false()
	director.step()
	assert_array(_played).contains_exactly([first])  # never on top of the first
	_sounding = &""
	director.step()
	_now += 0.4
	director.step()
	assert_int(_played.size()).is_equal(1)  # the pause
	_now += 0.2
	director.step()
	var other := &"b_battle_start" if first == &"a_battle_start" else &"a_battle_start"
	assert_array(_played).contains_exactly([first, other])


func test_nobody_answers_without_a_second_speaker() -> void:
	var director := _exchange_director()
	var units: Array[Combatant] = [_hero("a", [&"battle_start"]), _hero("b", [])]
	director.offer_exchange(&"battle_start", units)
	_run(director, 5.0)
	assert_array(_played).contains_exactly([&"a_battle_start"])


func test_the_answer_to_the_boss_takes_a_line_not_said_yet_and_waits_for_him() -> void:
	var director := _exchange_director()
	var units: Array[Combatant] = [_hero("a", [&"battle_start"]), _hero("b", [&"battle_start"]), _hero("c", [&"battle_start"])]
	director.offer_exchange(&"battle_start", units)
	_run(director, 5.0)
	_sounding = &"boss_in"
	assert_bool(director.answer(&"entrance", &"boss_in", units)).is_true()
	director.step()
	assert_int(_played.size()).is_equal(2)
	_sounding = &""
	_run(director, 2.0)
	assert_int(_played.size()).is_equal(3)
	assert_bool(_played[2] != _played[0] and _played[2] != _played[1]).is_true()


func test_an_ultimate_line_wins_and_a_late_answer_is_dropped() -> void:
	var director := _exchange_director()
	var units: Array[Combatant] = [_hero("a", [&"battle_start"])]
	_sounding = &"boss_in"
	director.answer(&"entrance", &"boss_in", units)
	director.step()
	_sounding = &"a_ult"
	director.step()
	assert_bool(director.skip_exchange()).is_true()  # the talk ends, the ultimate's line does not
	assert_str(String(_sounding)).is_equal("a_ult")
	director.answer(&"entrance", &"boss_in", units)
	_sounding = &"boss_in"
	director.step()
	_sounding = &"a_ult"
	_now += 20.0
	director.step()
	_sounding = &""
	_run(director, 3.0)
	assert_array(_played).is_empty()


func test_a_skip_stops_the_line_and_ends_the_exchange() -> void:
	var units: Array[Combatant] = [_hero("a", [&"battle_start"]), _hero("b", [&"battle_start"])]
	for during_the_answer in [false, true]:
		var director := _exchange_director()
		_sounding = &""
		_played = []
		director.offer_exchange(&"battle_start", units)
		director.step()
		if during_the_answer:
			_sounding = &""
			director.step()
			_now += 0.6
			director.step()
		var said := _played.size()
		assert_bool(director.skip_exchange()).is_true()
		assert_str(String(_sounding)).is_equal("")
		_run(director, 5.0)
		assert_int(_played.size()).is_equal(said)
		assert_bool(director.skip_exchange()).is_false()


func test_the_games_rules_are_valid() -> void:
	var rules := Content.registry.voice_rules()
	assert_array(Array(rules.validate())).is_empty()
	for moment in VoiceRules.MOMENTS:
		assert_object(rules.rule(moment)).override_failure_message(moment).is_not_null()


## The real skins' lines about a teammate: said with that hero in the team, never without.
func test_a_line_about_a_teammate_needs_that_hero_in_the_team() -> void:
	for row: Array in [["kurama", &"battle_start", &"madara", &"kurama_vo_vs_madara"],
			["raiden_mei", &"battle_start", &"kiana", &"raiden_mei_vo_kiana_safe"],
			["raiden_mei", &"battle_won", &"kiana", &"raiden_mei_vo_idle_food"]]:
		var unit := _hero(row[0], [])
		unit.skin = load("res://content/skins/%s_default.tres" % row[0])
		var director := _director([_rule(row[1], 1)])
		for with_them: bool in [true, false]:
			director.reset()
			_played = []
			_sounding = &""
			_now += 100.0
			director.team = func() -> Array[StringName]:
				var ids: Array[StringName] = [&"welt"]
				if with_them:
					ids.append(row[2])
				return ids
			for i in 20:
				director.offer(row[1], unit)
				director.step()
				_sounding = &""
				director.step()  # hears the line end, then the quiet gap passes
				_now += 100.0
			assert_int(_played.count(row[3])).is_equal(20 if with_them else 0)


func test_the_hero_with_something_to_say_about_a_teammate_speaks_first() -> void:
	var talker := _hero("a", [&"battle_start"])
	talker.skin.team_voice_sounds = {&"battle_start": {&"b": &"a_about_b"}}
	var director := _director([_rule(&"battle_start", 1)])
	director.team = func() -> Array[StringName]:
		var ids: Array[StringName] = [&"a", &"b"]
		return ids
	var units: Array[Combatant] = [_hero("b", [&"battle_start"]), talker]
	director.offer_one(&"battle_start", units)
	director.step()
	assert_array(_played).contains_exactly([&"a_about_b"])

