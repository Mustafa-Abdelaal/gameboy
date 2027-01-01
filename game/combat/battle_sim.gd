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
##           # let the player pick from sim.usable_actions() and sim.valid_targets(move)
##           play(sim.perform(move, target))
##       else:
##           play(sim.run_enemy_turn())
##
## Everything that happens goes through one action queue (docs/adr/0005):
## queue_move / queue_enemy_turn / queue_ultimate add to it, resolve_next()
## resolves the front action and returns its events. perform(), run_enemy_turn()
## and skip_turn() are wrappers: queue, then resolve everything queued.
## An ultimate can be queued at any time (queue_ultimate) and does not use up a turn.
##
## Back row (docs/adr/0003 and 0007): `party` is the FRONT row, `back_row`
## the back row. Enemies only ever see the front row. The computer plays the back-row heroes: they
## take turns on the same timeline with light and heavy in turn (the scene calls run_enemy_turn(),
## which also runs back-row turns, or run_auto_turn()), and use their ultimate by themselves right after
## the action that filled their energy. Nothing they do spends or earns skill points.
## On a front-row hero's turn the player may queue_swap(back_hero). When a front
## hero falls and a back hero lives, needs_replacement() is true and the battle
## waits until the player calls queue_replacement(back_hero); the REPLACEMENT_NEEDED
## event also announces it.
##
## Support zone (docs/adr/0004, ticket 12): `support` holds the supporters. They take no
## turns, are never targeted and never count for defeat. A permanent support skill (SupportBuff
## effects) buffs every front-row and back-row hero from the start; a charging skill fills
## `Combatant.charge` from what the front row and back row do and fires by itself right after
## the move that filled the bar (SUPPORT_CHARGED, SUPPORT_FIRED, then a normal ACTION_USED).
##
## Follow-up attacks (docs/adr/0007): extra attacks a front-row hero makes by itself. Its triggers fill
## `Combatant.follow_up_points`, and a full one fires straight after the action that filled it, before the next
## turn (FOLLOW_UP_ATTACK). There is no limit on how many fire, but one can never set itself off again.
##
## A hero's own counter (CharacterData.counter): points only that hero holds (`Combatant.counter_points`). Its triggers
## fill it after every whole move, in the front row and the back row, and a move that costs points takes them before its
## effects (COUNTER_CHANGED). No upper limit; kept between waves, back to its start value when the hero is defeated.
##
## Every call returns the BattleEvents it caused, in order. All randomness goes
## through `rng`, seeded at the start, so the same seed and the same choices
## give the same battle.

## The file with the hit-tier band limits (animation only).
const HIT_BANDS_PATH := "res://content/animation_map/hit_tiers.tres"

enum Outcome { ONGOING, VICTORY, DEFEAT }

var balance: BalanceConfig
var rng := RandomNumberGenerator.new()
var party: Array[Combatant] = []
## The back row, in slot order. Never targeted or hit. Defeated heroes stay in the list.
var back_row: Array[Combatant] = []
## The support zone, in slot order. Fixed for the whole fight. Never in all_units().
var support: Array[Combatant] = []
## Enemies on the field, in slot order. Defeated ones stay in the list; a
## queued enemy that steps in is added at the end with the defeated one's slot.
var enemies: Array[Combatant] = []
## Enemies waiting to step onto the field when one is defeated.
var enemy_queue: Array[Combatant] = []
## Actions waiting to be resolved, front first.
var action_queue: Array[QueuedAction] = []
## The party's shared skill points.
var skill_points: int
var outcome: Outcome = Outcome.ONGOING
## How many turns have started, counting the first.
var turn_number: int = 1

var _current: Combatant
## The enemy the squad attacked most recently (moves that aim by themselves go for it).
var _last_attacked: Combatant
## A turn that ended while the battle waits for a replacement choice.
var _end_deferred := false
var _deferred_multiplier := 1.0
## Defeated enemies whose place has already been refilled.
var _refilled := {}
## Called with every enemy a boss phase summons (the run uses it to scale their stats). Optional.
var summon_scaler := Callable()
## Band limits for hit tiers on damage events (animation only). Tests may replace it.
var hit_bands: HitTierBands = load(HIT_BANDS_PATH) as HitTierBands
## Nesting of _execute_move (a support skill fires inside another move).
var _move_depth := 0
## The hero whose own turn move is resolving right now (only that hero's break earns a follow-up turn).
var _turn_mover: Combatant
## Follow-up turns still owed to the hero that just broke a charge (docs/adr/0006).
var _follow_ups_left := 0
## How many follow-up turns in a row have started (reset when a normal turn starts).
var _follow_chain := 0
## True while the current turn is a follow-up turn.
var _in_follow_up := false
## The follow-up ATTACKS (nothing to do with the three above) running right now, each set off by the one before it.
## They neither collect points nor fire again until they are off the list.
var _follow_up_chain: Array[String] = []


## party_data: CharacterData list. enemy_data: EnemyData list.
func _init(party_data: Array, enemy_data: Array, balance_config: BalanceConfig, rng_seed: int, back_data: Array = [], support_data: Array = []) -> void:
	balance = balance_config
	rng.seed = rng_seed
	for i in party_data.size():
		party.append(Combatant.from_character(party_data[i] as CharacterData, i))
	for i in back_data.size():
		back_row.append(Combatant.from_character(back_data[i] as CharacterData, i, true))
	for i in support_data.size():
		support.append(Combatant.from_supporter(support_data[i] as CharacterData, i))
	for i in enemy_data.size():
		if i < balance.enemy_field_size:
			enemies.append(Combatant.from_enemy(enemy_data[i] as EnemyData, i, i))
		else:
			enemy_queue.append(Combatant.from_enemy(enemy_data[i] as EnemyData, -1, i))
	_set_floors(all_units() + support + enemy_queue)
	skill_points = clampi(balance.skill_point_start, 0, balance.skill_point_max)
	_apply_support_buffs()
	for unit in all_units():
		unit.action_value = _base_action_value(unit)
	_current = _advance_time()


static func from_sandbox(sandbox: SandboxConfig, balance_config: BalanceConfig) -> BattleSim:
	var sim := BattleSim.new(sandbox.party, sandbox.encounter.enemies_of_wave(0), balance_config, sandbox.rng_seed, sandbox.back_row, sandbox.support)
	sim.start_heroes_with_energy(sandbox.encounter.start_energy_share)
	return sim


## Gives every front-row and back-row hero `share` of their max energy (0 = nothing, 1 = full). Call it before start().
func start_heroes_with_energy(share: float) -> void:
	if share <= 0.0:
		return
	for unit in party + back_row:
		unit.fill_energy(share)


