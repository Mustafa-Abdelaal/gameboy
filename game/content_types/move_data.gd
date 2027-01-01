class_name MoveData
extends Resource
## One move a character or enemy can use: a basic, light, heavy or ultimate.
## Costs and gains are data; what it does is its list of effects, and each
## effect names its own target and timing (see EffectData).

## ASSIST is retired: the back row plays the normal light and heavy. It stays in the list because files save
## a kind as its place in it. New kinds go at the end.
## SIGNATURE is the extra move a weapon gives its owner (spec 05); it is a normal turn move.
## FOLLOW_UP is the move of a FollowUpAttack; nobody picks it.
enum Kind { BASIC, LIGHT, HEAVY, ULTIMATE, ASSIST, SUPPORT, SIGNATURE, FOLLOW_UP }
## What fills a charging support skill's bar (docs/adr/0004). NONE = not a charging skill.
## Only front-row and back-row moves count, never enemy moves or support skills.
## HITS_LANDED: every hit (one DAMAGE_DEALT event). BASIC_USED, LIGHT_USED, HEAVY_USED: once per use,
## whatever the hit count. DAMAGE_DEALT: HP damage dealt. ENEMIES_DEFEATED: enemies the move defeated.
enum ChargeSource { NONE, HITS_LANDED, BASIC_USED, LIGHT_USED, HEAVY_USED, DAMAGE_DEALT, ENEMIES_DEFEATED }
## Whom the player (or the enemy AI) must pick for this move, at most one:
## NONE (nothing to pick), OPPONENT (one unit on the other side) or ALLY.
enum Pick { NONE, OPPONENT, ALLY }
## How the attack travels, for animation choices (spec 06). Only names are used in saved maps.
enum Delivery { MELEE, PROJECTILE, AREA, MAGIC }
const DELIVERY_NAMES: Array[StringName] = [&"melee", &"projectile", &"area", &"magic"]

@export var id: StringName
@export var display_name: String
## Shorter name for the action button when the full one does not fit (empty = display_name).
@export var short_name: String
@export_multiline var description: String
@export var kind: Kind = Kind.BASIC
## Optional square skill icon for the action button (empty = the drawn symbol).
@export var icon: Texture2D
## Change to the party's shared skill points when used: positive gains,
## negative spends (and the move can't be used without enough). Ignored for enemies.
@export var skill_point_change: int = 0
## Energy the user gains after using it.
@export var energy_gain: int = 0
## Energy needed to use it, spent on use (for ultimates).
@export var energy_cost: int = 0
## Points of the user's own counter (CharacterData.counter) needed to use it, spent on use. 0 = needs none.
@export var counter_cost: int = 0
## Spends every counter point the user holds, not only `counter_cost` (which is then only the least it needs).
@export var empties_counter: bool = false
@export var pick: Pick = Pick.NONE
## The elements this move's hits carry. Empty (the normal case) = the user's elements.
@export var elements: Array[StringName] = []
@export_group("Animation (visual only)")
## How hard each hit lands (spec 06); 10 is only the default, real values are in content/moves. The target's poise is taken off it to find the hit tier.
@export var impact: int = 10  # tune-ok
@export var delivery: Delivery = Delivery.MELEE
@export_group("")
@export_group("Support skill (kind SUPPORT only)")
## NONE with kind SUPPORT = a permanent buff (effects are SupportBuff). Otherwise a charging skill.
@export var charge_source: ChargeSource = ChargeSource.NONE
## Charge added per counted event (per hit, per use, per damage point, per defeat).
@export var charge_per_event: int = 0
## The bar size: the skill fires each time the charge reaches this; the rest carries over.
@export var charge_needed: int = 0
@export_group("")
## Applied in order. Per-hit effects run once per hit, then once-per-move effects run.
@export var effects: Array[EffectData] = []


func is_charging_support() -> bool:
	return kind == Kind.SUPPORT and charge_source != ChargeSource.NONE


## True when using it takes points off the user's own counter.
func uses_counter() -> bool:
	return counter_cost > 0 or empties_counter


## How many hits the move has: the most hits any of its damage effects has.
func hit_count() -> int:
	var count := 0
	for effect in effects:
		if effect != null:
			count = maxi(count, effect.hit_count())
	return count


## True when some effect aims at the unit the player picked.
func uses_picked_target() -> bool:
	for effect in effects:
		if effect != null and effect.target == EffectData.Target.PICKED:
			return true
	return false


func needs_target_choice() -> bool:
	return pick != Pick.NONE


func targets_opponents() -> bool:
	return pick == Pick.OPPONENT


func delivery_name() -> StringName:
	return DELIVERY_NAMES[delivery]
