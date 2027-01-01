class_name Combatant
extends RefCounted
## One unit in a battle, with its own copy of the stats. The CharacterData or
## EnemyData it came from is never changed.

enum Team { PARTY, ENEMY }

## Unique within one battle, for example "party_0_saber". Stable for the
## whole battle, so the scene can map it to its model node.
var key: String
var team: Team
## Battle position within its side, 0 = first.
var slot: int
## The CharacterData or EnemyData the stats came from. Read only.
var data: Resource
var display_name: String
## How it looks. A skin with a base is joined with it here, so everybody who reads a unit's skin sees the whole look.
## To send a hero in with another of its looks, set this after from_character().
var skin: SkinData:
	set(value):
		skin = value.worn() if value != null else null

var max_hp: int
var hp: int
var attack: int
var defense: int
var speed: int
var max_energy: int
var energy: int

## Heroes: basic, light, heavy, ultimate, plus a weapon's SIGNATURE move when its owner holds it. Enemies: their moves.
var moves: Array[MoveData] = []
## Enemies only: the move rows (weight and target rule) the AI picks from.
var enemy_entries: Array[EnemyMoveEntry] = []
## Taken off every hit after percentage defense.
var flat_damage_cut: int = 0
## Attributes (docs/plans/attributes.md): heroes have elements, enemies have weaknesses.
var elements: Array[StringName] = []
var weaknesses: Array[StringName] = []
var combat_class: StringName
var combat_type: StringName
## Hit weight shrugged off and size class (spec 06, animation only).
var poise: int = 0
var size_class: StringName = &"normal"
## Own crit numbers; negative means use the BalanceConfig ones.
var crit_chance: float = -1.0
var crit_damage: float = -1.0
## Lower acts sooner. Managed by BattleSim.
var action_value: float
## Heroes: true after a TransformEffect, until the battle ends. Change it only through transform().
var transformed := false
## True while the unit stands in the back row. Managed by BattleSim.
var in_back_row := false
## Heroes: the next back-row turn uses heavy instead of light. Managed by BattleSim, starts at light each fight.
var back_row_heavy_next := false
## True for a character standing in the support zone (never takes turns, never targeted).
var in_support := false
## Heroes: the support skill (not in `moves`), or null.
var support_skill: MoveData
## Heroes: the attacks they make by themselves, and the points each has now (same index). BattleSim manages the points.
var follow_ups: Array[FollowUpAttack] = []
var follow_up_points: Array[int] = []
## Heroes: their own counter (null = none; also in the support zone) and its points now. BattleSim manages the points.
var counter: HeroCounter
var counter_points: int = 0
## Supporters with a charging skill: the bar. Starts at 0 each fight, kept between waves.
var charge: int = 0
## Support buffs on this unit, as shares of the base stat (set by BattleSim, see SupportBuff).
var support_attack_share := 0.0
var support_defense_share := 0.0
## Max HP currently added by support buffs (so the buff is never counted twice).
var support_max_hp_bonus: int = 0
## The least share of its base speed and attack that statuses can leave it, and of a hit that its shields let
## through (from BalanceConfig, set by BattleSim).
var lowest_speed_share := 0.0
var lowest_damage_share := 0.0
## Statuses on this unit, oldest first. Removed on defeat and at the end of a wave.
var statuses: Array[ActiveStatus] = []
## Weapon normal effects (already scaled by rank): BattleSim.adopt_party puts them on the unit as permanent statuses.
var innate_statuses: Array[StatusEffect] = []
## Bosses: how many of the data's phases have started.
var phases_started: int = 0
## Telegraphed attack in progress (BattleSim manages these): the entry being charged, the marked
## hero, own turns left until it fires, damage taken since the telegraph, and whether it was broken.
var charge_entry: EnemyMoveEntry
var charge_marked: Combatant
var charge_left: int = 0
var charge_damage: int = 0
var charge_broken := false
## Shield layers (enemies, from EnemyData.shield_layers): the most, how many are left, and
## whether it is broken (bonus damage until its next turn starts). BattleSim manages them.
var layers_max: int = 0
var layers: int = 0
var broken := false


## Sets the energy to `share` of the maximum (0 to 1), rounded to a whole point.
func fill_energy(share: float) -> void:
	energy = clampi(roundi(max_energy * share), 0, max_energy)


