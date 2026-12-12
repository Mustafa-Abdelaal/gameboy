class_name ContentValidator
extends RefCounted
## Checks gameplay data for mistakes. tools/validate_content.gd runs it on
## everything under res://content; tests run it on resources they build.
## When you add a resource type, add its checks here.


## Returns one readable line per problem; empty means the data is fine.
## `resources` is the list of top-level content resources (one per file).
## Warnings (guideline breaks, not errors) from the last validate() call.
static var warnings := PackedStringArray()
## The BalanceConfig among the resources being checked, for the guideline limits (or null).
static var _balance: BalanceConfig


static func validate(resources: Array) -> PackedStringArray:
	warnings = PackedStringArray()
	_balance = null
	for res in resources:
		if res is BalanceConfig:
			_balance = res
	var problems := PackedStringArray()
	_check_duplicate_ids(resources, problems)
	var checked_skills := {}
	for res in resources:
		if res is MoveData:
			_check_move(res, problems, checked_skills)
		elif res is MoveTemplate:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is CharacterData:
			_check_character(res, problems, checked_skills)
		elif res is EnemyData:
			_check_enemy(res, problems, checked_skills)
		elif res is StatusEffect:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is EncounterData:
			_check_encounter(res, problems)
		elif res is SandboxConfig:
			_check_sandbox(res, problems)
		elif res is BalanceConfig:
			_check_balance(res, problems)
		elif res is EndlessConfig:
			_check_endless(res, problems)
		elif res is StageData:
			_check_stage(res, problems)
		elif res is RunConfig:
			_check_run(res, problems)
		elif res is MetaConfig:
			_check_meta(res, problems)
		elif res is MetaBuff:
			_check_meta_buff(res, problems)
		elif res is SquadUpgradeData:
			_check_upgrade(res, problems)
		elif res is BattlePresentationConfig:
			_check_presentation(res, problems)
		elif res is HubPresentationConfig:
			_check_hub_presentation(res, problems)
		elif res is AudioMap:
			_check_audio(res, problems)
		elif res is VfxConfig:
			problems.append_array(res.validate())
		if res is Resource and res.get("id") != null and ContentRegistry.id_of(res).is_empty():
			problems.append("%s: id is empty" % _label(res))
	return problems


