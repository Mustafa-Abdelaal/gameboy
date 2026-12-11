class_name EffectContext
extends RefCounted
## The toolkit an effect gets while a skill resolves: who cast it, the balance
## numbers, the seeded random number generator, and helpers that change HP or
## energy and record the matching BattleEvents. Effects compute amounts; these
## helpers apply them, so every effect follows the same rules.

var caster: Combatant
var skill: SkillData
var balance: BalanceConfig
var rng: RandomNumberGenerator
var events: Array[BattleEvent] = []


func _init(
	caster_unit: Combatant,
	used_skill: SkillData,
	balance_config: BalanceConfig,
	random: RandomNumberGenerator,
	event_list: Array[BattleEvent]
) -> void:
	caster = caster_unit
	skill = used_skill
	balance = balance_config
	rng = random
	events = event_list


## Damage left after the target's defense:
## raw * (1 - defense / (defense + defense_constant)).
static func mitigate(raw: float, defense: float, balance_config: BalanceConfig) -> float:
	var denominator := defense + balance_config.defense_constant
	if denominator <= 0:
		return raw
	return raw * (1.0 - defense / denominator)


## Rolls a critical hit (if allowed), applies defense and the minimum, takes
## the HP, gives the target energy for being hit, and records the events.
## Returns the damage dealt.
func deal_damage(target: Combatant, raw: float, can_crit: bool = true) -> int:
	if not target.is_alive():
		return 0
	var crit := false
	if can_crit and rng.randf() < balance.base_crit_chance:
		crit = true
		raw *= balance.base_crit_multiplier
	var amount := maxi(roundi(mitigate(raw, target.defense, balance)), balance.minimum_damage)
	target.hp = maxi(target.hp - amount, 0)
	var ev := BattleEvent.new(BattleEvent.Type.DAMAGE_DEALT)
	ev.source = caster
	ev.target = target
	ev.skill = skill
	ev.amount = amount
	ev.value = target.hp
	ev.is_crit = crit
	events.append(ev)
	if target.is_alive():
		change_energy(target, balance.energy_on_hit_taken)
	else:
		var defeated := BattleEvent.new(BattleEvent.Type.UNIT_DEFEATED)
		defeated.source = caster
		defeated.target = target
		events.append(defeated)
	return amount


## Restores HP, never above max HP. Records the HP actually restored.
func heal(target: Combatant, raw: float) -> int:
	if not target.is_alive():
		return 0
	var restored := mini(maxi(roundi(raw), 0), target.max_hp - target.hp)
	target.hp += restored
	var ev := BattleEvent.new(BattleEvent.Type.HEALED)
	ev.source = caster
	ev.target = target
	ev.skill = skill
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
