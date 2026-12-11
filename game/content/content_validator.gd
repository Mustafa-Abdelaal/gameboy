class_name ContentValidator
extends RefCounted
## Checks gameplay data for mistakes. tools/validate_content.gd runs it on
## everything under res://content; tests run it on resources they build.
## When you add a resource type, add its checks here.


## Returns one readable line per problem; empty means the data is fine.
## `resources` is the list of top-level content resources (one per file).
static func validate(resources: Array) -> PackedStringArray:
	var problems := PackedStringArray()
	_check_duplicate_ids(resources, problems)
	var checked_skills := {}
	for res in resources:
		if res is SkillData:
			_check_skill(res, problems, checked_skills)
		elif res is CharacterData:
			_check_character(res, problems, checked_skills)
		elif res is EnemyData:
			_check_enemy(res, problems, checked_skills)
		elif res is EncounterData:
			_check_encounter(res, problems)
		elif res is SandboxConfig:
			_check_sandbox(res, problems)
		elif res is BalanceConfig:
			_check_balance(res, problems)
		elif res is BattlePresentationConfig:
			_check_presentation(res, problems)
		if res is Resource and res.get("id") != null and ContentRegistry.id_of(res).is_empty():
			problems.append("%s: id is empty" % _label(res))
	return problems


static func _label(res: Resource) -> String:
	var where := res.resource_path if not res.resource_path.is_empty() else "built in code"
	return "%s '%s' (%s)" % [ContentRegistry.type_name_of(res), ContentRegistry.id_of(res), where]


static func _check_duplicate_ids(resources: Array, problems: PackedStringArray) -> void:
	var seen := {}  # "Type/id" -> first resource
	for res in resources:
		var id := ContentRegistry.id_of(res)
		if id.is_empty():
			continue
		var key := "%s/%s" % [ContentRegistry.type_name_of(res), id]
		if seen.has(key):
			problems.append("%s: duplicate id, also used by %s" % [_label(res), seen[key].resource_path])
		else:
			seen[key] = res


static func _check_skill(s: SkillData, problems: PackedStringArray, checked: Dictionary) -> void:
	if checked.has(s):
		return
	checked[s] = true
	if s.effects.is_empty():
		problems.append("%s: has no effects" % _label(s))
	for effect in s.effects:
		if effect == null:
			problems.append("%s: has an empty effect slot" % _label(s))
			continue
		for p in effect.validate():
			problems.append("%s: %s" % [_label(s), p])
	if s.energy_cost < 0 or s.energy_gain < 0:
		problems.append("%s: energy cost and gain must not be negative" % _label(s))


static func _check_stats(res: Resource, problems: PackedStringArray) -> void:
	for stat in ["max_hp", "attack", "speed"]:
		if int(res.get(stat)) <= 0:
			problems.append("%s: %s must be above 0" % [_label(res), stat])
	if int(res.get("defense")) < 0:
		problems.append("%s: defense must not be negative" % _label(res))


static func _check_character(c: CharacterData, problems: PackedStringArray, checked: Dictionary) -> void:
	_check_stats(c, problems)
	var slots := {"basic": c.basic, "skill": c.skill, "ultimate": c.ultimate}
	for slot_name in slots:
		var s: SkillData = slots[slot_name]
		if s == null:
			problems.append("%s: missing %s skill" % [_label(c), slot_name])
		else:
			_check_skill(s, problems, checked)
	var kinds := {"basic": SkillData.Kind.BASIC, "skill": SkillData.Kind.SKILL, "ultimate": SkillData.Kind.ULTIMATE}
	for slot_name in kinds:
		var s: SkillData = slots[slot_name]
		if s != null and s.kind != kinds[slot_name]:
			problems.append("%s: %s slot holds '%s', whose kind is %s, not %s" % [_label(c), slot_name, s.id,
					SkillData.Kind.keys()[s.kind], SkillData.Kind.keys()[kinds[slot_name]]])
	if c.basic != null and c.basic.skill_point_change < 0:
		problems.append("%s: basic must not spend skill points (skill_point_change < 0), a basic must always be usable" % _label(c))
	if c.ultimate != null and c.ultimate.energy_cost <= 0:
		problems.append("%s: ultimate energy_cost must be above 0" % _label(c))
	if c.ultimate != null and c.ultimate.energy_cost > c.max_energy:
		problems.append("%s: ultimate costs more energy than max_energy, it can never be used" % _label(c))
	if c.default_skin == null:
		problems.append("%s: default_skin is empty" % _label(c))
	elif not c.skins.has(c.default_skin):
		problems.append("%s: default_skin is not in its skins list" % _label(c))
	if c.skins.has(null):
		problems.append("%s: skins list has an empty slot" % _label(c))


