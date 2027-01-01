extends SceneTree
## Headless check of the boss rules: phases in order, telegraph, break, fired attack, taunt,
## swap-out skip and retarget. Run: tools/godot.sh headless --script res://tools/check_boss.gd
## (tools/verify.sh does it). The numbers here are test setup (huge HP, tiny attacks), not gameplay.

var registry := ContentRegistry.new()
var problems := PackedStringArray()


func _init() -> void:
	registry.load_all()
	_check_phases_in_order()
	_check_double_threshold()
	_check_fired_hits_marked()
	_check_break()
	_check_follow_up()
	_check_taunt_wins()
	_check_swap_out_skips()
	_check_marked_defeated_retargets()
	for p in problems:
		printerr(p)
	print("check_boss: %s" % ("OK" if problems.is_empty() else "FAILED"))
	quit(1 if not problems.is_empty() else 0)


func _expect(ok: bool, text: String) -> void:
	if not ok:
		problems.append(text)


func _hero(id: StringName, attack: int, hp := 1000000, speed := 100) -> CharacterData:
	var c := registry.character(id).duplicate() as CharacterData
	c.attack = attack
	c.max_hp = hp
	c.speed = speed
	return c


## A copy of the enemy with no class or combat type: these checks are about boss rules, not matchups.
func _plain(id: StringName) -> EnemyData:
	var e := registry.enemy(id).duplicate() as EnemyData
	e.combat_class = &""
	e.combat_type = &""
	return e


## A boss with one telegraphed move and nothing else. `share` = break threshold.
func _boss(share: float) -> EnemyData:
	var e := _plain(&"time_eater")
	var stop := registry.move(&"time_eater_stop")
	var entry := EnemyMoveEntry.new()
	entry.move = stop
	entry.weight = 1.0
	entry.telegraphed = true
	entry.break_threshold = share
	entry.delay_turns = 1
	e.moves = [entry] as Array[EnemyMoveEntry]
	e.phases = [] as Array[BossPhase]
	e.max_hp = 10000000
	e.speed = 10
	return e


func _sim(hero_attack: int, share: float, with_back := false, seed_value := 5) -> BattleSim:
	var party: Array = [_hero(&"saber", hero_attack), _hero(&"welt", hero_attack)]
	var back: Array = [_hero(&"archer", hero_attack)] if with_back else []
	return BattleSim.new(party, [_boss(share)], registry.balance(), seed_value, back)


## Plays until `stop` returns true for the events of one step (max steps guard). Heroes use their
## first usable move on the boss, unless `on_hero_turn` handles the turn (returns true).
func _play_until(sim: BattleSim, stop: Callable, on_hero_turn := Callable()) -> Array[BattleEvent]:
	var all: Array[BattleEvent] = []
	for i in 400:
		if sim.is_over():
			break
		var events: Array[BattleEvent] = []
		if sim.is_player_turn():
			if on_hero_turn.is_valid() and on_hero_turn.call(sim, events):
				pass
			else:
				var usable := sim.usable_actions()
				if usable.is_empty():
					events = sim.skip_turn()
				else:
					events = sim.perform(usable[0], sim.valid_targets(usable[0])[0])
		else:
			events = sim.run_enemy_turn()
		all.append_array(events)
		if stop.call(events):
			break
	return all


func _first(events: Array[BattleEvent], type: BattleEvent.Type) -> BattleEvent:
	for ev in events:
		if ev.type == type:
			return ev
	return null


func _has(events: Array[BattleEvent], type: BattleEvent.Type) -> bool:
	return _first(events, type) != null



## The Time Eater whose first new phase also calls in two enemies: no shipped boss summons any today.
func _summoner() -> EnemyData:
	var e := _plain(&"time_eater")
	var caller := e.phases[0].duplicate() as BossPhase
	caller.summons = [registry.enemy(&"aml_minion02")] as Array[EnemyData]
	caller.summon_count = 2
	e.phases = [caller, e.phases[1]] as Array[BossPhase]
	return e


