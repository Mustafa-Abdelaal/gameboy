class_name AnimationCondition
extends Resource
## One test on the situation in an AnimationRule ("the attack was a projectile").
## `kind` is a name, not a number, so new kinds can be added later without
## breaking saved files. All fields a kind does not use are ignored.
##   delivery       value = melee, projectile, area or magic
##   hit_tier       min_tier / max_tier = tier indexes (see HitTierBands), -1 = no limit on that side
##   attacker_size  value = normal or huge
##   move           value = a move id
##   weapon_class   value = sword, gun, catalyst or shield_spear (the weapon the holder carries)
##   weapon         value = an exact weapon id

const KIND_DELIVERY := &"delivery"
const KIND_HIT_TIER := &"hit_tier"
const KIND_ATTACKER_SIZE := &"attacker_size"
const KIND_MOVE := &"move"
const KIND_WEAPON_CLASS := &"weapon_class"
const KIND_WEAPON := &"weapon"
const KINDS: Array[StringName] = [KIND_DELIVERY, KIND_HIT_TIER, KIND_ATTACKER_SIZE, KIND_MOVE, KIND_WEAPON_CLASS, KIND_WEAPON]

@export var kind: StringName = KIND_DELIVERY
@export var value: String = ""
@export var min_tier: int = -1
@export var max_tier: int = -1


## True when `context` (see AnimationResolver) satisfies this condition. A kind
## nobody knows (a file from a newer version) never matches.
func matches(context: Dictionary) -> bool:
	match kind:
		KIND_DELIVERY:
			return String(context.get(&"delivery", "")) == value
		KIND_ATTACKER_SIZE:
			return String(context.get(&"attacker_size", "")) == value
		KIND_MOVE:
			return String(context.get(&"move_id", "")) == value
		KIND_WEAPON_CLASS:
			return String(context.get(&"weapon_class", "")) == value and value != ""
		KIND_WEAPON:
			return String(context.get(&"weapon_id", "")) == value and value != ""
		KIND_HIT_TIER:
			if not context.has(&"hit_tier"):
				return false
			var tier: int = context[&"hit_tier"]
			return (min_tier < 0 or tier >= min_tier) and (max_tier < 0 or tier <= max_tier)
	return false


## Problems with the parameters, one line each (empty = fine).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	match kind:
		KIND_DELIVERY:
			if not MoveData.DELIVERY_NAMES.has(value):
				out.append("delivery condition has unknown value '%s'" % value)
		KIND_ATTACKER_SIZE:
			if not EnemyData.SIZE_CLASSES.has(StringName(value)):
				out.append("attacker_size condition has unknown value '%s'" % value)
		KIND_MOVE:
			if value.is_empty():
				out.append("move condition has no move id")
		KIND_WEAPON_CLASS:
			if not WeaponData.CLASSES.has(StringName(value)):
				out.append("weapon_class condition has unknown value '%s'" % value)
		KIND_WEAPON:
			if value.is_empty():
				out.append("weapon condition has no weapon id")
		KIND_HIT_TIER:
			if min_tier < 0 and max_tier < 0:
				out.append("hit_tier condition has no min_tier or max_tier")
			if min_tier >= 0 and max_tier >= 0 and min_tier > max_tier:
				out.append("hit_tier condition has min_tier above max_tier")
		_:
			out.append("unknown condition kind '%s'" % kind)
	return out
