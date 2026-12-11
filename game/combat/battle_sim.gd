class_name BattleSim
extends RefCounted
## The battle rules, with no nodes and no visuals. The battle scene drives it:
##
##   var sim := BattleSim.from_sandbox(sandbox, balance)
##   play(sim.start())                        # first TURN_STARTED
##   while not sim.is_over():
##       if sim.is_player_turn() and sim.usable_actions().is_empty():
##           play(sim.skip_turn())                # nothing usable: the turn passes
##       elif sim.is_player_turn():
##           # let the player pick from sim.usable_actions() and sim.valid_targets(skill)
##           play(sim.perform(skill, target))
##       else:
##           play(sim.run_enemy_turn())
##
## Every call returns the BattleEvents it caused, in order. All randomness goes
## through `rng`, seeded at the start, so the same seed and the same choices
## give the same battle.

enum Outcome { ONGOING, VICTORY, DEFEAT }

var balance: BalanceConfig
var rng := RandomNumberGenerator.new()
var party: Array[Combatant] = []
var enemies: Array[Combatant] = []
## The party's shared skill points.
var skill_points: int
var outcome: Outcome = Outcome.ONGOING
## How many turns have started, counting the first.
var turn_number: int = 1

var _current: Combatant


## party_data: CharacterData list. enemy_data: EnemyData list.
func _init(party_data: Array, enemy_data: Array, balance_config: BalanceConfig, rng_seed: int) -> void:
	balance = balance_config
	rng.seed = rng_seed
	for i in party_data.size():
		party.append(Combatant.from_character(party_data[i] as CharacterData, i))
	for i in enemy_data.size():
		enemies.append(Combatant.from_enemy(enemy_data[i] as EnemyData, i))
	skill_points = clampi(balance.skill_point_start, 0, balance.skill_point_max)
	for unit in all_units():
		unit.action_value = _base_action_value(unit)
	_current = _advance_time()


static func from_sandbox(sandbox: SandboxConfig, balance_config: BalanceConfig) -> BattleSim:
	return BattleSim.new(sandbox.party, sandbox.encounter.enemies, balance_config, sandbox.rng_seed)


# --- Reading the state -------------------------------------------------------

## Party first, then enemies, each in slot order. Includes defeated units.
func all_units() -> Array[Combatant]:
	var result: Array[Combatant] = party.duplicate()
	result.append_array(enemies)
	return result


func living(units: Array[Combatant]) -> Array[Combatant]:
	return units.filter(func(u: Combatant) -> bool: return u.is_alive())


func allies_of(unit: Combatant) -> Array[Combatant]:
	return party if unit.is_party() else enemies


func opponents_of(unit: Combatant) -> Array[Combatant]:
	return enemies if unit.is_party() else party


## The unit whose turn it is, or null once the battle is over.
func current_actor() -> Combatant:
	return _current if outcome == Outcome.ONGOING else null


func is_player_turn() -> bool:
	return current_actor() != null and _current.is_party()


func is_over() -> bool:
	return outcome != Outcome.ONGOING


## The next `count` turns, starting with the current one, if nobody's speed
## changes. For the turn-order strip. Defeated units are left out.
func preview_turns(count: int) -> Array[Combatant]:
	var result: Array[Combatant] = []
	if is_over():
		return result
	var values := {}
	for unit in living(all_units()):
		values[unit] = unit.action_value
	var actor := _current
	for i in count:
		result.append(actor)
		values[actor] = _base_action_value(actor)
		actor = _lowest(values)
	return result


# --- Choosing an action ------------------------------------------------------

## All of the current actor's skills, usable or not (for drawing buttons).
func available_actions() -> Array[SkillData]:
	var actor := current_actor()
	if actor == null:
		return [] as Array[SkillData]
	return actor.skills.duplicate()


## The current actor's skills that can be used right now.
func usable_actions() -> Array[SkillData]:
	return available_actions().filter(can_use)


## True when the current actor has this skill, can pay for it (skill points,
## energy) and it has at least one valid target.
func can_use(skill: SkillData) -> bool:
	var actor := current_actor()
	if actor == null or skill == null or not actor.skills.has(skill):
		return false
	if actor.is_party() and skill_points + skill.skill_point_change < 0:
		return false
	if actor.energy < skill.energy_cost:
		return false
	return not valid_targets(skill).is_empty()


## Who the current actor may aim this skill at. For ALL_* and SELF skills it is
## everyone the skill will hit; any of them (or null) can be passed to perform().
func valid_targets(skill: SkillData) -> Array[Combatant]:
	var actor := current_actor()
	if actor == null or skill == null:
		return [] as Array[Combatant]
	match skill.target_rule:
		SkillData.TargetRule.SELF:
			return [actor] as Array[Combatant]
		SkillData.TargetRule.SINGLE_ALLY, SkillData.TargetRule.ALL_ALLIES:
			return living(allies_of(actor))
		_:
			return living(opponents_of(actor))