static func _check_run(c: RunConfig, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.difficulties.is_empty():
		problems.append("%s: no difficulties" % label)
	if c.roster.size() < c.starting_squad_size:
		problems.append("%s: roster has fewer characters than the starting squad" % label)
	var ids: Array[StringName] = []
	for d in c.difficulties:
		if d == null or d.id == &"" or d.node_count < 2:
			problems.append("%s: a difficulty needs an id and node_count of at least 2" % label)
		else:
			ids.append(d.id)
	for d in c.difficulties:
		if d != null and d.unlock_requires != &"" and (not ids.has(d.unlock_requires) or d.unlock_requires == d.id):
			problems.append("%s: difficulty %s unlocks after an unknown difficulty or itself" % [label, d.id])
	if c.layer_min < 1 or c.layer_max < c.layer_min:
		problems.append("%s: layer sizes need 1 <= layer_min <= layer_max" % label)
	if c.weight_easy < 0.0 or c.weight_hard < 0.0 or c.weight_reward < 0.0:
		problems.append("%s: node weights must not be negative" % label)
	if c.weight_easy + c.weight_hard + c.weight_reward <= 0.0:
		problems.append("%s: node weights add up to 0" % label)
	if c.reward_every_layers < 1:
		problems.append("%s: reward_every_layers must be at least 1" % label)
	if c.starting_squad_size < 1 or c.front_size < 1 or c.back_size < 0 or c.support_size < 0 or c.bench_size < 1:
		problems.append("%s: squad, board and bench sizes are wrong" % label)
	if c.max_rank < 1 or c.merge_copies < 2 or c.stat_bonus_per_rank < 0.0:
		problems.append("%s: max_rank must be at least 1, merge_copies at least 2 and the rank bonus not negative" % label)
	if c.pool_copies < 1 or c.shop_size < 1 or c.refresh_cost < 0:
		problems.append("%s: pool_copies and shop_size must be at least 1 and refresh_cost not negative" % label)
	if c.weight_rarity_1 < 0.0 or c.weight_rarity_3 < 0.0 or c.rarity_3_boost < 0.0 or c.rarity_3_boost_cap < 0.0 or c.weight_rarity_1 + c.weight_rarity_3 <= 0.0:
		problems.append("%s: rarity weights must not be negative and must not both be 0" % label)
	if c.reward_gold < 0 or c.reward_item_shop_chance < 0.0 or c.reward_item_shop_chance > 1.0:
		problems.append("%s: reward gold must not be negative and the item shop chance must be 0 to 1" % label)
	_check_run_characters(c, label, problems)
	if c.easy_enemies < 1 or c.hard_enemies < 1 or c.enemy_step_layers < 1 or c.enemy_cap < 1:
		problems.append("%s: enemy counts and step must be at least 1" % label)
	if c.hp_growth < 1.0 or c.attack_growth < 1.0:
		problems.append("%s: growth must be 1 or more" % label)
	if c.bosses.is_empty() or c.bosses.has(null):
		problems.append("%s: bosses needs at least one boss and no empty entry" % label)
	if c.pool.is_empty():
		problems.append("%s: enemy pool is empty" % label)
	var layer_one := false
	for row in c.pool:
		if row == null or row.enemy == null or row.weight <= 0.0 or row.first_wave < 1:
			problems.append("%s: a pool row needs an enemy, weight above 0 and first_wave of at least 1" % label)
		elif row.first_wave == 1:
			layer_one = true
	if not layer_one:
		problems.append("%s: no enemy in the pool is allowed in layer 1" % label)


## Every character of content/characters/ needs exactly one run row with rarity 1 or 3, a price above 0
## and positive run stats.
static func _check_run_characters(c: RunConfig, label: String, problems: PackedStringArray) -> void:
	var seen := {}
	for row in c.characters:
		if row == null or row.character == null:
			problems.append("%s: a character row has no character" % label)
			continue
		var id := str(row.character.id)
		if seen.has(id):
			problems.append("%s: character %s has two run rows" % [label, id])
		seen[id] = true
		if row.rarity != 1 and row.rarity != 3:  # tune-ok: the two allowed rarity tiers
			problems.append("%s: %s rarity must be 1 or 3" % [label, id])
		if row.price < 1:
			problems.append("%s: %s price must be above 0" % [label, id])
		if row.max_hp < 1 or row.attack < 1 or row.defense < 0 or row.speed < 1 or row.max_energy < 1:
			problems.append("%s: %s run stats must be positive" % [label, id])
	for c_data in c.roster:
		if c_data != null and not seen.has(str(c_data.id)):
			problems.append("%s: roster character %s has no run row" % [label, c_data.id])
	var dir := DirAccess.open("res://content/characters")
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".tres") and not seen.has(f.get_basename()):
				problems.append("%s: content/characters/%s has no run row" % [label, f])


