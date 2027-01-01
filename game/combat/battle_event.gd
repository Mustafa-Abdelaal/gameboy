class_name BattleEvent
extends RefCounted
## Something that happened in a battle. The sim returns lists of these; the
## battle scene plays them back in order. Which fields are set depends on type:
##
## TURN_STARTED          source = unit whose turn it is
## ACTION_USED           source = user, move, targets = everyone it affects
## DAMAGE_DEALT          source = attacker, target, amount, is_crit, hit_index, value = target HP after
##                       (one event per hit, also for a 0 hit), hit_tier (index into HitTierBands, from the move's
##                       impact minus the target's poise), delivery (MoveData.Delivery), attacker_size, weakness (the hit's element is on
##                       the target's list), class_multiplier and type_multiplier (1.0 = no advantage either way)
## HIT_RETARGETED        source = attacker, target = the new target the remaining hits go to
## ENEMY_ENTERED         target = a queued enemy that stepped onto the field (its slot is target.slot)
## HEALED                source = healer, target, amount (HP actually restored), value = HP after
## UNIT_DEFEATED         source = attacker, target = defeated unit; for a killing hit also move, delivery,
##                       attacker_size and hit_tier of that hit (a damage-over-time kill leaves them at the defaults)
## SKILL_POINTS_CHANGED  amount = change, value = new total
## ENERGY_CHANGED        target = unit, amount = change, value = new energy
## BATTLE_ENDED          outcome
## SWAPPED               source = hero that went to the back row, target = hero that came to the front.
##                       amount = 0 for a swap on the hero's turn, 1 for a free replacement after a defeat
## REPLACEMENT_NEEDED    source = defeated front-row hero whose place is empty; the player must call
##                       sim.queue_replacement(back_row_unit) (sim.needs_replacement() is true)
## TURN_SKIPPED          source = unit that had no usable action and lost its turn
## STATUS_APPLIED        source = caster, target = holder, status = the ActiveStatus (live object),
##                       amount = stack count now, value = turns left. Also sent when a status is refreshed.
## STATUS_EXPIRED        target = holder, status = the removed ActiveStatus (timed out, or a shield used up)
## DOT_TICK              source = caster, target = holder, amount = damage that reached HP, value = HP after,
##                       status. Start of the holder's turn. Not "damage dealt" for heal-from-damage.
## SHIELD_ABSORBED       target = holder, amount = damage the shield soaked, value = pool left, status.
##                       Comes just before the DAMAGE_DEALT or DOT_TICK of the same hit (whose amount is what got past it)
## STATUS_TICKED        target = holder, status, value = turns left (a status counted down at the end of the holder's turn but
##                       did not expire; lets the screen keep its turn counts in step)
## SUPPORT_CHARGED       source = supporter, amount = charge gained, value = its charge now. Right after the
##                       move that charged it (before any SUPPORT_FIRED). Never sent for permanent supporters.
## SUPPORT_FIRED         source = supporter, move = its support skill, amount = charge before spending,
##                       value = charge after spending one bar, targets = who it affects (never empty: with
##                       nobody to use it on the bar stays full and there is no event). A normal ACTION_USED
##                       (source = supporter) and the usual damage/heal events follow.
##                       Several in a row when the charge covers several bars.
## BOSS_PHASE_STARTED    source = boss, amount = index in EnemyData.phases (0 = first phase after the opening),
##                       value = hp_threshold percent, phase = the BossPhase (read its stat multipliers, summons,
##                       heal_share, shield). Then, in this order, the effects: ENEMY_ENTERED per summon (one each, like a wave),
##                       HEALED, STATUS_APPLIED (the shield; both have move = null). Stats and the move set have already changed.
## BOSS_TELEGRAPH        source = boss, target = the marked front-row hero (null when it hits everyone), move = the big attack, amount = damage
##                       that breaks it (HP), value = boss turns until it fires. The boss does nothing else that turn.
##                       Sent again with the new target when the marked hero is defeated.
## BOSS_BREAK            source = boss, move, amount = damage dealt since the telegraph, value = the break threshold (HP).
##                       The attack is cancelled; the boss's next turn is a TURN_SKIPPED.
## FOLLOW_UP_TURN        source = the hero that landed the breaking hit and now takes an extra turn. Comes right before
##                       that hero's TURN_STARTED (docs/adr/0006).
## STATUS_CLEANSED      source = caster, target = holder, amount = how many bad statuses were removed (one STATUS_EXPIRED
##                       per removed status comes just before it), effect = the CleanseEffect (its pop text)
## LAYER_LOST            target = enemy, amount = layers left, value = its most layers. Right after the DAMAGE_DEALT of the hit
## LAYERS_BROKEN         target = enemy. Right after the LAYER_LOST of the last layer; its next turn is pushed back
## LAYERS_REFILLED       target = enemy, amount = layers it has again. Right after the TURN_STARTED of its delayed turn
## TRANSFORMED           source and target = the hero that changed to its changed moves, move = the move that did it
## FOLLOW_UP_ATTACK      source = the hero whose follow-up attack fires, move, target = the enemy it picked (null when the move
##                       needs no pick), targets = everyone it affects. A normal ACTION_USED and its hits follow.
## FOLLOW_UP_POINTS      source = the hero, move = the follow-up's move, amount = change (negative when it fires),
##                       value = its points now
## COUNTER_CHANGED       source = the hero whose own counter changed, amount = change, value = its points now. move = the
##                       move that spent them (right after its ACTION_USED), null when points came in or went back to the
##                       start value after a defeat. Never sent for a change of 0
## TURN_SKIPPED has amount 1 when the unit was stunned, else 0.
## A telegraphed attack that fires is a normal ACTION_USED (source = boss) with the usual damage events;
## one that finds no target (marked hero swapped out) is a TURN_SKIPPED.

