class_name RunState
extends RefCounted
## One node-map run: the squad you own, gold, the map, where you are, and the rules for
## fights, shops and rest stops. No nodes or scenes in here; screens only call these methods.
##
## Setup (registry = Content.registry; roster = registry.all_of(&"CharacterData")):
##   var run := RunState.new(registry.run_config(), registry.balance(), roster,
##           registry.upgrades(), &"normal", seed)     # difficulty id: short / normal / long
##
## Fields: difficulty, rng_seed, map (RunMap), owned (Array[OwnedHero]), gold, current_node
##   (-1 before the first pick), nodes_cleared, over (true after a defeat), won (boss beaten).
##
## Flow, one node at a time:
##   available_nodes() -> Array[RunNode]   what the player may pick now (empty while a node is open)
##   choose_node(id) -> bool               opens that node; then by run.current().kind:
##     fight / boss:  start_battle() -> BattleSim   play it, then finish_battle(sim) -> int gold won
##                    (defeat sets over = true and returns 0)
##     shop:          shop_stock() -> Array[ShopItem] (made once per shop node, same list on repeat
##                    calls); buy(item) -> bool; then finish_node()
##     rest:          rest_cards() -> Array[RewardCard]; apply_rest_card(card); that finishes the node
##   finish_node()                         closes a shop node (fights and rest close themselves)
##   is_finished() -> bool                 over or won
##
## Squad: lineup_front() / lineup_back() -> Array[OwnedHero] (first front_size owned heroes fight
##   in front; the rest go to the back row if they have an assist, up to back_size; others sit out).
##   Reorder `owned` to change who fights. star_stat_factor(star) -> float, e.g. 1.2 at star 2.
##   can_afford(price) -> bool. Merging: buying a character you own raises its star (max max_star).
##   stars_maxed(character) -> bool: true when a duplicate would be useless (the shop sells it anyway).
##
## Account progression (spec 03): an optional MetaBonus and the chosen starting heroes can be passed
## last to the constructor. `bonus` adds squad/back-row slots, starting gold, a squad-wide HP and attack
## share, a shop discount, and the permanent star's stat bonus (the in-run star count is unchanged).
## `meta_paid` is set once the run's Shards were paid out (run over screen).
##
## Placeholder rules to tune: HP is restored after each fight (config.restore_hp_after_fight).

var config: RunConfig
var balance: BalanceConfig
var difficulty: RunDifficulty
var rng_seed: int
var map: RunMap
var owned: Array[OwnedHero] = []
var gold := 0
var current_node := -1
var nodes_cleared := 0
var over := false
var won := false
var upgrades_taken: Array[SquadUpgradeData] = []
var bonus: MetaBonus
var meta_paid := false

var _roster: Array[CharacterData] = []
var _upgrades: Array[SquadUpgradeData] = []
var _rng := RandomNumberGenerator.new()
var _node_open := false
var _stock: Array[ShopItem] = []
var _cards: Array[RewardCard] = []


func _init(run_config: RunConfig, balance_config: BalanceConfig, roster: Array, upgrade_list: Array, difficulty_id: StringName, seed_value: int, meta_bonus: MetaBonus = null, start_heroes: Array = []) -> void:
	config = run_config
	bonus = meta_bonus if meta_bonus != null else MetaBonus.new()
	balance = balance_config
	difficulty = config.difficulty(difficulty_id)
	rng_seed = seed_value
	_roster.assign(roster)
	_upgrades.assign(upgrade_list)
	_rng.seed = hash([seed_value, "run"])
	map = RunMap.generate(config, difficulty.node_count, seed_value)
	gold = config.gold_start + bonus.gold
	if not start_heroes.is_empty():
		for character in start_heroes:
			_add_hero(character)
		return
	var pool := _roster.duplicate()
	for i in mini(config.starting_squad_size + bonus.squad_slots, pool.size()):
		_add_hero(pool.pop_at(_rng.randi_range(0, pool.size() - 1)))