static func from_character(c: CharacterData, slot_index: int, back_row := false) -> Combatant:
	var unit := Combatant.new()
	unit.team = Combatant.Team.PARTY
	unit.slot = slot_index
	unit.in_back_row = back_row
	unit.key = "%s_%d_%s" % ["back" if back_row else "party", slot_index, c.id]
	unit.data = c
	unit.display_name = c.display_name
	unit.skin = c.default_skin
	unit.max_hp = c.max_hp
	unit.hp = c.max_hp
	unit.attack = c.attack
	unit.defense = c.defense
	unit.speed = c.speed
	unit.max_energy = c.max_energy
	unit.energy = 0
	unit.moves = c.all_moves()
	unit.crit_chance = c.crit_chance
	unit.crit_damage = c.crit_damage
	unit.poise = c.poise
	unit.elements = c.elements
	unit.combat_class = c.combat_class
	unit.combat_type = c.combat_type
	unit.support_skill = c.support_skill
	unit.follow_ups = c.follow_ups
	unit.reset_follow_up_points()
	unit.counter = c.counter
	unit.counter_points = c.counter.points_start if c.counter != null else 0
	return unit


## Every follow-up attack back to the points it starts a fight with.
func reset_follow_up_points() -> void:
	follow_up_points.clear()
	for follow_up in follow_ups:
		follow_up_points.append(follow_up.points_start)


## A hero in the support zone: no turns, never targeted.
static func from_supporter(c: CharacterData, slot_index: int) -> Combatant:
	var unit := Combatant.from_character(c, slot_index)
	unit.key = "support_%d_%s" % [slot_index, c.id]
	unit.in_support = true
	unit.counter = null  # supporters collect no points
	unit.counter_points = 0
	return unit


## key_index makes the key unique when a slot is reused by a queued enemy.
static func from_enemy(e: EnemyData, slot_index: int, key_index: int) -> Combatant:
	var unit := Combatant.new()
	unit.team = Combatant.Team.ENEMY
	unit.slot = slot_index
	unit.key = "enemy_%d_%s" % [key_index, e.id]
	unit.data = e
	unit.display_name = e.display_name
	unit.skin = e.skin
	unit.max_hp = e.max_hp
	unit.hp = e.max_hp
	unit.attack = e.attack
	unit.defense = e.defense
	unit.speed = e.speed
	unit.max_energy = 0
	unit.energy = 0
	unit.flat_damage_cut = e.flat_damage_cut
	unit.poise = e.poise
	unit.size_class = e.size_class
	unit.weaknesses = e.weaknesses
	unit.combat_class = e.combat_class
	unit.combat_type = e.combat_type
	unit.layers_max = e.shield_layers
	unit.layers = e.shield_layers
	unit.enemy_entries = e.moves.duplicate()
	for entry in e.moves:
		unit.moves.append(entry.move)
	return unit


func is_charging() -> bool:
	return charge_entry != null


func clear_charge() -> void:
	charge_entry = null
	charge_marked = null
	charge_left = 0
	charge_damage = 0
	charge_broken = false


func is_alive() -> bool:
	return hp > 0


func is_party() -> bool:
	return team == Team.PARTY


## The first move of the given kind, or null.
func move_of_kind(kind: MoveData.Kind) -> MoveData:
	for m in moves:
		if m.kind == kind:
			return m
	return null


## True when a hero has no move in this slot yet: it is locked until the hero changes.
func is_locked(kind: MoveData.Kind) -> bool:
	return data is CharacterData and move_of_kind(kind) == null


## Switches a hero to its changed moves; moves from elsewhere (a weapon's signature) stay. False when it
## already happened or the unit is not a hero.
func transform() -> bool:
	var hero := data as CharacterData
	if transformed or hero == null:
		return false
	transformed = true
	var own := hero.all_moves()
	var extra := moves.filter(func(m: MoveData) -> bool: return not own.has(m))
	moves = hero.changed_moves()
	moves.append_array(extra)
	return true


## The moves a front-row hero or an enemy uses on a turn (not the ultimate).
func turn_moves() -> Array[MoveData]:
	return moves.filter(func(m: MoveData) -> bool: return m.kind != MoveData.Kind.ULTIMATE)


## True when the unit holds the counter points this move needs (most moves need none).
func can_pay_counter(move: MoveData) -> bool:
	return counter_points >= move.counter_cost


## What the computer plays on this hero's turn in the back row: light and heavy in turn, light first. While one
## of them is locked or needs more counter points than the hero has, it is the other, and while both are, the basic.
func back_row_move() -> MoveData:
	var light := _payable(move_of_kind(MoveData.Kind.LIGHT))
	var heavy := _payable(move_of_kind(MoveData.Kind.HEAVY))
	var wanted := heavy if back_row_heavy_next else light
	if wanted == null:
		wanted = light if back_row_heavy_next else heavy
	return wanted if wanted != null else move_of_kind(MoveData.Kind.BASIC)


