extends GdUnitTestSuite
## The content validator catches bad data. Bad resources are built here in
## code; nothing bad is ever added to content/.

const F := preload("res://tests/helpers/combat_fixtures.gd")


func _valid_set() -> Array:
	var hero := F.hero(&"h")
	var foe := F.enemy(&"e")
	var enc := EncounterData.new()
	enc.id = &"enc"
	enc.enemies = [foe] as Array[EnemyData]
	var sb := SandboxConfig.new()
	sb.id = &"sb"
	sb.party = [hero] as Array[CharacterData]
	sb.encounter = enc
	return [F.balance(), hero, foe, enc, sb, hero.basic, hero.light, hero.heavy, hero.ultimate, hero.default_skin]


func _problems_contain(resources: Array, text: String) -> void:
	var problems := ContentValidator.validate(resources)
	assert_bool(" | ".join(problems).contains(text)).override_failure_message(
		"expected a problem containing '%s', got: %s" % [text, problems]).is_true()


func test_valid_data_has_no_problems() -> void:
	assert_array(Array(ContentValidator.validate(_valid_set()))).is_empty()


func test_catches_duplicate_id() -> void:
	var resources := _valid_set()
	var copy := F.skin(&"h_skin")  # same id as the hero's default skin
	resources.append(copy)
	_problems_contain(resources, "duplicate id")


func test_same_id_in_different_types_is_fine() -> void:
	var resources := _valid_set()
	resources.append(F.skin(&"h"))  # a SkinData called "h" next to CharacterData "h"
	assert_array(Array(ContentValidator.validate(resources))).is_empty()


func test_catches_missing_skill() -> void:
	var hero := F.hero(&"h")
	hero.ultimate = null
	_problems_contain([hero], "missing ultimate move")


func test_catches_skill_without_effects() -> void:
	var hero := F.hero(&"h")
	hero.basic.effects.clear()
	_problems_contain([hero], "has no effects")


func test_catches_empty_id() -> void:
	var hero := F.hero(&"h")
	hero.id = &""
	_problems_contain([hero], "id is empty")


func test_catches_bad_stats() -> void:
	var hero := F.hero(&"h", 0)
	var foe := F.enemy(&"e", 100, 100, 100, 0)
	var problems := " | ".join(ContentValidator.validate([hero, foe]))
	assert_str(problems).contains("max_hp must be above 0")
	assert_str(problems).contains("speed must be above 0")


func test_catches_default_skin_problems() -> void:
	var hero := F.hero(&"h")
	hero.skins = [F.skin(&"other")] as Array[SkinData]
	_problems_contain([hero], "default_skin is not in its skins list")
	hero.default_skin = null
	_problems_contain([hero], "default_skin is empty")


func test_catches_empty_encounter_and_party() -> void:
	var enc := EncounterData.new()
	enc.id = &"enc"
	var sb := SandboxConfig.new()
	sb.id = &"sb"
	sb.encounter = enc
	_problems_contain([enc], "has no enemies")
	_problems_contain([sb], "party is empty")


func test_shipped_presentation_config_is_valid() -> void:
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres")
	assert_array(Array(ContentValidator.validate([config]))).is_empty()


func test_catches_bad_presentation_values() -> void:
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres").duplicate()
	config.lunge_duration = 0.0
	config.lunge_fraction = 2.0
	config.autoplay_time_scale = 0.5
	_problems_contain([config], "lunge_duration must be above 0")
	_problems_contain([config], "lunge_fraction must be between 0 and 1")
	_problems_contain([config], "autoplay_time_scale must be at least 1")


func test_catches_bad_boss_arrival_values() -> void:
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres").duplicate()
	var audio: AudioMap = AudioMap.load_all()
	var subtitles: SubtitleMap = SubtitleMap.load_all()
	assert_array(Array(ContentValidator.validate([config, audio, subtitles]))).is_empty()
	config.boss_music_key = &"no_such_track"
	config.boss_bar_slide_time = 0.0
	_problems_contain([config, audio, subtitles], "sound key no_such_track is not in the audio map")
	_problems_contain([config, audio, subtitles], "boss bar slide")


