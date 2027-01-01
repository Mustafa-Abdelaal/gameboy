class_name ContentValidator
extends RefCounted
## Checks gameplay data for mistakes. tools/validate_content.gd runs it on
## everything under res://content; tests run it on resources they build.
## When you add a resource type, add its checks here.


## The most floating specks a stage's ambience may ask for: they are drawn every frame, all battle long.
const MAX_STAGE_MOTES := 600

## Returns one readable line per problem; empty means the data is fine.
## `resources` is the list of top-level content resources (one per file).
## Warnings (guideline breaks, not errors) from the last validate() call.
static var warnings := PackedStringArray()
## The BalanceConfig among the resources being checked, for the guideline limits (or null).
static var _balance: BalanceConfig


static func validate(resources: Array) -> PackedStringArray:
	warnings = PackedStringArray()
	_balance = null
	var picks: FxPicks = null
	for res in resources:
		if res is BalanceConfig:
			_balance = res
		elif res is FxPicks:
			picks = res
	var problems := PackedStringArray()
	var rig := _find_camera_rig(resources)
	var body_cues := _find_body_cues(resources)
	var prop_cues := _find_prop_cues(resources)
	var stage_cues := _find_stage_cues(resources)
	_check_duplicate_ids(resources, problems)
	_check_lists(resources, problems)
	_check_presentation_sounds(resources, problems)
	_check_subtitles(resources, problems)
	_check_mouths(resources, problems)
	_check_moment_voices(resources, problems)
	_check_themes(resources, problems)
	var audio := _joined_audio(resources)
	if audio != null:
		_check_audio(audio, problems)
	var checked_skills := {}
	for res in resources:
		if res is MoveData:
			_check_move(res, problems, checked_skills)
		elif res is MoveTemplate:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is CharacterData:
			_check_character(res, problems, checked_skills)
		elif res is WeaponData:
			_check_weapon(res, problems, checked_skills)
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
		elif res is ClassTable:
			problems.append_array(res.validate())
		elif res is EndlessConfig:
			_check_endless(res, problems)
		elif res is StageData:
			_check_stage(res, problems)
		elif res is LightingPreset:
			_check_lighting(res, problems)
		elif res is TransitionsConfig:
			for problem: String in (res as TransitionsConfig).validate():
				problems.append("%s: %s" % [_label(res), problem])
		elif res is UltimateTakeover:
			_check_takeover(res, problems)
		elif res is RunConfig:
			_check_run(res, problems)
		elif res is MetaConfig:
			_check_meta(res, problems)
		elif res is SquadUpgradeData:
			_check_upgrade(res, problems)
		elif res is BattlePresentationConfig:
			_check_presentation(res, problems)
		elif res is HubPresentationConfig:
			_check_hub_presentation(res, problems)
		elif res is ResultScreenConfig:
			_check_result_screen(res, problems)
		elif res is AttributeIcons:
			problems.append_array(res.validate())
		elif res is StatusIcons:
			problems.append_array(res.validate())
		elif res is TeamBannerConfig:
			_check_team_banner(res, problems)
		elif res is TeamSelectConfig:
			_check_team_select(res, problems)
		elif res is AnimationMap:
			_check_animation_map(res, resources, problems)
		elif res is AnimationInteractions:
			_check_animation_rules(res.rules, _label(res), problems)
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
			_check_pair_characters(res, resources, problems)
		elif res is HitTierBands:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is CameraRig:
			problems.append_array(res.validate())
		elif res is CameraShot or res is CameraMove or res is CameraKey:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is CompanionLook:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is CompanionConfig:
			problems.append_array(res.validate())
		elif res is HudBoxes:
			problems.append_array(res.validate())
		elif res is FeedbackLibrary:
			problems.append_array(res.validate())
		elif res is WorldStopConfig:
			problems.append_array(res.validate())
		elif res is PropCueConfig:
			problems.append_array(res.validate())
		elif res is BodyCueConfig:
			problems.append_array(res.validate())
		elif res is StageCueConfig:
			problems.append_array(res.validate())
		elif res is MoveTimeline:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
			# Several fx_schedule cues are fine: the cue player gives each running schedule its own player.
			for cue in res.cues:
				_check_camera_cue(res, cue, rig, problems)
				_check_schedule_cue(res, cue, problems)
				_check_body_cue(res, cue, body_cues, problems)
				_check_prop_cue(res, cue, prop_cues, problems)
				_check_stage_cue(res, cue, stage_cues, problems)
			for w in res.warnings():
				warnings.append("%s: %s" % [_label(res), w])
		elif res is FxSchedule:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
			for e: FxScheduleEntry in res.entries:
				if e != null and e.preset != &"" and picks != null:
					for p in picks.problems_of(e):
						problems.append("%s: %s" % [_label(res), p])
		elif res is FxPicks:
			problems.append_array(res.validate())
		elif res is WeightRecipes:
			problems.append_array(res.validate(picks, stage_cues))
		elif res is FxPreset:
			problems.append_array(res.validate(picks))
		elif res is MadaraFireLook:
			problems.append_array(res.validate())
		elif res is GravityFxLook:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is TimelineSet:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is TuningRanges:
			problems.append_array(res.validate())
		elif res is SceneFxPalette:
			problems.append_array(res.validate())
		elif res is VfxConfig:
			problems.append_array(res.validate())
		elif res is TracedPair or res is TracedWeaponLook:
			problems.append_array(res.validate())
		elif res is WeaponTrailLook:
			problems.append_array(res.validate())
		elif res is PoseCoverConfig:
			problems.append_array(res.validate())
		elif res is MouthTimings:
			for p in res.validate():
				problems.append("%s: %s" % [_label(res), p])
		elif res is SkinData:
			_check_skin_base(res, problems)
			problems.append_array(res.validate_idle_variations())
		elif res is FaceExpressions:
			problems.append_array(res.validate())
		elif res is WeaponLookConfig:
			problems.append_array(res.validate())
		elif res is WorkshopLook:
			problems.append_array(res.validate())
		if res is Resource and res.get("id") != null and ContentRegistry.id_of(res).is_empty():
			problems.append("%s: id is empty" % _label(res))
	_check_weapon_set(resources, problems)
	return problems


## The camera rig the battle uses: a CameraRig among the resources, else the one the presentation config points at.
static func _find_camera_rig(resources: Array) -> CameraRig:
	for res in resources:
		if res is CameraRig:
			return res
	for res in resources:
		if res is BattlePresentationConfig and res.camera_rig != null:
			return res.camera_rig
	return null


static func _find_body_cues(resources: Array) -> BodyCueConfig:
	for res in resources:
		if res is BodyCueConfig:
			return res
		if res is BattlePresentationConfig and res.body_cues != null:
			return res.body_cues
	return null


static func _find_prop_cues(resources: Array) -> PropCueConfig:
	for res in resources:
		if res is PropCueConfig:
			return res
		if res is BattlePresentationConfig and res.prop_cues != null:
			return res.prop_cues
	return null


static func _find_stage_cues(resources: Array) -> StageCueConfig:
	for res in resources:
		if res is StageCueConfig:
			return res
		if res is BattlePresentationConfig and res.stage_cues != null:
			return res.stage_cues
	return null


## An impact, light, dim or gust cue must stay inside the limits of stage_cues.tres.
static func _check_stage_cue(timeline: MoveTimeline, cue: TimelineCue, limits: StageCueConfig, problems: PackedStringArray) -> void:
	if limits == null or cue == null:
		return
	for problem in limits.cue_problems(cue):
		problems.append("%s: %s" % [_label(timeline), problem])


## A prop cue must stay inside the limits of prop_cues.tres.
static func _check_prop_cue(timeline: MoveTimeline, cue: TimelineCue, limits: PropCueConfig, problems: PackedStringArray) -> void:
	if cue == null or limits == null:
		return
	for problem in limits.cue_problems(cue):
		problems.append("%s: %s" % [_label(timeline), problem])


## A path or speed cue must stay inside the limits of body_cues.tres.
static func _check_body_cue(timeline: MoveTimeline, cue: TimelineCue, limits: BodyCueConfig, problems: PackedStringArray) -> void:
	if cue == null or limits == null:
		return
	for problem in limits.cue_problems(cue):
		problems.append("%s: %s" % [_label(timeline), problem])


## A camera_shot cue must name a shot of the rig, a camera_move cue a move of it.
static func _check_camera_cue(timeline: MoveTimeline, cue: TimelineCue, rig: CameraRig, problems: PackedStringArray) -> void:
	if cue == null or rig == null:
		return
	if cue.kind == &"camera_shot" and rig.shot(cue.name) == null:
		problems.append("%s: camera_shot cue names an unknown shot '%s' (known: %s)" % [_label(timeline), cue.name, rig.shots.keys()])
	elif cue.kind == &"camera_move" and rig.move(cue.name) == null:
		problems.append("%s: camera_move cue names an unknown move '%s' (known: %s)" % [_label(timeline), cue.name, rig.moves.keys()])