## Endless runs: puts existing heroes (with their HP, energy and upgrades) into a
## freshly built wave. Skill points are already at the start value; turn order restarts.
## `keep_statuses` (a fight of several waves): the heroes keep the statuses they carry, which then
## count down from the new wave's first turn; otherwise every status is cleared.
func adopt_party(units: Array[Combatant], back_units: Array[Combatant] = [], support_units: Array[Combatant] = [], keep_statuses := false) -> void:
	party = units
	back_row = back_units
	support = support_units
	for u in party:
		u.in_back_row = false
	for u in back_row:
		u.in_back_row = true
	_set_floors(party + back_row + support)
	if keep_statuses:
		for unit in party + back_row + support:
			for status in unit.statuses:
				status.applied_turn = 0
				status.ticked_turn = -1
	else:
		clear_all_statuses()
	for unit in all_units():
		if not keep_statuses or not unit.statuses.any(func(s: ActiveStatus) -> bool: return s.permanent):
			_apply_innate_statuses(unit)
	_apply_support_buffs()
	for unit in all_units():
		unit.action_value = _base_action_value(unit)
	_current = _advance_time()


## Every fighter that joins the battle carries the floors of the balance file.
func _set_floors(units: Array) -> void:
	for unit: Combatant in units:
		unit.lowest_speed_share = balance.lowest_speed_share
		unit.lowest_damage_share = balance.lowest_damage_share


## Puts the unit's weapon effects on it as permanent statuses (they last the whole fight).
func _apply_innate_statuses(unit: Combatant) -> void:
	for effect in unit.innate_statuses:
		var active := ActiveStatus.new(effect, unit, turn_number)
		active.permanent = true
		active.amount = effect.innate_amount(unit)
		unit.statuses.append(active)


# --- Reading the state -------------------------------------------------------

## Front row, back row, then enemies, each in slot order. Includes defeated units.
func all_units() -> Array[Combatant]:
	var result: Array[Combatant] = party.duplicate()
	result.append_array(back_row)
	result.append_array(enemies)
	return result


func living(units: Array[Combatant]) -> Array[Combatant]:
	return units.filter(func(u: Combatant) -> bool: return u.is_alive())


## True when `character` may stand in the support zone (it has a support skill).
## Squad setup calls this to grey out characters.
static func can_be_support(character: CharacterData) -> bool:
	return character != null and character.can_be_support()


## Whom a unit's allies-moves reach: for the party, the front row only.
func allies_of(unit: Combatant) -> Array[Combatant]:
	return party if unit.is_party() else enemies


func opponents_of(unit: Combatant) -> Array[Combatant]:
	return enemies if unit.is_party() else party


## The unit whose turn it is, or null once the battle is over.
func current_actor() -> Combatant:
	return _current if outcome == Outcome.ONGOING else null


func is_player_turn() -> bool:
	return current_actor() != null and _current.is_party() and not _current.in_back_row


## True when the current turn plays itself: an enemy turn or a back-row turn.
func is_auto_turn() -> bool:
	return current_actor() != null and not is_player_turn()


## True while a front-row hero is defeated and a living back-row hero could step
## in: the battle waits for queue_replacement().
func needs_replacement() -> bool:
	return outcome == Outcome.ONGOING and _defeated_front() != null and not living(back_row).is_empty()


## The back-row heroes the player may pick to step in or swap with.
func replacement_choices() -> Array[Combatant]:
	return living(back_row)


## True when the current hero may swap with a back-row hero right now.
func can_swap() -> bool:
	return is_player_turn() and not _current.is_stunned() and not needs_replacement() and not living(back_row).is_empty()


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
		values[actor] = _base_action_value(actor) * (balance.assist_turn_delay_multiplier if actor.in_back_row else 1.0)
		actor = _lowest(values)
	return result


# --- Choosing an action ------------------------------------------------------

## The current actor's turn moves (not the ultimate), usable or not (for drawing buttons).
func available_actions() -> Array[MoveData]:
	var actor := current_actor()
	if actor == null:
		return [] as Array[MoveData]
	return actor.turn_moves()


## The current actor's turn moves that can be used right now.
func usable_actions() -> Array[MoveData]:
	return available_actions().filter(can_use)


## True when the current actor has this turn move, can pay for it (skill
## points, its own counter) and it has at least one valid target.
func can_use(move: MoveData) -> bool:
	var actor := current_actor()
	if actor == null or move == null or move.kind == MoveData.Kind.ULTIMATE or move.kind == MoveData.Kind.ASSIST or move.kind == MoveData.Kind.SUPPORT \
			or move.kind == MoveData.Kind.FOLLOW_UP \
			or actor.in_back_row or actor.is_stunned() or needs_replacement() or not actor.moves.has(move):
		return false
	if actor.is_party() and skill_points + move.skill_point_change < 0:
		return false
	return actor.can_pay_counter(move) and not valid_targets(move).is_empty()


## Who the current actor may aim this move at (see valid_targets_for).
func valid_targets(move: MoveData) -> Array[Combatant]:
	return valid_targets_for(current_actor(), move)


## Who `actor` may pick for `move`. For moves that need no pick it is everyone
## the move will affect.
func valid_targets_for(actor: Combatant, move: MoveData) -> Array[Combatant]:
	if actor == null or move == null:
		return [] as Array[Combatant]
	match move.pick:
		MoveData.Pick.OPPONENT:
			return _taunt_filter(living(opponents_of(actor)))
		MoveData.Pick.ALLY:
			return living(allies_of(actor))
	return _affected(actor, move, null)


## Taunt: if any of these units taunts, only the taunters may be picked.
func _taunt_filter(units: Array[Combatant]) -> Array[Combatant]:
	var taunters := units.filter(func(u: Combatant) -> bool: return u.has_taunt())
	if taunters.is_empty():
		return units
	var result: Array[Combatant] = []
	result.assign(taunters)
	return result


## Removes every status from everyone (the end of an endless-mode wave).
func clear_all_statuses() -> void:
	for unit in all_units() + enemy_queue:
		unit.statuses.clear()


## The hero's ultimate, or null.
func ultimate_of(unit: Combatant) -> MoveData:
	return unit.move_of_kind(MoveData.Kind.ULTIMATE)


## True when the player may fire `unit`'s ultimate: a living hero, not stunned, with the energy and counter points for it, the
## squad has the skill points it costs (most cost none) and the battle is still on. Never for the back row,
## which fires by itself. This is also the check when a queued ultimate reaches the front.
func can_ultimate(unit: Combatant) -> bool:
	if is_over() or needs_replacement() or unit == null or not unit.is_party() or unit.in_back_row:
		return false
	return _ultimate_charged(unit) and skill_points + ultimate_of(unit).skill_point_change >= 0


## Alive, not stunned, with the energy and counter points for its ultimate and somebody to use it on.
func _ultimate_charged(unit: Combatant) -> bool:
	var ult := ultimate_of(unit)
	return ult != null and unit.is_alive() and not unit.is_stunned() and unit.energy >= ult.energy_cost \
			and unit.can_pay_counter(ult) and not valid_targets_for(unit, ult).is_empty()


## What `move` by `actor` would do to `target`, without changing anything (for the screen):
## "weakness" (bool), "class_multiplier" and "type_multiplier" (float), "layers" (int: shield layers the
## move would take, see EffectContext.layers_removed).
func matchup(actor: Combatant, move: MoveData, target: Combatant) -> Dictionary:
	return {
		"weakness": EffectContext.hits_weakness(actor, move, target),
		"class_multiplier": EffectContext.class_multiplier(actor, target, balance),
		"type_multiplier": EffectContext.type_multiplier(actor, target, balance),
		"layers": EffectContext.layers_removed(actor, move, target),
	}