func test_catches_bad_death_values() -> void:
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres").duplicate()
	config.dissolve_duration = 0.0
	config.dissolve_edge_width = 2.0
	config.dissolve_cell_size = 0.0
	config.kill_slow_scale = 0.0
	config.kill_slow_time = -1.0
	_problems_contain([config], "dissolve_duration must be above 0")
	_problems_contain([config], "dissolve_edge_width must be above 0 and at most 1")
	_problems_contain([config], "dissolve_cell_size must be above 0")
	_problems_contain([config], "kill_slow_scale must be above 0 and at most 1")
	_problems_contain([config], "kill_slow_time must not be negative")


func test_catches_basic_that_spends_skill_points() -> void:
	var hero := F.hero(&"h")
	hero.basic.skill_point_change = -1
	_problems_contain([hero], "basic must not spend skill points")


func test_catches_skill_in_the_wrong_slot() -> void:
	var hero := F.hero(&"h")
	hero.basic.kind = MoveData.Kind.LIGHT
	_problems_contain([hero], "basic slot holds 'h_basic', whose kind is LIGHT, not BASIC")
	hero = F.hero(&"h")
	hero.light.kind = MoveData.Kind.ULTIMATE
	_problems_contain([hero], "light slot holds 'h_light', whose kind is ULTIMATE, not LIGHT")
	hero = F.hero(&"h")
	hero.ultimate.kind = MoveData.Kind.BASIC
	_problems_contain([hero], "ultimate slot holds 'h_ult', whose kind is BASIC, not ULTIMATE")


func test_catches_a_move_of_the_retired_assist_kind() -> void:
	_problems_contain([F.damage_move(&"old", MoveData.Kind.ASSIST, 0, 15, 0, false, 0.5)], "ASSIST is retired")


func _follower() -> CharacterData:
	return F.with_follow_up(F.hero(&"h"), [F.trigger(KitTrigger.Event.ENEMY_LAYERS_BROKEN, KitTrigger.By.ANY_HERO)], 3, 1)


func test_a_correct_follow_up_passes() -> void:
	assert_array(Array(ContentValidator.validate([_follower()]))).is_empty()


func test_catches_a_follow_up_with_missing_parts() -> void:
	var nameless := _follower()
	nameless.follow_ups[0].display_name = ""
	_problems_contain([nameless], "needs an id and a display_name")
	var no_move := _follower()
	no_move.follow_ups[0].move = null
	_problems_contain([no_move], "has no move")
	var no_trigger := _follower()
	no_trigger.follow_ups[0].triggers.clear()
	_problems_contain([no_trigger], "has no trigger")
	var twice := _follower()
	twice.follow_ups.append(twice.follow_ups[0])
	_problems_contain([twice], "is there twice")


func test_catches_wrong_follow_up_points() -> void:
	var free := _follower()
	free.follow_ups[0].points_start = 0
	free.follow_ups[0].points_needed = 0
	_problems_contain([free], "points_needed must be above 0")
	var full := _follower()
	full.follow_ups[0].points_start = 3
	_problems_contain([full], "points_start must be at least 0 and below points_needed")
	var worthless := _follower()
	worthless.follow_ups[0].triggers[0].points = 0
	_problems_contain([worthless], "a trigger's points must be above 0")
	var nobody := _follower()
	nobody.follow_ups[0].triggers = [F.trigger(KitTrigger.Event.SKILL_POINTS_CHANGED, KitTrigger.By.SELF)] as Array[KitTrigger]
	_problems_contain([nobody], "must be by ANY_HERO")


