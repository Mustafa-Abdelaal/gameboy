class_name WeaponLookConfig
extends Resource
## Stand-in shapes for the run weapon in a hero's hand (hub board and battle): at most one WeaponClassLook
## per weapon class, plus the rank glint. A class with no look draws nothing, so the hero keeps their own
## weapon model (what ships: every run hero brings their real one). One file: content/presentation/weapon_looks.tres.

@export var id: StringName
@export var looks: Array[WeaponClassLook] = []
## Hand bone names tried after the skin's own `hand_bone` (skeletons differ between model families).
@export var fallback_hand_bones: Array[StringName] = []
## Each rank above 1 grows the weapon by this share (a visible hint of the rank).
@export var rank_size_growth: float = 0.0


func look_for(weapon_class: StringName) -> WeaponClassLook:
	for look in looks:
		if look != null and look.weapon_class == weapon_class:
			return look
	return null


## Problems found, empty when fine.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	for cls in WeaponData.CLASSES:
		var look := look_for(cls)
		if look != null:
			var p := look.validate()
			if not p.is_empty():
				problems.append("weapon_looks %s: %s" % [cls, p])
	if fallback_hand_bones.is_empty():
		problems.append("weapon_looks: fallback_hand_bones is empty")
	if rank_size_growth < 0.0:
		problems.append("weapon_looks: rank_size_growth must not be negative")
	return problems
