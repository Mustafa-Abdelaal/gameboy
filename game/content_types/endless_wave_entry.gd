class_name EndlessWaveEntry
extends Resource
## One step of the endless wave pattern: how many normal enemies, how many bosses (picked at
## random from `boss_pool`), and how much stronger those bosses are. The pattern in
## EndlessConfig.pattern repeats: wave 1 uses entry 1, wave 2 entry 2, ... then back to entry 1.

## Normal enemies, drawn from the endless pool. Above 0 or a boss must be present.
@export var normal_count: int = 0
## Bosses in this wave (0 = a normal wave). They come from `boss_pool`.
@export var boss_count: int = 0
## The bosses this wave can have; one is picked at random per boss.
@export var boss_pool: Array[EnemyData] = []
## A boss's max HP and attack are multiplied by these on top of the wave growth.
@export var boss_hp_mult: float = 1.0
@export var boss_attack_mult: float = 1.0
## Battle environment of this wave (empty = the usual wave stage list).
@export var stage: StageData
