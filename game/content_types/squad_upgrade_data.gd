class_name SquadUpgradeData
extends Resource
## A reward card upgrade: a stat boost for every squad member for the rest of
## the run. Picking the same one again stacks.

enum Stat { ATTACK, MAX_HP, SPEED, DEFENSE }

@export var id: StringName
@export var display_name: String
## One line with the exact number, e.g. "+10% attack for every squad member".
@export var description: String
@export var stat: Stat = Stat.ATTACK
## Share of the current stat added (0.1 = +10%). 0 when the upgrade is flat.
@export var percent: float = 0.0
## Flat amount added. 0 when the upgrade is a percentage.
@export var flat: int = 0
