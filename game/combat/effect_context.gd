class_name EffectContext
extends RefCounted
## The toolkit an effect gets while a move resolves: who cast it, who it is
## aimed at, the balance numbers, the seeded random number generator, and
## helpers that change HP or energy and record the matching BattleEvents.

var caster: Combatant
var move: MoveData
var balance: BalanceConfig
var rng: RandomNumberGenerator
var events: Array[BattleEvent] = []
var allies: Array[Combatant]
var opponents: Array[Combatant]
## The unit the player picked (null when the move needs no pick). Moves to a
## random living opponent when the picked one has died mid-move.
var picked: Combatant
## Damage dealt so far by the current hit, over all targets.
var hit_damage: int = 0
## Damage that reached HP per target: during the current hit, and over the whole move.
var hit_damage_to := {}
var move_damage_to := {}
## BattleSim.turn_number while the move resolves (statuses do not count down on the turn they were applied).
var turn_number: int = 0
## Set by BattleSim: adds skill points to the squad pool (and records the event).
var skill_points_giver := Callable()
## Set by BattleSim: the band limits for the hit tier on DAMAGE_DEALT events (null = tier 0).
var hit_bands: HitTierBands


func _init(
	caster_unit: Combatant,
	used_move: MoveData,
	balance_config: BalanceConfig,
	random: RandomNumberGenerator,
	event_list: Array[BattleEvent],
	ally_units: Array[Combatant],
	opponent_units: Array[Combatant],
	picked_unit: Combatant
) -> void:
	caster = caster_unit
	move = used_move
	balance = balance_config
	rng = random
	events = event_list
	allies = ally_units
	opponents = opponent_units
	picked = picked_unit


## Call before each hit: resets the hit's damage total, and if the picked
## opponent is dead sends the rest of the move to a random living opponent, a taunting
## one if there is any (recorded as HIT_RETARGETED). With none left the picked target is null and
## the remaining hits are lost.
func begin_hit() -> void:
	hit_damage = 0
	hit_damage_to = {}
	if move.pick != MoveData.Pick.OPPONENT or (picked != null and picked.is_alive()):
		return
	var alive := opponents.filter(func(u: Combatant) -> bool: return u.is_alive())
	if alive.is_empty():
		picked = null
		return
	var taunters := alive.filter(func(u: Combatant) -> bool: return u.has_taunt())
	if not taunters.is_empty():
		alive = taunters
	picked = alive[rng.randi_range(0, alive.size() - 1)]
	var ev := BattleEvent.new(BattleEvent.Type.HIT_RETARGETED)
	ev.source = caster
	ev.target = picked
	ev.move = move
	events.append(ev)


## The living units this effect applies to right now.
func targets_for(effect: EffectData) -> Array[Combatant]:
	var result: Array[Combatant] = []
	match effect.target:
		EffectData.Target.PICKED:
			if picked != null and picked.is_alive():
				result.append(picked)
		EffectData.Target.ALL_ENEMIES:
			result.assign(opponents.filter(func(u: Combatant) -> bool: return u.is_alive()))
		EffectData.Target.ALL_ALLIES:
			result.assign(allies.filter(func(u: Combatant) -> bool: return u.is_alive()))
		EffectData.Target.CASTER:
			if caster.is_alive():
				result.append(caster)
	return result


## Damage left after the target's defense:
## raw * (1 - defense / (defense + defense_constant)).
static func mitigate(raw: float, defense: float, balance_config: BalanceConfig) -> float:
	var denominator := defense + balance_config.defense_constant
	if denominator <= 0:
		return raw
	return raw * (1.0 - defense / denominator)


## The elements a hit of `used` by `attacker` carries: the move's own, else the attacker's.
static func elements_of(attacker: Combatant, used: MoveData) -> Array[StringName]:
	if used != null and not used.elements.is_empty():
		return used.elements
	return attacker.elements


static func hits_weakness(attacker: Combatant, used: MoveData, target: Combatant) -> bool:
	return Attributes.matches(elements_of(attacker, used), target.weaknesses)


## The layers left after one hit that leaves the target standing: a weakness hit takes one.
static func layers_after(layers: int, weak: bool) -> int:
	return maxi(layers - 1, 0) if weak else layers


