class_name MoveTemplate
extends Resource
## A stock move shape with number RANGES, picked from a menu when a character is made
## (docs/pipeline/make-a-character.md). tools/make_character.gd rolls each number once
## within its range and bakes real MoveData files; templates are never read at runtime.

@export var id: StringName
@export var display_name: String
## Which slot this template is for (BASIC, LIGHT, HEAVY, ULTIMATE, ASSIST or SUPPORT).
@export var slot: MoveData.Kind = MoveData.Kind.BASIC
## Short description for the menu, such as "quick 3-hit".
@export var summary: String
@export var tags: PackedStringArray = []
## Skill point change: positive earns (Basic), negative costs (Light, Heavy).
@export var skill_point_min: int = 0
@export var skill_point_max: int = 0
@export var energy_gain_min: int = 0
@export var energy_gain_max: int = 0
## Ultimates only.
@export var energy_cost_min: int = 0
@export var energy_cost_max: int = 0
@export var pick: MoveData.Pick = MoveData.Pick.NONE
@export_group("Support skill (slot SUPPORT only)")
@export var charge_source: MoveData.ChargeSource = MoveData.ChargeSource.NONE
@export var charge_per_event: int = 0
@export var charge_needed_min: int = 0
@export var charge_needed_max: int = 0
@export_group("")
@export var effects: Array[EffectTemplate] = []


func total_damage_max() -> float:
	var total := 0.0
	for e in effects:
		if e != null and e.kind == EffectTemplate.Kind.DAMAGE:
			total += e.value_max
	return total


## Problems that would stop the template from baking a valid move; empty = fine.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if effects.is_empty():
		problems.append("has no effects")
	var picked := false
	for e in effects:
		if e == null:
			problems.append("has an empty effect slot")
			continue
		for p in e.validate():
			problems.append(p)
		if e.target == EffectData.Target.PICKED:
			picked = true
	if picked and pick == MoveData.Pick.NONE:
		problems.append("an effect aims at the picked target but pick is NONE")
	if not picked and pick != MoveData.Pick.NONE:
		problems.append("pick is set but no effect aims at the picked target")
	if skill_point_min > skill_point_max or energy_gain_min > energy_gain_max \
			or energy_cost_min > energy_cost_max or charge_needed_min > charge_needed_max:
		problems.append("a min is above its max")
	if energy_gain_min < 0 or energy_cost_min < 0:
		problems.append("energy numbers must not be negative")
	match slot:
		MoveData.Kind.BASIC:
			if skill_point_min < 1:
				problems.append("a Basic must earn skill points")
		MoveData.Kind.LIGHT, MoveData.Kind.HEAVY:
			if skill_point_max > -1:
				problems.append("a Light or Heavy must cost skill points")
		MoveData.Kind.ULTIMATE:
			if energy_cost_min < 1:
				problems.append("an ultimate must cost energy")
		MoveData.Kind.ASSIST, MoveData.Kind.SUPPORT:
			if skill_point_min != 0 or skill_point_max != 0:
				problems.append("assist and support moves do not change skill points")
			if energy_cost_max != 0:
				problems.append("assist and support moves do not cost energy")
	if slot == MoveData.Kind.SUPPORT:
		if energy_gain_max != 0:
			problems.append("a support skill gives no energy")
		var has_buff := false
		for e in effects:
			if e != null and e.kind == EffectTemplate.Kind.SUPPORT_BUFF:
				has_buff = true
		if charge_source == MoveData.ChargeSource.NONE:
			if not has_buff or effects.size() != 1:
				problems.append("a permanent support template needs exactly one SUPPORT_BUFF effect")
		else:
			if has_buff:
				problems.append("a charging support template must not have a SUPPORT_BUFF effect")
			if charge_per_event < 1 or charge_needed_min < 1:
				problems.append("a charging support template needs charge_per_event and charge_needed above 0")
	else:
		for e in effects:
			if e != null and e.kind == EffectTemplate.Kind.SUPPORT_BUFF:
				problems.append("SUPPORT_BUFF is only for support skills")
	return problems
