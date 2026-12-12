class_name RunConfig
extends Resource
## Every number of the run mode (map, gold, shop, stars, enemy scaling).
## One file: content/run/run.tres. Values there are placeholders the owner tunes.

@export var id: StringName
@export var difficulties: Array[RunDifficulty] = []
## Characters the run can start with or sell in a shop. Keep private characters out of this list.
@export var roster: Array[CharacterData] = []

@export_group("Map")
## Nodes per layer, smallest and largest (the boss layer is always 1).
@export var layer_min: int = 0
@export var layer_max: int = 0
## Weights for the kind of a random node.
@export var weight_easy: float = 0.0
@export var weight_hard: float = 0.0
@export var weight_shop: float = 0.0
@export var weight_rest: float = 0.0
## A shop is guaranteed in every this-many-th layer (1-based).
@export var shop_every_layers: int = 0
## Chance that a node with one link to the next layer gets a second one.
@export_range(0.0, 1.0) var extra_link_chance: float = 0.0

@export_group("Squad")
@export var starting_squad_size: int = 0
## Heroes that fight in the front row, and in the back row (only heroes with an assist).
@export var front_size: int = 0
@export var back_size: int = 0
## After a fight: true = everyone is back at full HP (placeholder rule), false = HP carries over.
@export var restore_hp_after_fight: bool = true
## When HP carries over, a fallen hero returns with this share of max HP.
@export_range(0.0, 1.0) var fallen_hp_share: float = 0.0

@export_group("Gold and shop")
@export var gold_start: int = 0
@export var gold_easy: int = 0
@export var gold_hard: int = 0
@export var gold_boss: int = 0
@export var shop_character_slots: int = 0
@export var character_price: int = 0
@export var heal_price: int = 0
## Share of max HP the shop heal and the rest heal card give.
@export_range(0.0, 1.0) var heal_share: float = 0.0
## Cards offered at a rest node (a heal, then upgrades).
@export var rest_cards: int = 0

@export_group("Stars")
@export var max_star: int = 0
## Added to max HP, attack and defense per star above 1 (0.2 = +20% each).
@export var stat_bonus_per_star: float = 0.0

@export_group("Enemies")
## Enemy max HP and attack are multiplied by these once per layer (compounding).
@export var hp_growth: float = 1.0
@export var attack_growth: float = 1.0
@export var easy_enemies: int = 0
@export var hard_enemies: int = 0
## One more enemy every this many layers, never above enemy_cap.
@export var enemy_step_layers: int = 0
@export var enemy_cap: int = 0
## Extra stat multipliers for hard fights.
@export var hard_hp_mult: float = 1.0
@export var hard_attack_mult: float = 1.0
@export var boss: EnemyData
@export var boss_hp_mult: float = 1.0
@export var boss_attack_mult: float = 1.0
## Normal enemies fighting next to the boss.
@export var boss_escorts: int = 0
## Enemy pool; `first_wave` here means the first layer (1 = the first) the enemy can appear.
@export var pool: Array[EndlessPoolRow] = []
## Battle environments for fights, picked by node id (the same node always gets the same one). Empty = the plain look.
@export var stages: Array[StageData] = []
## Environment of the boss fight (empty = pick from `stages`).
@export var boss_stage: StageData


func difficulty(difficulty_id: StringName) -> RunDifficulty:
	for d in difficulties:
		if d != null and d.id == difficulty_id:
			return d
	return null