## The move, or null when there is none or its counter points are missing.
func _payable(move: MoveData) -> MoveData:
	return move if move != null and can_pay_counter(move) else null


func entry_for(move: MoveData) -> EnemyMoveEntry:
	for entry in enemy_entries:
		if entry.move == move:
			return entry
	return null


# --- Statuses ----------------------------------------------------------------

## Attack after statuses: the base `attack` plus the summed stat-change shares of it (never below its floor).
func effective_attack() -> float:
	return maxf(_stat_with_statuses(attack, StatChangeEffect.Stat.ATTACK, support_attack_share), attack * lowest_damage_share)


## Defense after statuses (never below 0).
func effective_defense() -> float:
	return _stat_with_statuses(defense, StatChangeEffect.Stat.DEFENSE, support_defense_share)


## Speed after statuses (never below its floor, nor below 1). Turn order uses this.
func effective_speed() -> float:
	return maxf(maxf(_stat_with_statuses(speed, StatChangeEffect.Stat.SPEED), speed * lowest_speed_share), 1.0)  # tune-ok


## The summed shares of every status that changes `stat`, each stack counted (0.0 = none). No maximum.
func status_share(stat: StatChangeEffect.Stat) -> float:
	var total := 0.0
	for s in statuses:
		var change := s.effect as StatChangeEffect
		if change != null and change.stat == stat:
			total += change.share * s.stacks
	return total


## What every hit this unit makes is multiplied by (1.0 = no status changes it, never below
## lowest_damage_share).
func damage_dealt_multiplier() -> float:
	return maxf(1.0 + status_share(StatChangeEffect.Stat.DAMAGE_DEALT), lowest_damage_share)


## What every hit on this unit, and every tick of damage each turn, is multiplied by (never below
## lowest_damage_share).
func damage_taken_multiplier() -> float:
	return maxf(1.0 + status_share(StatChangeEffect.Stat.DAMAGE_TAKEN), lowest_damage_share)


## After a speed change: the wait left on the timeline shrinks or grows in step,
## so the turn order reacts at once. `old_speed` is effective_speed() from before.
func rescale_wait(old_speed: float) -> void:
	var now := effective_speed()
	if old_speed > 0.0 and not is_equal_approx(old_speed, now):
		action_value *= old_speed / now


## True while a stun status makes this unit lose its turns.
func is_stunned() -> bool:
	for s in statuses:
		if s.effect is StunEffect:
			return true
	return false


func is_broken() -> bool:
	return broken


func _stat_with_statuses(base: int, stat: StatChangeEffect.Stat, support_share := 0.0) -> float:
	var total := support_share
	for s in statuses:
		var change := s.effect as StatChangeEffect
		if change != null and change.stat == stat:
			total += change.share * s.stacks
	return maxf(base * (1.0 + total), 0.0)


## The status that `effect` refreshes (same status), or null.
func find_status(effect: StatusEffect) -> ActiveStatus:
	for s in statuses:
		if effect.matches(s):
			return s
	return null


func has_taunt() -> bool:
	for s in statuses:
		if s.effect is TauntEffect:
			return true
	return false


## For the UI: one dictionary per status (see ActiveStatus.to_info).
func status_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for s in statuses:
		result.append(s.to_info())
	return result


func shield_pool() -> int:
	var total := 0
	for s in statuses:
		total += s.shield_pool()
	return total


## `amount` of damage after the strongest damage_reduction among the active shields, which always lets
## lowest_damage_share through. Call before soak().
func reduced(amount: int) -> int:
	var share := 0.0
	for s in statuses:
		var shield := s.effect as ShieldEffect
		if shield != null:
			share = maxf(share, shield.damage_reduction)
	return roundi(amount * maxf(1.0 - share, lowest_damage_share))


## Lets the shields, oldest first, soak up to `amount` damage. Records SHIELD_ABSORBED (and
## STATUS_EXPIRED when the pool is used up). Returns the damage left for HP.
func soak(amount: int, events: Array[BattleEvent]) -> int:
	var left := amount
	for s in statuses.duplicate():
		if left <= 0:
			break
		if not s.effect is ShieldEffect:
			continue
		var taken := mini(left, roundi(s.amount))
		if taken <= 0:
			continue
		s.amount -= taken
		left -= taken
		var ev := BattleEvent.new(BattleEvent.Type.SHIELD_ABSORBED)
		ev.target = self
		ev.status = s
		ev.amount = taken
		ev.value = s.shield_pool()
		events.append(ev)
		if s.shield_pool() <= 0:
			statuses.erase(s)
			var gone := BattleEvent.new(BattleEvent.Type.STATUS_EXPIRED)
			gone.target = self
			gone.status = s
			events.append(gone)
	return left