## Plain JSON-safe data for saving (see RunSave). Rest cards are not kept: a rest node reopens
## with the same cards because the rng state is saved. An open shop keeps its stock.
func to_dict() -> Dictionary:
	var heroes := []
	for hero in owned:
		heroes.append({"id": str(hero.data.id), "star": hero.star, "hp_share": hero.hp_share})
	var ups := []
	for up in upgrades_taken:
		ups.append(str(up.id))
	var stock := []
	for item in _stock:
		stock.append({"kind": int(item.kind), "id": str(item.character.id) if item.character != null else "",
				"price": item.price, "sold": item.sold})
	return {
		"version": 1, "difficulty": str(difficulty.id), "seed": str(rng_seed), "rng_state": str(_rng.state),
		"gold": gold, "current_node": current_node, "nodes_cleared": nodes_cleared,
		"node_open": _node_open and current() != null and current().kind == RunNode.Kind.SHOP,
		"owned": heroes, "upgrades": ups, "stock": stock, "meta": bonus.to_dict(),
	}


## Rebuilds a run from to_dict() data. Returns null when the data is damaged or names content
## that no longer exists (the caller then drops the save).
static func from_dict(data: Dictionary, registry: ContentRegistry) -> RunState:
	var config := registry.run_config()
	var diff_id := StringName(str(data.get("difficulty", "")))
	if config.difficulty(diff_id) == null or not str(data.get("seed", "")).is_valid_int() or not str(data.get("rng_state", "")).is_valid_int():
		return null
	var run := RunState.new(config, registry.balance(), config.roster.duplicate(), registry.upgrades(), diff_id, int(str(data["seed"])),
			MetaBonus.from_dict(data.get("meta", {})))
	run.owned.clear()
	for h in data.get("owned", []):
		var character := registry.character(StringName(str(h.get("id", ""))))
		if character == null:
			return null
		var hero := OwnedHero.new()
		hero.data = character
		hero.star = clampi(int(h.get("star", 1)), 1, config.max_star)
		hero.hp_share = clampf(float(h.get("hp_share", 1.0)), 0.0, 1.0)
		run.owned.append(hero)
	if run.owned.is_empty():
		return null
	for id in data.get("upgrades", []):
		var found: SquadUpgradeData = null
		for up in run._upgrades:
			if str(up.id) == str(id):
				found = up
		if found == null:
			return null
		run.upgrades_taken.append(found)
	for entry in data.get("stock", []):
		var item := ShopItem.new()
		item.kind = int(entry.get("kind", 0)) as ShopItem.Kind
		if item.kind == ShopItem.Kind.CHARACTER:
			item.character = registry.character(StringName(str(entry.get("id", ""))))
			if item.character == null:
				return null
		item.price = int(entry.get("price", 0))
		item.sold = bool(entry.get("sold", false))
		run._stock.append(item)
	run.gold = int(data.get("gold", 0))
	run.current_node = int(data.get("current_node", -1))
	if run.current_node >= run.map.nodes.size():
		return null
	run.nodes_cleared = int(data.get("nodes_cleared", 0))
	run._node_open = bool(data.get("node_open", false))
	run._rng.state = int(str(data["rng_state"]))
	return run


func current() -> RunNode:
	return map.node(current_node) if current_node >= 0 else null


func is_open() -> bool:
	return _node_open


func is_finished() -> bool:
	return over or won


func available_nodes() -> Array[RunNode]:
	var result: Array[RunNode] = []
	if is_finished() or _node_open:
		return result
	var ids: Array[int] = map.first_layer() if current_node < 0 else map.node(current_node).next
	for id in ids:
		result.append(map.node(id))
	return result


func choose_node(id: int) -> bool:
	for n in available_nodes():
		if n.id == id:
			current_node = id
			_node_open = true
			_stock = []
			_cards = []
			return true
	return false


## Closes the open node without a fight (shop). Fights and rest close themselves.
func finish_node() -> void:
	if not _node_open:
		return
	_node_open = false
	nodes_cleared += 1