# --- Acting ------------------------------------------------------------------

## The first TURN_STARTED event, with the first fighter's damage and healing over time (statuses can come
## from the wave before). Call once when the battle scene opens.
func start() -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if not is_over():
		events.append(_turn_started_event())
		_start_of_turn_ticks(events)
		# A tick that felled a front-row hero has asked for the replacement already.
		if needs_replacement() and events[-1].type != BattleEvent.Type.REPLACEMENT_NEEDED:
			_announce_replacement(events)
	return events


## Queues the current actor's turn move. False (nothing queued) if not allowed.
func queue_move(move: MoveData, target: Combatant = null) -> bool:
	if not can_use(move) or not _target_ok(current_actor(), move, target):
		return false
	return _enqueue(QueuedAction.new(QueuedAction.Kind.TURN_MOVE, _current, move, target))


## Queues a hero's ultimate, at any time. It does not use up the hero's turn.
## `target` is only needed when the ultimate asks for a pick. False if the
## hero can't fire it right now or the queue is full. It is checked again
## when it reaches the front and dropped silently if no longer valid.
func queue_ultimate(unit: Combatant, target: Combatant = null) -> bool:
	if not can_ultimate(unit) or not _target_ok(unit, ultimate_of(unit), target):
		return false
	return _enqueue(QueuedAction.new(QueuedAction.Kind.ULTIMATE, unit, ultimate_of(unit), target))


## Queues the current enemy's turn (it picks move and target when it is resolved).
## On a back-row hero's turn it queues that turn instead.
func queue_enemy_turn() -> bool:
	var actor := current_actor()
	if actor == null or needs_replacement():
		return false
	if actor.is_party():
		if not actor.in_back_row:
			return false
		return _enqueue(QueuedAction.new(QueuedAction.Kind.ASSIST_TURN, actor))
	return _enqueue(QueuedAction.new(QueuedAction.Kind.ENEMY_TURN, actor))


## The current front-row hero swaps places with back-row hero `back_unit`. Uses up the turn.
func queue_swap(back_unit: Combatant) -> bool:
	if not can_swap() or back_unit == null or not back_unit.is_alive() or not back_row.has(back_unit):
		return false
	return _enqueue(QueuedAction.new(QueuedAction.Kind.SWAP, _current, null, back_unit))


## Answers needs_replacement(): back-row hero `back_unit` steps in for the defeated
## front-row hero. Free: no turn, no cost. Goes to the front of the queue. A full queue does not refuse it;
## only one answer waits at a time.
func queue_replacement(back_unit: Combatant) -> bool:
	if not _waiting_for_replacement() or back_unit == null or not back_unit.is_alive() or not back_row.has(back_unit):
		return false
	action_queue.push_front(QueuedAction.new(QueuedAction.Kind.REPLACE, back_unit, null, back_unit))
	return true


func has_queued_actions() -> bool:
	return not action_queue.is_empty()


## The action resolve_next() will take, null when nothing is queued.
func next_queued() -> QueuedAction:
	return null if action_queue.is_empty() else action_queue[0]


## Changes the target of the next queued action (an ultimate is aimed when its turn comes).
## False when `target` is not one the move may go on, or the action has no move (a swap); the old target stays.
func retarget_next(target: Combatant) -> bool:
	var action := next_queued()
	if action == null or action.move == null or not _target_ok(action.actor, action.move, target):
		return false
	action.target = target
	return true


## Drops the next queued action; it has cost nothing yet.
func cancel_next() -> void:
	if not action_queue.is_empty():
		action_queue.pop_front()


## Resolves the front queued action and returns its events (empty if the queue
## is empty or the action was no longer valid and was dropped).
func resolve_next() -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	if action_queue.is_empty() or _waiting_for_replacement():
		return events
	var action: QueuedAction = action_queue.pop_front()
	if is_over():
		action_queue.clear()
		return events
	match action.kind:
		QueuedAction.Kind.ULTIMATE:
			if can_ultimate(action.actor) and not _target_lost(action):
				_execute_move(action.actor, action.move, action.target, events)
				if not _after_action(events):
					if not _current.is_alive():
						_end_or_defer(events, 1.0)
					elif _current.broken:
						_delay_current(events)
		QueuedAction.Kind.TURN_MOVE:
			if action.actor == _current and can_use(action.move) and not _target_lost(action):
				_turn_mover = action.actor
				_execute_move(action.actor, action.move, action.target, events)
				_turn_mover = null
				_finish_turn(events)
		QueuedAction.Kind.ENEMY_TURN:
			if action.actor == _current and _current.is_alive() and not _current.is_party():
				_resolve_enemy_turn(events)
		QueuedAction.Kind.SKIP:
			if action.actor == _current:
				_skip(action.actor, events)
		QueuedAction.Kind.ASSIST_TURN:
			if action.actor == _current and _current.is_alive() and _current.in_back_row:
				_resolve_assist_turn(events)
		QueuedAction.Kind.SWAP:
			if action.actor == _current and can_swap() and back_row.has(action.target) and action.target.is_alive():
				_swap_rows(_current, action.target, 0, events)
				_finish_turn(events)
		QueuedAction.Kind.REPLACE:
			var fallen := _defeated_front()
			if fallen != null and back_row.has(action.target) and action.target.is_alive():
				_swap_rows(fallen, action.target, 1, events)
				if needs_replacement():
					_announce_replacement(events)
				elif _end_deferred:
					_end_deferred = false
					_end_turn(events, _deferred_multiplier)
	return events


## Resolves everything queued, in order.
func resolve_all() -> Array[BattleEvent]:
	var events: Array[BattleEvent] = []
	var guard := balance.action_queue_max
	while not action_queue.is_empty() and guard > 0 and not _waiting_for_replacement():
		events.append_array(resolve_next())
		guard -= 1
	return events


## On a back-row hero's or an enemy's turn: queues and resolves it. Same as run_enemy_turn().
func run_auto_turn() -> Array[BattleEvent]:
	return run_enemy_turn()


## The current actor uses `move` on `target`. Queues it and resolves the queue.
## Returns the events, ending with the next TURN_STARTED or BATTLE_ENDED.
## Returns an empty list and changes nothing if the action is not allowed.
func perform(move: MoveData, target: Combatant = null) -> Array[BattleEvent]:
	if not queue_move(move, target):
		return [] as Array[BattleEvent]
	return resolve_all()


## On an enemy's turn: queues and resolves it (weighted random move and its
## target rule, through the seeded rng). With no usable move the turn is
## skipped (TURN_SKIPPED). Returns [] on a player turn.
func run_enemy_turn() -> Array[BattleEvent]:
	if not queue_enemy_turn():
		return [] as Array[BattleEvent]
	return resolve_all()