# --- Acting ------------------------------------------------------------------

## The first TURN_STARTED event. Call once when the battle scene opens.
func start() -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if not is_over():
		events.append(_turn_started_event())
	return events


## The current actor uses `skill` on `target`. Returns the events, ending with
## the next TURN_STARTED or BATTLE_ENDED. Returns an empty list and changes
## nothing if the action is not allowed (check can_use() and valid_targets()).
func perform(skill: SkillData, target: Combatant = null) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if not can_use(skill):
		return events
	var targets := valid_targets(skill)
	if skill.needs_target_choice():
		if not targets.has(target):
			return events
		targets = [target] as Array[Combatant]

	var actor := _current
	var used := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	used.source = actor
	used.skill = skill
	used.targets = targets
	events.append(used)

	var ctx := EffectContext.new(actor, skill, balance, rng, events)
	if actor.is_party():
		_change_skill_points(skill.skill_point_change, events)
	ctx.change_energy(actor, skill.energy_gain - skill.energy_cost)
	for effect in skill.effects:
		for t in targets:
			if t.is_alive() and effect != null:
				effect.apply(ctx, t)

	_finish_turn(events)
	return events


## On an enemy's turn: picks a random usable skill and a random valid target
## (through the seeded rng) and performs it. With no usable skill the turn is
## skipped (TURN_SKIPPED). Returns [] on a player turn.
func run_enemy_turn() -> Array[BattleEvent]:
	var actor := current_actor()
	if actor == null or actor.is_party():
		return [] as Array[BattleEvent]
	var options := usable_actions()
	if options.is_empty():
		return _skip(actor)
	var skill: SkillData = options[rng.randi_range(0, options.size() - 1)]
	var targets := valid_targets(skill)
	return perform(skill, targets[rng.randi_range(0, targets.size() - 1)])


## On a hero's turn when none of its actions can be used: skips the turn so
## the battle never gets stuck. Returns TURN_SKIPPED and the next turn's
## events. Returns [] and changes nothing if the hero has a usable action.
func skip_turn() -> Array[BattleEvent]:
	var actor := current_actor()
	if actor == null or not actor.is_party() or not usable_actions().is_empty():
		return [] as Array[BattleEvent]
	return _skip(actor)


# --- Internals ---------------------------------------------------------------

func _skip(actor: Combatant) -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	var skipped := BattleEvent.new(BattleEvent.Type.TURN_SKIPPED)
	skipped.source = actor
	events.append(skipped)
	_finish_turn(events)
	return events


func _change_skill_points(delta: int, events: Array[BattleEvent]) -> void:
	var before := skill_points
	skill_points = clampi(skill_points + delta, 0, balance.skill_point_max)
	if skill_points == before:
		return
	var ev := BattleEvent.new(BattleEvent.Type.SKILL_POINTS_CHANGED)
	ev.amount = skill_points - before
	ev.value = skill_points
	events.append(ev)


func _finish_turn(events: Array[BattleEvent]) -> void:
	if living(enemies).is_empty():
		outcome = Outcome.VICTORY
	elif living(party).is_empty():
		outcome = Outcome.DEFEAT
	if is_over():
		var ended := BattleEvent.new(BattleEvent.Type.BATTLE_ENDED)
		ended.outcome = outcome
		events.append(ended)
		return
	_current.action_value = _base_action_value(_current)
	_current = _advance_time()
	turn_number += 1
	events.append(_turn_started_event())


func _turn_started_event() -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.TURN_STARTED)
	ev.source = _current
	return ev


func _base_action_value(unit: Combatant) -> float:
	return balance.action_value_base / float(unit.speed)


## Action values closer than this count as equal. They are floats (for
## example 10000 / 105) and pick up rounding errors as time is subtracted, so
## an exact comparison would let rounding, not the tie rule, pick who acts.
## Not a gameplay number: it only absorbs float error.
const TIE_EPSILON := 1e-6  # tune-ok


## Moves time forward until the living unit with the lowest action value
## reaches 0, and returns it.
func _advance_time() -> Combatant:
	var values := {}
	for unit in living(all_units()):
		values[unit] = unit.action_value
	var next := _lowest(values)
	for unit: Combatant in values:
		unit.action_value = values[unit]
	return next


## Shared by the real turn order and the preview so they always agree: finds
## the lowest action value (ties, within TIE_EPSILON, go to the earlier unit in
## all_units order: party first, then slot order, which is the insertion order
## of `values`) and subtracts it from everyone.
func _lowest(values: Dictionary) -> Combatant:
	var best: Combatant = null
	for unit: Combatant in values:
		if best == null or values[unit] < values[best] - TIE_EPSILON:
			best = unit
	if best == null:
		return null
	var elapsed: float = values[best]
	for unit: Combatant in values:
		values[unit] -= elapsed
	return best
