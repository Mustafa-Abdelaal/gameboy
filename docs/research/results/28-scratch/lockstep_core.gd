class_name LockstepCore
extends RefCounted
## Scratch experiment for research brief 28 (not game code).
## Turns a player choice into plain data, applies it to a BattleSim, and
## checksums the sim state so two machines can compare after every step.

const PROTOCOL := 1


## Action as plain data: only ids and keys, never object references.
static func act(kind: String, actor: Combatant, move: MoveData = null, target: Combatant = null) -> Dictionary:
	return {"k": kind, "a": actor.key, "m": (str(move.id) if move != null else ""), "t": (target.key if target != null else "")}


static func unit_by_key(sim: BattleSim, key: String) -> Combatant:
	if key == "":
		return null
	for u in sim.all_units() + sim.back_row + sim.support + sim.enemy_queue:
		if u.key == key:
			return u
	return null


## Queues one batch of actions (ultimates first, then the turn move) and resolves it.
## Returns false if any action was refused: the batch is then rejected as a whole.
static func apply(sim: BattleSim, batch: Array) -> bool:
	for d: Dictionary in batch:
		var actor := unit_by_key(sim, d["a"])
		var target := unit_by_key(sim, d["t"])
		if actor == null:
			return false
		var ok := false
		match d["k"]:
			"ult":
				ok = sim.queue_ultimate(actor, target)
			"move":
				var move: MoveData = null
				for m in actor.turn_moves():
					if str(m.id) == d["m"]:
						move = m
				ok = move != null and actor == sim.current_actor() and sim.queue_move(move, target)
			"skip":
				ok = actor == sim.current_actor()
				if ok:
					sim.skip_turn()
					return true
			"replace":
				ok = sim.queue_replacement(actor)
		if not ok:
			sim.action_queue.clear()
			return false
	sim.resolve_all()
	return true


## Everything that decides the future of the battle, in a fixed order, hashed.
## Floats are written exactly by var_to_bytes, so any drift shows up.
static func checksum(sim: BattleSim) -> String:
	var parts: Array = [PROTOCOL, sim.turn_number, sim.skill_points, sim.outcome, sim.rng.state]
	for u in sim.all_units() + sim.back_row + sim.support:
		parts.append([u.key, u.hp, u.energy, u.action_value, u.statuses.size(), u.in_back_row])
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(parts))
	return ctx.finish().hex_encode().substr(0, 16)


## A stand-in for a human: picks a batch for the current hero.
## style "first": first usable move, first target. "last": last usable move, last target.
static func choose(sim: BattleSim, style: String) -> Array:
	var actor := sim.current_actor()
	var batch: Array = []
	if sim.can_ultimate(actor):
		var ult := sim.ultimate_of(actor)
		var ts := sim.valid_targets_for(actor, ult)
		batch.append(act("ult", actor, ult, ts[0] if ult.needs_target_choice() else null))
	var moves := sim.usable_actions()
	if moves.is_empty():
		batch.append(act("skip", actor))
		return batch
	var move: MoveData = moves[0] if style == "first" else moves[-1]
	var targets := sim.valid_targets(move)
	var target: Combatant = null
	if move.needs_target_choice() and not targets.is_empty():
		target = targets[0] if style == "first" else targets[-1]
	batch.append(act("move", actor, move, target))
	return batch


## Plays the non-player parts (enemy and assist turns) until a human must choose
## or the battle ends. Deterministic, so both machines do it on their own.
static func run_auto(sim: BattleSim) -> void:
	var guard := 500
	while not sim.is_over() and guard > 0:
		guard -= 1
		if sim.needs_replacement():
			return
		if sim.is_player_turn():
			return
		sim.run_auto_turn()
