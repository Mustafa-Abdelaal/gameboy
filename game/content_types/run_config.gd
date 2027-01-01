class_name RunConfig
extends Resource
## Every number of the run mode (map, gold, character shop, ranks, enemy scaling).
## One file: content/run/run.tres. Values there are placeholders the owner tunes.

@export var id: StringName
@export var difficulties: Array[RunDifficulty] = []
## Characters of the account collection screen (spec 03). The run itself uses `characters`.
@export var roster: Array[CharacterData] = []
## One row per character the run can use: rarity, price, run base stats. The shop pool is built from this.
@export var characters: Array[RunCharacterRow] = []

@export_group("Map")
## Nodes per layer, smallest and largest (the boss layer is always 1).
@export var layer_min: int = 0
@export var layer_max: int = 0
## Weights for the kind of a random node.
@export var weight_easy: float = 0.0
@export var weight_hard: float = 0.0
@export var weight_reward: float = 0.0
## A reward node is guaranteed in every this-many-th layer (1-based).
@export var reward_every_layers: int = 0
## Chance that a node with one link to the next layer gets a second one.
@export_range(0.0, 1.0) var extra_link_chance: float = 0.0

@export_group("Board and bench")
@export var starting_squad_size: int = 0
## Board slots: front row, back row (the computer plays them) and support zone (only heroes with a support skill).
@export var front_size: int = 0
@export var back_size: int = 0
@export var support_size: int = 0
## Slots where bought characters wait; they do not fight.
@export var bench_size: int = 0
## How many heroes may stand on the board in total (front, back and support), one number per player level. The list's
## length is also the highest level.
@export var team_limits: Array[int] = []
## XP from each level to the next: the first number takes level 1 to 2. One number fewer than `team_limits`.
@export var xp_to_next: Array[int] = []
## The hero shop's Buy XP: gold for one press, and the XP it gives.
@export var xp_buy_cost: int = 0
@export var xp_buy_amount: int = 0
## XP for each won fight (0 = only bought XP counts).
@export var xp_per_win: int = 0
## Extra team slots on top of the level's limit, sold in the item shop of reward nodes: how many a run can have, gold for each.
@export var bonus_team_slots_max: int = 0
@export var bonus_team_slot_price: int = 0
## After a fight: true = everyone is back at full HP (placeholder rule), false = HP carries over.
@export var restore_hp_after_fight: bool = true
## When HP carries over, a fallen hero returns with this share of max HP.
@export_range(0.0, 1.0) var fallen_hp_share: float = 0.0

@export_group("Gold and character shop")
@export var gold_start: int = 0
## Gold for winning an easy fight, a hard fight and the boss.
@export var gold_easy: int = 0
@export var gold_hard: int = 0
@export var gold_boss: int = 0
## Copies of every character in the shared pool at the start of a run.
@export var pool_copies: int = 0
## Offers shown in the shop.
@export var shop_size: int = 0
## Gold for the optional extra refresh. New offers also come free after every node and after buying every offer.
@export var refresh_cost: int = 0
## How many times at one stop buying every offer brings a free new set (a stop starts at the run's start and after
## every node).
@export var free_refreshes_per_stop: int = 0
## The same for the item shop: free new weapon sets for buying every offer, at one stop.
@export var free_weapon_refreshes_per_stop: int = 0
## Share of what its copies cost that selling a hero or a weapon pays back (1 = all of it, 0.5 = half).
@export_range(0.0, 1.0) var sell_share: float = 0.0
## Shop draw weights of a rarity-1 and a rarity-3 offer (a rarity is picked first, then a character).
@export var weight_rarity_1: float = 0.0
@export var weight_rarity_3: float = 0.0
## Added to the rarity-3 weight by each reward node, for the rest of the run (stacks up to the cap).
@export var rarity_3_boost: float = 0.0
## The most the reward-node boosts can add to the rarity-3 weight in total.
@export var rarity_3_boost_cap: float = 0.0