## On a hero's turn when none of its moves can be used: skips the turn so
## the battle never gets stuck. Returns [] and changes nothing if the hero has a usable move, or while a
## fallen hero must be replaced first (the skip would wait in the queue and take the turn afterwards).
func skip_turn() -> Array[BattleEvent]:
	var actor := current_actor()
	if actor == null or not actor.is_party() or needs_replacement() or not usable_actions().is_empty():
		return [] as Array[BattleEvent]
	if not _enqueue(QueuedAction.new(QueuedAction.Kind.SKIP, actor)):
		return [] as Array[BattleEvent]
	return resolve_all()


# --- Internals ---------------------------------------------------------------

## True while the battle waits for the player's replacement choice and the
## next queued action is not that answer.
func _waiting_for_replacement() -> bool:
	if not needs_replacement():
		return false
	return action_queue.is_empty() or action_queue[0].kind != QueuedAction.Kind.REPLACE


func _defeated_front() -> Combatant:
	for unit in party:
		if not unit.is_alive():
			return unit
	return null


func _announce_replacement(events: Array[BattleEvent]) -> void:
	var ev := BattleEvent.new(BattleEvent.Type.REPLACEMENT_NEEDED)
	ev.source = _defeated_front()
	events.append(ev)


## Two heroes trade rows and slots; both get a fresh full countdown.
## reason: 0 = swap on a turn, 1 = free replacement after a defeat.
func _swap_rows(front_unit: Combatant, back_unit: Combatant, reason: int, events: Array[BattleEvent]) -> void:
	var i := party.find(front_unit)
	var j := back_row.find(back_unit)
	party[i] = back_unit
	back_row[j] = front_unit
	var slot := front_unit.slot
	front_unit.slot = back_unit.slot
	back_unit.slot = slot
	front_unit.in_back_row = true
	back_unit.in_back_row = false
	front_unit.action_value = _base_action_value(front_unit)
	back_unit.action_value = _base_action_value(back_unit)
	var ev := BattleEvent.new(BattleEvent.Type.SWAPPED)
	ev.source = front_unit
	ev.target = back_unit
	ev.amount = reason
	events.append(ev)


## The back-row hero's own turn: light or heavy (Combatant.back_row_move), aimed by the fixed rules
## (docs/adr/0003, 0007). With no valid target the turn is skipped.
func _resolve_assist_turn(events: Array[BattleEvent]) -> void:
	var actor := _current
	var move := actor.back_row_move()
	if actor.is_stunned() or move == null or valid_targets_for(actor, move).is_empty():
		_skip(actor, events)
		return
	actor.back_row_heavy_next = move.kind != MoveData.Kind.HEAVY
	_execute_move(actor, move, _auto_target(actor, move), events)
	_finish_turn(events, balance.assist_turn_delay_multiplier)


## Every back-row hero who can pay for its ultimate uses it, in slot order, once each per action.
## True if the battle ended.
func _fire_back_row_ultimates(events: Array[BattleEvent]) -> bool:
	for unit in back_row:
		if _ultimate_charged(unit):
			var ult := ultimate_of(unit)
			_execute_move(unit, ult, _auto_target(unit, ult), events)
			if _settle(events) or _run_follow_ups(events):
				return true
	return false


## The target a back-row hero's move or a support skill picks by itself: the enemy the squad
## attacked last, else a seeded random living enemy; for allies, the lowest HP percentage.
## Only call when valid_targets_for(actor, move) is not empty.
func _auto_target(actor: Combatant, move: MoveData) -> Combatant:
	var target: Combatant = null
	match move.pick:
		MoveData.Pick.OPPONENT:
			var pool := valid_targets_for(actor, move)
			if _last_attacked != null and pool.has(_last_attacked):
				target = _last_attacked
			else:
				target = pool[rng.randi_range(0, pool.size() - 1)]
		MoveData.Pick.ALLY:
			for unit in living(allies_of(actor)):
				if target == null or float(unit.hp) / unit.max_hp < float(target.hp) / target.max_hp:
					target = unit
	return target


## False when the queue is full, or `action` uses up a turn and that unit already has such an action waiting.
func _enqueue(action: QueuedAction) -> bool:
	if action_queue.size() >= balance.action_queue_max:
		return false
	if _uses_turn(action) and action_queue.any(func(a: QueuedAction) -> bool: return a.actor == action.actor and _uses_turn(a)):
		return false
	action_queue.append(action)
	return true


func _uses_turn(action: QueuedAction) -> bool:
	return action.kind != QueuedAction.Kind.ULTIMATE and action.kind != QueuedAction.Kind.REPLACE


## True when the picked target fell while the action waited and the move cannot go on without it. A move with
## hits on an enemy can: they go to another one (EffectContext.begin_hit).
func _target_lost(action: QueuedAction) -> bool:
	if action.move.pick == MoveData.Pick.NONE or (action.target != null and action.target.is_alive()):
		return false
	return action.move.pick != MoveData.Pick.OPPONENT or action.move.hit_count() == 0


func _target_ok(actor: Combatant, move: MoveData, target: Combatant) -> bool:
	if move.pick == MoveData.Pick.NONE:
		return true
	return valid_targets_for(actor, move).has(target)


## Everyone the move affects, once each: the picked unit, all enemies/allies, the caster.
func _affected(actor: Combatant, move: MoveData, picked: Combatant) -> Array[Combatant]:
	var result: Array[Combatant] = []
	for effect in move.effects:
		if effect == null:
			continue
		var group: Array[Combatant] = []
		match effect.target:
			EffectData.Target.PICKED:
				if picked != null and picked.is_alive():
					group.append(picked)
			EffectData.Target.ALL_ENEMIES:
				group = living(opponents_of(actor))
			EffectData.Target.ALL_ALLIES:
				group = living(allies_of(actor))
			EffectData.Target.CASTER:
				group.append(actor)
		for u in group:
			if not result.has(u):
				result.append(u)
	return result


## Pays for and plays one move: ACTION_USED, skill points, energy, counter points, then every
## hit (per-hit effects), then the once-per-move effects. What the move earns the counter comes last.
func _execute_move(actor: Combatant, move: MoveData, picked: Combatant, events: Array[BattleEvent]) -> void:
	_move_depth += 1
	var first_event := events.size()
	var used := BattleEvent.new(BattleEvent.Type.ACTION_USED)
	used.source = actor
	used.move = move
	used.targets = _affected(actor, move, picked)
	events.append(used)

	var ctx := EffectContext.new(actor, move, balance, rng, events, allies_of(actor), opponents_of(actor), picked)
	ctx.hit_bands = hit_bands
	if not actor.in_back_row:  # nothing the back row does touches the squad's skill points
		ctx.skill_points_giver = func(amount: int) -> void: _change_skill_points(amount, events)
		if actor.is_party() and not actor.in_support:
			_change_skill_points(move.skill_point_change, events)
	if actor.is_party() and not actor.in_support and picked != null and move.pick == MoveData.Pick.OPPONENT:
		_last_attacked = picked
	ctx.turn_number = turn_number
	ctx.change_energy(actor, move.energy_gain - move.energy_cost)
	if actor.counter != null:
		_change_counter(actor, -(actor.counter_points if move.empties_counter else move.counter_cost), move, events)
	for hit in move.hit_count():
		ctx.begin_hit()
		for effect in move.effects:
			if effect != null and effect.timing == EffectData.Timing.PER_HIT:
				effect.apply(ctx, hit)
	for effect in move.effects:
		if effect != null and effect.timing == EffectData.Timing.ONCE:
			effect.apply(ctx, 0)
	if actor.is_party() and not actor.in_support and move.kind != MoveData.Kind.SUPPORT:
		_charge_supporters(actor, move, events, first_event)
	_move_depth -= 1
	if _move_depth == 0:
		_track_charge_damage(events, first_event)
		_add_follow_up_points(events, first_event)
		_add_counter_points(events, first_event)


