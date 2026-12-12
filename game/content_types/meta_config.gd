class_name MetaConfig
extends Resource
## Every number of the account progression (the permanent collection, Shards, the hub shop).
## One file: content/meta/meta.tres. Values there are placeholders the owner tunes.

@export var id: StringName
## Name of the meta currency as shown on screen.
@export var currency_name: String = ""
## Characters a new profile owns. Keep private characters out of this list.
@export var starting_roster: Array[CharacterData] = []
## You cannot sell below this many owned characters.
@export var min_owned: int = 0
@export var start_shards: int = 0

@export_group("Earning")
## Per node cleared in a run (a win or a defeat).
@export var shards_per_node: int = 0
## Extra for beating the boss.
@export var shards_boss_bonus: int = 0
## On defeat the per-node amount is multiplied by this (no boss bonus).
@export_range(0.0, 1.0) var defeat_share: float = 0.0

@export_group("Characters")
## How many characters the hub stock offers (owned ones included, for a permanent star).
@export var stock_size: int = 0
@export var default_price: int = 0
## Character id (as text) -> price, for characters that cost something else than the default.
@export var price_overrides: Dictionary = {}
## Highest permanent star.
@export var max_perm_star: int = 1
## Selling returns this share of (price x star).
@export_range(0.0, 1.0) var sell_refund_share: float = 0.0

@export_group("Team slots")
## Price of each +1 starting squad size, in order; its length is the cap.
@export var squad_slot_prices: PackedInt32Array = []
## Price of each +1 back-row size, in order; its length is the cap.
@export var back_slot_prices: PackedInt32Array = []

@export_group("Buffs")
@export var buffs: Array[MetaBuff] = []


func buff(buff_id: StringName) -> MetaBuff:
	for b in buffs:
		if b != null and b.id == buff_id:
			return b
	return null
