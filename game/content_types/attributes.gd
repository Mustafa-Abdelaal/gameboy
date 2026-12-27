class_name Attributes
extends RefCounted
## The names of the elements, classes and combat types (docs/plans/attributes.md). Names only:
## what they do to damage is data (BalanceConfig and ClassTable).

const ELEMENTS: Array[StringName] = [&"fire", &"water", &"earth", &"wind", &"lightning", &"ice", &"light", &"dark", &"cosmic", &"arcane"]
const CLASSES: Array[StringName] = [&"saber", &"archer", &"lancer", &"rider", &"caster", &"assassin", &"berserker", &"shielder",
		&"ruler", &"avenger", &"alter_ego", &"moon_cancer", &"foreigner", &"pretender", &"beast"]
## A class only enemies may have.
const ENEMY_ONLY_CLASS := &"beast"
const COMBAT_TYPES: Array[StringName] = [&"physical", &"magical"]


## Whether one of `elements` is on the weakness list.
static func matches(elements: Array[StringName], weaknesses: Array[StringName]) -> bool:
	for element in elements:
		if weaknesses.has(element):
			return true
	return false