@export_group("Reward node")
## Extra gold a reward node pays (PLACEHOLDER).
@export var reward_gold: int = 0
## Chance a reward node holds the special item shop, drawn per reward node when the map is made (PLACEHOLDER, spec 05).
@export_range(0.0, 1.0) var reward_item_shop_chance: float = 0.0

@export_group("Ranks")
## Highest rank (1 = base). Merging copies raises the rank.
@export var max_rank: int = 0
## Copies of the same character and rank that merge into one copy of the next rank.
@export var merge_copies: int = 0
## Added to max HP, attack and defense per rank above 1 (0.2 = +20% each).
@export var stat_bonus_per_rank: float = 0.0

@export_group("Weapons")
## Every weapon that can drop or be sold (one signature weapon per character, spec 05).
@export var weapons: Array[WeaponData] = []
## Weapons dropped by each won fight or boss node.
@export var weapon_drops_per_node: int = 0
## Draw weight of a rarity-1, rarity-2 and rarity-3 weapon (in that order). The reward-node boost is added to rarity 3.
@export var weapon_rarity_weights: Array[float] = []
## Item shop price of a rarity-1, rarity-2 and rarity-3 weapon (in that order).
@export var weapon_prices: Array[int] = []
## Copies of the same weapon and rank that merge into one copy of the next rank.
@export var weapon_merge_copies: int = 0
@export var weapon_max_rank: int = 0
## Multiplier of a weapon's stat bonuses and normal effect at rank 1, 2, 3 ... (one entry per rank).
@export var weapon_rank_multipliers: Array[float] = []
## Weapon copies the bag holds.
@export var weapon_bag_size: int = 0
## Offers in the item shop, and gold for a manual refresh (refreshing after buying every offer is free).
@export var item_shop_size: int = 0
@export var item_shop_refresh_cost: int = 0

@export_group("Enemies")
## Enemy max HP and attack are multiplied by these once per layer (compounding). Each run length adds its own
## table on top: RunDifficulty.enemy_growth.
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
## Bosses the run can end with. One is picked per run from the run seed (so a saved map still matches).
@export var bosses: Array[EnemyData] = []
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


## The run row of a character (rarity, price, run stats), or null.
func row_for(character_id: StringName) -> RunCharacterRow:
	for row in characters:
		if row != null and row.character != null and row.character.id == character_id:
			return row
	return null


## Shop draw weight of a rarity; `boost` is the run's collected reward-node boost, added to rarity 3.
func rarity_weight(rarity: int, boost: float) -> float:
	if rarity == 3:  # tune-ok
		return weight_rarity_3 + boost
	return weight_rarity_1


# --- weapons ---

## The weapon with this id, or null.
func weapon_for(weapon_id: StringName) -> WeaponData:
	for w in weapons:
		if w != null and w.id == weapon_id:
			return w
	return null


func weapons_of_rarity(rarity: int) -> Array[WeaponData]:
	var result: Array[WeaponData] = []
	for w in weapons:
		if w != null and w.rarity == rarity:
			result.append(w)
	return result


## Draw weight of a weapon rarity; `boost` is the run's collected reward-node boost, added to rarity 3.
func weapon_weight(rarity: int, boost: float) -> float:
	if rarity < 1 or rarity > weapon_rarity_weights.size():
		return 0.0
	var w := weapon_rarity_weights[rarity - 1]
	return w + boost if rarity == WeaponData.MAX_RARITY else w


## Item shop price of a weapon of this rarity (before the permanent discount).
func weapon_price(rarity: int) -> int:
	return weapon_prices[rarity - 1] if rarity >= 1 and rarity <= weapon_prices.size() else 0


## Multiplier of weapon stats and normal effect at a rank (1.0 when the list has no entry).
func weapon_rank_multiplier(rank: int) -> float:
	if weapon_rank_multipliers.is_empty():
		return 1.0
	return weapon_rank_multipliers[clampi(rank - 1, 0, weapon_rank_multipliers.size() - 1)]