static func _check_meta(c: MetaConfig, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.currency_name.is_empty():
		problems.append("%s: currency_name is empty" % label)
	if c.min_owned < 1 or c.starting_roster.size() < c.min_owned:
		problems.append("%s: min_owned must be at least 1 and the starting roster must have at least that many characters" % label)
	for ch in c.starting_roster:
		if ch == null:
			problems.append("%s: an empty slot in the starting roster" % label)
	if c.start_shards < 0 or c.shards_per_node < 0 or c.shards_boss_bonus < 0:
		problems.append("%s: shard amounts must not be negative" % label)
	if c.stock_size < 1 or c.default_price < 1 or c.max_perm_star < 1:
		problems.append("%s: stock_size, default_price and max_perm_star must be at least 1" % label)
	for k in c.price_overrides:
		if int(c.price_overrides[k]) < 1:
			problems.append("%s: price override of %s must be at least 1" % [label, k])
	for price in c.squad_slot_prices:
		if price < 1:
			problems.append("%s: squad slot prices must be at least 1" % label)
	for price in c.back_slot_prices:
		if price < 1:
			problems.append("%s: back slot prices must be at least 1" % label)
	var seen := {}
	for b in c.buffs:
		if b == null or seen.has(b.id):
			problems.append("%s: an empty or duplicate buff entry" % label)
		else:
			seen[b.id] = true


static func _check_meta_buff(b: MetaBuff, problems: PackedStringArray) -> void:
	var label := _label(b)
	if b.display_name.is_empty() or b.description.is_empty():
		problems.append("%s: needs a display_name and a description" % label)
	if b.price < 1 or b.cap < 1 or b.amount <= 0.0:
		problems.append("%s: price and cap must be at least 1 and amount above 0" % label)


static func _check_stage(c: StageData, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.id.is_empty() or c.display_name.is_empty():
		problems.append("%s: needs an id and a display_name" % label)
	if c.ambient_energy < 0.0 or c.sun_energy < 0.0 or c.fog_density < 0.0 or c.particle_amount < 0:
		problems.append("%s: light, fog and particle values must not be negative" % label)
	if c.particle_amount > 0 and (c.particle_lifetime <= 0.0 or c.particle_size <= 0.0):
		problems.append("%s: particles need a lifetime and size above 0" % label)
	for prop in c.props:
		if prop == null or prop.size.x <= 0.0 or prop.size.y <= 0.0:
			problems.append("%s: a prop is missing or has a size of 0" % label)
			break


static func _check_endless(c: EndlessConfig, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.squad.is_empty():
		problems.append("%s: squad is empty" % label)
	if c.back_row.has(null):
		problems.append("%s: back_row has an empty slot" % _label(c))
	if c.support_size < 0:
		problems.append("%s: support_size must not be negative" % label)
	_check_support_zone(label, c.support, c.support_size, problems)
	if c.squad_size < 1:
		problems.append("%s: squad_size must be at least 1" % label)
	if c.back_row_size < 0:
		problems.append("%s: back_row_size must not be negative" % label)
	for hero in c.squad:
		if hero == null:
			problems.append("%s: a squad entry is empty" % label)
	if c.wave_size_start < 1 or c.wave_size_cap < c.wave_size_start:
		problems.append("%s: wave sizes need 1 <= start <= cap" % label)
	if c.wave_size_step_waves < 1:
		problems.append("%s: wave_size_step_waves must be at least 1" % label)
	if c.hp_growth < 1.0 or c.attack_growth < 1.0:
		problems.append("%s: growth must be 1 or more" % label)
	if c.pool.is_empty():
		problems.append("%s: enemy pool is empty" % label)
	var first_wave_rows := 0
	for row in c.pool:
		if row == null or row.enemy == null:
			problems.append("%s: a pool row has no enemy" % label)
			continue
		if row.weight <= 0.0:
			problems.append("%s: pool row '%s' needs weight above 0" % [label, row.enemy.id])
		if row.first_wave < 1:
			problems.append("%s: pool row '%s' needs first_wave of 1 or more" % [label, row.enemy.id])
		elif row.first_wave == 1:
			first_wave_rows += 1
	if not c.pool.is_empty() and first_wave_rows == 0:
		problems.append("%s: no pool row is available in wave 1" % label)
	if c.reward_every_waves < 1:
		problems.append("%s: reward_every_waves must be at least 1" % label)
	if c.cards_offered < 2:
		problems.append("%s: cards_offered must be at least 2" % label)
	if c.heal_share <= 0.0 or c.revive_share <= 0.0:
		problems.append("%s: heal_share and revive_share must be above 0" % label)


static func _check_upgrade(u: SquadUpgradeData, problems: PackedStringArray) -> void:
	if u.display_name.is_empty() or u.description.is_empty():
		problems.append("%s: needs a name and a description" % _label(u))
	if u.percent <= 0.0 and u.flat <= 0:
		problems.append("%s: percent or flat must be above 0" % _label(u))


static func _label(res: Resource) -> String:
	var where := res.resource_path if not res.resource_path.is_empty() else "built in code"
	return "%s '%s' (%s)" % [ContentRegistry.type_name_of(res), ContentRegistry.id_of(res), where]


static func _check_audio(map: AudioMap, problems: PackedStringArray) -> void:
	var keys := {}
	for e in map.sounds:
		if e == null:
			problems.append("audio map: an entry is empty")
			continue
		if keys.has(e.key):
			problems.append("audio map: key %s twice" % e.key)
		keys[e.key] = true
		if not ResourceLoader.exists(e.path):
			problems.append("audio map: %s: file %s does not exist" % [e.key, e.path])
	for kind in map.kind_sounds:
		if not EffectStyle.Kind.has(String(kind)):
			problems.append("audio map: kind_sounds has unknown attack kind %s" % kind)
		if not keys.has(StringName(map.kind_sounds[kind])):
			problems.append("audio map: kind_sounds[%s] names a missing sound" % kind)
	for scene in map.scene_music:
		if not ResourceLoader.exists(String(scene)):
			problems.append("audio map: scene_music scene %s does not exist" % scene)
		if not keys.has(StringName(map.scene_music[scene])):
			problems.append("audio map: scene_music[%s] names a missing sound" % scene)
	for key in [&"ui_click", &"ui_hover", &"ui_back"]:
		if not keys.has(key):
			problems.append("audio map: sound %s is required" % key)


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


static func _check_move(s: MoveData, problems: PackedStringArray, checked: Dictionary) -> void:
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
		_check_status_in_move(s, effect, problems)
	if s.energy_cost < 0 or s.energy_gain < 0:
		problems.append("%s: energy cost and gain must not be negative" % _label(s))
	if s.uses_picked_target() and s.pick == MoveData.Pick.NONE:
		problems.append("%s: an effect aims at the picked target but pick is NONE" % _label(s))
	if not s.uses_picked_target() and s.pick != MoveData.Pick.NONE:
		problems.append("%s: pick is set but no effect aims at the picked target" % _label(s))


## Guidelines and unrunnable setups for a status effect used in a move (ticket 11).
static func _check_status_in_move(s: MoveData, effect: EffectData, problems: PackedStringArray) -> void:
	if effect is CleanseEffect and effect.timing == EffectData.Timing.PER_HIT:
		warnings.append("%s: a cleanse should fire once per move, not per hit (guideline)" % _label(s))
	var status := effect as StatusEffect
	if status == null:
		return
	var per_hit := status.timing == EffectData.Timing.PER_HIT
	if per_hit and (status is ShieldEffect or status is TauntEffect or status is StunEffect):
		warnings.append("%s: shield, taunt and stun should fire once per move, not per hit (guideline)" % _label(s))
	if per_hit and s.hit_count() <= 0:
		problems.append("%s: a per-hit status needs a damage effect with hits in the same move" % _label(s))
	if per_hit and status.needs_damage:
		warnings.append("%s: needs_damage has no effect on a per-hit status (it always needs damage)" % _label(s))
	if status is StatChangeEffect and status.good != ((status as StatChangeEffect).share > 0):
		warnings.append("%s: status '%s' is marked %s but its share goes the other way (guideline)" % [
				_label(s), status.label(), "good" if status.good else "bad"])


static func _check_stats(res: Resource, problems: PackedStringArray) -> void:
	for stat in ["max_hp", "attack", "speed"]:
		if int(res.get(stat)) <= 0:
			problems.append("%s: %s must be above 0" % [_label(res), stat])
	if int(res.get("defense")) < 0:
		problems.append("%s: defense must not be negative" % _label(res))


static func _total_damage(m: MoveData) -> float:
	var total := 0.0
	for effect in m.effects:
		if effect is DamageEffect:
			total += (effect as DamageEffect).multiplier
	return total


static func _total_healing(m: MoveData) -> float:
	var total := 0.0
	for effect in m.effects:
		if effect is HealEffect:
			total += (effect as HealEffect).multiplier
	return total


static func _check_character(c: CharacterData, problems: PackedStringArray, checked: Dictionary) -> void:
	_check_stats(c, problems)
	var slots := {"basic": c.basic, "light": c.light, "heavy": c.heavy, "ultimate": c.ultimate}
	var kinds := {"basic": MoveData.Kind.BASIC, "light": MoveData.Kind.LIGHT, "heavy": MoveData.Kind.HEAVY, "ultimate": MoveData.Kind.ULTIMATE}
	for slot_name in slots:
		var s: MoveData = slots[slot_name]
		if s == null:
			problems.append("%s: missing %s move" % [_label(c), slot_name])
			continue
		_check_move(s, problems, checked)
		if s.kind != kinds[slot_name]:
			problems.append("%s: %s slot holds '%s', whose kind is %s, not %s" % [_label(c), slot_name, s.id,
					MoveData.Kind.keys()[s.kind], MoveData.Kind.keys()[kinds[slot_name]]])
	if c.assist != null:
		_check_move(c.assist, problems, checked)
		if c.assist.kind != MoveData.Kind.ASSIST:
			problems.append("%s: assist slot holds '%s', whose kind is %s, not ASSIST" % [_label(c), c.assist.id, MoveData.Kind.keys()[c.assist.kind]])
		if c.assist.energy_cost > 0:
			problems.append("%s: assist must not cost energy" % _label(c))
		if c.assist.skill_point_change != 0:
			problems.append("%s: assist must not change skill points (it earns and costs none)" % _label(c))
		if c.light != null:
			var too_much_damage := _total_damage(c.assist) > _total_damage(c.light) * 1.5  # tune-ok
			var too_much_healing := _total_healing(c.assist) > _total_healing(c.light) * 1.5  # tune-ok
			if too_much_damage or too_much_healing:
				warnings.append("%s: assist is far stronger than its Light move (guideline)" % _label(c))
	if c.support_skill != null:
		_check_support_skill(c, problems, checked)
	if c.basic != null and c.basic.skill_point_change < 0:
		problems.append("%s: basic must not spend skill points (skill_point_change < 0), a basic must always be usable" % _label(c))
	if c.ultimate != null and c.ultimate.energy_cost <= 0:
		problems.append("%s: ultimate energy_cost must be above 0" % _label(c))
	if c.ultimate != null and c.ultimate.energy_cost > c.max_energy:
		problems.append("%s: ultimate costs more energy than max_energy, it can never be used" % _label(c))
	if c.crit_chance > 1:
		problems.append("%s: crit_chance must be at most 1" % _label(c))
	if c.crit_damage >= 0 and c.crit_damage < 1:
		problems.append("%s: crit_damage must be at least 1 (or negative to use the global one)" % _label(c))
	if c.icon != null and (c.icon.resource_path.is_empty() or c.icon.get_width() != c.icon.get_height()):
		problems.append("%s: icon must be a saved square picture (e.g. assets/icons/%s.png)" % [_label(c), c.id])
	if c.default_skin == null:
		problems.append("%s: default_skin is empty" % _label(c))
	elif not c.skins.has(c.default_skin):
		problems.append("%s: default_skin is not in its skins list" % _label(c))
	if c.skins.has(null):
		problems.append("%s: skins list has an empty slot" % _label(c))
	# Guidelines, only warnings (docs/adr/0002): they are not errors.
	if c.light != null and c.heavy != null:
		if c.light.skill_point_change != c.heavy.skill_point_change or c.light.energy_gain != c.heavy.energy_gain:
			warnings.append("%s: Light and Heavy differ in skill point cost or energy gain (guideline)" % _label(c))
		if not is_equal_approx(_total_damage(c.light), _total_damage(c.heavy)):
			warnings.append("%s: Light and Heavy differ in total damage (guideline)" % _label(c))
	if c.basic != null and c.basic.skill_point_change <= 0:
		warnings.append("%s: Basic does not earn skill points (guideline)" % _label(c))


## A support skill is either a permanent buff (only SupportBuff effects) or a charging
## skill (a charge source, no SupportBuff). It costs no skill points and no energy.
static func _check_support_skill(c: CharacterData, problems: PackedStringArray, checked: Dictionary) -> void:
	var s := c.support_skill
	_check_move(s, problems, checked)
	if s.kind != MoveData.Kind.SUPPORT:
		problems.append("%s: support_skill slot holds '%s', whose kind is %s, not SUPPORT" % [_label(c), s.id, MoveData.Kind.keys()[s.kind]])
	if s.energy_cost > 0 or s.energy_gain > 0:
		problems.append("%s: support skill must not cost or give its own energy (supporters have none)" % _label(c))
	if s.skill_point_change != 0:
		problems.append("%s: support skill must not change skill points through skill_point_change (use a SkillPointsEffect)" % _label(c))
	var has_buff := false
	var has_other := false
	for effect in s.effects:
		if effect is SupportBuff:
			has_buff = true
		elif effect != null:
			has_other = true
	if s.is_charging_support():
		if has_buff:
			problems.append("%s: a charging support skill must not have SupportBuff effects (one kind per supporter)" % _label(c))
		if s.charge_per_event <= 0 or s.charge_needed <= 0:
			problems.append("%s: a charging support skill needs charge_per_event and charge_needed above 0" % _label(c))
		if _has_energy_effect_on_self(s):
			problems.append("%s: support skill gives energy to the supporter, who has none" % _label(c))
		if c.heavy != null:
			var heavy_damage := _total_damage(c.heavy)
			var heavy_healing := _total_healing(c.heavy)
			if _total_damage(s) > heavy_damage * 1.5 or _total_healing(s) > heavy_healing * 1.5:  # tune-ok
				warnings.append("%s: triggered support skill is far stronger than its Heavy move (guideline)" % _label(c))
	else:
		if has_other or not has_buff:
			problems.append("%s: a permanent support skill needs SupportBuff effects and nothing else (or set a charge_source)" % _label(c))
		if s.charge_per_event != 0 or s.charge_needed != 0:
			problems.append("%s: charge numbers are set but charge_source is NONE" % _label(c))


static func _has_energy_effect_on_self(s: MoveData) -> bool:
	for effect in s.effects:
		if effect is EnergyEffect and effect.target == EffectData.Target.CASTER:
			return true
	return false


## Warns when the support buffs of one squad add up above the balance limit on a stat.
static func _check_support_zone(label: String, support: Array, size: int, problems: PackedStringArray) -> void:
	if support.has(null):
		problems.append("%s: support has an empty slot" % label)
	if size >= 0 and support.size() > size:
		problems.append("%s: support has more heroes than support_size" % label)
	var totals := {}
	for hero in support:
		if hero == null:
			continue
		if not hero.can_be_support():
			problems.append("%s: support hero '%s' has no support skill" % [label, hero.id])
			continue
		for effect in hero.support_skill.effects:
			if effect is SupportBuff:
				totals[effect.stat] = totals.get(effect.stat, 0.0) + effect.share
	if _balance != null and _balance.support_buff_warn_total > 0.0:
		for stat in totals:
			if totals[stat] > _balance.support_buff_warn_total:
				warnings.append("%s: support buffs add up to +%d%% %s, above the guideline (guideline)" % [
						label, roundi(totals[stat] * 100.0), SupportBuff.Stat.keys()[stat]])  # tune-ok


static func _check_enemy(e: EnemyData, problems: PackedStringArray, checked: Dictionary) -> void:
	_check_stats(e, problems)
	if e.flat_damage_cut < 0:
		problems.append("%s: flat_damage_cut must not be negative" % _label(e))
	if e.shield_layers < 0:
		problems.append("%s: shield_layers must not be negative" % _label(e))
	if e.moves.is_empty():
		problems.append("%s: has no moves" % _label(e))
	for entry in e.moves:
		if entry == null or entry.move == null:
			problems.append("%s: moves list has an empty slot" % _label(e))
			continue
		if entry.weight <= 0:
			problems.append("%s: move '%s' weight must be above 0" % [_label(e), entry.move.id])
		_check_move(entry.move, problems, checked)
		if entry.move.energy_cost > 0:
			problems.append("%s: enemy move '%s' costs energy, enemies have none" % [_label(e), entry.move.id])
		_check_telegraph(e, entry, problems)
	if e.skin == null:
		problems.append("%s: skin is empty" % _label(e))
	_check_phases(e, problems, checked)


static func _check_telegraph(e: EnemyData, entry: EnemyMoveEntry, problems: PackedStringArray) -> void:
	if not entry.telegraphed:
		return
	var label := _label(e)
	if entry.break_threshold <= 0.0 or entry.break_threshold > 1.0:
		problems.append("%s: telegraphed move '%s' needs a break_threshold above 0 and at most 1" % [label, entry.move.id])
	if entry.delay_turns < 1:
		problems.append("%s: telegraphed move '%s' needs delay_turns of at least 1" % [label, entry.move.id])
	if entry.move.pick != MoveData.Pick.OPPONENT:
		problems.append("%s: telegraphed move '%s' must pick one opponent" % [label, entry.move.id])


static func _check_phases(e: EnemyData, problems: PackedStringArray, checked: Dictionary) -> void:
	var label := _label(e)
	var previous := 100.0
	for phase in e.phases:
		if phase == null:
			problems.append("%s: phases list has an empty slot" % label)
			continue
		if phase.hp_threshold <= 0.0 or phase.hp_threshold >= previous:
			problems.append("%s: phase thresholds must go down, each between 0 and 100 (got %s)" % [label, phase.hp_threshold])
		previous = phase.hp_threshold
		if phase.attack_mult <= 0.0 or phase.speed_mult <= 0.0 or phase.defense_mult < 0.0:
			problems.append("%s: phase stat multipliers must be above 0" % label)
		if phase.summon_count < 0 or (phase.summon_count > 0 and phase.summons.is_empty()):
			problems.append("%s: a phase that summons needs enemies in its summons list" % label)
		for summon in phase.summons:
			if summon == null:
				problems.append("%s: summons list has an empty slot" % label)
			elif not summon.phases.is_empty():
				problems.append("%s: summoned enemy '%s' must not have phases itself" % [label, summon.id])
		if phase.shield != null:
			for p in phase.shield.validate():
				problems.append("%s: phase shield: %s" % [label, p])
		var does_something := not phase.moves.is_empty() or phase.summon_count > 0 or phase.changes_stats() \
				or phase.heal_share > 0.0 or phase.shield != null
		if not does_something:
			problems.append("%s: a phase at %s%% does nothing" % [label, phase.hp_threshold])
		for entry in phase.moves:
			if entry == null or entry.move == null or entry.weight <= 0.0:
				problems.append("%s: a phase move row needs a move and a weight above 0" % label)
				continue
			_check_move(entry.move, problems, checked)
			_check_telegraph(e, entry, problems)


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
	if sb.back_row.has(null):
		problems.append("%s: back_row has an empty slot" % _label(sb))
	_check_support_zone(_label(sb), sb.support, -1, problems)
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
	if b.enemy_field_size <= 0 or b.action_queue_max <= 0:
		problems.append("%s: enemy_field_size and action_queue_max must be above 0" % _label(b))
	if b.assist_turn_delay_multiplier <= 0:
		problems.append("%s: assist_turn_delay_multiplier must be above 0" % _label(b))
	if b.follow_up_turns_per_break < 0 or b.follow_up_chain_limit < 0:
		problems.append("%s: follow_up_turns_per_break and follow_up_chain_limit must not be negative" % _label(b))
	if b.layer_damage_multiplier <= 0 or b.break_damage_multiplier <= 0 or b.break_turns < 1:
		problems.append("%s: layer_damage_multiplier and break_damage_multiplier must be above 0, break_turns at least 1" % _label(b))
	if b.support_buff_warn_total < 0:
		problems.append("%s: support_buff_warn_total must not be negative" % _label(b))
	if b.minimum_damage < 0 or b.energy_on_hit_taken < 0:
		problems.append("%s: minimum_damage and energy_on_hit_taken must not be negative" % _label(b))


static func _check_hub_presentation(p: HubPresentationConfig, problems: PackedStringArray) -> void:
	var must_be_positive := {
		"map_strip_height": p.map_strip_height, "map_column_width": p.map_column_width,
		"map_row_height": p.map_row_height, "map_button_size.x": p.map_button_size.x,
		"map_button_size.y": p.map_button_size.y, "map_font_size": p.map_font_size,
		"camera_distance": p.camera_distance, "camera_fov": p.camera_fov, "tile_size": p.tile_size,
		"tile_thickness": p.tile_thickness, "row_gap": p.row_gap, "hero_scale": p.hero_scale,
		"tag_font_size": p.tag_font_size, "caption_font_size": p.caption_font_size,
		"bench_card_size.x": p.bench_card_size.x, "bench_card_size.y": p.bench_card_size.y,
		"shop_card_size.x": p.shop_card_size.x, "shop_card_size.y": p.shop_card_size.y,
		"icon_size": p.icon_size, "card_font_size": p.card_font_size,
		"card_small_font_size": p.card_small_font_size, "title_font_size": p.title_font_size,
		"body_font_size": p.body_font_size, "hint_font_size": p.hint_font_size,
		"message_font_size": p.message_font_size, "message_seconds": p.message_seconds,
	}
	for field in must_be_positive:
		if must_be_positive[field] <= 0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	if p.camera_pitch_degrees < 20 or p.camera_pitch_degrees > 89:
		problems.append("%s: camera_pitch_degrees must be between 20 and 89" % _label(p))
	if p.tile_gap < 0 or p.support_gap < 0:
		problems.append("%s: tile_gap and support_gap must not be negative" % _label(p))
	if p.tile_empty_dim < 0 or p.tile_empty_dim > 1:
		problems.append("%s: tile_empty_dim must be between 0 and 1" % _label(p))


static func _check_presentation(p: BattlePresentationConfig, problems: PackedStringArray) -> void:
	var must_be_positive := {
		"camera_fov": p.camera_fov, "capsule_height": p.capsule_height,
		"capsule_radius": p.capsule_radius, "lunge_duration": p.lunge_duration,
		"lunge_return_duration": p.lunge_return_duration, "hit_flash_duration": p.hit_flash_duration,
		"hp_bar_duration": p.hp_bar_duration, "number_float_time": p.number_float_time,
		"defeat_duration": p.defeat_duration, "toast_duration": p.toast_duration,
		"number_font_size": p.number_font_size, "crit_font_size": p.crit_font_size,
		"turn_preview_count": p.turn_preview_count, "back_row_scale": p.back_row_scale,
		"swap_duration": p.swap_duration,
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