func test_catches_a_wrong_follow_up_move() -> void:
	var button := _follower()
	button.follow_ups[0].move.kind = MoveData.Kind.LIGHT
	_problems_contain([button], "is of kind LIGHT, not FOLLOW_UP")
	var costly := _follower()
	costly.follow_ups[0].move.skill_point_change = -1
	_problems_contain([costly], "must not cost energy or change skill points")
	var harmless := _follower()
	harmless.follow_ups[0].move = F.heal_move(&"heal", MoveData.Kind.FOLLOW_UP, 0, 0, 0, true, HealEffect.ScaleWith.CASTER_ATTACK, 1.0)
	_problems_contain([harmless], "does no damage")


func test_catches_a_follow_up_move_in_another_place() -> void:
	var hero := F.hero(&"h")
	hero.light.kind = MoveData.Kind.FOLLOW_UP
	_problems_contain([hero], "whose kind is FOLLOW_UP, not LIGHT")
	var foe := F.enemy(&"e")
	foe.moves[0].move.kind = MoveData.Kind.FOLLOW_UP
	_problems_contain([foe], "is of kind FOLLOW_UP")


func test_catches_free_ultimate() -> void:
	var hero := F.hero(&"h")
	hero.ultimate.energy_cost = 0
	_problems_contain([hero], "ultimate energy_cost must be above 0")


func _counting() -> CharacterData:
	return F.with_counter(F.hero(&"h"), [F.trigger(KitTrigger.Event.LIGHT_USED)], 1)


func test_a_correct_counter_passes() -> void:
	var hero := _counting()
	hero.light.empties_counter = true
	hero.heavy.counter_cost = 2
	assert_array(Array(ContentValidator.validate([hero]))).is_empty()


func test_counter_needs_a_trigger() -> void:
	var hero := _counting()
	hero.counter.triggers.clear()
	_problems_contain([hero], "counter 'h_counter' has no trigger")
	hero.counter.triggers.assign([null])
	_problems_contain([hero], "counter 'h_counter' has an empty trigger")
	hero.counter.triggers.assign([F.trigger(KitTrigger.Event.LIGHT_USED, KitTrigger.By.SELF, 0)])
	_problems_contain([hero], "a trigger's points must be above 0")
	hero.counter.triggers.assign([F.trigger(KitTrigger.Event.SKILL_POINTS_CHANGED)])
	_problems_contain([hero], "must be by ANY_HERO")


func test_catches_wrong_counter_values() -> void:
	var nameless := _counting()
	nameless.counter.display_name = ""
	_problems_contain([nameless], "needs an id and a display_name")
	var below := _counting()
	below.counter.points_start = -1
	_problems_contain([below], "points_start must not be negative")
	var earning := _counting()
	earning.heavy.counter_cost = -1
	_problems_contain([earning], "counter_cost must not be negative")


func test_counter_cost_without_a_counter_is_a_problem() -> void:
	var costly := F.hero(&"h")
	costly.heavy.counter_cost = 1
	_problems_contain([costly], "move 'h_heavy' spends counter points, but the hero has no counter")
	var emptying := F.hero(&"h")
	emptying.light.empties_counter = true
	_problems_contain([emptying], "move 'h_light' spends counter points, but the hero has no counter")
	var foe := F.enemy(&"e")
	foe.moves[0].move.counter_cost = 1
	_problems_contain([foe], "enemies have none")
	var weapon := WeaponData.new()
	weapon.id = &"blade"
	weapon.signature_owner = &"h"
	weapon.signature_move = F.damage_move(&"slash", MoveData.Kind.SIGNATURE, 0, 0, 0, false, 1.0)
	weapon.signature_move.counter_cost = 1
	_problems_contain([weapon, F.hero(&"h")], "move 'slash' spends counter points, but the hero has no counter")
	assert_str(" | ".join(ContentValidator.validate([weapon, _counting()]))).not_contains("counter points")


func test_support_skills_and_follow_ups_may_not_spend_counter_points() -> void:
	var helper := _counting()
	helper.support_skill = F.damage_move(&"aid", MoveData.Kind.SUPPORT, 0, 0, 0, false, 0.5)
	helper.support_skill.counter_cost = 1
	_problems_contain([helper], "support skill must not spend counter points")
	var follower := F.with_counter(_follower(), [F.trigger(KitTrigger.Event.LIGHT_USED)])
	follower.follow_ups[0].move.empties_counter = true
	_problems_contain([follower], "its move must not spend counter points")