## How many layers `used` would take from `target` (an opponent of `attacker`, as the picked one),
## changing nothing. It assumes the target survives every hit: a hit that kills takes no layer, and
## hits that move on to another enemy after that are not counted.
static func layers_removed(attacker: Combatant, used: MoveData, target: Combatant) -> int:
	if used == null or target.is_party() == attacker.is_party() or not target.is_alive():
		return 0
	var weak := hits_weakness(attacker, used, target)
	var left := target.layers
	for hit in used.hit_count():
		for effect in used.effects:
			if effect is DamageEffect and hit < effect.hit_count() \
					and (effect.target == EffectData.Target.PICKED or effect.target == EffectData.Target.ALL_ENEMIES):
				left = layers_after(left, weak)
	return target.layers - left


static func class_multiplier(attacker: Combatant, target: Combatant, balance_config: BalanceConfig) -> float:
	if balance_config.class_table == null:
		return 1.0
	return balance_config.class_table.multiplier(attacker.combat_class, target.combat_class)


static func type_multiplier(attacker: Combatant, target: Combatant, balance_config: BalanceConfig) -> float:
	if attacker.combat_type.is_empty() or target.combat_type.is_empty() or attacker.combat_type == target.combat_type:
		return 1.0
	return balance_config.combat_type_bonus


## One hit: crit roll, percentage defense, the target's flat damage cut, the
## toughness or broken multiplier, class, combat type, the caster's "deals more"
## and the target's "takes more" statuses, then
## rounding (never below the minimum). Takes the HP, gives the target energy
## for being hit, and records one DAMAGE_DEALT event (also when the hit does 0).
## Returns the damage dealt.
func deal_damage(target: Combatant, raw: float, can_crit: bool = true, hit_index: int = 0) -> int:
	if not target.is_alive():
		return 0
	var crit := false
	var chance := caster.crit_chance if caster.crit_chance >= 0 else balance.base_crit_chance
	var multiplier := caster.crit_damage if caster.crit_damage >= 0 else balance.base_crit_multiplier
	if can_crit and rng.randf() < chance:
		crit = true
		raw *= multiplier
	var after_defense := mitigate(raw, target.effective_defense(), balance) - target.flat_damage_cut
	if target.layers > 0:
		after_defense *= balance.layer_damage_multiplier
	elif target.is_broken():
		after_defense *= balance.break_damage_multiplier
	var by_class := class_multiplier(caster, target, balance)
	var by_type := type_multiplier(caster, target, balance)
	var weak := hits_weakness(caster, move, target)
	after_defense *= by_class * by_type * caster.damage_dealt_multiplier() * target.damage_taken_multiplier()
	var amount := maxi(target.reduced(roundi(maxf(after_defense, 0.0))), balance.minimum_damage)
	var through := target.soak(amount, events)
	target.hp = maxi(target.hp - through, 0)
	hit_damage += through
	hit_damage_to[target] = hit_damage_to.get(target, 0) + through
	move_damage_to[target] = move_damage_to.get(target, 0) + through
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = caster
	ev.target = target
	ev.move = move
	ev.amount = through
	ev.value = target.hp
	ev.is_crit = crit
	ev.hit_index = hit_index
	ev.weakness = weak
	ev.class_multiplier = by_class
	ev.type_multiplier = by_type
	ev.delivery = move.delivery if move != null else MoveData.Delivery.MELEE
	ev.attacker_size = caster.size_class
	ev.hit_tier = AnimationResolver.tier_for(move.impact if move != null else 0, target.poise, hit_bands)
	events.append(ev)
	if target.is_alive():
		change_energy(target, balance.energy_on_hit_taken)
		if weak:
			_lose_layer(target)
	else:
		var defeated := BattleEvent.new(BattleEvent.Type.UNIT_DEFEATED)
		defeated.source = caster
		defeated.target = target
		defeated.move = ev.move
		defeated.delivery = ev.delivery
		defeated.attacker_size = ev.attacker_size
		defeated.hit_tier = ev.hit_tier
		events.append(defeated)
		target.statuses.clear()
	return through


## A hit on a weakness takes one shield layer. The last one breaks the unit: its next turn is pushed
## back and it takes more damage until that turn starts (BattleSim then refills the layers).
func _lose_layer(target: Combatant) -> void:
	if target.layers <= 0:
		return
	target.layers = layers_after(target.layers, true)
	var lost := BattleEvent.new(BattleEvent.Type.LAYER_LOST)
	lost.source = caster
	lost.target = target
	lost.amount = target.layers
	lost.value = target.layers_max
	events.append(lost)
	if target.layers > 0:
		return
	target.broken = true
	target.action_value += balance.break_delay * balance.action_value_base / target.effective_speed()
	var broke := BattleEvent.new(BattleEvent.Type.LAYERS_BROKEN)
	broke.source = caster
	broke.target = target
	events.append(broke)