## A boss with its real phases, a bot squad: phases fire in order, once each, with summons; a telegraph shows up.
func _check_phases_in_order() -> void:
	var boss_data := _summoner()
	var party: Array = [_hero(&"saber", 300), _hero(&"welt", 300), _hero(&"mydei", 300)]
	var telegraphs := 0
	var phases := []
	var entered := 0
	for seed_value in 6:
		var sim := BattleSim.new(party, [boss_data], registry.balance(), seed_value)
		var events := _play_until(sim, func(_e: Array[BattleEvent]) -> bool: return false)
		_expect(sim.outcome == BattleSim.Outcome.VICTORY, "boss fight (seed %d) did not end in victory" % seed_value)
		var seen := []
		for ev in events:
			match ev.type:
				BattleEvent.Type.BOSS_PHASE_STARTED:
					seen.append(ev.amount)
				BattleEvent.Type.BOSS_TELEGRAPH:
					telegraphs += 1
				BattleEvent.Type.ENEMY_ENTERED:
					entered += 1
		_expect(seen == [0, 1], "phases fired as %s, wanted [0, 1] (seed %d)" % [seen, seed_value])
		phases = seen
	_expect(telegraphs > 0, "no telegraph in 6 full boss fights")
	_expect(entered > 0, "the phase 2 summon never entered")
	# Same seed, same fight.
	var a := _describe(BattleSim.new(party, [boss_data], registry.balance(), 3))
	var b := _describe(BattleSim.new(party, [boss_data], registry.balance(), 3))
	_expect(a == b, "the boss fight is not deterministic")
	_expect(not phases.is_empty(), "no phases seen")


func _describe(sim: BattleSim) -> String:
	var lines := PackedStringArray()
	for ev in _play_until(sim, func(_e: Array[BattleEvent]) -> bool: return false):
		lines.append(ev.describe())
	return "\n".join(lines)


## One big drop skips past both thresholds: both phases start, in order, after the same action.
func _check_double_threshold() -> void:
	var boss_data := registry.enemy(&"time_eater")
	var sim := BattleSim.new([_hero(&"saber", 1), _hero(&"welt", 1)], [boss_data], registry.balance(), 2)
	var boss := sim.enemies[0]
	boss.hp = boss.max_hp * 30 / 100
	var attack_before := boss.attack
	var events := _play_until(sim, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_PHASE_STARTED))
	var seen := []
	for ev in events:
		if ev.type == BattleEvent.Type.BOSS_PHASE_STARTED:
			seen.append(ev.amount)
	_expect(seen == [0, 1], "a drop past two thresholds gave phases %s" % [seen])
	_expect(boss.attack > attack_before, "phase 3 did not raise the boss attack")
	_expect(boss.shield_pool() > 0, "phase 3 did not give the boss a shield")


## Runs until the boss telegraphs. Returns the telegraph event.
func _until_telegraph(sim: BattleSim, on_hero_turn := Callable()) -> BattleEvent:
	var events := _play_until(sim, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_TELEGRAPH), on_hero_turn)
	return _first(events, BattleEvent.Type.BOSS_TELEGRAPH)


## Runs until the boss's next turn resolves (the step that follows a telegraph) and returns its events.

func _boss_acts(events: Array[BattleEvent], boss: Combatant) -> BattleEvent:
	for ev in events:
		if ev.type == BattleEvent.Type.ACTION_USED and ev.source == boss:
			return ev
	return null


## Plays on until the boss itself acts (fires, or skips its turn). Returns every event since.
func _until_boss_acts(sim: BattleSim, on_hero_turn := Callable()) -> Array[BattleEvent]:
	var boss := sim.enemies[0]
	var all: Array[BattleEvent] = []
	for i in 400:
		if sim.is_over():
			break
		var was_boss_turn := sim.current_actor() == boss
		var step := _play_until(sim, func(_e: Array[BattleEvent]) -> bool: return true, on_hero_turn)
		all.append_array(step)
		if was_boss_turn:
			break
	return all


