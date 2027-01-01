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
	b.lowest_speed_share = 0.1
	b.lowest_damage_share = 0.1
	b.enemy_field_size = 5
	b.action_queue_max = 20
	b.energy_on_hit_taken = 10
	b.break_delay = 0.25
	b.class_table = flat_class_table()
	return b


## A complete class table with every multiplier 1.0.
static func flat_class_table() -> ClassTable:
	var table := ClassTable.new()
	table.id = &"test_class_table"
	table.columns = Attributes.CLASSES.duplicate()
	for name in Attributes.CLASSES:
		var row := PackedFloat32Array()
		row.resize(Attributes.CLASSES.size())
		row.fill(1.0)
		table.rows[name] = row
	return table


static func damage_move(id: StringName, kind: MoveData.Kind, sp: int, gain: int, cost: int,
		all_enemies: bool, multiplier: float, hits := 1) -> MoveData:
	var effect := DamageEffect.new()
	effect.multiplier = multiplier
	effect.hits = hits
	if all_enemies:
		effect.target = EffectData.Target.ALL_ENEMIES
	return _move(id, kind, sp, gain, cost, MoveData.Pick.NONE if all_enemies else MoveData.Pick.OPPONENT, [effect])


static func heal_move(id: StringName, kind: MoveData.Kind, sp: int, gain: int, cost: int,
		all_allies: bool, scale_with: HealEffect.ScaleWith, multiplier: float) -> MoveData:
	var effect := HealEffect.new()
	effect.scale_with = scale_with
	effect.multiplier = multiplier
	effect.timing = EffectData.Timing.ONCE
	if all_allies:
		effect.target = EffectData.Target.ALL_ALLIES
	return _move(id, kind, sp, gain, cost, MoveData.Pick.NONE if all_allies else MoveData.Pick.ALLY, [effect])


static func _move(id: StringName, kind: MoveData.Kind, sp: int, gain: int, cost: int,
		pick: MoveData.Pick, effects: Array) -> MoveData:
	var s := MoveData.new()
	s.id = id
	s.display_name = String(id)
	s.kind = kind
	s.skill_point_change = sp
	s.energy_gain = gain
	s.energy_cost = cost
	s.pick = pick
	s.effects.assign(effects)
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
	c.basic = damage_move(StringName(id + "_basic"), MoveData.Kind.BASIC, 1, 20, 0, false, 1.0)
	c.light = damage_move(StringName(id + "_light"), MoveData.Kind.LIGHT, -1, 30, 0, true, 1.0)
	c.heavy = damage_move(StringName(id + "_heavy"), MoveData.Kind.HEAVY, -1, 30, 0, false, 1.0)
	c.ultimate = damage_move(StringName(id + "_ult"), MoveData.Kind.ULTIMATE, 0, 5, 100, true, 2.0)
	c.default_skin = skin(StringName(id + "_skin"))
	c.skins = [c.default_skin] as Array[SkinData]
	return c


## A support hero whose skill heals one ally for 25% of the ally's max HP and
## whose ultimate heals all allies for 2x the caster's attack.
static func support(id: StringName, hp := 1000, atk := 100, def := 50, spd := 100) -> CharacterData:
	var c := hero(id, hp, atk, def, spd)
	c.heavy = heal_move(StringName(id + "_heal"), MoveData.Kind.HEAVY, -1, 30, 0,
			false, HealEffect.ScaleWith.TARGET_MAX_HP, 0.25)
	c.ultimate = heal_move(StringName(id + "_tide"), MoveData.Kind.ULTIMATE, 0, 5, 100,
			true, HealEffect.ScaleWith.CASTER_ATTACK, 2.0)
	return c


static func trigger(event: KitTrigger.Event, by := KitTrigger.By.SELF, points := 1) -> KitTrigger:
	var t := KitTrigger.new()
	t.event = event
	t.by = by
	t.points = points
	return t


## Gives `hero` a follow-up attack: 1.0x on one enemy, no energy.
static func with_follow_up(hero_data: CharacterData, triggers: Array, needed: int, start := 0, hits := 1) -> CharacterData:
	var follow_up := FollowUpAttack.new()
	follow_up.id = StringName("%s_follow_up_%d" % [hero_data.id, hero_data.follow_ups.size()])
	follow_up.display_name = String(follow_up.id)
	follow_up.triggers.assign(triggers)
	follow_up.points_needed = needed
	follow_up.points_start = start
	follow_up.move = damage_move(follow_up.id, MoveData.Kind.FOLLOW_UP, 0, 0, 0, false, 1.0, hits)
	hero_data.follow_ups.append(follow_up)
	return hero_data


## Gives `hero` a counter of its own.
static func with_counter(hero_data: CharacterData, triggers: Array, start := 0) -> CharacterData:
	var counter := HeroCounter.new()
	counter.id = StringName(hero_data.id + "_counter")
	counter.display_name = String(counter.id)
	counter.triggers.assign(triggers)
	counter.points_start = start
	hero_data.counter = counter
	return hero_data


## An enemy with one 1.0x single-target attack.
static func enemy(id: StringName, hp := 1000, atk := 100, def := 100, spd := 90) -> EnemyData:
	var e := EnemyData.new()
	e.id = id
	e.display_name = String(id)
	e.max_hp = hp
	e.attack = atk
	e.defense = def
	e.speed = spd
	var entry := EnemyMoveEntry.new()
	entry.move = damage_move(StringName(id + "_hit"), MoveData.Kind.BASIC, 0, 0, 0, false, 1.0)
	entry.weight = 1.0
	e.moves = [entry] as Array[EnemyMoveEntry]
	e.skin = skin(StringName(id + "_skin"))
	return e


## Plays one turn for whichever side is acting. The party uses a simple
## policy: ultimate if ready, else heavy/light if affordable, else basic, on the
## first valid target. With nothing usable the turn is skipped.
static func play_turn(sim: BattleSim) -> Array[BattleEvent]:
	if not sim.is_player_turn():
		return sim.run_enemy_turn()
	var actor := sim.current_actor()
	var ult := sim.ultimate_of(actor)
	if ult != null and sim.queue_ultimate(actor, sim.valid_targets_for(actor, ult)[0] if ult.needs_target_choice() else null):
		var fired := sim.resolve_all()
		if not sim.is_over():
			fired.append_array(play_turn(sim))
		return fired
	for kind in [MoveData.Kind.LIGHT, MoveData.Kind.BASIC]:
		var s := actor.move_of_kind(kind)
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
