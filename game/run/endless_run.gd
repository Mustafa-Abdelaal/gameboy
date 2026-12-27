class_name EndlessRun
extends RefCounted
## An endless run, with no nodes: owns the squad (HP, energy and upgrades carry
## over between waves), builds each wave from the enemy pool, makes and applies
## the reward cards, and counts waves and kills. Ends when the whole squad is
## defeated. The same seed gives the same run (given the same choices).
##
##   var run := EndlessRun.new(config, balance, upgrades, seed)  # plus a fixed EncounterData, if any
##   var sim := run.start_wave()      # play the battle with it
##   run.record_wave_result()         # when the battle is over
##   var cards := run.make_rewards()  # after a victory
##   run.apply_card(cards[0])
##   run.start_wave()                 # the next wave

var config: EndlessConfig
var balance: BalanceConfig
var upgrades: Array[SquadUpgradeData] = []
var rng := RandomNumberGenerator.new()
var squad: Array[Combatant] = []
## The back row; swaps and replacements move heroes between this and `squad`.
var back_squad: Array[Combatant] = []
## The support zone. Charges carry over between waves.
var support_squad: Array[Combatant] = []
var sim: BattleSim
## The current wave, 1 for the first. 0 before start_wave().
var wave := 0
## Set for a fixed fight (the golden battle): its waves are played in order instead of the endless pool,
## with no reward cards and no growth. Heroes keep HP, energy and statuses between waves. Null = endless.
var encounter: EncounterData
var waves_cleared := 0
var enemies_defeated := 0
var _recorded := false


func _init(endless: EndlessConfig, balance_config: BalanceConfig, upgrade_list: Array, rng_seed: int,
		fixed: EncounterData = null) -> void:
	config = endless
	balance = balance_config
	upgrades.assign(upgrade_list)
	rng.seed = rng_seed
	encounter = fixed
	# A fixed fight's own heroes, unless the player picked a squad. RunSetup stays as it is.
	if encounter != null and not encounter.party.is_empty() and not RunSetup.picked_squad:
		for i in encounter.party.size():
			squad.append(Combatant.from_character(encounter.party[i], i))
		return
	var heroes: Array[CharacterData] = RunSetup.squad if not RunSetup.squad.is_empty() else config.squad
	for i in heroes.size():
		squad.append(Combatant.from_character(heroes[i], i))
	var back_heroes: Array[CharacterData] = RunSetup.back_row if not RunSetup.squad.is_empty() else config.back_row
	for i in back_heroes.size():
		back_squad.append(Combatant.from_character(back_heroes[i], i, true))
	var support_heroes: Array[CharacterData] = RunSetup.support if not RunSetup.squad.is_empty() else config.support
	for i in support_heroes.size():
		support_squad.append(Combatant.from_supporter(support_heroes[i], i))


## Enemies in a wave: start, plus 1 every step waves, never above the cap.
func wave_size(wave_number: int) -> int:
	var extra := (wave_number - 1) / maxi(config.wave_size_step_waves, 1)
	return mini(config.wave_size_start + extra, config.wave_size_cap)


## The pattern entry for a wave (the pattern loops); null when there is no pattern.
func entry_for(wave_number: int) -> EndlessWaveEntry:
	if config.pattern.is_empty():
		return null
	return config.pattern[posmod(wave_number - 1, config.pattern.size())]


## True when the wave (default: the current one) has a boss.
func is_boss_wave(wave_number: int = -1) -> bool:
	if encounter != null:
		return encounter.is_boss_wave((wave if wave_number < 0 else wave_number) - 1)
	var entry := entry_for(wave if wave_number < 0 else wave_number)
	return entry != null and entry.boss_count > 0


## The stage the pattern asks for in the current wave (null = use the normal stage list).
func pattern_stage() -> StageData:
	if encounter != null:
		return encounter.stage
	var entry := entry_for(wave)
	return entry.stage if entry != null else null