func _check_fired_hits_marked() -> void:
	var sim := _sim(1, 0.5)
	var boss := sim.enemies[0]
	var tele := _until_telegraph(sim)
	_expect(tele != null and tele.target != null and sim.party.has(tele.target), "no telegraph at a front-row hero")
	if tele == null:
		return
	var events := _until_boss_acts(sim)
	var used := _boss_acts(events, boss)
	_expect(used != null and used.move.id == &"time_eater_stop", "the telegraphed attack did not fire")
	var hit := false
	for ev in events:
		if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source == boss and ev.target == tele.target:
			hit = true
		if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source == boss and ev.target != tele.target:
			hit = false
			break
	_expect(hit, "the fired attack did not hit the marked hero")


func _check_break() -> void:
	var sim := _sim(100000, 0.0005)
	var boss := sim.enemies[0]
	var tele := _until_telegraph(sim)
	_expect(tele != null, "break check: no telegraph")
	if tele == null:
		return
	var events := _until_boss_acts(sim)
	_expect(_has(events, BattleEvent.Type.BOSS_BREAK), "damage over the threshold did not break the charge")
	_expect(_boss_acts(events, boss) == null, "a broken boss still attacked")
	var skipped := false
	for ev in events:
		if ev.type == BattleEvent.Type.TURN_SKIPPED and ev.source == boss:
			skipped = true
	_expect(skipped, "a broken boss did not lose its turn")


func _check_taunt_wins() -> void:
	var sim := _sim(1, 0.5)
	var boss := sim.enemies[0]
	var tele := _until_telegraph(sim)
	if tele == null:
		problems.append("taunt check: no telegraph")
		return
	var other: Combatant = sim.party[0] if sim.party[0] != tele.target else sim.party[1]
	var taunt := registry.find(&"TauntEffect", &"placeholder_taunt") as StatusEffect
	var status := ActiveStatus.new(taunt, other, 0)
	status.turns_left = 99  # tune-ok
	other.statuses.append(status)
	var events := _until_boss_acts(sim)
	var on_taunter := false
	for ev in events:
		if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source == boss and ev.target == other:
			on_taunter = true
		if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source == boss and ev.target == tele.target:
			on_taunter = false
			break
	_expect(on_taunter, "the fired attack ignored the taunt")


func _check_swap_out_skips() -> void:
	var sim := _sim(1, 0.5, true)
	var boss := sim.enemies[0]
	var tele := _until_telegraph(sim)
	if tele == null:
		problems.append("swap check: no telegraph")
		return
	var marked: Combatant = tele.target
	var swap_out := func(s: BattleSim, events: Array[BattleEvent]) -> bool:
		if s.current_actor() == marked and s.can_swap():
			s.queue_swap(s.replacement_choices()[0])
			events.append_array(s.resolve_all())
			return true
		return false
	var events := _until_boss_acts(sim, swap_out)
	_expect(not sim.party.has(marked), "the marked hero was not swapped out")
	_expect(_boss_acts(events, boss) == null, "the boss attacked a hero that was swapped out")
	var skipped := false
	for ev in events:
		if ev.type == BattleEvent.Type.TURN_SKIPPED and ev.source == boss:
			skipped = true
	_expect(skipped, "the boss did not skip its turn when the marked hero was gone")
	_expect(not boss.is_charging(), "the boss is still charging after its turn")


func _check_marked_defeated_retargets() -> void:
	var sim := _sim(1, 0.5)
	var tele := _until_telegraph(sim)
	if tele == null:
		problems.append("retarget check: no telegraph")
		return
	var marked: Combatant = tele.target
	marked.hp = 0
	var events := _play_until(sim, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_TELEGRAPH))
	var again := _first(events, BattleEvent.Type.BOSS_TELEGRAPH)
	_expect(again != null and again.target != marked and again.target.is_alive(), "no new mark after the marked hero fell")


