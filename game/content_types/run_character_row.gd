class_name RunCharacterRow
extends Resource
## One character in run mode: its rarity, shop price and RUN base stats. Run mode has its own
## base stats (Endless uses the numbers on CharacterData). Rows live inside content/run/run.tres.
## Moves, skins and crit numbers still come from the CharacterData.

@export var character: CharacterData
## 1 or 3 (shown as stars). Sets how often the shop offers it.
@export var rarity: int = 1
## Gold for one copy in the character shop.
@export var price: int = 0
@export_group("Run base stats")
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
@export var max_energy: int = 0
