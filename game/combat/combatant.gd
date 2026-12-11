class_name Combatant
extends RefCounted
## One unit in a battle, with its own copy of the stats. The CharacterData or
## EnemyData it came from is never changed.

enum Team { PARTY, ENEMY }

## Unique within one battle, for example "party_0_ashbrand". Stable for the
## whole battle, so the scene can map it to its model node.
var key: String
var team: Team
## Battle position within its side, 0 = first.
var slot: int
## The CharacterData or EnemyData the stats came from. Read only.
var data: Resource
var display_name: String
var skin: SkinData

var max_hp: int
var hp: int
var attack: int
var defense: int
var speed: int
var max_energy: int
var energy: int

## Heroes: basic, skill, ultimate. Enemies: their skill list.
var skills: Array[SkillData] = []
## Lower acts sooner. Managed by BattleSim.
var action_value: float


static func from_character(c: CharacterData, slot_index: int) -> Combatant:
	var unit := Combatant.new()
	unit.team = Combatant.Team.PARTY
	unit.slot = slot_index
	unit.key = "party_%d_%s" % [slot_index, c.id]
	unit.data = c
	unit.display_name = c.display_name
	unit.skin = c.default_skin
	unit.max_hp = c.max_hp
	unit.hp = c.max_hp
	unit.attack = c.attack
	unit.defense = c.defense
	unit.speed = c.speed
	unit.max_energy = c.max_energy
	unit.energy = 0
	unit.skills = c.all_skills()
	return unit


static func from_enemy(e: EnemyData, slot_index: int) -> Combatant:
	var unit := Combatant.new()
	unit.team = Combatant.Team.ENEMY
	unit.slot = slot_index
	unit.key = "enemy_%d_%s" % [slot_index, e.id]
	unit.data = e
	unit.display_name = e.display_name
	unit.skin = e.skin
	unit.max_hp = e.max_hp
	unit.hp = e.max_hp
	unit.attack = e.attack
	unit.defense = e.defense
	unit.speed = e.speed
	unit.max_energy = 0
	unit.energy = 0
	unit.skills = e.skills.duplicate()
	return unit


func is_alive() -> bool:
	return hp > 0


func is_party() -> bool:
	return team == Team.PARTY


## The first skill of the given kind, or null.
func skill_of_kind(kind: SkillData.Kind) -> SkillData:
	for s in skills:
		if s.kind == kind:
			return s
	return null
