class_name EnemyGrowthRow
extends Resource
## One row of a run length's enemy growth table (RunDifficulty.enemy_growth): how much stronger enemies are
## from this stop on. It counts until a row with a later `from_stop` takes over. Each number multiplies the enemy's stat
## on top of the steady growth per stop (RunConfig.hp_growth, attack_growth) and the hard fight and boss boosts.

## First stop this row counts for (1 = the first stop of the run).
@export var from_stop: int = 1
## Health and attack of every enemy of an easy or hard fight, and of the helpers next to a boss.
@export var hp_mult: float = 1.0
@export var attack_mult: float = 1.0
## The boss itself.
@export var boss_hp_mult: float = 1.0
@export var boss_attack_mult: float = 1.0