# --- Follow-up attacks ----------------------------------------------------------

## After a whole move: every living front-row hero's follow-ups collect the points of what happened
## (events from `first_event` on). The ones running now collect nothing.
func _add_follow_up_points(events: Array[BattleEvent], first_event: int) -> void:
	var last_event := events.size()  # its own events, added below, are not read
	for unit in living(party):
		for i in unit.follow_ups.size():
			if _follow_up_chain.has(_follow_up_id(unit, i)):
				continue
			var gain := _trigger_points(unit.follow_ups[i].triggers, unit, events, first_event, last_event)
			if gain > 0:
				_change_follow_up_points(unit, i, gain, events)


## The points these triggers of `owner` give for one move (see _times_happened).
func _trigger_points(triggers: Array[KitTrigger], owner: Combatant, events: Array[BattleEvent], first_event: int, last_event: int) -> int:
	var gain := 0
	for trigger in triggers:
		gain += trigger.points * _times_happened(trigger, owner, events, first_event, last_event)
	return gain


## How often the trigger of `owner` happened in one move, whose ACTION_USED is events[first_event]. A supporter's
## skill that fired inside the move is left out.
func _times_happened(trigger: KitTrigger, owner: Combatant, events: Array[BattleEvent], first_event: int, last_event: int) -> int:
	var used := events[first_event]
	match trigger.event:
		KitTrigger.Event.LIGHT_USED:
			return 1 if used.move.kind == MoveData.Kind.LIGHT and _is_by(trigger, owner, used.source) else 0
		KitTrigger.Event.HEAVY_USED:
			return 1 if used.move.kind == MoveData.Kind.HEAVY and _is_by(trigger, owner, used.source) else 0
		KitTrigger.Event.ULTIMATE_USED:
			return 1 if used.move.kind == MoveData.Kind.ULTIMATE and _is_by(trigger, owner, used.source) else 0
	var count := 0
	for i in range(first_event, last_event):
		var ev := events[i]
		if ev.source != null and ev.source.in_support:
			continue
		match trigger.event:
			KitTrigger.Event.ATTACK_USED, KitTrigger.Event.HIT_LANDED:
				if ev.type == BattleEvent.Type.DAMAGE_DEALT and not ev.target.is_party() and _is_by(trigger, owner, ev.source):
					count += 1
			KitTrigger.Event.HURT_BY_ATTACK:
				if ev.type == BattleEvent.Type.DAMAGE_DEALT and ev.source != null and not ev.source.is_party() and _is_by(trigger, owner, ev.target):
					count += 1
			KitTrigger.Event.ENEMY_LAYERS_BROKEN:
				if ev.type == BattleEvent.Type.LAYERS_BROKEN and _is_by(trigger, owner, ev.source):
					count += 1
			KitTrigger.Event.ENEMY_DEFEATED:
				if ev.type == BattleEvent.Type.UNIT_DEFEATED and not ev.target.is_party() and _is_by(trigger, owner, ev.source):
					count += 1
			KitTrigger.Event.SKILL_POINTS_CHANGED:
				if ev.type == BattleEvent.Type.SKILL_POINTS_CHANGED:
					count += absi(ev.amount)
	if trigger.event == KitTrigger.Event.ATTACK_USED or trigger.event == KitTrigger.Event.HURT_BY_ATTACK:
		return mini(count, 1)
	return count


## True when `unit` is one of the heroes the trigger of `owner` listens to. Never an enemy or a supporter.
static func _is_by(trigger: KitTrigger, owner: Combatant, unit: Combatant) -> bool:
	if unit == null or not unit.is_party() or unit.in_support:
		return false
	match trigger.by:
		KitTrigger.By.SELF:
			return unit == owner
		KitTrigger.By.TEAMMATE:
			return unit != owner
	return true


static func _follow_up_id(unit: Combatant, index: int) -> String:
	return "%s/%d" % [unit.key, index]


func _change_follow_up_points(unit: Combatant, index: int, delta: int, events: Array[BattleEvent]) -> void:
	unit.follow_up_points[index] += delta
	var ev := BattleEvent.new(BattleEvent.Type.FOLLOW_UP_POINTS)
	ev.source = unit
	ev.move = unit.follow_ups[index].move
	ev.amount = delta
	ev.value = unit.follow_up_points[index]
	events.append(ev)


## After a whole move: the counter of every living hero, front row and back row, collects the points of what happened
## (events from `first_event` on).
func _add_counter_points(events: Array[BattleEvent], first_event: int) -> void:
	var last_event := events.size()  # its own events, added below, are not read
	for unit in living(party + back_row):
		if unit.counter != null:
			_change_counter(unit, _trigger_points(unit.counter.triggers, unit, events, first_event, last_event), null, events)


## `move` is the move that spent the points, null for any other change.
func _change_counter(unit: Combatant, delta: int, move: MoveData, events: Array[BattleEvent]) -> void:
	if delta == 0:
		return
	unit.counter_points += delta
	var ev := BattleEvent.new(BattleEvent.Type.COUNTER_CHANGED)
	ev.source = unit
	ev.move = move
	ev.amount = delta
	ev.value = unit.counter_points
	events.append(ev)


func _can_follow_up(unit: Combatant, index: int) -> bool:
	var follow_up := unit.follow_ups[index]
	return unit.is_alive() and not unit.is_stunned() and not unit.in_back_row \
			and unit.follow_up_points[index] >= follow_up.points_needed and follow_up.points_needed > 0 \
			and not _follow_up_chain.has(_follow_up_id(unit, index)) and not valid_targets_for(unit, follow_up.move).is_empty()


## Fires every follow-up attack that is ready, in slot order, and whatever those set off. True if the battle ended.
## It always ends: an attack that is still running can't fire again inside itself.
func _run_follow_ups(events: Array[BattleEvent]) -> bool:
	for unit in party.duplicate():
		for i in unit.follow_ups.size():
			while _can_follow_up(unit, i):
				_follow_up_chain.append(_follow_up_id(unit, i))
				_fire_follow_up(unit, i, events)
				var ended := _settle(events) or _run_follow_ups(events)
				_follow_up_chain.pop_back()
				if ended:
					return true
	return false


func _fire_follow_up(unit: Combatant, index: int, events: Array[BattleEvent]) -> void:
	var follow_up := unit.follow_ups[index]
	_change_follow_up_points(unit, index, -follow_up.points_needed, events)
	var target := _auto_target(unit, follow_up.move)
	var fired := BattleEvent.new(BattleEvent.Type.FOLLOW_UP_ATTACK)
	fired.source = unit
	fired.move = follow_up.move
	fired.target = target
	fired.targets = _affected(unit, follow_up.move, target)
	events.append(fired)
	_execute_move(unit, follow_up.move, target, events)


