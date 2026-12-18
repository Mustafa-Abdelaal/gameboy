class_name EncounterData
extends Resource
## One fight: the enemies the party faces, in battle-position order.

@export var id: StringName
@export var display_name: String
## The same enemy can appear more than once.
@export var enemies: Array[EnemyData] = []
## Optional: the heroes who fight this battle, in standing order (front row only, no back row and no
## support). Empty = the squad picked in team select, or the one in content/endless/endless.tres.
@export var party: Array[CharacterData] = []
## Optional: the stage to show (presentation only). Empty = the run's or endless list decides.
@export var stage: StageData
## Optional: waves fought one after another in the same arena, with no scene change. Heroes keep HP,
## energy and statuses from one wave to the next. Empty = one wave made of `enemies`. When waves are
## listed, `enemies` stays empty (the validator checks it).
@export var waves: Array[EncounterWave] = []
## The share of each hero's max energy they start the battle with (0 = empty, 0.7 = 70%, 1 = full).
## Applied once, at the start of the first wave. Default 0: every other battle starts empty.
@export_range(0.0, 1.0) var start_energy_share: float = 0.0


## How many waves this fight has (at least 1).
func wave_count() -> int:
	return maxi(waves.size(), 1)


## The enemies of wave `index` (0 = first), in battle-position order.
func enemies_of_wave(index: int) -> Array[EnemyData]:
	if waves.is_empty():
		return enemies
	return waves[clampi(index, 0, waves.size() - 1)].enemies


func is_boss_wave(index: int) -> bool:
	return not waves.is_empty() and waves[clampi(index, 0, waves.size() - 1)].is_boss
