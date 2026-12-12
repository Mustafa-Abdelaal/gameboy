class_name MetaBuff
extends Resource
## One permanent buff the hub sells (account progression). Each purchase adds one level, up to `cap`.
## The listed buffs are in content/meta/meta.tres; the effect is read when a run is created.

enum Kind { STARTING_GOLD, MAX_HP_PERCENT, ATTACK_PERCENT, SHOP_DISCOUNT_PERCENT }

@export var id: StringName
@export var display_name: String
## One line with the exact number per level.
@export_multiline var description: String
@export var price: int = 0
## How many levels can be bought.
@export var cap: int = 1
@export var kind: Kind = Kind.STARTING_GOLD
## Per level: gold for STARTING_GOLD, a share for the percent kinds (0.05 = 5%).
@export var amount: float = 0.0