# --- squad -------------------------------------------------------------------------------

func star_stat_factor(star: int) -> float:
	return 1.0 + config.stat_bonus_per_star * (star - 1)


func lineup_front() -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	for hero in owned:
		if result.size() < config.front_size:
			result.append(hero)
	return result


func lineup_back() -> Array[OwnedHero]:
	var result: Array[OwnedHero] = []
	var skip := lineup_front().size()
	for i in range(skip, owned.size()):
		if result.size() < config.back_size + bonus.back_slots and owned[i].data.assist != null:
			result.append(owned[i])
	return result


func owns(character: CharacterData) -> OwnedHero:
	for hero in owned:
		if hero.data.id == character.id:
			return hero
	return null


func stars_maxed(character: CharacterData) -> bool:
	var hero := owns(character)
	return hero != null and hero.star >= config.max_star


func can_afford(price: int) -> bool:
	return gold >= price


func _add_hero(character: CharacterData) -> void:
	var hero := OwnedHero.new()
	hero.data = character
	owned.append(hero)


## A battle unit for an owned hero: base stats times the star factor, plus every rest upgrade taken.
func make_combatant(hero: OwnedHero, slot: int, back_row: bool) -> Combatant:
	var unit := Combatant.from_character(hero.data, slot, back_row)
	var factor := star_stat_factor(hero.star) + config.stat_bonus_per_star * (bonus.star_of(hero.data.id) - 1)
	unit.max_hp = maxi(roundi(unit.max_hp * factor * (1.0 + bonus.hp_share)), 1)
	unit.attack = maxi(roundi(unit.attack * factor * (1.0 + bonus.attack_share)), 1)
	unit.defense = maxi(roundi(unit.defense * factor), 1)
	for up in upgrades_taken:
		EndlessRun.apply_upgrade(unit, up)
	unit.hp = maxi(roundi(unit.max_hp * hero.hp_share), 1)
	return unit


# --- fights ------------------------------------------------------------------------------

## Builds the fight of the open fight/boss node. Enemies come from the pool, scaled by layer.
func start_battle() -> BattleSim:
	var node := current()
	var depth := node.layer + 1
	var picks: Array[EnemyData] = []
	var count := 0
	match node.kind:
		RunNode.Kind.EASY_FIGHT:
			count = config.easy_enemies
		RunNode.Kind.HARD_FIGHT:
			count = config.hard_enemies
		RunNode.Kind.BOSS:
			picks.append(config.boss)
			count = config.boss_escorts
	count = mini(count + (depth - 1) / config.enemy_step_layers, maxi(config.enemy_cap, count))
	for i in count:
		var enemy := EndlessRun.pick_from_pool(config.pool, depth, _rng)
		if enemy != null:
			picks.append(enemy)
	var sim := BattleSim.new([], picks, balance, _rng.randi())
	var hp_factor := EndlessRun.growth_factor(config.hp_growth, depth)
	var attack_factor := EndlessRun.growth_factor(config.attack_growth, depth)
	if node.kind == RunNode.Kind.HARD_FIGHT:
		hp_factor *= config.hard_hp_mult
		attack_factor *= config.hard_attack_mult
	# Enemies a boss phase calls in get the same layer scaling as the other enemies.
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
		if node.kind == RunNode.Kind.BOSS and i == 0:
			hp_mult *= config.boss_hp_mult
			attack_mult *= config.boss_attack_mult
		unit.max_hp = maxi(roundi(unit.max_hp * hp_mult), 1)
		unit.hp = unit.max_hp
		unit.attack = maxi(roundi(unit.attack * attack_mult), 1)
	var front: Array[Combatant] = []
	var back: Array[Combatant] = []
	for hero in lineup_front():
		front.append(make_combatant(hero, front.size(), false))
	for hero in lineup_back():
		back.append(make_combatant(hero, back.size(), true))
	sim.adopt_party(front, back, [])
	return sim