## An fx_schedule cue names a schedule file, and does not restart it at every hit.
static func _check_schedule_cue(timeline: MoveTimeline, cue: TimelineCue, problems: PackedStringArray) -> void:
	if cue == null or cue.kind != &"fx_schedule":
		return
	var path := FxSchedule.path_for(cue.name)
	if cue.name.is_empty() or not ResourceLoader.exists(path):
		problems.append("%s: fx_schedule cue names no schedule file (%s)" % [_label(timeline), path])
	if cue.scope == TimelineCue.Scope.EACH_HIT:
		problems.append("%s: fx_schedule cue '%s' would restart at every hit: scope must be MOVE or LAST_HIT" % [_label(timeline), cue.name])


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
		if d != null:
			_check_enemy_growth(d, "%s: difficulty %s" % [label, d.id], problems)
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
	_check_player_levels(c, label, problems)
	if c.max_rank < 1 or c.merge_copies < 2 or c.stat_bonus_per_rank < 0.0:
		problems.append("%s: max_rank must be at least 1, merge_copies at least 2 and the rank bonus not negative" % label)
	if c.pool_copies < 1 or c.shop_size < 1 or c.refresh_cost < 0:
		problems.append("%s: pool_copies and shop_size must be at least 1 and refresh_cost not negative" % label)
	if c.free_refreshes_per_stop < 0:
		problems.append("%s: free_refreshes_per_stop must not be negative" % label)
	if c.free_weapon_refreshes_per_stop < 0:
		problems.append("%s: free_weapon_refreshes_per_stop must not be negative" % label)
	if c.sell_share <= 0.0 or c.sell_share > 1.0:
		problems.append("%s: sell_share must be above 0 and at most 1 (else selling pays nothing, or more than it cost)" % label)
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


## The extra enemy strength by stop of one run length: it starts at stop 1, goes up stop by stop, and no number falls.
static func _check_enemy_growth(d: RunDifficulty, label: String, problems: PackedStringArray) -> void:
	if d.enemy_growth.is_empty() or d.enemy_growth.has(null):
		problems.append("%s: enemy_growth needs at least one row and no empty entry" % label)
		return
	if d.enemy_growth[0].from_stop != 1:
		problems.append("%s: the first enemy_growth row must be from_stop 1" % label)
	for i in d.enemy_growth.size():
		var row := d.enemy_growth[i]
		if minf(minf(row.hp_mult, row.attack_mult), minf(row.boss_hp_mult, row.boss_attack_mult)) < 1.0:
			problems.append("%s: enemy_growth row %d has a multiplier below 1" % [label, i + 1])
		if i == 0:
			continue
		var before := d.enemy_growth[i - 1]
		if row.from_stop <= before.from_stop:
			problems.append("%s: enemy_growth rows must go up in from_stop" % label)
		if row.hp_mult < before.hp_mult or row.attack_mult < before.attack_mult \
				or row.boss_hp_mult < before.boss_hp_mult or row.boss_attack_mult < before.boss_attack_mult:
			problems.append("%s: enemy_growth row %d is weaker than the row before it" % [label, i + 1])


## The player level of a run: the team limit per level, the XP table and price, and the bonus team slots.
static func _check_player_levels(c: RunConfig, label: String, problems: PackedStringArray) -> void:
	if c.team_limits.is_empty() or c.xp_to_next.size() != c.team_limits.size() - 1:
		problems.append("%s: team_limits needs one number per level and xp_to_next one fewer" % label)
		return
	for i in range(1, c.team_limits.size()):
		if c.team_limits[i] < c.team_limits[i - 1]:
			problems.append("%s: team_limits must not go down from one level to the next" % label)
			break
	if c.xp_to_next.any(func(xp: int) -> bool: return xp < 1):
		problems.append("%s: every xp_to_next must be at least 1" % label)
	if c.team_limits[0] < c.starting_squad_size:
		problems.append("%s: the first team limit must hold the starting squad" % label)
	if c.team_limits[-1] + c.bonus_team_slots_max > c.front_size + c.back_size + c.support_size:
		problems.append("%s: the highest team limit plus the bonus slots is more than the board has places" % label)
	if c.xp_buy_cost < 1 or c.xp_buy_amount < 1 or c.xp_per_win < 0:
		problems.append("%s: xp_buy_cost and xp_buy_amount must be at least 1 and xp_per_win not negative" % label)
	if c.bonus_team_slots_max < 0 or c.bonus_team_slot_price < 1:
		problems.append("%s: bonus_team_slots_max must not be negative and its price at least 1" % label)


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
				var file_data := load("res://content/characters/" + f) as CharacterData
				if file_data != null and file_data.pending_roster:
					continue
				problems.append("%s: content/characters/%s has no run row" % [label, f])