func test_basic_may_not_need_points() -> void:
	var hero := _counting()
	hero.basic.counter_cost = 1
	_problems_contain([hero], "basic must not need counter points")


func test_ultimate_may_cost_counter_instead_of_energy() -> void:
	var hero := _counting()
	hero.ultimate.energy_cost = 0
	_problems_contain([hero], "ultimate energy_cost must be above 0")
	hero.ultimate.counter_cost = 3
	assert_array(Array(ContentValidator.validate([hero]))).is_empty()


func test_warns_about_an_ultimate_that_pays_for_itself() -> void:
	var hero := F.with_counter(F.hero(&"h"), [F.trigger(KitTrigger.Event.ULTIMATE_USED, KitTrigger.By.SELF, 2)])
	hero.ultimate.energy_cost = 0
	hero.ultimate.counter_cost = 3
	assert_str(_warnings_of([hero])).not_contains("again and again")
	hero.ultimate.counter_cost = 2
	assert_str(_warnings_of([hero])).contains("again and again")


func test_all_enemy_counter_ultimate_counts_every_enemy() -> void:
	var hero := F.with_counter(F.hero(&"h"), [F.trigger(KitTrigger.Event.HIT_LANDED)])
	var balance := F.balance()
	hero.ultimate.energy_cost = 0  # the test ultimate hits all enemies once
	hero.ultimate.counter_cost = balance.enemy_field_size
	assert_str(_warnings_of([balance, hero])).contains("again and again")
	hero.ultimate.counter_cost = balance.enemy_field_size + 1
	assert_str(_warnings_of([balance, hero])).not_contains("again and again")
	hero.ultimate.counter_cost = 2
	(hero.ultimate.effects[0] as DamageEffect).target = EffectData.Target.PICKED
	hero.ultimate.pick = MoveData.Pick.OPPONENT
	assert_str(_warnings_of([balance, hero])).not_contains("again and again")


func test_catches_a_trigger_number_outside_its_list() -> void:
	var hero := _counting()
	hero.counter.triggers[0].event = KitTrigger.Event.size() as KitTrigger.Event
	_problems_contain([hero], "a trigger's event %d is not in the list" % KitTrigger.Event.size())
	hero = _counting()
	hero.counter.triggers[0].by = -1 as KitTrigger.By
	_problems_contain([hero], "a trigger's by -1 is not in the list")


func test_warns_about_a_huge_health_shield_on_a_weapon_or_boss_phase() -> void:
	var shield := ShieldEffect.new()
	shield.id = &"ward"
	var weapon := WeaponData.new()
	weapon.id = &"w_weapon"
	weapon.normal_effects.assign([shield])
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.shield = shield
	var boss := F.enemy(&"boss")
	boss.phases.assign([phase])
	for resource: Resource in [weapon, boss]:
		for scale: HealEffect.ScaleWith in [HealEffect.ScaleWith.TARGET_MAX_HP, HealEffect.ScaleWith.CASTER_MAX_HP]:
			shield.scale_with = scale
			shield.multiplier = 1.0
			assert_str(_warnings_of([resource])).contains("whole max HP")
			shield.multiplier = 0.5
			assert_str(_warnings_of([resource])).not_contains("whole max HP")
		shield.scale_with = HealEffect.ScaleWith.CASTER_ATTACK
		shield.multiplier = 2.0
		assert_str(_warnings_of([resource])).not_contains("whole max HP")