# --- Support zone --------------------------------------------------------------

## Adds up the permanent support buffs and puts them on every front-row and
## back-row hero. Max HP buffs also raise current HP by the same amount.
## Safe to call again (a new wave): the buff is never counted twice.
func _apply_support_buffs() -> void:
	var attack_share := 0.0
	var defense_share := 0.0
	var hp_share := 0.0
	for supporter in support:
		var skill := supporter.support_skill
		if skill == null or skill.is_charging_support():
			continue
		for effect in skill.effects:
			var buff := effect as SupportBuff
			if buff == null:
				continue
			match buff.stat:
				SupportBuff.Stat.ATTACK:
					attack_share += buff.share
				SupportBuff.Stat.DEFENSE:
					defense_share += buff.share
				SupportBuff.Stat.MAX_HP:
					hp_share += buff.share
	for unit in party + back_row:
		unit.support_attack_share = attack_share
		unit.support_defense_share = defense_share
		var base_hp := unit.max_hp - unit.support_max_hp_bonus
		var bonus := roundi(base_hp * hp_share)
		var delta := bonus - unit.support_max_hp_bonus
		unit.support_max_hp_bonus = bonus
		unit.max_hp += delta
		if unit.is_alive():
			unit.hp = clampi(unit.hp + delta, 1, unit.max_hp)


## After a front-row or back-row move: every charging supporter gains charge from what
## the move did (events from `first_event` on), then fires once per full bar. With nobody to use the skill on
## the bar stays full, and fires after the next move that leaves somebody.
func _charge_supporters(actor: Combatant, move: MoveData, events: Array[BattleEvent], first_event: int) -> void:
	var hits := 0
	var damage := 0
	var defeated := 0
	for i in range(first_event, events.size()):
		var ev := events[i]
		if ev.source != actor:
			continue
		if ev.type == BattleEvent.Type.DAMAGE_DEALT:
			hits += 1
			damage += ev.amount
		elif ev.type == BattleEvent.Type.UNIT_DEFEATED and ev.target != null and not ev.target.is_party():
			defeated += 1
	for supporter in support:
		var skill := supporter.support_skill
		if skill == null or not skill.is_charging_support() or skill.charge_needed <= 0:
			continue
		var count := 0
		match skill.charge_source:
			MoveData.ChargeSource.HITS_LANDED:
				count = hits
			MoveData.ChargeSource.BASIC_USED:
				count = 1 if move.kind == MoveData.Kind.BASIC else 0
			MoveData.ChargeSource.LIGHT_USED:
				count = 1 if move.kind == MoveData.Kind.LIGHT else 0
			MoveData.ChargeSource.HEAVY_USED:
				count = 1 if move.kind == MoveData.Kind.HEAVY else 0
			MoveData.ChargeSource.DAMAGE_DEALT:
				count = damage
			MoveData.ChargeSource.ENEMIES_DEFEATED:
				count = defeated
		var gain := count * skill.charge_per_event
		if gain > 0:
			supporter.charge += gain
			var charged := BattleEvent.new(BattleEvent.Type.SUPPORT_CHARGED)
			charged.source = supporter
			charged.move = skill
			charged.amount = gain
			charged.value = supporter.charge
			events.append(charged)
		while supporter.charge >= skill.charge_needed and not valid_targets_for(supporter, skill).is_empty():
			_fire_support(supporter, events)


## One fire of a charging skill: spends one bar, then plays the skill. Call it only with a valid target.
## Nothing here charges any supporter (no chains).
func _fire_support(supporter: Combatant, events: Array[BattleEvent]) -> void:
	var skill := supporter.support_skill
	var fired := BattleEvent.new(BattleEvent.Type.SUPPORT_FIRED)
	fired.source = supporter
	fired.move = skill
	fired.amount = supporter.charge
	supporter.charge -= skill.charge_needed
	fired.value = supporter.charge
	var target := _auto_target(supporter, skill)
	fired.targets = _affected(supporter, skill, target)
	events.append(fired)
	_execute_move(supporter, skill, target, events)


func _resolve_enemy_turn(events: Array[BattleEvent]) -> void:
	var actor := _current
	if actor.is_stunned():
		if actor.charge_broken:  # the broken attack and the stun cost the same one turn
			actor.clear_charge()
		_skip(actor, events)
		return
	if actor.is_charging() or actor.charge_broken:
		_resolve_charge_turn(actor, events)
		return
	var options: Array[EnemyMoveEntry] = []
	for entry in actor.enemy_entries:
		if not valid_targets_for(actor, entry.move).is_empty():
			options.append(entry)
	if options.is_empty():
		_skip(actor, events)
		return
	var total := 0.0
	for entry in options:
		total += entry.weight
	var roll := rng.randf() * total
	var chosen := options[options.size() - 1]
	for entry in options:
		if roll < entry.weight:
			chosen = entry
			break
		roll -= entry.weight
	var target: Combatant = null
	var pool := valid_targets_for(actor, chosen.move)
	if chosen.move.pick == MoveData.Pick.ALLY or chosen.target_rule == EnemyMoveEntry.TargetRule.RANDOM_HERO:
		if chosen.move.pick != MoveData.Pick.NONE:
			target = pool[rng.randi_range(0, pool.size() - 1)]
	elif chosen.move.pick != MoveData.Pick.NONE:
		target = pool[0]
		for unit in pool:
			if unit.hp < target.hp:
				target = unit
	if chosen.telegraphed:
		_start_charge(actor, chosen, events)
		_finish_turn(events)
		return
	_execute_move(actor, chosen.move, target, events)
	_finish_turn(events)


# --- Bosses: telegraphed attacks and phases ---------------------------------------

## The boss spends its turn marking a random living front-row hero (seeded rng). An attack that picks nobody
## (it hits everyone) marks nobody.
func _start_charge(boss: Combatant, entry: EnemyMoveEntry, events: Array[BattleEvent]) -> void:
	var heroes := living(party)
	boss.charge_entry = entry
	if entry.move.pick != MoveData.Pick.NONE:
		boss.charge_marked = heroes[rng.randi_range(0, heroes.size() - 1)]
	boss.charge_left = maxi(entry.delay_turns, 1)
	boss.charge_damage = 0
	boss.charge_broken = false
	_telegraph_event(boss, events)


func _telegraph_event(boss: Combatant, events: Array[BattleEvent]) -> void:
	var ev := BattleEvent.new(BattleEvent.Type.BOSS_TELEGRAPH)
	ev.source = boss
	ev.target = boss.charge_marked
	ev.move = boss.charge_entry.move
	ev.amount = _break_threshold_hp(boss)
	ev.value = boss.charge_left
	events.append(ev)


func _break_threshold_hp(boss: Combatant) -> int:
	return maxi(roundi(boss.charge_entry.break_threshold * boss.max_hp), 1)


