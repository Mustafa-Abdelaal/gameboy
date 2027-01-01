class_name WeaponData
extends Resource
## One weapon (spec 05). Each weapon is the signature weapon of exactly one character. Any hero can
## hold any weapon and gets its flat stat bonuses (times the weapon rank factor). A hero whose
## weapon class matches also gets the normal effect; the signature owner also gets the signature
## move as an extra move. Files live in content/weapons/ and are listed in content/run/run.tres.

## The weapon classes (a character's `weapon_class` is one of these). Names, not gameplay numbers.
const CLASSES: Array[StringName] = [&"sword", &"gun", &"catalyst", &"shield_spear"]
## Weapon rarity tiers run 1..MAX_RARITY (a structural limit, not a balance number).
const MAX_RARITY := 3  # tune-ok
## The small drawn pictures a weapon may ask for instead of its class's (see WeaponGlyph).
const PICTURES: Array[StringName] = [&"cane", &"fan", &"fist", &"stand", &"sneaker", &"pipe"]

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var weapon_class: StringName
## What the screens call it when the class name is not true for it: Welt's cane is of the class "sword",
## but reads "Cane". Empty = the class name. Words only: who can use it still goes by `weapon_class`.
@export var kind_name: String
## Picture on the screens when the class's picture is not true for it (one of PICTURES). Empty = the class's.
@export var picture: StringName
## 1 to MAX_RARITY.
@export var rarity: int = 1
@export_group("Stat bonuses")
## Flat bonuses at rank 1; the rank factor (RunConfig.weapon_rank_multipliers) scales them.
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
@export_group("Effects")
## Statuses put on the wielder, lasting the whole fight, at the start of a battle. Only for a wielder
## of the same class. Their strength is multiplied by the rank factor.
@export var normal_effects: Array[StatusEffect] = []
## Character id of the hero this weapon belongs to (every weapon has one).
@export var signature_owner: StringName
## Extra move (kind SIGNATURE) the signature owner gets while holding this weapon.
@export var signature_move: MoveData


## The shape WeaponGlyph draws for this weapon.
func picture_id() -> StringName:
	return picture if picture != &"" else weapon_class