## Growth factor for enemy stats in a wave (1 in wave 1).
static func growth_factor(growth: float, wave_number: int) -> float:
	return pow(growth, wave_number - 1)


## True when the run has ended: the squad fell, or a fixed fight's last wave was won.
func is_over() -> bool:
	if sim == null:
		return false
	return sim.outcome == BattleSim.Outcome.DEFEAT or (is_final_wave() and sim.outcome == BattleSim.Outcome.VICTORY)


## True while a fixed fight is on its last wave (never for the endless run).
func is_final_wave() -> bool:
	return encounter != null and wave >= encounter.wave_count()


func enemies_queued() -> int:
	return sim.enemy_queue.size() if sim != null else 0


## Builds the next wave and returns the BattleSim for it. Heroes keep HP, energy
## and upgrades; skill points go back to the start value.
func start_wave() -> BattleSim:
	wave += 1
	_recorded = false
	if encounter != null:
		return _start_encounter_wave()
	var picks: Array[EnemyData] = []
	var entry := entry_for(wave)
	var boss_count := 0
	var normal_count := wave_size(wave)
	if entry != null:
		normal_count = entry.normal_count
		for i in entry.boss_count:
			if not entry.boss_pool.is_empty():
				picks.append(entry.boss_pool[rng.randi_range(0, entry.boss_pool.size() - 1)])
		boss_count = picks.size()
	for i in normal_count:
		var enemy := _pick_enemy()
		if enemy != null:
			picks.append(enemy)
	sim = BattleSim.new([], picks, balance, rng.randi())
	var hp_factor := growth_factor(config.hp_growth, wave)
	var attack_factor := growth_factor(config.attack_growth, wave)
	# Enemies a boss phase calls in get the same wave scaling as the other enemies.
	sim.summon_scaler = func(unit: Combatant) -> void:
		unit.max_hp = maxi(roundi(unit.max_hp * hp_factor), 1)
		unit.hp = unit.max_hp
		unit.attack = maxi(roundi(unit.attack * attack_factor), 1)
	var all: Array[Combatant] = sim.enemies.duplicate()
	all.append_array(sim.enemy_queue)
	for i in all.size():
		var unit := all[i]
		var hp_mult := hp_factor
		var attack_mult := attack_factor
		if i < boss_count:
			hp_mult *= entry.boss_hp_mult
			attack_mult *= entry.boss_attack_mult
		unit.max_hp = maxi(roundi(unit.max_hp * hp_mult), 1)
		unit.hp = unit.max_hp
		unit.attack = maxi(roundi(unit.attack * attack_mult), 1)
	sim.adopt_party(squad, back_squad, support_squad)
	return sim


## A wave of the fixed fight: its enemies as written (no growth), the first wave gives the heroes the
## fight's starting energy, and statuses go with the heroes into the next wave.
func _start_encounter_wave() -> BattleSim:
	sim = BattleSim.new([], encounter.enemies_of_wave(wave - 1), balance, rng.randi())
	sim.adopt_party(squad, back_squad, support_squad, wave > 1)
	if wave == 1:
		sim.start_heroes_with_energy(encounter.start_energy_share)
	return sim


## Call once when the wave's battle is over: counts kills and a cleared wave.
func record_wave_result() -> void:
	if sim == null or not sim.is_over() or _recorded:
		return
	_recorded = true
	for unit in sim.enemies:
		if not unit.is_alive():
			enemies_defeated += 1
	if encounter == null:
		sim.clear_all_statuses()
	if sim.outcome == BattleSim.Outcome.VICTORY:
		waves_cleared += 1


## Give up: counts the kills of the wave in progress. The wave is not cleared.
func abandon() -> void:
	if sim == null or _recorded:
		return
	_recorded = true
	for unit in sim.enemies:
		if not unit.is_alive():
			enemies_defeated += 1


## True when a reward is offered after the wave just cleared.
func reward_due() -> bool:
	return encounter == null and config.reward_every_waves > 0 and waves_cleared % config.reward_every_waves == 0