## Restores HP, never above max HP. Records the HP actually restored.
func heal(target: Combatant, raw: float) -> int:
	if not target.is_alive():
		return 0
	var restored := mini(maxi(roundi(raw), 0), target.max_hp - target.hp)
	target.hp += restored
	var ev := BattleEvent.new(BattleEvent.Type.HEALED)
	ev.source = caster
	ev.target = target
	ev.move = move
	ev.amount = restored
	ev.value = target.hp
	events.append(ev)
	return restored


## Adds (or with a negative delta, spends) energy, kept between 0 and max.
## Records an event only when the value really changed.
func change_energy(unit: Combatant, delta: int) -> void:
	var before := unit.energy
	unit.energy = clampi(unit.energy + delta, 0, unit.max_energy)
	if unit.energy == before:
		return
	var ev := BattleEvent.new(BattleEvent.Type.ENERGY_CHANGED)
	ev.target = unit
	ev.amount = unit.energy - before
	ev.value = unit.energy
	events.append(ev)


## Switches a hero to its changed moves (TransformEffect); nothing happens the second time.
func transform(unit: Combatant) -> void:
	if unit.transform():
		var ev := BattleEvent.new(BattleEvent.Type.TRANSFORMED)
		ev.source = unit
		ev.target = unit
		ev.move = move
		events.append(ev)


## Gives the squad skill points (SkillPointsEffect).
func give_skill_points(amount: int) -> void:
	if skill_points_giver.is_valid():
		skill_points_giver.call(amount)


## Whether a status effect may land on `target` now. Per-hit statuses need the
## current hit to have dealt damage to the target (for a target that is not
## being hit, such as a buff on the caster's side, damage by the hit anywhere).
## Once-per-move statuses with needs_damage need some hit of the move to have
## dealt damage to the target. Others always land.
func status_may_land(effect: StatusEffect, target: Combatant) -> bool:
	var per_hit := effect.timing == EffectData.Timing.PER_HIT
	if not per_hit and not effect.needs_damage:
		return true
	var dealt: int = hit_damage_to.get(target, 0) if per_hit else move_damage_to.get(target, 0)
	if per_hit and dealt <= 0 and not opponents.has(target):
		dealt = hit_damage
	return dealt > 0


## Puts the status on `target` (or refreshes it) and records STATUS_APPLIED.
func apply_status(target: Combatant, effect: StatusEffect) -> void:
	if not target.is_alive():
		return
	var amount := effect.amount_for(self, target)
	var speed_before := target.effective_speed()
	var active := target.find_status(effect)
	if active == null:
		active = ActiveStatus.new(effect, caster, turn_number)
		active.amount = amount
		target.statuses.append(active)
	else:
		effect.refresh(active, amount, turn_number)
		active.caster = caster
	target.rescale_wait(speed_before)
	var ev := BattleEvent.new(BattleEvent.Type.STATUS_APPLIED)
	ev.source = caster
	ev.target = target
	ev.move = move
	ev.status = active
	ev.amount = active.stacks
	ev.value = active.turns_left
	ev.pool = active.shield_pool()
	events.append(ev)


## Removes bad statuses from `target`, oldest first: all of them, or at most effect.count.
## One STATUS_EXPIRED per removed status, then one STATUS_CLEANSED (only if something went).
func cleanse(target: Combatant, effect: CleanseEffect) -> void:
	if not target.is_alive():
		return
	var speed_before := target.effective_speed()
	var removed := 0
	for s in target.statuses.duplicate():
		if effect.count > 0 and removed >= effect.count:
			break
		if s.is_good():
			continue
		target.statuses.erase(s)
		removed += 1
		var gone := BattleEvent.new(BattleEvent.Type.STATUS_EXPIRED)
		gone.target = target
		gone.status = s
		events.append(gone)
	if removed == 0:
		return
	target.rescale_wait(speed_before)
	var ev := BattleEvent.new(BattleEvent.Type.STATUS_CLEANSED)
	ev.source = caster
	ev.target = target
	ev.move = move
	ev.amount = removed
	ev.effect = effect
	events.append(ev)