## The boss's turn while it is charging (or was broken): wait, lose the turn, or fire.
func _resolve_charge_turn(boss: Combatant, events: Array[BattleEvent]) -> void:
	if boss.charge_broken:
		boss.clear_charge()
		_skip(boss, events)
		return
	if boss.charge_left > 1:
		boss.charge_left -= 1
		_skip(boss, events)
		return
	var entry := boss.charge_entry
	var marked := boss.charge_marked
	boss.clear_charge()
	var hits_everyone := entry.move.pick == MoveData.Pick.NONE
	# Swapped out or gone: no target, the attack is lost. Taunt still wins over the mark.
	if not hits_everyone and (marked == null or not marked.is_alive() or not party.has(marked)):
		_skip(boss, events)
		return
	var pool := valid_targets_for(boss, entry.move)
	if pool.is_empty():
		_skip(boss, events)
		return
	var target := marked
	if not hits_everyone and not pool.has(marked):
		target = pool[rng.randi_range(0, pool.size() - 1)]
	_execute_move(boss, entry.move, target, events)
	_finish_turn(events)


## After a whole move, or after the start-of-turn ticks: damage that reached a charging boss counts toward
## breaking the charge.
func _track_charge_damage(events: Array[BattleEvent], first_event: int) -> void:
	for i in range(first_event, events.size()):
		var ev := events[i]
		if (ev.type != BattleEvent.Type.DAMAGE_DEALT and ev.type != BattleEvent.Type.DOT_TICK) or ev.target == null:
			continue
		var boss := ev.target
		if not boss.is_charging() or boss.charge_broken or not boss.is_alive():
			continue
		boss.charge_damage += ev.amount
		var needed := _break_threshold_hp(boss)
		if boss.charge_damage >= needed:
			boss.charge_broken = true
			var broke := BattleEvent.new(BattleEvent.Type.BOSS_BREAK)
			broke.source = boss
			broke.move = boss.charge_entry.move
			broke.amount = boss.charge_damage
			broke.value = needed
			events.append(broke)
			# Follow-up turn: only the hero whose own turn move landed the breaking hit.
			if _turn_mover != null and ev.source == _turn_mover and not _turn_mover.in_support and not _turn_mover.in_back_row:
				var room := balance.follow_up_chain_limit - _follow_chain
				_follow_ups_left += clampi(balance.follow_up_turns_per_break, 0, maxi(room, 0))


## A marked hero that was defeated is replaced by another random living front-row hero.
func _retarget_charges(events: Array[BattleEvent]) -> void:
	for boss in enemies:
		if not boss.is_alive() or not boss.is_charging() or boss.charge_broken:
			continue
		if boss.charge_entry.move.pick == MoveData.Pick.NONE:
			continue
		if boss.charge_marked != null and boss.charge_marked.is_alive():
			continue
		var heroes := living(party)
		if heroes.is_empty():
			continue
		boss.charge_marked = heroes[rng.randi_range(0, heroes.size() - 1)]
		_telegraph_event(boss, events)


## Starts every phase whose HP threshold the bosses have reached, in order.
func _check_phases(events: Array[BattleEvent]) -> void:
	for boss in enemies.duplicate():
		var data := boss.data as EnemyData
		if data == null:
			continue
		while boss.is_alive() and boss.phases_started < data.phases.size():
			var phase := data.phases[boss.phases_started]
			if boss.hp * 100.0 > phase.hp_threshold * boss.max_hp:  # tune-ok
				break
			boss.phases_started += 1
			_start_phase(boss, phase, boss.phases_started - 1, events)


func _start_phase(boss: Combatant, phase: BossPhase, index: int, events: Array[BattleEvent]) -> void:
	var started := BattleEvent.new(BattleEvent.Type.BOSS_PHASE_STARTED)
	started.source = boss
	started.amount = index
	started.value = roundi(phase.hp_threshold)
	started.phase = phase
	events.append(started)
	boss.attack = maxi(roundi(boss.attack * phase.attack_mult), 1)
	var speed_before := boss.effective_speed()
	boss.speed = maxi(roundi(boss.speed * phase.speed_mult), 1)
	boss.rescale_wait(speed_before)
	boss.defense = maxi(roundi(boss.defense * phase.defense_mult), 0)
	if not phase.moves.is_empty():
		boss.enemy_entries = phase.moves.duplicate()
		boss.moves.clear()
		for entry in phase.moves:
			boss.moves.append(entry.move)
	if phase.summon_count > 0 and not phase.summons.is_empty():
		_summon(phase, events)
	var ctx := EffectContext.new(boss, null, balance, rng, events, enemies, party, null)
	ctx.hit_bands = hit_bands
	ctx.turn_number = turn_number
	if phase.heal_share > 0.0:
		ctx.heal(boss, boss.max_hp * phase.heal_share)
	if phase.shield != null:
		ctx.apply_status(boss, phase.shield)


## Calls the phase's summons into free enemy slots (a slot is free when no living enemy stands in it).
func _summon(phase: BossPhase, events: Array[BattleEvent]) -> void:
	var made := 0
	for slot in balance.enemy_field_size:
		if made >= phase.summon_count:
			break
		var taken := false
		for unit in enemies:
			if unit.is_alive() and unit.slot == slot:
				taken = true
		if taken:
			continue
		var enemy_data := phase.summons[made % phase.summons.size()]
		var entrant := Combatant.from_enemy(enemy_data, slot, enemies.size() + enemy_queue.size())
		if summon_scaler.is_valid():
			summon_scaler.call(entrant)
		_set_floors([entrant])
		entrant.action_value = _base_action_value(entrant)
		for unit in enemies:
			if not unit.is_alive() and unit.slot == slot:
				_refilled[unit] = true
		enemies.append(entrant)
		made += 1
		var ev := BattleEvent.new(BattleEvent.Type.ENEMY_ENTERED)
		ev.target = entrant
		events.append(ev)


## Everything that follows an action straight away: what it caused, then the follow-up attacks, then the full
## back-row ultimates, and last the question who steps in for a fallen hero. True if the battle ended.
func _after_action(events: Array[BattleEvent]) -> bool:
	if _settle(events) or _run_follow_ups(events) or _fire_back_row_ultimates(events):
		return true
	if needs_replacement():
		_announce_replacement(events)
	return false


## Checks for victory or defeat (BATTLE_ENDED) and otherwise lets queued
## enemies step into the places of defeated ones. True if the battle ended.
func _settle(events: Array[BattleEvent]) -> bool:
	for unit in party + back_row:  # before the end of the battle: in a run the same hero may be revived for the next wave
		if not unit.is_alive() and unit.counter != null:
			_change_counter(unit, unit.counter.points_start - unit.counter_points, null, events)
	if living(enemies).is_empty() and enemy_queue.is_empty():
		outcome = Outcome.VICTORY
	elif living(party).is_empty() and living(back_row).is_empty():
		outcome = Outcome.DEFEAT
	if is_over():
		var ended := BattleEvent.new(BattleEvent.Type.BATTLE_ENDED)
		ended.outcome = outcome
		events.append(ended)
		return true
	for unit in party:
		if not unit.is_alive():
			unit.reset_follow_up_points()
	_check_phases(events)
	_retarget_charges(events)
	for unit in enemies.duplicate():
		if enemy_queue.is_empty():
			break
		if not unit.is_alive() and not _refilled.has(unit):
			_refilled[unit] = true
			var entrant: Combatant = enemy_queue.pop_front()
			entrant.slot = unit.slot
			entrant.action_value = _base_action_value(entrant)
			enemies.append(entrant)
			var ev := BattleEvent.new(BattleEvent.Type.ENEMY_ENTERED)
			ev.target = entrant
			events.append(ev)
	return false