## A sim whose balance has the follow-up numbers set (the test copy; the real values live in balance.tres).
func _follow_sim(per_break: int, front_attack := 100000, back_attack := 0, seed_value := 5) -> BattleSim:
	var bal := registry.balance().duplicate() as BalanceConfig
	bal.follow_up_turns_per_break = per_break
	bal.follow_up_chain_limit = 1
	var party: Array = [_hero(&"welt", front_attack), _hero(&"mydei", front_attack)]
	var back: Array = [_hero(&"saber", back_attack)] if back_attack > 0 else []
	return BattleSim.new(party, [_boss(0.0005)], bal, seed_value, back)


func _turn_order(events: Array[BattleEvent]) -> Array:
	var order := []
	for ev in events:
		if ev.type == BattleEvent.Type.TURN_STARTED:
			order.append(ev.source.key)
	return order


## Follow-up turn on a break (docs/adr/0006): once, timeline unchanged, none from a back-row hero, 0 = off, deterministic.
func _check_follow_up() -> void:
	var on := _follow_sim(1)
	var off := _follow_sim(0)
	var on_events := _play_until(on, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_BREAK))
	var off_events := _play_until(off, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_BREAK))
	_expect(_has(off_events, BattleEvent.Type.BOSS_BREAK), "follow-up check: no break happened")
	_expect(not _has(off_events, BattleEvent.Type.FOLLOW_UP_TURN), "a follow-up turn happened with the data at 0")
	var follow := _first(on_events, BattleEvent.Type.FOLLOW_UP_TURN)
	_expect(follow != null, "a break gave no follow-up turn")
	if follow == null:
		return
	var breaker: Combatant = follow.source
	_expect(breaker.is_party(), "the follow-up went to a non-hero")
	var last := on_events[on_events.size() - 1]
	_expect(last.type == BattleEvent.Type.TURN_STARTED and last.source == breaker, "the follow-up did not start the breaker's turn")
	# The breaker takes the extra turn; afterwards the timeline is exactly what it is without the feature.
	var more_on: Array[BattleEvent] = []
	var more_off: Array[BattleEvent] = []
	for i in 12:
		for pair in [[on, more_on], [off, more_off]]:
			var sim: BattleSim = pair[0]
			if sim.is_over():
				continue
			if sim.is_player_turn():
				var usable := sim.usable_actions()
				pair[1].append_array(sim.skip_turn() if usable.is_empty() else sim.perform(usable[0], sim.valid_targets(usable[0])[0]))
			else:
				pair[1].append_array(sim.run_enemy_turn())
	var extra_turns := 0
	for ev in more_on:
		if ev.type == BattleEvent.Type.FOLLOW_UP_TURN:
			extra_turns += 1
	_expect(extra_turns == 0, "a second follow-up turn came from the follow-up (chain limit 1)")
	var order_on := _turn_order(more_on)
	var order_off := _turn_order(more_off)
	# The first turn of `more_on` is the one after the follow-up; `more_off` starts one regular turn earlier.
	var skip := 1 if not order_on.is_empty() else 0
	_expect(order_on.size() > 4 and order_off.size() > 4, "follow-up check: too few turns played")
	if order_on.size() > 4 and order_off.size() > 4:
		_expect(order_on.slice(skip, skip + 4) == order_off.slice(0, 4), "the timeline changed after the follow-up turn: %s vs %s" % [order_on, order_off])
	# Break by a back-row hero: nobody gets the extra turn.
	var from_behind := _follow_sim(1, 1, 100000)
	var behind_events := _play_until(from_behind, func(e: Array[BattleEvent]) -> bool: return _has(e, BattleEvent.Type.BOSS_BREAK))
	var broke := _first(behind_events, BattleEvent.Type.BOSS_BREAK)
	_expect(broke != null, "follow-up check: the back-row hero never broke the charge")
	if broke != null:
		_expect(not _has(behind_events, BattleEvent.Type.FOLLOW_UP_TURN), "a back-row break gave a follow-up turn")
	# Same seed, same fight.
	var a := _describe(_follow_sim(1, 100000, 0, 9))
	var b := _describe(_follow_sim(1, 100000, 0, 9))
	_expect(a == b, "the follow-up fight is not deterministic")
