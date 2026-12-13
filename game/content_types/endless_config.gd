class_name EndlessConfig
extends Resource
## The endless mode: starting squad, wave sizes, enemy growth, enemy pool, rewards.
## One file: content/endless/endless.tres.

@export var id: StringName
## Starting squad, in battle order.
@export var squad: Array[CharacterData] = []
## Optional back row at the start (can be empty).
@export var back_row: Array[CharacterData] = []
## How many heroes the player picks on the team select screen.
@export var squad_size: int = 0
## The most heroes the player may put in the back row on the team select screen (0 = no back row).
@export var back_row_size: int = 0
## Optional support zone at the start (can be empty).
@export var support: Array[CharacterData] = []
## The most heroes the player may put in the support zone (0 = no support zone).
@export var support_size: int = 0
## Seed of the first run (Play again picks a new one).
@export var rng_seed: int = 0

@export_group("Waves")
## Enemies in wave 1.
@export var wave_size_start: int = 0
## The wave size goes up by 1 every this many waves.
@export var wave_size_step_waves: int = 0
## The wave size never goes above this.
@export var wave_size_cap: int = 0
## Enemy max HP is multiplied by this once per wave after the first (compounding).
@export var hp_growth: float = 1.0
## Enemy attack is multiplied by this once per wave after the first (compounding).
@export var attack_growth: float = 1.0
@export var pool: Array[EndlessPoolRow] = []
## The repeating wave pattern (entry 1 = wave 1, then it loops). Empty = every wave is
## `wave_size()` normal enemies, as before.
@export var pattern: Array[EndlessWaveEntry] = []
## Battle environments, used in turn by wave (wave 1 = the first). Empty = the plain look.
@export var stages: Array[StageData] = []

@export_group("Rewards")
## A reward is offered after every this many cleared waves.
@export var reward_every_waves: int = 0
## Cards offered each time: a heal, then upgrades (one may become a revive).
@export var cards_offered: int = 0
## Share of max HP the heal card gives each living hero.
@export_range(0.0, 1.0) var heal_share: float = 0.0
## Share of max HP a revived hero comes back with.
@export_range(0.0, 1.0) var revive_share: float = 0.0
## The upgrades the cards are drawn from live in content/upgrades/ (every SquadUpgradeData).