static func _check_enemy(e: EnemyData, problems: PackedStringArray, checked: Dictionary) -> void:
	_check_stats(e, problems)
	if e.skills.is_empty():
		problems.append("%s: has no skills" % _label(e))
	for s in e.skills:
		if s == null:
			problems.append("%s: skills list has an empty slot" % _label(e))
		else:
			_check_skill(s, problems, checked)
			if s.energy_cost > 0:
				problems.append("%s: enemy skill '%s' costs energy, enemies have none" % [_label(e), s.id])
	if e.skin == null:
		problems.append("%s: skin is empty" % _label(e))


static func _check_encounter(enc: EncounterData, problems: PackedStringArray) -> void:
	if enc.enemies.is_empty():
		problems.append("%s: has no enemies" % _label(enc))
	if enc.enemies.has(null):
		problems.append("%s: enemies list has an empty slot" % _label(enc))


static func _check_sandbox(sb: SandboxConfig, problems: PackedStringArray) -> void:
	if sb.party.is_empty():
		problems.append("%s: party is empty" % _label(sb))
	if sb.party.has(null):
		problems.append("%s: party has an empty slot" % _label(sb))
	if sb.encounter == null:
		problems.append("%s: encounter is empty" % _label(sb))


static func _check_balance(b: BalanceConfig, problems: PackedStringArray) -> void:
	if b.skill_point_max <= 0:
		problems.append("%s: skill_point_max must be above 0" % _label(b))
	if b.skill_point_start < 0 or b.skill_point_start > b.skill_point_max:
		problems.append("%s: skill_point_start must be between 0 and skill_point_max" % _label(b))
	if b.action_value_base <= 0:
		problems.append("%s: action_value_base must be above 0" % _label(b))
	if b.defense_constant <= 0:
		problems.append("%s: defense_constant must be above 0" % _label(b))
	if b.base_crit_chance < 0 or b.base_crit_chance > 1:
		problems.append("%s: base_crit_chance must be between 0 and 1" % _label(b))
	if b.base_crit_multiplier < 1:
		problems.append("%s: base_crit_multiplier must be at least 1" % _label(b))
	if b.minimum_damage < 0 or b.energy_on_hit_taken < 0:
		problems.append("%s: minimum_damage and energy_on_hit_taken must not be negative" % _label(b))


static func _check_presentation(p: BattlePresentationConfig, problems: PackedStringArray) -> void:
	var must_be_positive := {
		"camera_fov": p.camera_fov, "capsule_height": p.capsule_height,
		"capsule_radius": p.capsule_radius, "lunge_duration": p.lunge_duration,
		"lunge_return_duration": p.lunge_return_duration, "hit_flash_duration": p.hit_flash_duration,
		"hp_bar_duration": p.hp_bar_duration, "number_float_time": p.number_float_time,
		"defeat_duration": p.defeat_duration, "toast_duration": p.toast_duration,
		"number_font_size": p.number_font_size, "crit_font_size": p.crit_font_size,
		"turn_preview_count": p.turn_preview_count,
	}
	for field in must_be_positive:
		if must_be_positive[field] <= 0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	if p.enemy_turn_delay < 0 or p.after_action_pause < 0 or p.defeat_sink_depth < 0:
		problems.append("%s: enemy_turn_delay, after_action_pause and defeat_sink_depth must not be negative" % _label(p))
	if p.visor_size_shares.x <= 0 or p.visor_size_shares.y <= 0 or p.visor_size_shares.z <= 0:
		problems.append("%s: visor_size_shares must be above 0 in every axis" % _label(p))
	if p.lunge_fraction < 0 or p.lunge_fraction > 1:
		problems.append("%s: lunge_fraction must be between 0 and 1" % _label(p))
	if p.autoplay_time_scale < 1:
		problems.append("%s: autoplay_time_scale must be at least 1" % _label(p))
	if p.camera_position.is_equal_approx(p.camera_look_at):
		problems.append("%s: camera_position and camera_look_at must differ" % _label(p))
