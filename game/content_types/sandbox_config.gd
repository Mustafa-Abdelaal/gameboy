class_name SandboxConfig
extends Resource
## The test battle the battle scene loads: who fights whom, and the random seed.
## Edit content/sandbox.tres to pick a different test battle.

@export var id: StringName
@export var party: Array[CharacterData] = []
@export var encounter: EncounterData
## Same seed gives the same battle for the same choices.
@export var rng_seed: int = 0