## The cards for the wave just cleared: always a squad heal, then upgrades; if a
## hero is defeated, the last upgrade card becomes a revive of one of them.
func make_rewards() -> Array[RewardCard]:
	var cards: Array[RewardCard] = []
	var heal := RewardCard.new()
	heal.kind = RewardCard.Kind.HEAL
	heal.title = "Rest"
	heal.description = "Heal every living hero for %d%% of max HP" % roundi(config.heal_share * 100.0)  # tune-ok
	cards.append(heal)
	var pool: Array[SquadUpgradeData] = upgrades.duplicate()
	while cards.size() < config.cards_offered and not pool.is_empty():
		var up: SquadUpgradeData = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var card := RewardCard.new()
		card.kind = RewardCard.Kind.UPGRADE
		card.title = up.display_name
		card.description = up.description
		card.upgrade = up
		cards.append(card)
	var fallen: Array[Combatant] = _everyone().filter(func(u: Combatant) -> bool: return not u.is_alive())
	if not fallen.is_empty() and cards.size() > 1:
		var revive := RewardCard.new()
		revive.kind = RewardCard.Kind.REVIVE
		revive.hero = fallen[rng.randi_range(0, fallen.size() - 1)]
		revive.title = "Revive %s" % revive.hero.display_name
		revive.description = "Bring %s back with %d%% of max HP" % [revive.hero.display_name, roundi(config.revive_share * 100.0)]  # tune-ok
		cards[cards.size() - 1] = revive
	return cards


func apply_card(card: RewardCard) -> void:
	match card.kind:
		RewardCard.Kind.HEAL:
			for unit in _everyone():
				if unit.is_alive():
					unit.hp = mini(unit.max_hp, unit.hp + roundi(unit.max_hp * config.heal_share))
		RewardCard.Kind.REVIVE:
			if not card.hero.is_alive():
				card.hero.hp = maxi(roundi(card.hero.max_hp * config.revive_share), 1)
		RewardCard.Kind.UPGRADE:
			for unit in _everyone():
				_apply_upgrade(unit, card.upgrade)


## Applies one squad upgrade card to one unit (also used by the node-map run).
static func apply_upgrade(unit: Combatant, up: SquadUpgradeData) -> void:
	_apply_upgrade(unit, up)


## Weighted pick from pool rows allowed at `level` (wave or layer, 1 = first); null if none.
static func pick_from_pool(pool: Array[EndlessPoolRow], level: int, rng: RandomNumberGenerator) -> EnemyData:
	var rows: Array[EndlessPoolRow] = []
	var total := 0.0
	for row in pool:
		if row != null and row.enemy != null and row.first_wave <= level and row.weight > 0.0:
			rows.append(row)
			total += row.weight
	if rows.is_empty():
		return null
	var roll := rng.randf() * total
	for row in rows:
		if roll < row.weight:
			return row.enemy
		roll -= row.weight
	return rows[rows.size() - 1].enemy


static func _apply_upgrade(unit: Combatant, up: SquadUpgradeData) -> void:
	match up.stat:
		SquadUpgradeData.Stat.ATTACK:
			unit.attack += _amount(unit.attack, up)
		SquadUpgradeData.Stat.DEFENSE:
			unit.defense += _amount(unit.defense, up)
		SquadUpgradeData.Stat.SPEED:
			unit.speed += _amount(unit.speed, up)
		SquadUpgradeData.Stat.MAX_HP:
			var gain := _amount(unit.max_hp, up)
			unit.max_hp += gain
			if unit.is_alive():
				unit.hp += gain


static func _amount(current: int, up: SquadUpgradeData) -> int:
	return roundi(current * up.percent) + up.flat


## Front row and back row together.
func _everyone() -> Array[Combatant]:
	var all: Array[Combatant] = squad.duplicate()
	all.append_array(back_squad)
	return all


func _pick_enemy() -> EnemyData:
	return EndlessRun.pick_from_pool(config.pool, wave, rng)