func _skip(actor: Combatant, events: Array[BattleEvent]) -> void:
	var skipped := BattleEvent.new(BattleEvent.Type.TURN_SKIPPED)
	skipped.source = actor
	skipped.amount = 1 if actor.is_stunned() else 0
	events.append(skipped)
	# The stun has cost this turn, so the turn counts for it, also when the stun landed during this very turn.
	for status in actor.statuses:
		if status.effect is StunEffect:
			status.applied_turn = 0
	_finish_turn(events)


func _change_skill_points(delta: int, events: Array[BattleEvent]) -> void:
	var before := skill_points
	skill_points = clampi(skill_points + delta, 0, balance.skill_point_max)
	if skill_points == before:
		return
	var ev := BattleEvent.new(BattleEvent.Type.SKILL_POINTS_CHANGED)
	ev.amount = skill_points - before
	ev.value = skill_points
	events.append(ev)


func _finish_turn(events: Array[BattleEvent], wait_multiplier := 1.0) -> void:
	if _after_action(events):
		return
	_end_or_defer(events, wait_multiplier)


## Ends the turn, or, while the battle waits for a replacement choice, remembers to end it afterwards.
func _end_or_defer(events: Array[BattleEvent], wait_multiplier: float) -> void:
	if needs_replacement():
		_end_deferred = true
		_deferred_multiplier = wait_multiplier
		return
	_end_turn(events, wait_multiplier)


func _end_turn(events: Array[BattleEvent], wait_multiplier := 1.0) -> void:
	# A follow-up turn is extra: no status countdown, and the hero keeps the wait set by the normal turn.
	if not _in_follow_up:
		_count_down_statuses(_current, events)
		# Broken during its own turn (by an ultimate from the back row): the new wait keeps the break's delay.
		_current.action_value = _base_action_value(_current) * (wait_multiplier + (balance.break_delay if _current.broken else 0.0))
	if _follow_ups_left > 0 and _current.is_alive() and _current.is_party() and not _current.in_back_row:
		_follow_ups_left -= 1
		_follow_chain += 1
		_in_follow_up = true
		turn_number += 1
		var extra := BattleEvent.new(BattleEvent.Type.FOLLOW_UP_TURN)
		extra.source = _current
		events.append(extra)
		events.append(_turn_started_event())
		return
	_in_follow_up = false
	_follow_ups_left = 0
	_follow_chain = 0
	_current = _advance_time()
	turn_number += 1
	events.append(_turn_started_event())
	_refill_layers(events)
	_start_of_turn_ticks(events)


## A broken unit whose delayed turn has arrived gets its layers back.
func _refill_layers(events: Array[BattleEvent]) -> void:
	if _current == null or not _current.broken:
		return
	_current.broken = false
	_current.layers = _current.layers_max
	var refill := BattleEvent.new(BattleEvent.Type.LAYERS_REFILLED)
	refill.target = _current
	refill.amount = _current.layers
	events.append(refill)


## An ultimate broke the unit whose turn it was, before it acted: the turn moves back with it.
func _delay_current(events: Array[BattleEvent]) -> void:
	var delayed := _current
	_current = _advance_time()
	events.append(_turn_started_event())
	_refill_layers(events)
	# The same unit again (still the soonest) has had this turn's damage over time already.
	if _current != delayed:
		turn_number += 1
		_start_of_turn_ticks(events)


## End of `unit`'s turn: every status ticks down one turn, except the ones
## applied during this very turn (or renewed after their tick, when an ultimate
## pushed the turn back). Expired ones are removed.
func _count_down_statuses(unit: Combatant, events: Array[BattleEvent]) -> void:
	var speed_before := unit.effective_speed()
	for s in unit.statuses.duplicate():
		var renewed_after_tick: bool = s.ticked_turn >= 0 and s.applied_turn >= s.ticked_turn
		s.ticked_turn = -1
		if s.applied_turn == turn_number or renewed_after_tick or s.permanent:
			continue
		s.turns_left -= 1
		if s.turns_left <= 0:
			unit.statuses.erase(s)
			var ev := BattleEvent.new(BattleEvent.Type.STATUS_EXPIRED)
			ev.target = unit
			ev.status = s
			events.append(ev)
		else:
			var tick := BattleEvent.new(BattleEvent.Type.STATUS_TICKED)
			tick.target = unit
			tick.status = s
			tick.value = s.turns_left
			events.append(tick)
	unit.rescale_wait(speed_before)


## Start of the current unit's turn: damage over time ticks (ignoring defense and
## the flat cut, raised by what makes the unit take more damage, soaked by a shield, never a crit). If it kills the unit, the
## turn is skipped. A turn that was pushed back does not tick again.
## On a boss the ticks can break its charged attack, and then start a phase, before it acts.
func _start_of_turn_ticks(events: Array[BattleEvent]) -> void:
	var unit := _current
	if unit == null:
		return
	var first_event := events.size()
	for s in unit.statuses.duplicate():
		if s.ticked_turn >= 0:
			continue
		if s.effect is HealOverTimeEffect and unit.is_alive():
			s.ticked_turn = turn_number
			var healed := mini(roundi(unit.max_hp * (s.effect as HealOverTimeEffect).share * s.stacks), unit.max_hp - unit.hp)
			unit.hp += healed
			var heal_ev := BattleEvent.new(BattleEvent.Type.HEALED)
			heal_ev.source = s.caster
			heal_ev.target = unit
			heal_ev.amount = healed
			heal_ev.value = unit.hp
			events.append(heal_ev)
			continue
		if not s.effect is DamageOverTimeEffect or not unit.is_alive():
			continue
		s.ticked_turn = turn_number
		var through := unit.soak(unit.reduced(roundi(s.tick_damage() * unit.damage_taken_multiplier())), events)
		unit.hp = maxi(unit.hp - through, 0)
		var ev := BattleEvent.new(BattleEvent.Type.DOT_TICK)
		ev.source = s.caster
		ev.target = unit
		ev.status = s
		ev.amount = through
		ev.value = unit.hp
		events.append(ev)
		if not unit.is_alive():
			var defeated := BattleEvent.new(BattleEvent.Type.UNIT_DEFEATED)
			defeated.source = s.caster
			defeated.target = unit
			events.append(defeated)
			unit.statuses.clear()
	_track_charge_damage(events, first_event)
	if unit.is_alive():
		_check_phases(events)
		return
	if _after_action(events):
		return
	_end_or_defer(events, 1.0)


func _turn_started_event() -> BattleEvent:
	var ev := BattleEvent.new(BattleEvent.Type.TURN_STARTED)
	ev.source = _current
	return ev


func _base_action_value(unit: Combatant) -> float:
	return balance.action_value_base / unit.effective_speed()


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