func test_catches_bad_waves_and_energy_share() -> void:
	var enc := EncounterData.new()
	enc.id = &"enc"
	enc.start_energy_share = 1.5
	enc.waves.assign([EncounterWave.new(), null])
	enc.enemies = [F.enemy(&"e")] as Array[EnemyData]
	_problems_contain([enc], "start_energy_share must be between 0 and 1")
	_problems_contain([enc], "`enemies` must stay empty")
	_problems_contain([enc], "wave 1 has no enemies")
	_problems_contain([enc], "wave 2 is an empty slot")


func test_shipped_golden_encounter_is_valid() -> void:
	var registry := Content.registry
	var golden := registry.encounter(&"golden")
	assert_array(Array(ContentValidator.validate([golden]))).is_empty()


func test_pending_roster_hero_needs_no_weapon_but_others_do() -> void:
	var weapon := WeaponData.new()
	weapon.id = &"w_weapon"
	weapon.signature_owner = &"w"
	weapon.weapon_class = &"sword"
	var owner := F.hero(&"w")
	owner.weapon_class = &"sword"
	var pending := F.hero(&"p")
	pending.pending_roster = true
	var missing := F.hero(&"m")
	var problems := " | ".join(ContentValidator.validate([weapon, owner, pending, missing]))
	assert_bool(problems.contains("character p must own")).override_failure_message(problems).is_false()
	assert_bool(problems.contains("character m must own exactly one signature weapon")).override_failure_message(problems).is_true()


func test_catches_a_sound_in_two_files_or_in_the_wrong_one() -> void:
	var hero := CharacterData.new()
	hero.id = &"alice"
	var shared := _sound_file(&"audio", ["swing", "alice_pop"])
	var file := _sound_file(&"alice", ["swing", "mydei_die"])
	file.duck_db = -1.0
	var other := CharacterData.new()
	other.id = &"mydei"
	_problems_contain([hero, other, shared, file], "'swing' is defined twice")
	_problems_contain([hero, other, shared, file], "'alice_pop' belongs in the file of hero 'alice'")
	_problems_contain([hero, other, shared, file], "'mydei_die' belongs in the file of hero 'mydei'")
	_problems_contain([hero, other, shared, file], "'duck_db' is only read from the shared file")


func test_catches_bad_player_level_values() -> void:
	var ints := func(values: Array) -> Array[int]: return Array(values, TYPE_INT, &"", null)
	var shipped: RunConfig = load("res://content/run/run.tres")
	var short_xp: Array[int] = shipped.xp_to_next.slice(1)
	var falling: Array[int] = shipped.team_limits.duplicate()
	falling[-1] = falling[-2] - 1
	var free_level: Array[int] = shipped.xp_to_next.duplicate()
	free_level[0] = 0
	var cases := [
		["team_limits", ints.call([]), "one number per level"],
		["xp_to_next", short_xp, "one number per level"],
		["team_limits", falling, "must not go down"],
		["xp_to_next", free_level, "every xp_to_next must be at least 1"],
		["starting_squad_size", shipped.team_limits[0] + 1, "must hold the starting squad"],
		["bonus_team_slots_max", 100, "more than the board has places"],
		["xp_buy_cost", 0, "xp_buy_cost and xp_buy_amount"],
		["xp_buy_amount", 0, "xp_buy_cost and xp_buy_amount"],
		["xp_per_win", -1, "xp_per_win not negative"],
		["bonus_team_slots_max", -1, "bonus_team_slots_max must not be negative"],
		["bonus_team_slot_price", 0, "its price at least 1"],
	]
	for case: Array in cases:
		var bad: RunConfig = shipped.duplicate()
		bad.set(case[0], case[1])
		_problems_contain([bad], case[2])


