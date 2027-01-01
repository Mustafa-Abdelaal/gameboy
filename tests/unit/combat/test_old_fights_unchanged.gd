extends GdUnitTestSuite
## Two fights recorded on 31 December 2026, before follow-up attacks and the new back row were built. They
## have no back row and no follow-up attack, so a new rule must leave every line of them as it was.
## The fights are built in code, so a balance change in content/ never touches them. Only record again
## (write _play() to the file) when a rule for ORDINARY fights was changed on purpose, and say so in the commit.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const FIRST_LOG := "res://tests/fixtures/old_fight_log.txt"
const BOSS_LOG := "res://tests/fixtures/old_boss_fight_log.txt"


func test_a_recorded_fight_is_the_same_line_for_line() -> void:
	var lines := F.auto_play(first_fight())
	_same_as(FIRST_LOG, lines, ["crit", "DOT_TICK", "STATUS_TICKED", "BATTLE_ENDED"])


func test_a_recorded_boss_fight_is_the_same_line_for_line() -> void:
	var lines := F.auto_play(boss_fight())
	_same_as(BOSS_LOG, lines, ["BOSS_TELEGRAPH", "BOSS_BREAK", "FOLLOW_UP_TURN", "BOSS_PHASE_STARTED", "LAYERS_BROKEN",
			"LAYERS_REFILLED", "STATUS_EXPIRED", "SUPPORT_FIRED", "ENEMY_ENTERED", "_ult", "BATTLE_ENDED"])


## Two heroes against two enemies: critical hits, damage each turn, defense down and attack up.
static func first_fight() -> BattleSim:
	var balance := F.balance()
	balance.base_crit_chance = 0.3
	var hero := F.hero(&"a", 2000, 150, 50, 110)
	var burn := DamageOverTimeEffect.new()
	burn.multiplier = 0.3
	hero.light.effects.append(_status(burn, &"burn", EffectData.Target.ALL_ENEMIES, false))
	hero.light.effects.append(_status(_change(StatChangeEffect.Stat.DEFENSE, -0.3), &"defense_down", EffectData.Target.ALL_ENEMIES, false))
	hero.light.effects.append(_status(_change(StatChangeEffect.Stat.ATTACK, 0.2), &"attack_up", EffectData.Target.CASTER, true))
	return BattleSim.new([hero, F.support(&"b", 2000, 100, 50, 95)],
			[F.enemy(&"x", 1500, 120, 40, 100), F.enemy(&"y", 1500, 120, 40, 90)], balance, 7)


## A boss with shield layers, a charged attack and a second phase, an enemy that waits its turn to step in,
## a supporter that fires by itself, and an extra turn for breaking the charged attack.
static func boss_fight() -> BattleSim:
	var balance := F.balance()
	balance.base_crit_chance = 0.2
	balance.enemy_field_size = 2
	balance.follow_up_turns_per_break = 1
	balance.follow_up_chain_limit = 1
	balance.layer_damage_multiplier = 0.7
	balance.break_damage_multiplier = 1.4
	var fire := F.hero(&"fire", 6000, 260, 50, 110)
	fire.elements = [&"fire"] as Array[StringName]
	var ice := F.hero(&"ice", 6000, 200, 50, 95)
	ice.elements = [&"ice"] as Array[StringName]
	var helper := F.hero(&"helper")
	helper.support_skill = F.damage_move(&"helper_support", MoveData.Kind.SUPPORT, 0, 0, 0, false, 0.5)
	helper.support_skill.charge_source = MoveData.ChargeSource.HITS_LANDED
	helper.support_skill.charge_per_event = 1
	helper.support_skill.charge_needed = 5
	var boss := F.enemy(&"boss", 9000, 150, 80, 100)
	boss.weaknesses = [&"fire"] as Array[StringName]
	boss.shield_layers = 3
	boss.moves[0].telegraphed = true
	boss.moves[0].break_threshold = 0.05
	var shield := ShieldEffect.new()
	shield.multiplier = 2.0
	var phase := BossPhase.new()
	phase.hp_threshold = 50.0
	phase.attack_mult = 1.2
	phase.shield = _status(shield, &"boss_shield", EffectData.Target.CASTER, true) as ShieldEffect
	boss.phases = [phase] as Array[BossPhase]
	return BattleSim.new([fire, ice], [boss, F.enemy(&"x", 900, 100, 40, 90), F.enemy(&"y", 900, 100, 40, 105)],
			balance, 11, [], [helper])


static func _change(stat: StatChangeEffect.Stat, share: float) -> StatChangeEffect:
	var effect := StatChangeEffect.new()
	effect.stat = stat
	effect.share = share
	return effect


static func _status(effect: StatusEffect, id: StringName, target: EffectData.Target, good: bool) -> StatusEffect:
	effect.id = id
	effect.display_name = String(id)
	effect.target = target
	effect.good = good
	effect.duration = 2
	return effect


## Compares with the recorded lines and names the first one that differs. `must_have` keeps the recording honest:
## a fight without these moments would prove little.
func _same_as(path: String, lines: PackedStringArray, must_have: Array) -> void:
	var recorded := FileAccess.get_file_as_string(path).replace("\r", "").strip_edges().split("\n")
	for word: String in must_have:
		assert_str("\n".join(recorded)).contains(word)
	for i in maxi(recorded.size(), lines.size()):
		var was := recorded[i] if i < recorded.size() else "(nothing)"
		var now := lines[i] if i < lines.size() else "(nothing)"
		if was != now:
			fail("line %d of %s\nwas: %s\nnow: %s" % [i + 1, path, was, now])
			return