static func _check_meta(c: MetaConfig, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.starting_roster.is_empty():
		problems.append("%s: the starting roster must have at least one character" % label)
	for ch in c.starting_roster:
		if ch == null:
			problems.append("%s: an empty slot in the starting roster" % label)


static func _check_stage(c: StageData, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.id.is_empty() or c.display_name.is_empty():
		problems.append("%s: needs an id and a display_name" % label)
	if c.lighting == null:
		problems.append("%s: needs a lighting preset (content/lighting/<stage>.tres)" % label)
	if c.fog_density < 0.0 or c.particle_amount < 0:
		problems.append("%s: fog and particle values must not be negative" % label)
	if c.particle_amount > 0 and (c.particle_lifetime <= 0.0 or c.particle_size <= 0.0):
		problems.append("%s: particles need a lifetime and size above 0" % label)
	for prop in c.props:
		if prop == null or prop.size.x <= 0.0 or prop.size.y <= 0.0:
			problems.append("%s: a prop is missing or has a size of 0" % label)
			break
	_check_stage_room(c, label, problems)
	if c.ambience != null:
		_check_stage_ambience(c, label, problems)


## The floating specks and light shafts stay out of the battle circle, are few, and have sizes and times that work.
static func _check_stage_ambience(c: StageData, label: String, problems: PackedStringArray) -> void:
	var a := c.ambience
	if a.hidden_at_light >= a.full_at_light:
		problems.append("%s: ambience hidden_at_light must be below full_at_light" % label)
	var total := 0
	for i in a.motes.size():
		var m := a.motes[i]
		var where := "%s: ambience motes %d" % [label, i]
		if m == null:
			problems.append("%s: is empty" % where)
			continue
		total += m.count
		if m.count <= 0 or m.size_min <= 0.0 or m.size_max < m.size_min or m.energy < 0.0 or m.sway < 0.0 or m.stretch < 1.0:
			problems.append("%s: needs a count and size above 0, a stretch of 1 or more, and no negative energy or sway" % where)
		if m.sway_seconds <= 0.0 or m.twinkle_seconds <= 0.0:
			problems.append("%s: sway_seconds and twinkle_seconds must be above 0" % where)
		if m.near_camera:
			if minf(m.near_box.x, minf(m.near_box.y, m.near_box.z)) <= 0.0 or m.near_fade.x < 0.0 or m.near_fade.y <= m.near_fade.x:
				problems.append("%s: near_camera needs a near_box above 0 and a near_fade that rises" % where)
		else:
			if m.height_max <= m.height_min or m.radius_max < m.radius_min or m.radius_min <= 0.0:
				problems.append("%s: needs a radius_min above 0, and maxima above the minima" % where)
			if m.radius_min - m.sway < c.battle_radius:
				problems.append("%s: come to %.1f m from the centre, inside the battle circle (%.1f m)" % [where, m.radius_min - m.sway, c.battle_radius])
	if total > MAX_STAGE_MOTES:
		problems.append("%s: %d ambience motes, more than %d" % [label, total, MAX_STAGE_MOTES])
	var s := a.shafts
	if s == null:
		return
	if s.length <= 0.0 or s.strength < 0.0 or s.breathe_seconds <= 0.0 or s.near_fade.x < 0.0 or s.near_fade.y <= s.near_fade.x:
		problems.append("%s: ambience shafts need a length and breathe_seconds above 0, a near_fade that rises, and no negative strength" % label)
	for spot in s.spots:
		if spot.z <= 0.0 or Vector2(spot.x, spot.y).length() - spot.z * 0.5 < c.battle_radius:
			problems.append("%s: an ambience shaft at (%.1f, %.1f) has no width or stands inside the battle circle" % [label, spot.x, spot.y])


## Room to fight: props stay out of the clear circles, strewn things inside the battle circle stay low.
static func _check_stage_room(c: StageData, label: String, problems: PackedStringArray) -> void:
	var circles := c.clear_circles.duplicate()
	if c.battle_radius > 0.0:
		circles.append(Vector3(0, 0, c.battle_radius))
	for circle in circles:
		if circle.z <= 0.0:
			problems.append("%s: a clear circle needs a radius above 0 (x, z, radius)" % label)
			continue
		for i in c.props.size():
			var prop := c.props[i]
			if prop == null:
				continue
			var reach := StageBuilder.prop_reach(prop, Vector2(circle.x, circle.y))
			if reach < circle.z:
				problems.append("%s: prop %d reaches %.1f m from (%.1f, %.1f), inside the clear circle of %.1f m" % [label, i, reach, circle.x, circle.y, circle.z])
	for i in c.scatter.size():
		var s := c.scatter[i]
		if s == null or s.mesh == null:
			problems.append("%s: scatter %d is empty or has no mesh" % [label, i])
			continue
		if s.count < 0 or s.clumps < 0 or s.clump_radius < 0.0 or s.scale_min <= 0.0 or s.scale_max < s.scale_min \
				or s.radius_min < 0.0 or s.radius_max < s.radius_min:
			problems.append("%s: scatter %d has a negative count, a scale of 0, or a min above its max" % [label, i])
		var height := s.mesh.get_aabb().end.y * s.scale_max
		if s.radius_min < c.battle_radius and height > c.scatter_low_height:
			problems.append("%s: scatter %d stands %.2f m tall inside the battle circle (scatter_low_height is %.2f m)" % [label, i, height, c.scatter_low_height])


## Light numbers: no negative energy, strength or time, and a name.
static func _check_lighting(c: LightingPreset, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.id.is_empty():
		problems.append("%s: needs an id" % label)
	for field in [&"ambient_energy", &"sky_energy", &"key_energy", &"rim_energy", &"rim_specular", &"rim_on_surfaces", &"exposure",
			&"saturation", &"glow_intensity", &"glow_strength", &"glow_bloom", &"glow_hdr_threshold", &"floor_glow",
			&"blend_in_seconds", &"blend_out_seconds"]:
		var value: float = c.get(field)
		if value < 0.0 or is_nan(value) or is_inf(value):
			problems.append("%s: %s must be a number of 0 or more" % [label, field])
	if c.agx_white <= 0.0 or c.agx_contrast <= 0.0:
		problems.append("%s: agx_white and agx_contrast must be above 0" % label)


static func _check_takeover(c: UltimateTakeover, problems: PackedStringArray) -> void:
	var label := _label(c)
	if c.id.is_empty():
		problems.append("%s: needs an id" % label)
	if c.lighting == null:
		problems.append("%s: needs a lighting preset (the dark)" % label)
	for field in [&"spot_height", &"spot_radius", &"land_seconds", &"fade_seconds", &"wipe_seconds", &"wipe_width"]:
		if not c.get(field) > 0.0:
			problems.append("%s: %s must be above 0" % [label, field])
	for field in [&"spot_energy", &"beam_top_radius", &"land_delay", &"wipe_edge_width"]:
		if not c.get(field) >= 0.0:
			problems.append("%s: %s must be 0 or more" % [label, field])
	for lamp in ["front_light", "back_light"]:
		var energy: float = c.get(lamp + "_energy")
		if not energy >= 0.0:
			problems.append("%s: %s_energy must be 0 or more" % [label, lamp])
		var at: Vector3 = c.get(lamp + "_at")
		if energy > 0.0 and Vector2(at.x, at.z).is_zero_approx():
			problems.append("%s: %s_at must stand in front of, behind or beside her" % [label, lamp])
	if not (c.pool_soft_start >= 0.0 and c.pool_soft_start < 1.0):
		problems.append("%s: pool_soft_start must be 0 or more and below 1" % label)
	if not (c.beam_top_strength >= 0.0 and c.beam_top_strength <= 1.0):
		problems.append("%s: beam_top_strength must be between 0 and 1" % label)
	if not c.short_seconds > 0.0:
		problems.append("%s: short_seconds must be above 0" % label)
	if not c.skip_rate >= 1.0:
		problems.append("%s: skip_rate must be 1 or more" % label)
	if not (c.target_slow_factor > 0.0 and c.target_slow_factor <= 1.0):
		problems.append("%s: target_slow_factor must be above 0 and at most 1" % label)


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
	for i in c.pattern.size():
		var entry := c.pattern[i]
		if entry == null:
			problems.append("%s: pattern entry %d is empty" % [label, i + 1])
			continue
		if entry.normal_count < 0 or entry.boss_count < 0 or entry.normal_count + entry.boss_count < 1:
			problems.append("%s: pattern entry %d needs at least one enemy and no negative counts" % [label, i + 1])
		if entry.boss_count > 0 and entry.boss_pool.is_empty():
			problems.append("%s: pattern entry %d has bosses but an empty boss_pool" % [label, i + 1])
		if entry.boss_pool.has(null):
			problems.append("%s: pattern entry %d: boss_pool has an empty slot" % [label, i + 1])
		for boss in entry.boss_pool:
			if boss != null and boss.phases.is_empty():
				problems.append("%s: pattern entry %d: '%s' has no phases, so it is not a boss" % [label, i + 1, boss.id])
		if entry.boss_hp_mult <= 0.0 or entry.boss_attack_mult <= 0.0:
			problems.append("%s: pattern entry %d: boss multipliers must be above 0" % [label, i + 1])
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


## An animation map (spec 06): its character (or enemy) exists, and every rule has a known slot, a `library/clip` name and valid conditions.
static func _check_animation_map(map: AnimationMap, resources: Array, problems: PackedStringArray) -> void:
	var found := false
	for res in resources:
		if (res is CharacterData or res is EnemyData) and res.id == map.character_id:
			found = true
	if not found:
		problems.append("%s: character or enemy '%s' does not exist" % [_label(map), map.character_id])
	_check_animation_rules(map.rules, _label(map), problems)


## Every character named in a pair idle exists (a character or an enemy).
static func _check_pair_characters(inter: AnimationInteractions, resources: Array, problems: PackedStringArray) -> void:
	var ids := {}
	for res in resources:
		if res is CharacterData or res is EnemyData:
			ids[res.id] = true
	for pair in inter.pair_idles:
		if pair == null:
			continue
		for cid in [pair.character_a, pair.character_b]:
			if not cid.is_empty() and not ids.has(cid):
				problems.append("%s: pair idle names unknown character '%s'" % [_label(inter), cid])
	for cb in inter.kill_callbacks:
		if cb == null:
			continue
		for cid in [cb.killer, cb.victim]:
			if not cid.is_empty() and not ids.has(cid):
				problems.append("%s: kill callback names unknown character '%s'" % [_label(inter), cid])


static func _check_animation_rules(rules: Array, label: String, problems: PackedStringArray) -> void:
	for rule in rules:
		if rule == null:
			problems.append("%s: has an empty rule slot" % label)
			continue
		if not AnimationRule.SLOTS.has(rule.slot):
			problems.append("%s: rule has unknown slot '%s'" % [label, rule.slot])
		var parts := String(rule.clip).split("/")
		if parts.size() != 2 or parts[0].is_empty() or parts[1].is_empty():
			problems.append("%s: clip '%s' must look like library/clip" % [label, rule.clip])
		for c in rule.conditions:
			if c == null:
				problems.append("%s: rule for slot '%s' has an empty condition slot" % [label, rule.slot])
				continue
			for p in c.validate():
				problems.append("%s: slot '%s': %s" % [label, rule.slot, p])


## The sound keys the presentation config names must be in an audio map (skipped when none is given).
static func _check_presentation_sounds(resources: Array, problems: PackedStringArray) -> void:
	var keys := {}
	for res in resources:
		if res is AudioMap:
			for e in (res as AudioMap).sounds:
				if e != null:
					keys[e.key] = true
	if keys.is_empty():
		return
	for res in resources:
		if res is BattlePresentationConfig:
			for key: StringName in [res.boss_music_key, res.boss_arrival_sound, res.boss_phase_music_key]:
				if key != &"" and not keys.has(key):
					problems.append("%s: sound key %s is not in the audio map" % [_label(res), key])
		elif res is TransitionsConfig:
			for key in (res as TransitionsConfig).sounds():
				if key != &"" and not keys.has(key):
					problems.append("%s: sound key %s is not in the audio map" % [_label(res), key])


## Every file of every voice line needs its entry in a SubtitleMap (an empty line = a sound with no words).
static func _check_subtitles(resources: Array, problems: PackedStringArray) -> void:
	var map := _joined_subtitles(resources)
	var audio := _joined_audio(resources)
	if audio == null:
		return
	for e in audio.sounds:
		if e == null or e.bus != AudioHub.VOICE_BUS:
			continue
		var sub := map.entry(e.key) if map != null else null
		if sub == null:
			problems.append("subtitles: voice key %s has no text" % e.key)
			continue
		if sub.speaker.is_empty():
			problems.append("subtitles: %s has no speaker" % e.key)
		for path: String in [e.path] + Array(e.variants):
			if not sub.lines.has(path.get_file().get_basename()):
				problems.append("subtitles: %s: no line for %s" % [e.key, path.get_file()])


## A hero whose mouth follows the voice needs a list for every voice file in that folder: without one the mouth
## stays shut while the hero speaks.
static func _check_mouths(resources: Array, problems: PackedStringArray) -> void:
	var files := {}
	for res in resources:
		if res is AudioMap:
			for e in (res as AudioMap).sounds:
				if e != null and e.bus == AudioHub.VOICE_BUS:
					for path: String in [e.path] + Array(e.variants):
						files[path] = true
	for res in resources:
		if res is MouthTimings:
			for path: String in files:
				if path.begins_with(res.folder) and not res.has_file(path):
					problems.append("%s: no mouth timings for %s; run tools/voice/voice.sh <hero> mouth" % [_label(res), path.get_file()])


## A hero's own music is a track that exists, on a hero who can change (it starts with the change).
static func _check_themes(resources: Array, problems: PackedStringArray) -> void:
	var audio := _joined_audio(resources)
	for res in resources:
		var hero := res as CharacterData
		if hero == null or hero.changed_theme.is_empty():
			continue
		var entry := audio.entry(hero.changed_theme) if audio != null else null
		if entry == null or not ResourceLoader.exists(entry.path):
			problems.append("%s: changed_theme %s is not a track in the audio map" % [_label(hero), hero.changed_theme])
		if not hero.all_moves().any(func(m: MoveData) -> bool: return m.effects.any(func(e: EffectData) -> bool: return e is TransformEffect)):
			problems.append("%s: changed_theme needs a move with a TransformEffect" % _label(hero))


## Every line a skin names for a battle moment is a voice sound with its files and its words.
static func _check_moment_voices(resources: Array, problems: PackedStringArray) -> void:
	var audio := _joined_audio(resources)
	var subtitles := _joined_subtitles(resources)
	var heroes := resources.filter(func(res: Variant) -> bool: return res is CharacterData).map(
			func(hero: CharacterData) -> StringName: return hero.id)
	for res in resources:
		if res is VoiceRules:
			problems.append_array((res as VoiceRules).validate())
		if not res is SkinData:
			continue
		var table := (res as SkinData).moment_voice_sounds.duplicate()
		var about: Dictionary = (res as SkinData).team_voice_sounds
		for moment: Variant in about:
			for id: Variant in (about[moment] if about[moment] != null else {}):
				if not heroes.has(StringName(id)):
					problems.append("%s: team line %s: no character %s" % [_label(res), moment, id])
				table["%s with %s" % [moment, id]] = about[moment][id]
		for moment: Variant in table:
			if table[moment] == null:  # a variant refusing its base's line
				continue
			var who := "%s: moment line %s" % [_label(res), moment]
			var plain := StringName(str(moment).get_slice(" with ", 0))
			if not (VoiceRules.MOMENTS.has(plain) or VoiceRules.FOE_MOMENTS.has(plain)):
				problems.append("%s: unknown moment" % who)
			var key := StringName(table[moment])
			var entry := audio.entry(key) if audio != null else null
			if entry == null or entry.bus != AudioHub.VOICE_BUS:
				problems.append("%s: %s is not a voice sound in the audio map" % [who, key])
				continue
			for path: String in [entry.path] + Array(entry.variants):
				if not ResourceLoader.exists(path):
					problems.append("%s: file %s does not exist" % [who, path])
				if subtitles == null or (subtitles.line(key, path).is_empty() and not VoiceRules.FOE_MOMENTS.has(StringName(moment))):  # a boss may only roar
					problems.append("%s: no subtitle for %s" % [who, path.get_file()])


static func _joined_audio(resources: Array) -> AudioMap:
	var parts := resources.filter(func(res: Variant) -> bool: return res is AudioMap)
	return ContentRegistry.joined(parts, &"audio", &"sounds") as AudioMap


static func _joined_subtitles(resources: Array) -> SubtitleMap:
	var parts := resources.filter(func(res: Variant) -> bool: return res is SubtitleMap)
	return ContentRegistry.joined(parts, &"subtitles", &"entries") as SubtitleMap


## The sound, subtitle and face lists are one shared file plus one file per hero. No name is in two files, and
## a name starting with a hero's id is in that hero's file.
static func _check_lists(resources: Array, problems: PackedStringArray) -> void:
	var heroes: Array[StringName] = []
	for res in resources:
		if res is CharacterData:
			heroes.append((res as CharacterData).id)
	var seen := {}  # "Type/name" -> the file that has it
	for res: Variant in resources:
		var list: Array  # [shared id, array, name field]
		if res is AudioMap:
			list = [&"audio", &"sounds", &"key"]
			if res.id != &"audio":
				_check_hero_settings(res, problems)
		elif res is SubtitleMap:
			list = [&"subtitles", &"entries", &"key"]
		elif res is FaceExpressions:
			list = [&"face_expressions", &"sets", &"skin_id"]
		else:
			continue
		var file: String = res.resource_path if not res.resource_path.is_empty() else String(res.id)
		var shared: bool = res.id == list[0]
		if not shared and not heroes.is_empty() and not res.id in heroes:
			problems.append("%s: its id '%s' is not a hero" % [file, res.id])
		if not shared and not res.resource_path.is_empty() and res.resource_path.get_file().get_basename() != String(res.id):
			problems.append("%s: a hero's file is named after its id '%s'" % [file, res.id])
		for e: Variant in res.get(list[1]):
			if e == null:
				continue
			var key := String(e.get(list[2]))
			var mark := "%s/%s" % [list[1], key]
			if seen.has(mark):
				problems.append("%s: '%s' is defined twice, also in %s" % [file, key, seen[mark]])
			else:
				seen[mark] = file
			for hero in heroes:
				if key.begins_with(String(hero) + "_") and (shared or res.id != hero):
					problems.append("%s: '%s' belongs in the file of hero '%s'" % [file, key, hero])


## A hero's sound file holds sounds only: the settings are read from the shared file.
static func _check_hero_settings(map: AudioMap, problems: PackedStringArray) -> void:
	var fresh := AudioMap.new()
	for p in map.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in ["id", "sounds"] and map.get(p.name) != fresh.get(p.name):
			problems.append("audio map %s: '%s' is only read from the shared file, content/audio/audio.tres" % [map.id, p.name])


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
		for v in e.variants:
			if not ResourceLoader.exists(v):
				problems.append("audio map: %s: variant file %s does not exist" % [e.key, v])
		if not e.bus in [AudioHub.SFX_BUS, AudioHub.UI_BUS, AudioHub.VOICE_BUS]:
			problems.append("audio map: %s: bus must be SFX, UI or Voice" % e.key)
		if e.chance <= 0.0 or e.chance > 1.0 or e.delay < 0.0 or e.priority < 0:
			problems.append("audio map: %s: chance must be above 0 and at most 1, delay and priority not negative" % e.key)
	if map.voice_duck_db > 0.0:
		problems.append("audio map: voice_duck_db must be 0 or less")
	if map.music_out_fade < 0.0 or map.music_out_back < 0.0 or map.muffled_cutoff_hz <= 0.0:
		problems.append("audio map: music_out_fade and music_out_back must not be negative, muffled_cutoff_hz must be above 0")
	for e in map.sounds:
		for layer in e.layers:
			if not keys.has(layer):
				problems.append("audio map: %s: layer %s is not a sound" % [e.key, layer])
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
	for key in [&"ui_click", &"ui_hover", &"ui_back", &"ui_confirm", &"shop_buy", &"node_select", &"boss_break", &"layers_break"]:
		if not keys.has(key):
			problems.append("audio map: sound %s is required" % key)


## What a skin says about its base. Everything else about a skin is checked on the joined skin (tools/validate_content.gd).
static func _check_skin_base(skin: SkinData, problems: PackedStringArray) -> void:
	for p in skin.base_problems():
		problems.append("%s: %s" % [_label(skin), p])
	if skin.companion != null and (skin.companion.resource_path.is_empty() or "::" in skin.companion.resource_path):  # one in a file of its own is checked there
		for p in skin.companion.validate():
			problems.append("%s: %s" % [_label(skin), p])
	if skin.base == null:
		return
	var worn := skin.worn()
	for move_id in skin.move_anims:
		var timeline := worn.timeline_for(StringName(move_id))
		if skin.move_anims[move_id] == null or timeline == null or SkinData._entry(skin.timelines, StringName(move_id)) != null:
			continue
		if timeline.cues.any(func(cue: TimelineCue) -> bool: return cue != null and cue.kind == &"clip" and not cue.name.is_empty()):
			warnings.append("%s: move_anims[%s] is its own, but the timeline %s from its base names the clips to play; give the skin its own timeline for that move too" % [_label(skin), move_id, timeline.id])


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


## A weapon: valid class and rarity, a signature owner and a SIGNATURE move, status effects that work.
static func _check_weapon(w: WeaponData, problems: PackedStringArray, checked: Dictionary) -> void:
	var label := _label(w)
	if not WeaponData.CLASSES.has(w.weapon_class):
		problems.append("%s: weapon_class '%s' is not one of %s" % [label, w.weapon_class, WeaponData.CLASSES])
	if w.picture != &"" and not WeaponData.PICTURES.has(w.picture):
		problems.append("%s: picture '%s' is not one of %s" % [label, w.picture, WeaponData.PICTURES])
	if w.rarity < 1 or w.rarity > WeaponData.MAX_RARITY:
		problems.append("%s: rarity must be 1 to %d" % [label, WeaponData.MAX_RARITY])
	if w.max_hp < 0 or w.attack < 0 or w.defense < 0 or w.speed < 0:
		problems.append("%s: stat bonuses must not be negative" % label)
	if w.signature_owner.is_empty():
		problems.append("%s: signature_owner is empty" % label)
	if w.signature_move == null:
		problems.append("%s: has no signature_move" % label)
	else:
		_check_move(w.signature_move, problems, checked)
		if w.signature_move.kind != MoveData.Kind.SIGNATURE:
			problems.append("%s: signature_move '%s' must have kind SIGNATURE" % [label, w.signature_move.id])
		if w.signature_move.energy_cost > 0:
			problems.append("%s: a signature move is a turn move and must not cost energy" % label)
	for effect in w.normal_effects:
		if effect == null:
			problems.append("%s: normal_effects has an empty slot" % label)
		else:
			for p in effect.validate():
				problems.append("%s: normal effect: %s" % [label, p])
			_warn_huge_shield("%s: normal effect" % label, effect as ShieldEffect)


## Across all weapons (only when some are loaded): every character has a weapon class and exactly one
## signature weapon, the weapon's class equals its owner's, and run.tres lists every weapon except
## those of heroes hidden from runs (`pending_roster`), so theirs never drop or sell.
static func _check_weapon_set(resources: Array, problems: PackedStringArray) -> void:
	var weapons: Array[WeaponData] = []
	var characters := {}
	var runs: Array[RunConfig] = []
	for res in resources:
		if res is WeaponData:
			weapons.append(res)
		elif res is CharacterData:
			characters[str(res.id)] = res
		elif res is RunConfig:
			runs.append(res)
	if weapons.is_empty():
		return
	var owned := {}
	for w in weapons:
		var owner_id := str(w.signature_owner)
		if not characters.has(owner_id):
			problems.append("%s: signature_owner '%s' is not a character" % [_label(w), owner_id])
			continue
		if (characters[owner_id] as CharacterData).weapon_class != w.weapon_class:
			problems.append("%s: class '%s' differs from its owner %s ('%s')" % [_label(w), w.weapon_class, owner_id, (characters[owner_id] as CharacterData).weapon_class])
		_check_counter_use(characters[owner_id], w.signature_move, problems)
		owned[owner_id] = int(owned.get(owner_id, 0)) + 1
	for id in characters:
		if (characters[id] as CharacterData).pending_roster and not owned.has(id):
			continue
		if int(owned.get(id, 0)) != 1:
			problems.append("character %s must own exactly one signature weapon, has %d" % [id, int(owned.get(id, 0))])
	for run in runs:
		for w in weapons:
			var holder := characters.get(str(w.signature_owner)) as CharacterData
			if run.weapon_for(w.id) == null and (holder == null or not holder.pending_roster):
				problems.append("%s: weapon %s is not listed in its weapons" % [_label(run), w.id])
		var n := WeaponData.MAX_RARITY
		if run.weapon_rarity_weights.size() != n or run.weapon_prices.size() != n:
			problems.append("%s: weapon_rarity_weights and weapon_prices need one entry per rarity (%d)" % [_label(run), n])
		if run.weapon_merge_copies < 2 or run.weapon_max_rank < 1 or run.weapon_rank_multipliers.size() < run.weapon_max_rank:
			problems.append("%s: weapon merge copies must be 2+ and weapon_rank_multipliers needs an entry per rank" % _label(run))
		if run.weapon_bag_size < 1 or run.item_shop_size < 1 or run.item_shop_refresh_cost < 0 or run.weapon_drops_per_node < 0:
			problems.append("%s: weapon bag and item shop sizes must be at least 1, costs and drops not negative" % _label(run))


static func _check_move(s: MoveData, problems: PackedStringArray, checked: Dictionary) -> void:
	if checked.has(s):
		return
	checked[s] = true
	if s.kind == MoveData.Kind.ASSIST:
		problems.append("%s: kind ASSIST is retired, the back row plays the hero's light and heavy" % _label(s))
	_check_elements(s, s.elements, problems)
	if s.impact < 0:
		problems.append("%s: impact must not be negative" % _label(s))
	if s.effects.is_empty():
		problems.append("%s: has no effects" % _label(s))
	for effect in s.effects:
		if effect == null:
			problems.append("%s: has an empty effect slot" % _label(s))
			continue
		for p in effect.validate():
			problems.append("%s: %s" % [_label(s), p])
		_check_status_in_move(s, effect, problems)
		if effect.get("scale_with") == HealEffect.ScaleWith.CASTER_MAX_HP and effect.get("multiplier") >= 1.0:
			warnings.append("%s: an effect is %s times the caster's whole max HP, which looks like an attack number left unchanged (guideline)" % [
					_label(s), effect.get("multiplier")])
	if s.energy_cost < 0 or s.energy_gain < 0:
		problems.append("%s: energy cost and gain must not be negative" % _label(s))
	if s.counter_cost < 0:
		problems.append("%s: counter_cost must not be negative" % _label(s))
	if s.uses_picked_target() and s.pick == MoveData.Pick.NONE:
		problems.append("%s: an effect aims at the picked target but pick is NONE" % _label(s))
	if not s.uses_picked_target() and s.pick != MoveData.Pick.NONE:
		problems.append("%s: pick is set but no effect aims at the picked target" % _label(s))


## For a shield outside a move (a weapon's or a boss phase's): 1 or more of a max HP is almost surely a mistake.
static func _warn_huge_shield(label: String, shield: ShieldEffect) -> void:
	if shield == null or shield.multiplier < 1.0:
		return
	if shield.scale_with in [HealEffect.ScaleWith.TARGET_MAX_HP, HealEffect.ScaleWith.CASTER_MAX_HP]:
		warnings.append("%s: the shield is %s times a whole max HP, which looks like an attack number left unchanged (guideline)" % [
				label, shield.multiplier])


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
	if status is StatChangeEffect and status.good != (status as StatChangeEffect).helps_holder():
		warnings.append("%s: status '%s' is marked %s but its share goes the other way (guideline)" % [
				_label(s), status.label(), "good" if status.good else "bad"])


static func _check_stats(res: Resource, problems: PackedStringArray) -> void:
	for stat in ["max_hp", "attack", "speed"]:
		if int(res.get(stat)) <= 0:
			problems.append("%s: %s must be above 0" % [_label(res), stat])
	if int(res.get("defense")) < 0:
		problems.append("%s: defense must not be negative" % _label(res))


## `multiplier` as if it grew from attack, so moves of hero `c` that grow from different stats can be compared
## (0.1 of 1000 max HP is the same as 0.5 of 200 attack). Base stats only. The target's max HP is not known here: unchanged.
static func _as_attack_multiplier(multiplier: float, scale_with: HealEffect.ScaleWith, c: CharacterData) -> float:
	match scale_with:
		HealEffect.ScaleWith.CASTER_MAX_HP:
			return multiplier * c.max_hp / maxi(c.attack, 1)
		HealEffect.ScaleWith.CASTER_DEFENSE:
			return multiplier * c.defense / maxi(c.attack, 1)
	return multiplier


static func _total_damage(m: MoveData, c: CharacterData) -> float:
	var total := 0.0
	for effect in m.effects:
		if effect is DamageEffect:
			total += _as_attack_multiplier(effect.multiplier, effect.scale_with, c)
	return total


static func _total_healing(m: MoveData, c: CharacterData) -> float:
	var total := 0.0
	for effect in m.effects:
		if effect is HealEffect:
			total += _as_attack_multiplier(effect.multiplier, effect.scale_with, c)
	return total


## Every name in `names` must be one of `known`.
static func _check_names(res: Resource, field: String, names: Array, known: Array, problems: PackedStringArray) -> void:
	for name in names:
		if not known.has(name):
			problems.append("%s: unknown %s '%s'" % [_label(res), field, name])


static func _check_elements(res: Resource, elements: Array[StringName], problems: PackedStringArray) -> void:
	_check_names(res, "element", elements, Attributes.ELEMENTS, problems)
	if elements.size() > 2:  # tune-ok
		problems.append("%s: has more than two elements" % _label(res))


## Class and combat type of a hero or enemy; empty means none.
static func _check_class_and_type(res: Resource, combat_class: StringName, combat_type: StringName, problems: PackedStringArray) -> void:
	if not combat_class.is_empty():
		_check_names(res, "class", [combat_class], Attributes.CLASSES, problems)
	if not combat_type.is_empty():
		_check_names(res, "combat type", [combat_type], Attributes.COMBAT_TYPES, problems)


static func _check_character(c: CharacterData, problems: PackedStringArray, checked: Dictionary) -> void:
	_check_elements(c, c.elements, problems)
	if c.elements.is_empty():
		warnings.append("%s: has no element, so it can't break toughness" % _label(c))
	_check_class_and_type(c, c.combat_class, c.combat_type, problems)
	if c.combat_class == Attributes.ENEMY_ONLY_CLASS:
		problems.append("%s: the class '%s' is for enemies only" % [_label(c), c.combat_class])
	if _balance != null:
		_check_names(c, "tag", c.tags, _balance.tags.keys(), problems)
	_check_stats(c, problems)
	if c.poise < 0:
		problems.append("%s: poise must not be negative" % _label(c))
	var slots := {"basic": c.basic, "light": c.light, "heavy": c.heavy, "ultimate": c.ultimate}
	var changed := {"basic": c.changed_basic, "light": c.changed_light, "heavy": c.changed_heavy, "ultimate": c.changed_ultimate}
	var kinds := {"basic": MoveData.Kind.BASIC, "light": MoveData.Kind.LIGHT, "heavy": MoveData.Kind.HEAVY, "ultimate": MoveData.Kind.ULTIMATE}
	var transforms := slots.values().any(func(m: MoveData) -> bool:
		return m != null and m.effects.any(func(e: EffectData) -> bool: return e is TransformEffect))
	var has_changed := changed.values().any(func(m: MoveData) -> bool: return m != null)
	if transforms != has_changed:
		problems.append("%s: changed_ moves and a move with a TransformEffect (in basic to ultimate) need each other" % _label(c))
	for slot_name in slots:
		# An empty slot is only allowed as locked: the hero can change, and has the move afterwards.
		if slots[slot_name] == null and not (transforms and changed[slot_name] != null):
			problems.append("%s: missing %s move" % [_label(c), slot_name])
		for pair: Array in [[slot_name, slots[slot_name]], ["changed_" + slot_name, changed[slot_name]]]:
			var s: MoveData = pair[1]
			if s == null:
				continue
			_check_move(s, problems, checked)
			_check_counter_use(c, s, problems)
			if s.kind != kinds[slot_name]:
				problems.append("%s: %s slot holds '%s', whose kind is %s, not %s" % [_label(c), pair[0], s.id,
						MoveData.Kind.keys()[s.kind], MoveData.Kind.keys()[kinds[slot_name]]])
	if transforms and not [c.basic, c.light, c.heavy].any(func(m: MoveData) -> bool: return m != null and m.skill_point_change >= 0 and m.counter_cost <= 0):
		problems.append("%s: needs a turn move that spends no skill points and no counter points before the change" % _label(c))
	if c.support_skill != null:
		_check_support_skill(c, problems, checked)
	_check_follow_ups(c, problems, checked)
	_check_counter(c, problems)
	for basic: MoveData in [c.basic, c.changed_basic]:
		if basic != null and basic.skill_point_change < 0:
			problems.append("%s: basic must not spend skill points (skill_point_change < 0), a basic must always be usable" % _label(c))
		if basic != null and basic.counter_cost > 0:
			problems.append("%s: basic must not need counter points (counter_cost), a basic must always be usable" % _label(c))
	for ultimate: MoveData in [c.ultimate, c.changed_ultimate]:
		if ultimate != null and ultimate.energy_cost <= 0 and ultimate.counter_cost <= 0:
			problems.append("%s: ultimate energy_cost must be above 0 (or its counter_cost)" % _label(c))
		if ultimate != null and ultimate.energy_cost <= 0 and ultimate.counter_cost > 0 and _counter_gain(c, ultimate) >= ultimate.counter_cost:
			warnings.append("%s: ultimate '%s' earns back the counter points it costs, so it can be used again and again in one turn (guideline)" % [
					_label(c), ultimate.id])
		if ultimate != null and ultimate.energy_cost > c.max_energy:
			problems.append("%s: ultimate costs more energy than max_energy, it can never be used" % _label(c))
	if not c.weapon_class.is_empty() and not WeaponData.CLASSES.has(c.weapon_class):
		problems.append("%s: weapon_class '%s' is not one of %s" % [_label(c), c.weapon_class, WeaponData.CLASSES])
	if c.crit_chance > 1:
		problems.append("%s: crit_chance must be at most 1" % _label(c))
	if c.crit_damage >= 0 and c.crit_damage < 1:
		problems.append("%s: crit_damage must be at least 1 (or negative to use the global one)" % _label(c))
	if c.icon != null and (c.icon.resource_path.is_empty() or c.icon.get_width() != c.icon.get_height()):
		problems.append("%s: icon must be a saved square picture (e.g. assets/icons/%s.png)" % [_label(c), c.id])
	if c.default_skin != null and c.default_skin.worn().portrait == null and (c.icon != null or ResourceLoader.exists("res://assets/icons/%s.png" % c.id)):
		problems.append("%s: has an icon but its default skin has no portrait, so the battle shows a letter" % _label(c))
	for skin in [c.default_skin] + c.skins:
		if skin != null and skin.worn().portrait != null and not Rect2(0, 0, 1, 1).encloses(skin.worn().portrait_face):
			problems.append("%s: portrait_face of %s must lie inside the picture (shares from 0 to 1)" % [_label(c), skin.id])
		elif skin != null and skin.portrait != null and not skin.portrait_face.has_area():
			problems.append("%s: %s has a portrait but no portrait_face, so its face sits anywhere in the menus' tiles" % [_label(c), skin.id])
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
		if not is_equal_approx(_total_damage(c.light, c), _total_damage(c.heavy, c)):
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
	if s.uses_counter():
		problems.append("%s: support skill must not spend counter points (supporters collect none)" % _label(c))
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
			var heavy_damage := _total_damage(c.heavy, c)
			var heavy_healing := _total_healing(c.heavy, c)
			if _total_damage(s, c) > heavy_damage * 1.5 or _total_healing(s, c) > heavy_healing * 1.5:  # tune-ok
				warnings.append("%s: triggered support skill is far stronger than its Heavy move (guideline)" % _label(c))
	else:
		if has_other or not has_buff:
			problems.append("%s: a permanent support skill needs SupportBuff effects and nothing else (or set a charge_source)" % _label(c))
		if s.charge_per_event != 0 or s.charge_needed != 0:
			problems.append("%s: charge numbers are set but charge_source is NONE" % _label(c))


static func _check_follow_ups(c: CharacterData, problems: PackedStringArray, checked: Dictionary) -> void:
	var ids := {}
	for follow_up in c.follow_ups:
		if follow_up == null:
			problems.append("%s: follow_ups has an empty slot" % _label(c))
			continue
		var label := "%s: follow-up '%s'" % [_label(c), follow_up.id]
		if follow_up.id.is_empty() or follow_up.display_name.is_empty():
			problems.append("%s needs an id and a display_name" % label)
		if ids.has(follow_up.id):
			problems.append("%s is there twice" % label)
		ids[follow_up.id] = true
		if follow_up.points_needed <= 0:
			problems.append("%s: points_needed must be above 0" % label)
		if follow_up.points_start < 0 or follow_up.points_start >= follow_up.points_needed:
			problems.append("%s: points_start must be at least 0 and below points_needed" % label)
		if follow_up.triggers.is_empty():
			problems.append("%s has no trigger" % label)
		for trigger in follow_up.triggers:
			_check_trigger(trigger, label, problems)
			if trigger != null and trigger.event in [KitTrigger.Event.ATTACK_USED, KitTrigger.Event.HIT_LANDED] and trigger.points >= follow_up.points_needed:
				warnings.append("%s fires after every single attack (guideline)" % label)
		var move := follow_up.move
		if move == null:
			problems.append("%s has no move" % label)
			continue
		_check_move(move, problems, checked)
		if move.kind != MoveData.Kind.FOLLOW_UP:
			problems.append("%s: its move '%s' is of kind %s, not FOLLOW_UP" % [label, move.id, MoveData.Kind.keys()[move.kind]])
		if move.energy_cost > 0 or move.skill_point_change != 0:
			problems.append("%s: its move must not cost energy or change skill points" % label)
		if move.uses_counter():
			problems.append("%s: its move must not spend counter points" % label)
		if _total_damage(move, c) <= 0.0:
			problems.append("%s: its move does no damage" % label)
		if c.heavy != null and _total_damage(move, c) > _total_damage(c.heavy, c) * 1.5:  # tune-ok
			warnings.append("%s is far stronger than the hero's Heavy move (guideline)" % label)


static func _check_counter(c: CharacterData, problems: PackedStringArray) -> void:
	if c.counter == null:
		return
	var label := "%s: counter '%s'" % [_label(c), c.counter.id]
	if c.counter.id.is_empty() or c.counter.display_name.is_empty():
		problems.append("%s needs an id and a display_name" % label)
	if c.counter.points_start < 0:
		problems.append("%s: points_start must not be negative" % label)
	if c.counter.triggers.is_empty():
		problems.append("%s has no trigger" % label)
	for trigger in c.counter.triggers:
		_check_trigger(trigger, label, problems)


## The counter points one ultimate by this hero gives it back: a hit on all enemies counts once per place on the
## enemy's side (`enemy_field_size`), any other hit once.
static func _counter_gain(c: CharacterData, ultimate: MoveData) -> int:
	var gain := 0
	if c.counter == null:
		return gain
	for trigger in c.counter.triggers:
		if trigger == null or trigger.by == KitTrigger.By.TEAMMATE:
			continue
		match trigger.event:
			KitTrigger.Event.ULTIMATE_USED:
				gain += trigger.points
			KitTrigger.Event.ATTACK_USED:
				gain += trigger.points * mini(ultimate.hit_count(), 1)
			KitTrigger.Event.HIT_LANDED:
				gain += trigger.points * _most_hits_landed(ultimate)
	return gain


## The most hits the move can land (see MoveData.hit_count), counting every enemy for a move that hits them all.
static func _most_hits_landed(move: MoveData) -> int:
	var field := _balance.enemy_field_size if _balance != null else 1
	var count := 0
	for effect in move.effects:
		if effect != null:
			count = maxi(count, effect.hit_count() * (field if effect.target == EffectData.Target.ALL_ENEMIES else 1))
	return count


## Only a hero with a counter may have a move that spends counter points: nobody else can ever pay.
static func _check_counter_use(c: CharacterData, move: MoveData, problems: PackedStringArray) -> void:
	if move != null and move.uses_counter() and c.counter == null:
		problems.append("%s: move '%s' spends counter points, but the hero has no counter" % [_label(c), move.id])


static func _check_trigger(trigger: KitTrigger, label: String, problems: PackedStringArray) -> void:
	if trigger == null:
		problems.append("%s has an empty trigger" % label)
		return
	if trigger.points <= 0:
		problems.append("%s: a trigger's points must be above 0" % label)
	if not KitTrigger.Event.values().has(trigger.event):
		problems.append("%s: a trigger's event %d is not in the list" % [label, trigger.event])
	if not KitTrigger.By.values().has(trigger.by):
		problems.append("%s: a trigger's by %d is not in the list" % [label, trigger.by])
	if trigger.event == KitTrigger.Event.SKILL_POINTS_CHANGED and trigger.by != KitTrigger.By.ANY_HERO:
		problems.append("%s: a SKILL_POINTS_CHANGED trigger must be by ANY_HERO" % label)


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
	_check_names(e, "weakness", e.weaknesses, Attributes.ELEMENTS, problems)
	if e.shield_layers > 0 and e.weaknesses.is_empty():
		problems.append("%s: has shield_layers but no weakness, so nothing can break it" % _label(e))
	_check_class_and_type(e, e.combat_class, e.combat_type, problems)
	if e.poise < 0:
		problems.append("%s: poise must not be negative" % _label(e))
	if not EnemyData.SIZE_CLASSES.has(e.size_class):
		problems.append("%s: size_class '%s' must be normal or huge" % [_label(e), e.size_class])
	if e.moves.is_empty():
		problems.append("%s: has no moves" % _label(e))
	for entry in e.moves:
		if entry == null or entry.move == null:
			problems.append("%s: moves list has an empty slot" % _label(e))
			continue
		if entry.weight <= 0:
			problems.append("%s: move '%s' weight must be above 0" % [_label(e), entry.move.id])
		_check_move(entry.move, problems, checked)
		_check_enemy_kind(e, entry.move, problems)
		if entry.move.energy_cost > 0:
			problems.append("%s: enemy move '%s' costs energy, enemies have none" % [_label(e), entry.move.id])
		_check_telegraph(e, entry, problems)
	if e.skin == null:
		problems.append("%s: skin is empty" % _label(e))
	elif e.skin.worn().defeat_drop < 0.0:
		problems.append("%s: skin %s: defeat_drop must not be negative" % [_label(e), e.skin.id])
	_check_phases(e, problems, checked)


static func _check_enemy_kind(e: EnemyData, move: MoveData, problems: PackedStringArray) -> void:
	if move.kind == MoveData.Kind.FOLLOW_UP:
		problems.append("%s: enemy move '%s' is of kind FOLLOW_UP, which only a hero's follow-up attack may be" % [_label(e), move.id])
	if move.uses_counter():
		problems.append("%s: enemy move '%s' spends counter points, enemies have none" % [_label(e), move.id])


static func _check_telegraph(e: EnemyData, entry: EnemyMoveEntry, problems: PackedStringArray) -> void:
	if not entry.telegraphed:
		return
	var label := _label(e)
	if entry.break_threshold <= 0.0 or entry.break_threshold > 1.0:
		problems.append("%s: telegraphed move '%s' needs a break_threshold above 0 and at most 1" % [label, entry.move.id])
	if entry.delay_turns < 1:
		problems.append("%s: telegraphed move '%s' needs delay_turns of at least 1" % [label, entry.move.id])
	var hits_everyone := entry.move.pick == MoveData.Pick.NONE and entry.move.effects.any(
			func(e: EffectData) -> bool: return e != null and e.target == EffectData.Target.ALL_ENEMIES)
	if entry.move.pick != MoveData.Pick.OPPONENT and not hits_everyone:
		problems.append("%s: telegraphed move '%s' must pick one opponent or hit all of them" % [label, entry.move.id])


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
			_warn_huge_shield("%s: phase shield" % label, phase.shield)
		var does_something := not phase.moves.is_empty() or phase.summon_count > 0 or phase.changes_stats() \
				or phase.heal_share > 0.0 or phase.shield != null
		if not does_something:
			problems.append("%s: a phase at %s%% does nothing" % [label, phase.hp_threshold])
		for entry in phase.moves:
			if entry == null or entry.move == null or entry.weight <= 0.0:
				problems.append("%s: a phase move row needs a move and a weight above 0" % label)
				continue
			_check_move(entry.move, problems, checked)
			_check_enemy_kind(e, entry.move, problems)
			_check_telegraph(e, entry, problems)


static func _check_encounter(enc: EncounterData, problems: PackedStringArray) -> void:
	if enc.start_energy_share < 0.0 or enc.start_energy_share > 1.0:
		problems.append("%s: start_energy_share must be between 0 and 1" % _label(enc))
	for i in enc.party.size():
		if enc.party[i] == null:
			problems.append("%s: party has an empty slot" % _label(enc))
		elif enc.party.find(enc.party[i]) < i:
			problems.append("%s: party lists '%s' twice" % [_label(enc), enc.party[i].id])
	if enc.waves.is_empty():
		if enc.enemies.is_empty():
			problems.append("%s: has no enemies" % _label(enc))
		if enc.enemies.has(null):
			problems.append("%s: enemies list has an empty slot" % _label(enc))
		return
	if not enc.enemies.is_empty():
		problems.append("%s: lists waves, so `enemies` must stay empty (put the enemies in the waves)" % _label(enc))
	for i in enc.waves.size():
		var wave := enc.waves[i]
		if wave == null:
			problems.append("%s: wave %d is an empty slot" % [_label(enc), i + 1])
		elif wave.enemies.is_empty():
			problems.append("%s: wave %d has no enemies" % [_label(enc), i + 1])
		elif wave.enemies.has(null):
			problems.append("%s: wave %d has an empty enemy slot" % [_label(enc), i + 1])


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
	if b.layer_damage_multiplier <= 0 or b.break_damage_multiplier <= 0 or b.break_delay < 0:
		problems.append("%s: layer_damage_multiplier and break_damage_multiplier must be above 0, break_delay not negative" % _label(b))
	if b.combat_type_bonus <= 0:
		problems.append("%s: combat_type_bonus must be above 0" % _label(b))
	if b.lowest_speed_share <= 0 or b.lowest_speed_share > 1 or b.lowest_damage_share <= 0 or b.lowest_damage_share > 1:
		problems.append("%s: lowest_speed_share and lowest_damage_share must be above 0 and at most 1" % _label(b))
	if b.class_table == null:
		problems.append("%s: class_table is empty" % _label(b))
	else:
		problems.append_array(b.class_table.validate())
	if b.support_buff_warn_total < 0:
		problems.append("%s: support_buff_warn_total must not be negative" % _label(b))
	if b.minimum_damage < 0 or b.energy_on_hit_taken < 0:
		problems.append("%s: minimum_damage and energy_on_hit_taken must not be negative" % _label(b))


static func _check_hub_presentation(p: HubPresentationConfig, problems: PackedStringArray) -> void:
	var must_be_positive := {
		"map_strip_height": p.map_strip_height, "map_column_width": p.map_column_width,
		"map_row_height": p.map_row_height, "map_button_size.x": p.map_button_size.x,
		"map_button_size.y": p.map_button_size.y, "map_font_size": p.map_font_size,
		"camera_fov": p.camera_fov, "tile_size": p.tile_size,
		"tile_thickness": p.tile_thickness, "row_gap": p.row_gap, "back_line_size": p.back_line_size, "hero_scale": p.hero_scale,
		"tag_font_size": p.tag_font_size, "caption_font_size": p.caption_font_size,
		"level_bar_size.x": p.level_bar_size.x, "level_bar_size.y": p.level_bar_size.y,
		"bench_card_size.x": p.bench_card_size.x, "bench_card_size.y": p.bench_card_size.y,
		"shop_card_size.x": p.shop_card_size.x, "shop_card_size.y": p.shop_card_size.y,
		"weapon_card_size.x": p.weapon_card_size.x, "weapon_card_size.y": p.weapon_card_size.y,
		"item_card_size.x": p.item_card_size.x, "item_card_size.y": p.item_card_size.y,
		"hero_tile_size.x": p.hero_tile_size.x, "hero_tile_size.y": p.hero_tile_size.y,
		"bag_columns": p.bag_columns, "hero_columns": p.hero_columns, "weapon_rows_shown": p.weapon_rows_shown,
		"hero_rows_shown": p.hero_rows_shown, "shop_art_height": p.shop_art_height,
		"shop_detail_height": p.shop_detail_height, "weapon_detail_height": p.weapon_detail_height,
		"glyph_share": p.glyph_share, "owner_face_size": p.owner_face_size, "coin_size": p.coin_size,
		"stat_change_font_size": p.stat_change_font_size, "pulse_time": p.pulse_time, "flip_time": p.flip_time,
		"fly_time": p.fly_time, "count_time": p.count_time,
		"icon_size": p.icon_size, "card_font_size": p.card_font_size,
		"card_small_font_size": p.card_small_font_size, "title_font_size": p.title_font_size,
		"body_font_size": p.body_font_size, "hint_font_size": p.hint_font_size,
		"message_font_size": p.message_font_size, "message_seconds": p.message_seconds,
		"map_boss_scale.x": p.map_boss_scale.x, "map_boss_scale.y": p.map_boss_scale.y, "map_icon_size": p.map_icon_size,
		"map_pulse_seconds": p.map_pulse_seconds, "tile_depth": p.tile_depth, "floor_size.x": p.floor_size.x,
		"floor_size.y": p.floor_size.y, "tag_icon_size": p.tag_icon_size, "panel_width": p.panel_width,
		"board_top_pad": p.board_top_pad, "board_head_margin": p.board_head_margin, "panel_slant": p.panel_slant, "panel_pad": p.panel_pad,
		"panel_face_size": p.panel_face_size, "panel_font_size": p.panel_font_size, "bounce_scale": p.bounce_scale,
		"bounce_seconds": p.bounce_seconds, "flash_seconds": p.flash_seconds,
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
	if p.rarity_colors.size() < WeaponData.MAX_RARITY:
		problems.append("%s: rarity_colors needs one colour per rarity" % _label(p))


static func _check_team_select(p: TeamSelectConfig, problems: PackedStringArray) -> void:
	if p.font == null:
		problems.append("%s: font is missing" % _label(p))
	if not p.splash_path.contains("%s"):
		problems.append("%s: splash_path needs a %%s for the hero id" % _label(p))
	for field in ["columns", "tile_size", "weapon_tile_size", "weapon_strip_height", "look_flash", "look_flash_time",
			"kit_portrait_side", "kit_icon_side", "kit_more_fade", "page_closeness", "weapon_line_height", "name_font_size", "badge_side", "element_side",
			"picked_border_width", "focus_border_width", "focus_corner_length", "view_size", "standin_side",
			"view_name_font_size", "drag_degrees_per_pixel", "stick_degrees_per_second", "info_width",
			"heading_font_size", "body_font_size", "caption_font_size", "stat_box_height", "kind_width",
			"details_scroll_step", "button_height", "place_size", "small_place_side", "place_portrait",
			"small_place_portrait", "place_mark_font_size", "place_pop_scale", "place_pop_time", "target_pulse_time",
			"start_flash", "start_flash_time", "subtitle_width", "tile_name_height", "face_size", "face_middle",
			"place_face_size", "place_face_middle", "stage_closeness", "view_element_side", "chip_size", "chip_icon_side", "look_portrait"]:
		var value: Variant = p.get(field)
		var smallest: float = minf(value.x, value.y) if value is Vector2 else float(value)
		if smallest <= 0.0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	for field in ["panel_border_width", "corner_radius", "padding", "row_gap", "tile_gap", "grid_padding",
			"focus_gap", "shake_distance", "shake_time", "model_rest_time", "model_fade_time", "pop_stagger",
			"pop_total", "subtitle_bottom", "chip_gap", "look_dim", "look_margin", "tile_tint", "badge_inset",
			"tile_flash", "chip_on_light", "swap_rest_time", "swap_time", "swap_slide", "backdrop_share",
			"info_edge_width", "slant_box_side", "page_headroom", "page_side_fade", "page_details_dim"]:
		if float(p.get(field)) < 0.0:
			problems.append("%s: %s must not be negative" % [_label(p), field])
	if p.blocked_opacity <= 0.0 or p.blocked_opacity > 1.0:
		problems.append("%s: blocked_opacity must be above 0 and at most 1" % _label(p))
	if p.target_pulse_low < 0.0 or p.target_pulse_low > 1.0:
		problems.append("%s: target_pulse_low must be between 0 and 1" % _label(p))
	if p.stick_deadzone < 0.0 or p.stick_deadzone >= 1.0:
		problems.append("%s: stick_deadzone must be 0 or more and below 1" % _label(p))


## The team banner before a battle: its sizes and times, and the face boxes sit inside pictures that exist.
static func _check_team_banner(p: TeamBannerConfig, problems: PackedStringArray) -> void:
	for field in ["land_time", "land_step", "land_curve", "flash_time", "hold_time", "read_ahead_wait", "land_slide",
			"small_share", "edge_width", "shade_height", "face_size", "face_middle", "icon_height",
			"icon_middle", "icon_fade", "name_size", "name_bottom"]:
		if float(p.get(field)) <= 0.0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	for field in ["gap", "tint", "drift", "name_side"]:
		if float(p.get(field)) < 0.0:
			problems.append("%s: %s must not be negative" % [_label(p), field])
	if p.name_font == null:
		problems.append("%s: name_font is missing" % _label(p))
	for hero_id in p.faces:
		if not p.faces[hero_id].has_area() or not Rect2(0, 0, 1, 1).encloses(p.faces[hero_id]):
			problems.append("%s: the face of %s must be a box inside the picture (0 to 1)" % [_label(p), hero_id])
		if not ResourceLoader.exists(p.still_path % hero_id) \
				and not ResourceLoader.exists(TeamSelectConfig.get_config().splash_path % hero_id):
			problems.append("%s: %s has a face but no big picture" % [_label(p), hero_id])


static func _check_result_screen(p: ResultScreenConfig, problems: PackedStringArray) -> void:
	var must_have_text := {
		"victory_title": p.victory_title, "defeat_title": p.defeat_title, "gave_up_title": p.gave_up_title,
		"turns_text": p.turns_text, "damage_text": p.damage_text, "top_hero_text": p.top_hero_text,
		"continue_text": p.continue_text, "retry_text": p.retry_text,
		"play_again_text": p.play_again_text, "change_squad_text": p.change_squad_text, "main_menu_text": p.main_menu_text,
	}
	for field in must_have_text:
		if must_have_text[field].strip_edges().is_empty():
			problems.append("%s: %s is empty" % [_label(p), field])
	for field in ["width", "number_name_font_size", "number_font_size", "portrait_size", "hero_caption_font_size",
			"hero_name_font_size", "hero_damage_font_size"]:
		if p.get(field) <= 0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	for field in ["row_gap", "hero_card_gap"]:
		if p.get(field) < 0:
			problems.append("%s: %s must not be negative" % [_label(p), field])


static func _check_presentation(p: BattlePresentationConfig, problems: PackedStringArray) -> void:
	if p.plain_lighting == null:
		problems.append("%s: needs plain_lighting (the light of a fight without a stage)" % _label(p))
	var must_be_positive := {
		"camera_fov": p.camera_fov, "capsule_height": p.capsule_height,
		"capsule_radius": p.capsule_radius, "lunge_duration": p.lunge_duration,
		"lunge_return_duration": p.lunge_return_duration, "hit_flash_duration": p.hit_flash_duration,
		"hp_bar_duration": p.hp_bar_duration, "number_float_time": p.number_float_time,
		"defeat_duration": p.defeat_duration, "toast_duration": p.toast_duration,
		"dissolve_duration": p.dissolve_duration, "dissolve_cell_size": p.dissolve_cell_size,
		"number_font_size": p.number_font_size, "crit_font_size": p.crit_font_size,
		"turn_preview_count": p.turn_preview_count, "back_row_scale": p.back_row_scale, "back_row_room": p.back_row_room,
		"hud.card_status_size": p.hud.card_status_size if p.hud != null else 0.0,
		"hud.card_status_max": p.hud.card_status_max if p.hud != null else 0,
		"hud.back_card_status_max": p.hud.back_card_status_max if p.hud != null else 0,
		"swap_duration": p.swap_duration,
	}
	for field in must_be_positive:
		if must_be_positive[field] <= 0:
			problems.append("%s: %s must be above 0" % [_label(p), field])
	if p.enemy_turn_delay < 0 or p.after_action_pause < 0:
		problems.append("%s: enemy_turn_delay and after_action_pause must not be negative" % _label(p))
	if p.visor_size_shares.x <= 0 or p.visor_size_shares.y <= 0 or p.visor_size_shares.z <= 0:
		problems.append("%s: visor_size_shares must be above 0 in every axis" % _label(p))
	if p.lunge_fraction < 0 or p.lunge_fraction > 1:
		problems.append("%s: lunge_fraction must be between 0 and 1" % _label(p))
	if p.slow_motion_steps.is_empty() or not is_equal_approx(p.slow_motion_steps[0], 1.0):
		problems.append("%s: slow_motion_steps must start with 1" % _label(p))
	for step in p.slow_motion_steps:
		if step <= 0.0 or step > 1.0:
			problems.append("%s: every slow_motion_steps value must be above 0 and at most 1" % _label(p))
			break
	if p.break_slow_scale <= 0.0 or p.break_slow_scale > 1.0:
		problems.append("%s: break_slow_scale must be above 0 and at most 1" % _label(p))
	if p.break_slow_time < 0.0:
		problems.append("%s: break_slow_time must not be negative" % _label(p))
	if p.kill_slow_scale <= 0.0 or p.kill_slow_scale > 1.0:
		problems.append("%s: kill_slow_scale must be above 0 and at most 1" % _label(p))
	if p.kill_slow_time < 0.0:
		problems.append("%s: kill_slow_time must not be negative" % _label(p))
	if p.defeat_drop_start_share < 0.0 or p.defeat_drop_start_share >= 1.0:
		problems.append("%s: defeat_drop_start_share must be 0 or more and below 1" % _label(p))
	if p.dissolve_edge_width <= 0.0 or p.dissolve_edge_width > 1.0:
		problems.append("%s: dissolve_edge_width must be above 0 and at most 1" % _label(p))
	if p.feedback == null:
		problems.append("%s: feedback (the hit-stop library) is missing" % _label(p))
	if p.companions == null:
		problems.append("%s: companions (what the companions of skins share) is missing" % _label(p))
	if p.prop_cues == null:
		problems.append("%s: prop_cues (how the things of prop cues are held and fly) is missing" % _label(p))
	if p.stage_cues == null:
		problems.append("%s: stage_cues (limits and looks of the impact, light, dim and gust cues) is missing" % _label(p))
	if p.body_cues == null:
		problems.append("%s: body_cues (limits of the path, speed, react and finisher cues) is missing" % _label(p))
	if p.autoplay_time_scale < 1:
		problems.append("%s: autoplay_time_scale must be at least 1" % _label(p))
	if p.boss_bar_slide_delay < 0.0 or p.boss_bar_slide_time <= 0.0 or p.boss_bar_slide_distance < 0.0:
		problems.append("%s: boss bar slide: delay and distance must not be negative, time must be above 0" % _label(p))
	if p.opening_enemy_delay < 0.0 or p.opening_hero_delay < 0.0 or p.opening_hero_stagger < 0.0 or p.opening_hud_delay < 0.0:
		problems.append("%s: opening delays must not be negative" % _label(p))
	if p.opening_hud_slide_time <= 0.0 or p.opening_hud_slide_distance < 0.0:
		problems.append("%s: opening HUD slide: time must be above 0, distance not negative" % _label(p))
	if p.camera_position.is_equal_approx(p.camera_look_at):
		problems.append("%s: camera_position and camera_look_at must differ" % _label(p))
	if p.actor_fade_time < 0 or p.actor_pop_scale <= 0:
		problems.append("%s: actor_pop_scale must be above 0; actor_fade_time must not be negative" % _label(p))
	if p.camera_rig == null:
		problems.append("%s: camera_rig (the named camera shots) is missing" % _label(p))
	if p.ultimate_takeover == null:
		problems.append("%s: ultimate_takeover is missing" % _label(p))