func test_catches_a_bad_enemy_growth_table() -> void:
	var row := func(from_stop: int, mult: float) -> EnemyGrowthRow:
		var r := EnemyGrowthRow.new()
		r.from_stop = from_stop
		r.hp_mult = mult
		return r
	var shipped: RunConfig = load("res://content/run/run.tres")
	var cases := [
		[[], "needs at least one row"],
		[[row.call(1, 1.0), null], "no empty entry"],
		[[row.call(2, 1.0)], "must be from_stop 1"],
		[[row.call(1, 0.5)], "a multiplier below 1"],
		[[row.call(1, 1.0), row.call(1, 2.0)], "must go up in from_stop"],
		[[row.call(1, 2.0), row.call(2, 1.5)], "weaker than the row before it"],
	]
	for case: Array in cases:
		var bad: RunConfig = shipped.duplicate()
		var length: RunDifficulty = shipped.difficulties[0].duplicate()
		# A new list: a shallow copy still shares the shipped one.
		length.enemy_growth = Array(case[0], TYPE_OBJECT, &"Resource", EnemyGrowthRow)
		bad.difficulties = [length, shipped.difficulties[1], shipped.difficulties[2]] as Array[RunDifficulty]
		_problems_contain([bad], case[1])


func _sound_file(id: StringName, keys: Array) -> AudioMap:
	var map := AudioMap.new()
	map.id = id
	for key: String in keys:
		var entry := AudioEntry.new()
		entry.key = StringName(key)
		map.sounds.append(entry)
	return map



func test_a_telegraphed_move_picks_one_opponent_or_hits_all() -> void:
	var foe := F.enemy(&"boss")
	var entry := foe.moves[0]
	entry.telegraphed = true
	entry.break_threshold = 0.1
	entry.delay_turns = 1
	assert_array(Array(ContentValidator.validate([foe]))).is_empty()
	entry.move = F.damage_move(&"wave", MoveData.Kind.BASIC, 0, 0, 0, true, 1.0)
	assert_array(Array(ContentValidator.validate([foe]))).is_empty()
	entry.move = F.heal_move(&"mend", MoveData.Kind.BASIC, 0, 0, 0, true, HealEffect.ScaleWith.CASTER_ATTACK, 1.0)
	_problems_contain([foe], "must pick one opponent or hit all of them")


func test_the_floors_must_be_above_zero() -> void:
	for field: String in ["lowest_speed_share", "lowest_damage_share"]:
		for bad: float in [0.0, 1.5]:
			var b := F.balance()
			b.set(field, bad)
			_problems_contain([b], "lowest_speed_share and lowest_damage_share must be above 0 and at most 1")


## A hero whose basic puts a stat change on the enemy.
func _hero_with_change(stat: StatChangeEffect.Stat, share: float, good: bool) -> CharacterData:
	var change := StatChangeEffect.new()
	change.id = &"change"
	change.stat = stat
	change.share = share
	change.good = good
	change.duration = 2
	change.target = EffectData.Target.PICKED
	var hero := F.hero(&"h")
	hero.basic.effects.append(change)
	return hero


func test_catches_damage_share_of_minus_one() -> void:
	for stat: StatChangeEffect.Stat in [StatChangeEffect.Stat.DAMAGE_DEALT, StatChangeEffect.Stat.DAMAGE_TAKEN]:
		_problems_contain([_hero_with_change(stat, -1.0, stat == StatChangeEffect.Stat.DAMAGE_TAKEN)], "must stay above -100%")
		assert_array(Array(ContentValidator.validate([_hero_with_change(stat, -0.9, stat == StatChangeEffect.Stat.DAMAGE_TAKEN)]))).is_empty()


func test_damage_taken_up_must_be_marked_bad() -> void:
	var cases := [
		[StatChangeEffect.Stat.DAMAGE_TAKEN, 0.2, false],
		[StatChangeEffect.Stat.DAMAGE_TAKEN, -0.2, true],
		[StatChangeEffect.Stat.DAMAGE_DEALT, 0.2, true],
		[StatChangeEffect.Stat.DAMAGE_DEALT, -0.2, false],
	]
	for case: Array in cases:
		for right: bool in [true, false]:
			ContentValidator.warnings = PackedStringArray()
			ContentValidator.validate([_hero_with_change(case[0], case[1], case[2] if right else not case[2])])
			var text := "\n".join(ContentValidator.warnings)
			if right:
				assert_str(text).not_contains("share goes the other way")
			else:
				assert_str(text).contains("share goes the other way")
	ContentValidator.warnings = PackedStringArray()