## Call when the battle is over. Victory: pays gold (returned), counts the node, wins the run on
## the boss. Defeat: the run is over, returns 0.
func finish_battle(sim: BattleSim) -> int:
	if not _node_open or not sim.is_over():
		return 0
	sim.clear_all_statuses()
	if sim.outcome != BattleSim.Outcome.VICTORY:
		over = true
		_node_open = false
		return 0
	_save_hp(sim)
	var node := current()
	var reward := config.gold_easy
	if node.kind == RunNode.Kind.HARD_FIGHT:
		reward = config.gold_hard
	elif node.kind == RunNode.Kind.BOSS:
		reward = config.gold_boss
		won = true
	gold += reward
	finish_node()
	return reward


func _save_hp(sim: BattleSim) -> void:
	var units: Array[Combatant] = sim.party.duplicate()
	units.append_array(sim.back_row)
	for unit in units:
		for hero in owned:
			if hero.data == unit.data:
				if config.restore_hp_after_fight:
					hero.hp_share = 1.0
				elif unit.is_alive():
					hero.hp_share = float(unit.hp) / float(unit.max_hp)
				else:
					hero.hp_share = config.fallen_hp_share


# --- shop --------------------------------------------------------------------------------

## The shop of the open shop node: shop_character_slots different characters, then a heal item.
func shop_stock() -> Array[ShopItem]:
	if _stock.is_empty():
		var pool := _roster.duplicate()
		for i in mini(config.shop_character_slots, pool.size()):
			var item := ShopItem.new()
			item.kind = ShopItem.Kind.CHARACTER
			item.character = pool.pop_at(_rng.randi_range(0, pool.size() - 1))
			item.price = _discounted(config.character_price)
			_stock.append(item)
		var heal := ShopItem.new()
		heal.kind = ShopItem.Kind.HEAL
		heal.price = _discounted(config.heal_price)
		_stock.append(heal)
	return _stock


## Buys an item if it is not sold, you can pay, and (for characters) it is not already max star.
## A new character joins the squad; a duplicate adds 1 star. Heal heals the squad by heal_share.
func buy(item: ShopItem) -> bool:
	if item.sold or not can_afford(item.price):
		return false
	if item.kind == ShopItem.Kind.CHARACTER:
		var have := owns(item.character)
		if have == null:
			_add_hero(item.character)
		elif have.star < config.max_star:
			have.star += 1
		else:
			return false
		item.sold = true
	else:
		heal_squad()
	gold -= item.price
	return true


## A shop price after the permanent discount (never below 1).
func _discounted(price: int) -> int:
	return maxi(roundi(price * (1.0 - bonus.discount)), 1)


func heal_squad() -> void:
	for hero in owned:
		hero.hp_share = minf(hero.hp_share + config.heal_share, 1.0)


# --- rest --------------------------------------------------------------------------------

## Cards of the open rest node: a heal, then random squad upgrades (same list on repeat calls).
func rest_cards() -> Array[RewardCard]:
	if _cards.is_empty():
		var heal := RewardCard.new()
		heal.kind = RewardCard.Kind.HEAL
		heal.title = "Rest"
		heal.description = "Heal the squad for %d%% of max HP" % roundi(config.heal_share * 100.0)  # tune-ok
		_cards.append(heal)
		var pool := _upgrades.duplicate()
		while _cards.size() < config.rest_cards and not pool.is_empty():
			var up: SquadUpgradeData = pool.pop_at(_rng.randi_range(0, pool.size() - 1))
			var card := RewardCard.new()
			card.kind = RewardCard.Kind.UPGRADE
			card.title = up.display_name
			card.description = up.description
			card.upgrade = up
			_cards.append(card)
	return _cards


## Takes the chosen card and closes the rest node.
func apply_rest_card(card: RewardCard) -> void:
	if not _node_open:
		return
	if card.kind == RewardCard.Kind.HEAL:
		heal_squad()
	else:
		upgrades_taken.append(card.upgrade)
	finish_node()
