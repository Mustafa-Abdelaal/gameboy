extends RefCounted
## Builds small test data in code, so tests don't depend on the shipped
## balance numbers. Use with: const F := preload("res://tests/helpers/combat_fixtures.gd")


## A test balance: no crits by default, so damage is exact.
static func balance() -> BalanceConfig:
	var b := BalanceConfig.new()
	b.id = &"test_balance"
	b.skill_point_max = 5
	b.skill_point_start = 3
	b.action_value_base = 10000.0
	b.defense_constant = 100.0
	b.base_crit_chance = 0.0
	b.base_crit_multiplier = 2.0
	b.minimum_damage = 1
	b.energy_on_hit_taken = 10
	return b


static func damage_skill(id: StringName, kind: SkillData.Kind, sp: int, gain: int, cost: int,
		rule: SkillData.TargetRule, multiplier: float) -> SkillData:
	var effect := DamageEffect.new()
	effect.multiplier = multiplier
	return _skill(id, kind, sp, gain, cost, rule, effect)


static func heal_skill(id: StringName, kind: SkillData.Kind, sp: int, gain: int, cost: int,
		rule: SkillData.TargetRule, scale_with: HealEffect.ScaleWith, multiplier: float) -> SkillData:
	var effect := HealEffect.new()
	effect.scale_with = scale_with
	effect.multiplier = multiplier
	return _skill(id, kind, sp, gain, cost, rule, effect)


static func _skill(id: StringName, kind: SkillData.Kind, sp: int, gain: int, cost: int,
		rule: SkillData.TargetRule, effect: EffectData) -> SkillData:
	var s := SkillData.new()
	s.id = id
	s.display_name = String(id)
	s.kind = kind
	s.skill_point_change = sp
	s.energy_gain = gain
	s.energy_cost = cost
	s.target_rule = rule
	s.effects = [effect] as Array[EffectData]
	return s


static func skin(id: StringName) -> SkinData:
	var s := SkinData.new()
	s.id = id
	s.display_name = String(id)
	return s


## A hero: basic (+1 SP, 20 energy, 1.0x single), skill (-1 SP, 30 energy,
## 1.0x all enemies), ultimate (100 energy, gives back 5, 2.0x all enemies).
static func hero(id: StringName, hp := 1000, atk := 200, def := 50, spd := 100, max_energy := 100) -> CharacterData:
	var c := CharacterData.new()
	c.id = id
	c.display_name = String(id)
	c.max_hp = hp
	c.attack = atk
	c.defense = def
	c.speed = spd
	c.max_energy = max_energy
	c.basic = damage_skill(StringName(id + "_basic"), SkillData.Kind.BASIC, 1, 20, 0,
			SkillData.TargetRule.SINGLE_ENEMY, 1.0)
	c.skill = damage_skill(StringName(id + "_skill"), SkillData.Kind.SKILL, -1, 30, 0,
			SkillData.TargetRule.ALL_ENEMIES, 1.0)
	c.ultimate = damage_skill(StringName(id + "_ult"), SkillData.Kind.ULTIMATE, 0, 5, 100,
			SkillData.TargetRule.ALL_ENEMIES, 2.0)
	c.default_skin = skin(StringName(id + "_skin"))
	c.skins = [c.default_skin] as Array[SkinData]
	return c


## A support hero whose skill heals one ally for 25% of the ally's max HP and
## whose ultimate heals all allies for 2x the caster's attack.
static func support(id: StringName, hp := 1000, atk := 100, def := 50, spd := 100) -> CharacterData:
	var c := hero(id, hp, atk, def, spd)
	c.skill = heal_skill(StringName(id + "_heal"), SkillData.Kind.SKILL, -1, 30, 0,
			SkillData.TargetRule.SINGLE_ALLY, HealEffect.ScaleWith.TARGET_MAX_HP, 0.25)
	c.ultimate = heal_skill(StringName(id + "_tide"), SkillData.Kind.ULTIMATE, 0, 5, 100,
			SkillData.TargetRule.ALL_ALLIES, HealEffect.ScaleWith.CASTER_ATTACK, 2.0)
	return c


## An enemy with one 1.0x single-target attack.
static func enemy(id: StringName, hp := 1000, atk := 100, def := 100, spd := 90) -> EnemyData:
	var e := EnemyData.new()
	e.id = id
	e.display_name = String(id)
	e.max_hp = hp
	e.attack = atk
	e.defense = def
	e.speed = spd
	e.skills = [damage_skill(StringName(id + "_hit"), SkillData.Kind.BASIC, 0, 0, 0,
			SkillData.TargetRule.SINGLE_ENEMY, 1.0)] as Array[SkillData]
	e.skin = skin(StringName(id + "_skin"))
	return e


## Plays one turn for whichever side is acting. The party uses a simple
## policy: ultimate if ready, else skill if affordable, else basic, on the
## first valid target. With nothing usable the turn is skipped.
static func play_turn(sim: BattleSim) -> Array[BattleEvent]:
	if not sim.is_player_turn():
		return sim.run_enemy_turn()
	var actor := sim.current_actor()
	for kind in [SkillData.Kind.ULTIMATE, SkillData.Kind.SKILL, SkillData.Kind.BASIC]:
		var s := actor.skill_of_kind(kind)
		if s != null and sim.can_use(s):
			return sim.perform(s, sim.valid_targets(s)[0])
	return sim.skip_turn()


## Plays until the battle ends or max_turns pass. Returns every event's describe() line.
static func auto_play(sim: BattleSim, max_turns := 500) -> PackedStringArray:
	var lines := PackedStringArray()
	for ev in sim.start():
		lines.append(ev.describe())
	var turns := 0
	while not sim.is_over() and turns < max_turns:
		for ev in play_turn(sim):
			lines.append(ev.describe())
		turns += 1
	return lines


static func events_of(events: Array[BattleEvent], type: BattleEvent.Type) -> Array[BattleEvent]:
	return events.filter(func(e: BattleEvent) -> bool: return e.type == type)
