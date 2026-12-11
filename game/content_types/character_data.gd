class_name CharacterData
extends Resource
## A playable hero: stats, the three skills, and the skins it can wear.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String

@export_group("Stats")
@export var max_hp: int = 0
@export var attack: int = 0
@export var defense: int = 0
@export var speed: int = 0
@export var max_energy: int = 0

@export_group("Skills")
@export var basic: SkillData
@export var skill: SkillData
@export var ultimate: SkillData

@export_group("Looks")
@export var default_skin: SkinData
@export var skins: Array[SkinData] = []


## basic, skill, ultimate in that order, leaving out any that are missing.
func all_skills() -> Array[SkillData]:
	var result: Array[SkillData] = []
	for s in [basic, skill, ultimate]:
		if s != null:
			result.append(s)
	return result