func test_damage_from_targets_health_is_a_problem() -> void:
	var hero := F.hero(&"h")
	(hero.basic.effects[0] as DamageEffect).scale_with = HealEffect.ScaleWith.TARGET_MAX_HP
	_problems_contain([hero], "damage must not grow from the target's max HP")
	var burn := DamageOverTimeEffect.new()
	burn.id = &"burn"
	burn.multiplier = 0.1
	burn.duration = 2
	burn.scale_with = HealEffect.ScaleWith.TARGET_MAX_HP
	_problems_contain([burn], "damage over time must not grow from the target's max HP")
	for allowed: HealEffect.ScaleWith in [HealEffect.ScaleWith.CASTER_ATTACK, HealEffect.ScaleWith.CASTER_MAX_HP, HealEffect.ScaleWith.CASTER_DEFENSE]:
		burn.scale_with = allowed
		assert_array(Array(ContentValidator.validate([burn]))).is_empty()


func _warnings_of(resources: Array) -> String:
	ContentValidator.validate(resources)
	var text := "\n".join(ContentValidator.warnings)
	ContentValidator.warnings = PackedStringArray()
	return text


func test_warns_about_a_huge_health_multiplier() -> void:
	var hero := F.hero(&"h")
	var hit := hero.basic.effects[0] as DamageEffect
	assert_str(_warnings_of([hero])).not_contains("whole max HP")  # 1.0 of attack is a normal number
	hit.scale_with = HealEffect.ScaleWith.CASTER_MAX_HP
	assert_str(_warnings_of([hero])).contains("whole max HP")
	hit.multiplier = 0.1
	assert_str(_warnings_of([hero])).not_contains("whole max HP")


## The test hero has 1000 health, 200 attack and 50 defense: 0.2 of health and 4.0 of defense are both 1.0 of attack.
func test_health_scaled_moves_compare_fairly() -> void:
	var differ := "Light and Heavy differ in total damage"
	var hero := F.hero(&"h")
	var heavy := hero.heavy.effects[0] as DamageEffect
	heavy.scale_with = HealEffect.ScaleWith.CASTER_MAX_HP
	heavy.multiplier = 0.2
	assert_str(_warnings_of([hero])).not_contains(differ)
	heavy.scale_with = HealEffect.ScaleWith.CASTER_DEFENSE
	assert_str(_warnings_of([hero])).contains(differ)
	heavy.multiplier = 4.0
	assert_str(_warnings_of([hero])).not_contains(differ)
	var stronger := "far stronger than the hero's Heavy"
	var follower := _follower()
	var extra := follower.follow_ups[0].move.effects[0] as DamageEffect
	extra.scale_with = HealEffect.ScaleWith.CASTER_MAX_HP
	extra.multiplier = 0.2
	assert_str(_warnings_of([follower])).not_contains(stronger)
	extra.multiplier = 0.5
	assert_str(_warnings_of([follower])).contains(stronger)


func test_health_scaled_support_heals_compare_fairly() -> void:
	var healer := F.support(&"s", 1000, 100)
	(healer.heavy.effects[0] as HealEffect).scale_with = HealEffect.ScaleWith.CASTER_ATTACK
	(healer.heavy.effects[0] as HealEffect).multiplier = 1.0
	healer.support_skill = F.heal_move(&"aid", MoveData.Kind.SUPPORT, 0, 0, 0, true, HealEffect.ScaleWith.CASTER_MAX_HP, 0.1)
	healer.support_skill.charge_source = MoveData.ChargeSource.HITS_LANDED
	healer.support_skill.charge_per_event = 1
	healer.support_skill.charge_needed = 10
	assert_str(_warnings_of([healer])).not_contains("far stronger")
	(healer.support_skill.effects[0] as HealEffect).multiplier = 0.2
	assert_str(_warnings_of([healer])).contains("far stronger")
