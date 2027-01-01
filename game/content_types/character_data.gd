class_name CharacterData
extends Resource
## A playable hero: stats, the four moves, and the skins it can wear.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
## Weapon class (spec 05): one of WeaponData.CLASSES. Decides whose weapons give this hero their normal effect.
@export var weapon_class: StringName
## True while the character is imported but not yet part of the game's runs and rosters: it has no
## run row and no signature weapon yet, and the content validator skips those two checks for it.
## Set it back to false (or remove the line) when the run row and weapon are added.
@export var pending_roster: bool = false

@export_group("Attributes")
## One or two of Attributes.ELEMENTS, the main one first. None = this hero cannot take toughness off.
@export var elements: Array[StringName] = []
## One of Attributes.CLASSES (empty = no class advantage either way).
@export var combat_class: StringName
## One of Attributes.COMBAT_TYPES (empty = none).
@export var combat_type: StringName
## Ids from BalanceConfig.tags. The battle never reads them.
@export var tags: Array[StringName] = []

@export_group("Stats")
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
## Size of this hero's energy bar (the ultimate's energy_cost must fit in it).
@export var max_energy: int = 0
## Own crit numbers. Negative (the default, -1) means: use the global BalanceConfig.
@export var crit_chance: float = -1.0
@export var crit_damage: float = -1.0
## Hit weight this hero shrugs off (spec 06, animation only): a heavy unit barely flinches.
@export var poise: int = 0

@export_group("Moves")
@export var basic: MoveData
@export var light: MoveData
@export var heavy: MoveData
@export var ultimate: MoveData
## Optional. Either a permanent buff or a charging skill (kind SUPPORT), used while this
## character stands in the support zone. No support skill means it cannot stand there.
@export var support_skill: MoveData
## Attacks this hero makes by itself in the front row, when enough of their triggers happened. Not in all_moves(): there is no button for them.
@export var follow_ups: Array[FollowUpAttack] = []
## Optional. This hero's own pile of points, which its moves can spend (MoveData.counter_cost, empties_counter).
@export var counter: HeroCounter
## The changed state (a TransformEffect switches to it, for the rest of the battle). While a hero has one,
## a slot above may be empty: it is locked until the change. An empty slot here keeps the one above.
@export var changed_basic: MoveData
@export var changed_light: MoveData
@export var changed_heavy: MoveData
@export var changed_ultimate: MoveData
## The hero's own music (an AudioMap key, empty = none): starts with the change, over the battle music, and is
## heard while the hero stands in the front row.
@export var changed_theme: StringName

@export_group("Looks")
@export var default_skin: SkinData
@export var skins: Array[SkinData] = []
## Optional small square portrait for cards and menus (made by tools/make_icons.sh).
## Empty = a coloured square with the first letter (see CharacterIcon).
@export var icon: Texture2D


## True when this character may be placed in the support zone (it has a support skill).
func can_be_support() -> bool:
	return support_skill != null


## True when the hero's default look has a model of its own and move animations.
func is_finished() -> bool:
	if default_skin == null:
		return false
	var skin := default_skin.worn()
	return skin.model_scene != null and not skin.move_anims.is_empty()


## basic, light, heavy, ultimate in that order, leaving out any that are missing.
func all_moves() -> Array[MoveData]:
	var result: Array[MoveData] = []
	for m in [basic, light, heavy, ultimate]:
		if m != null:
			result.append(m)
	return result


## The moves after the change, in the order of all_moves().
func changed_moves() -> Array[MoveData]:
	var out: Array[MoveData] = []
	for move: MoveData in [
			changed_basic if changed_basic != null else basic, changed_light if changed_light != null else light,
			changed_heavy if changed_heavy != null else heavy, changed_ultimate if changed_ultimate != null else ultimate]:
		if move != null:
			out.append(move)
	return out