enum Type {
	TURN_STARTED,
	ACTION_USED,
	DAMAGE_DEALT,
	HEALED,
	UNIT_DEFEATED,
	SKILL_POINTS_CHANGED,
	ENERGY_CHANGED,
	BATTLE_ENDED,
	TURN_SKIPPED,
	HIT_RETARGETED,
	ENEMY_ENTERED,
	SWAPPED,
	REPLACEMENT_NEEDED,
	STATUS_APPLIED,
	STATUS_EXPIRED,
	DOT_TICK,
	SHIELD_ABSORBED,
	STATUS_TICKED,
	SUPPORT_CHARGED,
	SUPPORT_FIRED,
	BOSS_PHASE_STARTED,
	BOSS_TELEGRAPH,
	BOSS_BREAK,
	FOLLOW_UP_TURN,
	STATUS_CLEANSED,
	LAYER_LOST,
	LAYERS_BROKEN,
	LAYERS_REFILLED,
	TRANSFORMED,
	FOLLOW_UP_ATTACK,
	FOLLOW_UP_POINTS,
	COUNTER_CHANGED,
}

var type: Type
var source: Combatant
var target: Combatant
var targets: Array[Combatant] = []
var move: MoveData
var amount: int
var value: int
var is_crit: bool
## DAMAGE_DEALT: see the list above.
var weakness := false
var class_multiplier := 1.0
var type_multiplier := 1.0
## DAMAGE_DEALT, UNIT_DEFEATED: tier of the hit (0 = lowest), how the move travels, and the attacker's size class.
var hit_tier: int = 0
var delivery: MoveData.Delivery = MoveData.Delivery.MELEE
var attacker_size: StringName = &"normal"
## STATUS_APPLIED: the shield pool at that moment (0 for other statuses), so the screen need not read the live status.
var pool: int
## Status events: the status concerned.
var status: ActiveStatus
## Which hit of the move this is (0 = first).
var hit_index: int
## BOSS_PHASE_STARTED: the phase that began.
var phase: BossPhase
## STATUS_CLEANSED: the effect that did it.
var effect: EffectData
var outcome: BattleSim.Outcome = BattleSim.Outcome.ONGOING


func _init(event_type: Type) -> void:
	type = event_type


## One line of text, for logs and for comparing two battles in tests.
func describe() -> String:
	var parts: PackedStringArray = [Type.keys()[type]]
	if source != null:
		parts.append("src=" + source.key)
	if target != null:
		parts.append("tgt=" + target.key)
	if not targets.is_empty():
		var keys := PackedStringArray()
		for t in targets:
			keys.append(t.key)
		parts.append("tgts=" + ",".join(keys))
	if move != null:
		parts.append("move=" + String(move.id))
	match type:
		Type.DAMAGE_DEALT, Type.HEALED, Type.SKILL_POINTS_CHANGED, Type.ENERGY_CHANGED, \
		Type.DOT_TICK, Type.SHIELD_ABSORBED, Type.STATUS_APPLIED, Type.SUPPORT_CHARGED, Type.SUPPORT_FIRED, \
			Type.BOSS_PHASE_STARTED, Type.BOSS_TELEGRAPH, Type.BOSS_BREAK, Type.STATUS_CLEANSED, Type.LAYER_LOST, \
			Type.LAYERS_BROKEN, Type.LAYERS_REFILLED, Type.TURN_SKIPPED, Type.FOLLOW_UP_POINTS, \
			Type.COUNTER_CHANGED:
			parts.append("amount=%d value=%d hit=%d" % [amount, value, hit_index])
	if status != null:
		parts.append("status=" + status.display_name())
	if is_crit:
		parts.append("crit")
	if type == Type.BATTLE_ENDED:
		parts.append(BattleSim.Outcome.keys()[outcome])
	return " ".join(parts)
