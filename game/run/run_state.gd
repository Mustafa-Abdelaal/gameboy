class_name RunState
extends RefCounted
## One node-map run: gold, the character pool and shop, your bench and board, the map, where you
## are, and the rules for fights and reward nodes. No nodes or scenes in here; screens only call
## these methods. Spec: docs/specs/04-hub-and-shops.md (economy), 02-run.md (map).
##
## Setup (registry = Content.registry):
##   var run := RunState.new(registry.run_config(), registry.balance(), [], [], &"normal", seed)
##   (difficulty id: short / normal / long; the 3rd and 4th argument are unused leftovers)
##
## Fields: difficulty, rng_seed, map (RunMap), boss, gold, current_node (-1 before the first pick),
##   nodes_cleared, over (true after a defeat), won (boss beaten), pool (CharacterPool),
##   shop (CharacterShop), team (RunTeam: team.bench and team.board), rarity_boost, item_shop_here().
##
## Flow, one node at a time:
##   available_nodes() -> Array[RunNode]   what the player may pick now (empty while a node is open)
##   choose_node(id) -> bool               opens that node (false for a fight while nobody stands in the front row:
##                                         can_fight()); then by run.current().kind:
##     fight / boss:  start_battle() -> BattleSim   play it, then finish_battle(sim) -> int gold won
##                    (defeat sets over = true and returns 0)
##     reward:        open_reward() -> int   pays the reward gold, may open the item shop, raises the
##                    rarity-3 weight; closes the node
##
## The hub (between nodes, any time no fight is running):
##   shop_offers() -> Array[CharacterData]   current offers; null = empty slot
##   offer_price(slot) -> int                price with the permanent discount
##   can_buy_offer(slot) -> bool             slot has an offer, enough gold, bench has room (or it merges at once), copy in pool
##   buy_offer(slot) -> bool                 pays, moves the copy pool -> bench, merges, auto-refreshes
##                                           (free) when every offer is bought, free_refreshes_per_stop times a stop
##   can_refresh() / refresh_shop() -> bool  optional extra refresh, costs refresh_cost gold (offers also refresh free after every node)
##   level, xp, bonus_team_slots             the player level of this run (1 up to max_level()), XP towards the next one
##   team_limit() -> int                     heroes allowed on the board in total: the level's limit plus the bonus slots
##   xp_needed() -> int                      XP from this level to the next; 0 at the highest level
##   can_buy_xp() / buy_xp() -> bool         xp_buy_cost gold for xp_buy_amount XP; levels up by itself
##   can_buy_bonus_slot() / buy_bonus_slot() -> bool   one more team slot, only while item_shop_here()
##   sell_hero(place, index) -> bool         pays sell_value (price x base copies in it); never refills the pool
##   move_hero(from_place, from_i, to_place, to_i) -> bool    RunTeam.Place.BENCH / BOARD; swaps if taken;
##                                           false for one hero more than team_limit()
##   all_heroes() -> Array[OwnedHero]        board first, then bench
##   rank_stat_factor(rank) -> float         e.g. 1.2 at rank 2
##
## Weapons (spec 05; the item shop is a special shop of some reward nodes, open while item_shop_here()):
##   weapon_bag() -> Array[OwnedWeapon]      weapons nobody holds (a fresh array)
##   equip_weapon(bag_index, place, index)   a bag weapon to the hero in that slot; the old one goes to the bag
##   unequip_weapon(place, index)            hero's weapon back to the bag (needs a free bag slot)
##   weapon_offers() -> Array[WeaponData]    item shop offers, null = empty slot
##   weapon_offer_price(slot) / can_buy_weapon_offer(slot) / buy_weapon_offer(slot)   buy into the bag
##   can_refresh_weapon_shop() / refresh_weapon_shop()   costs item_shop_refresh_cost; free when all bought
##   weapon_sell_value(weapon) / sell_weapon(bag_index)  sell a bag weapon (works any time)
##   weapon_rank_factor(rank) -> float       multiplier of weapon stats and effect at that rank
##   last_weapon_drops                       what the last won fight dropped (the hub says it)
##   last_lost_drops, last_fight_gold        drops lost to a full bag, and the gold that fight paid
## Three same-weapon same-rank copies (bag and held) merge by themselves into the next rank.
##
## Fights use the board: lineup_front() / lineup_back() / lineup_support(), run base stats from the
## character's RunCharacterRow times the rank bonus. HP is restored after each fight (placeholder).

## The run is over: the boss fell (`run_won`) or the squad did.
signal ended(run_won: bool, difficulty_id: StringName)

var config: RunConfig
var balance: BalanceConfig
var difficulty: RunDifficulty
var rng_seed: int
var map: RunMap
## The boss of this run, picked from config.bosses by the seed alone (a loaded save gets the same one).
var boss: EnemyData
var gold := 0
var current_node := -1
var nodes_cleared := 0
var over := false
var won := false
var pool: CharacterPool
var shop: CharacterShop
## Free new sets already given at this stop for buying every offer (a finished node starts the count again).
var free_refreshes_used := 0
## The same for the item shop's weapon sets.
var free_weapon_refreshes_used := 0
var team: RunTeam
## Player level of this run (it decides team_limit()), the XP gained towards the next one, and extra slots bought in item shops.
var level := 1:
	set(value):
		level = clampi(value, 1, max_level())
		_set_team_limit()
var xp := 0
var bonus_team_slots := 0:
	set(value):
		bonus_team_slots = clampi(value, 0, config.bonus_team_slots_max)
		_set_team_limit()
## Added to the rarity-3 weight of shop draws. Each reward node adds config.rarity_3_boost, up to the cap, for the rest of the run.
var rarity_boost := 0.0
## Weapons you own that nobody holds, the item shop offers, and what the last won fight dropped.
var bag: WeaponBag
var weapon_shop: WeaponShop
var last_weapon_drops: Array[OwnedWeapon] = []
var last_lost_drops: Array[OwnedWeapon] = []
var last_fight_gold := 0  # 0 = no fight won since the last node was chosen

var _rng := RandomNumberGenerator.new()
## Separate stream for weapon drops and item shop offers, so weapons never change the map or fights.
var _weapon_rng := RandomNumberGenerator.new()
var _node_open := false
## True while you stand in the item shop of a reward node (set by open_reward, cleared when you leave the node).
var _shop_here := false
## Combatant key -> OwnedHero of the fight being played (to write HP back).
var _fighters: Dictionary = {}

## Everything you own, board first, then bench (a fresh array each time; do not edit it).
var owned: Array[OwnedHero]:
	get:
		return team.all_heroes()


func _init(run_config: RunConfig, balance_config: BalanceConfig, _roster: Array, _upgrade_list: Array, difficulty_id: StringName, seed_value: int, start_heroes: Array = []) -> void:
	config = run_config
	balance = balance_config
	difficulty = config.difficulty(difficulty_id)
	rng_seed = seed_value
	_rng.seed = hash([seed_value, "run"])
	_weapon_rng.seed = hash([seed_value, "weapons"])
	map = RunMap.generate(config, difficulty.node_count, seed_value)
	if not config.bosses.is_empty():
		var boss_rng := RandomNumberGenerator.new()
		boss_rng.seed = hash([seed_value, "boss"])
		boss = config.bosses[boss_rng.randi_range(0, config.bosses.size() - 1)]
	gold = config.gold_start
	pool = CharacterPool.new(config)
	shop = CharacterShop.new(config)
	team = RunTeam.new(config)
	_pick_starting_squad(start_heroes)
	shop.refresh(pool, _rng, rarity_boost)
	bag = WeaponBag.new(config.weapon_bag_size)
	weapon_shop = WeaponShop.new(config)  # offers are drawn only when you arrive at an item shop


## Random squad of distinct characters, taken out of the pool and placed on the board. Chosen starting
## heroes (chosen on the squad pick screen) are used instead when given.
func _pick_starting_squad(start_heroes: Array) -> void:
	# Refused: a hero the run cannot hold, and any pick past the starting squad size.
	var picks := start_heroes.filter(func(c: CharacterData) -> bool: return hero_available(config, c))
	if not picks.is_empty():
		for character: CharacterData in picks.slice(0, config.starting_squad_size):
			if pool.remove(character.id):
				team.add_anywhere(OwnedHero.make(character))
		return
	var candidates: Array[CharacterData] = []
	for row in config.characters:
		candidates.append(row.character)
	for i in mini(config.starting_squad_size, candidates.size()):
		var character: CharacterData = candidates.pop_at(_rng.randi_range(0, candidates.size() - 1))
		if pool.remove(character.id):
			team.add_anywhere(OwnedHero.make(character))


# --- saving ------------------------------------------------------------------------------

const SAVE_VERSION := 6  # tune-ok: save format version

## Plain JSON-safe data for saving (see SaveStore.save_run). A reward node that is open is saved as
## open and applies its reward when its screen opens again.
func to_dict() -> Dictionary:
	var hero_dict := func(h: OwnedHero) -> Variant:
		if h == null:
			return null
		return {"id": str(h.data.id), "rank": h.rank, "hp_share": h.hp_share, "weapon": _weapon_dict(h.weapon) if h.weapon != null else null,
				"name": h.data.display_name, "value": sell_value(h)}  # name and value: for when the hero leaves the game
	return {
		"version": SAVE_VERSION, "difficulty": str(difficulty.id), "seed": str(rng_seed), "rng_state": str(_rng.state),
		"gold": gold, "current_node": current_node, "nodes_cleared": nodes_cleared,
		"node_open": _node_open and current() != null and current().kind == RunNode.Kind.REWARD,
		"pool": pool.to_dict(), "shop": shop.to_array(), "free_refreshes_used": free_refreshes_used,
		"free_weapon_refreshes_used": free_weapon_refreshes_used,
		"bench": team.bench.slots.map(hero_dict), "board": team.board.slots.map(hero_dict),
		"level": level, "xp": xp, "bonus_team_slots": bonus_team_slots,
		"rarity_boost": rarity_boost, "shop_here": _shop_here,
		"weapon_bag": bag.items.map(_weapon_dict),
		"weapon_shop": weapon_shop.to_array(), "weapon_rng_state": str(_weapon_rng.state),
		"load_notes": Array(load_notes),
	}


func _weapon_dict(weapon: OwnedWeapon) -> Dictionary:
	var data := weapon.to_dict()
	data["name"] = weapon.data.display_name
	data["value"] = weapon_sell_value(weapon)
	return data


## Why the last from_dict() returned null, in words for the player.
static var load_error := ""
## What from_dict() took out because it left the game: one line each, for the hub to show once. Saved with the
## run until then, so closing the game before the hub opens does not lose them.
var load_notes := PackedStringArray()
## While loading: name -> gold paid back for what was taken out.
var _refunds: Dictionary = {}


## Rebuilds a run from to_dict() data. Returns null (and sets load_error) when the data is damaged, from
## another save format, or has no hero left. A hero or weapon that has left the game is taken out and
## paid back at its sell value (see load_notes); the run goes on.
static func from_dict(data: Dictionary, registry: ContentRegistry) -> RunState:
	var config := registry.run_config()
	var diff_id := StringName(str(data.get("difficulty", "")))
	load_error = "the file is damaged"
	if not _is_number(data.get("version", 0)):
		return null
	if int(data.get("version", 0)) != SAVE_VERSION:
		var older := int(data.get("version", 0)) < SAVE_VERSION
		load_error = "it was made by %s version of the game" % ("an older" if older else "a newer")
		return null
	if config.difficulty(diff_id) == null:
		load_error = "its run length is no longer in the game"
		return null
	if not str(data.get("seed", "")).is_valid_int() or not str(data.get("rng_state", "")).is_valid_int() \
			or not str(data.get("weapon_rng_state", "")).is_valid_int():
		return null
	if not _kinds_ok(data):
		return null
	var run := RunState.new(config, registry.balance(), [], [], diff_id, int(str(data["seed"])))
	run.team = RunTeam.new(config)
	var board_data: Array = (data.get("board", []) as Array).duplicate()
	while board_data.size() < run.team.board.slots.size():  # saved with a shorter back row: the support slots stay last
		board_data.insert(maxi(board_data.size() - config.support_size, 0), null)
	run.bag.items.clear()
	for entry: Variant in data.get("weapon_bag", []):
		var w := run._load_weapon(entry, registry)
		if w != null:
			run.bag.add(w)
	run._load_heroes(run.team.bench.slots, data.get("bench", []), registry)
	var lost_front := run._load_heroes(run.team.board.slots, board_data, registry)
	if run.team.all_heroes().is_empty():
		if not run._refunds.is_empty():
			load_error = "none of its heroes are in the game any more"
		return null
	run.pool.load_dict(data.get("pool", {}))
	run.shop.load_array(data.get("shop", []), registry)
	run.weapon_shop.load_array(data.get("weapon_shop", []), registry, config)
	run.bonus_team_slots = int(data.get("bonus_team_slots", 0))
	run.level = int(data.get("level", run._level_for(run.team.board.heroes().size())))  # saves from before levels have none
	run.xp = int(data.get("xp", 0))
	run.gold = int(data.get("gold", 0))
	run.load_notes = PackedStringArray(data.get("load_notes", []))  # not yet shown by the hub
	for who: String in run._refunds:
		run.gold += run._refunds[who]
		run.load_notes.append("%s is no longer in the game; you got %d gold back." % [who, run._refunds[who]])
	if lost_front:
		run._fill_front()
	run.current_node = int(data.get("current_node", -1))
	if run.current_node >= run.map.nodes.size():
		return null
	run.nodes_cleared = int(data.get("nodes_cleared", 0))
	run._node_open = bool(data.get("node_open", false))
	run.rarity_boost = float(data.get("rarity_boost", 0.0))
	run.free_refreshes_used = int(data.get("free_refreshes_used", 0))  # saves from before the limit have none
	run.free_weapon_refreshes_used = int(data.get("free_weapon_refreshes_used", 0))
	run._shop_here = bool(data.get("shop_here", false))
	run._rng.state = int(str(data["rng_state"]))
	run._weapon_rng.state = int(str(data["weapon_rng_state"]))
	return run


## False when a saved value is the wrong kind (a number where a hero should be, text for a list), which
## would raise a script error further down. A missing key is fine here.
static func _kinds_ok(data: Dictionary) -> bool:
	for key: String in ["gold", "current_node", "nodes_cleared", "bonus_team_slots", "level", "xp", "rarity_boost", "free_refreshes_used", "free_weapon_refreshes_used"]:
		if not _is_number(data.get(key, 0)):
			return false
	for key: String in ["node_open", "shop_here"]:
		if not data.get(key, false) is bool:
			return false
	for key: String in ["board", "bench", "shop", "weapon_shop", "weapon_bag", "load_notes"]:
		if not data.get(key, []) is Array:
			return false
	if not (data.get("load_notes", []) as Array).all(func(line: Variant) -> bool: return line is String):
		return false
	var pool_data: Variant = data.get("pool", {})
	if not pool_data is Dictionary or not (pool_data as Dictionary).values().all(_is_number):
		return false
	var weapons: Array = (data.get("weapon_bag", []) as Array).duplicate()
	for h: Variant in (data.get("board", []) as Array) + (data.get("bench", []) as Array):
		if h == null:
			continue
		if not h is Dictionary or not _is_number(h.get("rank", 1)) or not _is_number(h.get("hp_share", 1.0)) or not _is_number(h.get("value", 0)):
			return false
		if h.get("weapon") != null:
			weapons.append(h["weapon"])
	return weapons.all(func(w: Variant) -> bool:
		return w is Dictionary and _is_number(w.get("rank", 1)) and _is_number(w.get("value", 0)))


static func _is_number(value: Variant) -> bool:
	return value is int or value is float


## A hero the run can still hold: in the game, with a run row, and not hidden from the menus.
static func hero_available(run_config: RunConfig, character: CharacterData) -> bool:
	return character != null and run_config.row_for(character.id) != null and character.is_finished()


## A weapon copy from its saved dictionary. Null, and paid back, when the weapon has left the game.
func _load_weapon(entry: Dictionary, registry: ContentRegistry) -> OwnedWeapon:
	var weapon_data := registry.weapon(StringName(str(entry.get("id", ""))))
	var rank := clampi(int(entry.get("rank", 1)), 1, config.weapon_max_rank)
	if weapon_data != null and config.weapon_for(weapon_data.id) != null:
		return OwnedWeapon.make(weapon_data, rank)
	# gone: the value saved with it, else (older saves) the cheapest rarity's price
	var fallback := _sale(config.weapon_price(weapon_data.rarity if weapon_data != null else 1), config.weapon_merge_copies, rank)
	_refund(entry, weapon_data.display_name if weapon_data != null else "", int(entry.get("value", fallback)))
	return null


## Fills `slots` from their saved entries. Returns true when a hero who stood in a front-row index was
## taken out (only meaningful for the board). A lost hero's weapon goes to the bag.
func _load_heroes(slots: Array[OwnedHero], entries: Array, registry: ContentRegistry) -> bool:
	var lost_front := false
	for i in slots.size():
		slots[i] = null
		if i >= entries.size() or entries[i] == null:
			continue
		var h: Dictionary = entries[i]
		var character := registry.character(StringName(str(h.get("id", ""))))
		var rank := clampi(int(h.get("rank", 1)), 1, config.max_rank)
		var weapon := _load_weapon(h["weapon"], registry) if h.get("weapon") != null else null
		if hero_available(config, character):
			var hero := OwnedHero.make(character, rank)
			hero.hp_share = clampf(float(h.get("hp_share", 1.0)), 0.0, 1.0)
			hero.weapon = weapon
			slots[i] = hero
			continue
		var value: int
		if character != null and config.row_for(character.id) != null:
			value = sell_value(OwnedHero.make(character, rank))
		else:  # gone: the value saved with him, else (older saves) the cheapest hero's price
			var prices := config.characters.map(func(row: RunCharacterRow) -> int: return row.price)
			value = int(h.get("value", _sale(prices.min(), config.merge_copies, rank)))
		_refund(h, character.display_name if character != null else "", value)
		if weapon != null:
			bag.add(weapon)
		lost_front = lost_front or i < config.front_size
	return lost_front


## Notes `value` gold owed for a saved hero or weapon that has left the game.
func _refund(entry: Dictionary, known_name: String, value: int) -> void:
	var who := known_name
	if who.is_empty():
		who = str(entry.get("name", str(entry.get("id", "")).capitalize()))
	_refunds[who] = int(_refunds.get(who, 0)) + maxi(value, 0)


## After a loss emptied the front row: the first back-row, support or bench hero steps forward.
func _fill_front() -> void:
	if not lineup_front().is_empty():
		return
	for i in range(config.front_size, team.board.slots.size()):
		if team.move(RunTeam.Place.BOARD, i, RunTeam.Place.BOARD, 0):
			return
	for i in team.bench.slots.size():
		if team.move(RunTeam.Place.BENCH, i, RunTeam.Place.BOARD, 0):
			return


# --- nodes -------------------------------------------------------------------------------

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


## A fight needs at least one hero in the front row.
func can_fight() -> bool:
	return not lineup_front().is_empty()


func choose_node(id: int) -> bool:
	for n in available_nodes():
		if n.id == id:
			if n.is_fight() and not can_fight():
				return false
			current_node = id
			_node_open = true
			leave_item_shop()
			last_weapon_drops.clear()
			last_lost_drops.clear()
			last_fight_gold = 0
			return true
	return false


## Closes the open node without a fight. Fights and reward nodes close themselves.
func finish_node() -> void:
	if not _node_open:
		return
	_node_open = false
	nodes_cleared += 1
	shop.refresh(pool, _rng, rarity_boost)  # free new offers after every node
	free_refreshes_used = 0
	free_weapon_refreshes_used = 0


## The open reward node: pays reward_gold, adds rarity_3_boost to rarity_boost (capped; lasts the rest of
## the run), and when the node has an item shop you arrive in it (fresh offers). Closes the node. Returns the gold paid
## (0 when no reward node is open).
func open_reward() -> int:
	var node := current()
	if not _node_open or node == null or node.kind != RunNode.Kind.REWARD:
		return 0
	gold += config.reward_gold
	rarity_boost = minf(rarity_boost + config.rarity_3_boost, config.rarity_3_boost_cap)
	finish_node()
	if node.has_item_shop:
		enter_item_shop()
	return config.reward_gold


## True while you stand in the item shop of the reward node you just opened (buying and refreshing work only then).
func item_shop_here() -> bool:
	return _shop_here


## Arrive in an item shop: draws a fresh set of offers. open_reward() calls it for nodes with has_item_shop.
func enter_item_shop() -> void:
	_shop_here = true
	weapon_shop.refresh(config, _weapon_rng, rarity_boost)


## Leave the item shop: it closes and its offers are discarded (the next one starts fresh).
func leave_item_shop() -> void:
	_shop_here = false
	weapon_shop.offers.fill(null)


# --- team and character shop ---------------------------------------------------------------

func all_heroes() -> Array[OwnedHero]:
	return team.all_heroes()


## Stat multiplier of a rank: 1.0 at rank 1, +stat_bonus_per_rank for each rank above.
func rank_stat_factor(rank: int) -> float:
	return 1.0 + config.stat_bonus_per_rank * (rank - 1)


## `hero`'s health, attack and defense at their rank, before the weapon is added (make_combatant adds it).
func ranked_stats(hero: OwnedHero) -> Dictionary:
	var row := config.row_for(hero.data.id)
	var factor := rank_stat_factor(hero.rank)
	return {"max_hp": maxi(roundi(row.max_hp * factor), 1), "attack": maxi(roundi(row.attack * factor), 1),
			"defense": maxi(roundi(row.defense * factor), 1)}


func can_afford(price: int) -> bool:
	return gold >= price


## False once the run has ended or while a fight is open: nothing is bought or sold then.
func can_trade() -> bool:
	return not is_finished() and not (_node_open and current() != null and current().is_fight())


## Moves a hero between bench and board slots (swapping when the target is taken). See RunTeam.move.
func move_hero(from_place: RunTeam.Place, from_index: int, to_place: RunTeam.Place, to_index: int) -> bool:
	return team.move(from_place, from_index, to_place, to_index)


## The current offers (null = empty slot).
func shop_offers() -> Array[CharacterData]:
	return shop.offers


## Price of the offer in a slot after the permanent discount (never below 1); 0 for an empty slot.
func offer_price(slot: int) -> int:
	if slot < 0 or slot >= shop.offers.size() or shop.offers[slot] == null:
		return 0
	return maxi(config.row_for(shop.offers[slot].id).price, 1)


## True when buy_offer(slot) would work: an offer is there, you can pay, the bench has a free slot
## (or the new copy merges at once, so the bench does not grow), and a copy is left in the pool.
func can_buy_offer(slot: int) -> bool:
	if not can_trade() or slot < 0 or slot >= shop.offers.size() or shop.offers[slot] == null:
		return false
	var id := shop.offers[slot].id
	var room := not team.bench.is_full() or team.merges_at_once(id)
	return can_afford(offer_price(slot)) and room and pool.count(id) > 0


## Buys the offer: pays, takes one copy from the pool to the bench, empties the slot, merges any
## complete group of copies. When that was the last offer the shop refreshes for free, at most
## config.free_refreshes_per_stop times a stop; after that the slots stay empty until a paid refresh or the next node.
func buy_offer(slot: int) -> bool:
	if not can_buy_offer(slot):
		return false
	var price := offer_price(slot)
	var character := shop.take(slot)
	pool.remove(character.id)
	gold -= price
	var hero := OwnedHero.make(character)
	if not team.add_to_bench(hero):
		team.bench.slots.append(hero)  # one over: the merge below takes it at once
	_merge_all()
	team.bench.slots.resize(config.bench_size)
	if shop.all_taken() and free_refreshes_used < config.free_refreshes_per_stop:
		free_refreshes_used += 1
		shop.refresh(pool, _rng, rarity_boost)
	return true


func can_refresh() -> bool:
	return can_trade() and can_afford(config.refresh_cost)


## Pays refresh_cost and draws new offers. False when you cannot pay.
func refresh_shop() -> bool:
	if not can_refresh():
		return false
	gold -= config.refresh_cost
	shop.refresh(pool, _rng, rarity_boost)
	return true


# --- player level and team limit -----------------------------------------------------------

func max_level() -> int:
	return config.team_limits.size()


## Heroes that may stand on the board in total: the level's limit plus the bonus team slots.
func team_limit() -> int:
	return config.team_limits[level - 1] + bonus_team_slots


func _set_team_limit() -> void:
	if team != null:
		team.limit = team_limit()


## The lowest level whose team limit holds this many heroes.
func _level_for(heroes: int) -> int:
	for i in config.team_limits.size():
		if config.team_limits[i] >= heroes:
			return i + 1
	return max_level()


## XP from this level to the next; 0 at the highest level.
func xp_needed() -> int:
	return 0 if level >= max_level() else config.xp_to_next[level - 1]


## Adds XP and goes up as many levels as it pays for; what is left counts towards the next one.
func gain_xp(amount: int) -> void:
	xp += amount
	while level < max_level() and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
	if level >= max_level():
		xp = 0


func can_buy_xp() -> bool:
	return can_trade() and level < max_level() and can_afford(config.xp_buy_cost)


## Pays xp_buy_cost for xp_buy_amount XP. False at the highest level or when you cannot pay.
func buy_xp() -> bool:
	if not can_buy_xp():
		return false
	gold -= config.xp_buy_cost
	gain_xp(config.xp_buy_amount)
	return true


## True in an item shop, while the run has fewer than bonus_team_slots_max extra slots and you can pay.
func can_buy_bonus_slot() -> bool:
	return _shop_here and bonus_team_slots < config.bonus_team_slots_max and can_afford(config.bonus_team_slot_price)


## Pays bonus_team_slot_price for one more team slot, for the rest of this run.
func buy_bonus_slot() -> bool:
	if not can_buy_bonus_slot():
		return false
	gold -= config.bonus_team_slot_price
	bonus_team_slots += 1
	return true


## What selling a hero pays: config.sell_share of the price of one copy times the base copies inside it (merge_copies
## to the power rank - 1: rank 2 = 3 copies, rank 3 = 9, rank 4 = 27).
func sell_value(hero: OwnedHero) -> int:
	return _sale(config.row_for(hero.data.id).price, config.merge_copies, hero.rank)


## sell_share of one copy's price times the base copies in a copy of `rank`.
func _sale(price: int, copies: int, rank: int) -> int:
	return roundi(maxi(price, 1) * pow(copies, rank - 1) * config.sell_share)


## Sells the hero in a bench or board slot for sell_value. Its base copies go back to the pool (the shop's stock).
## Its weapon goes back to the bag.
## False when the slot is empty or it is your last hero (a fight needs someone).
func sell_hero(place: RunTeam.Place, index: int) -> bool:
	var hero := team.hero_at(place, index)
	if not can_trade() or hero == null or team.all_heroes().size() <= 1:
		return false
	gold += sell_value(hero)
	pool.put_back(hero.data.id, roundi(pow(config.merge_copies, hero.rank - 1)))
	team.remove_at(place, index)
	if hero.weapon != null:
		bag.add(hero.weapon)
		hero.weapon = null
		WeaponMerge.merge(bag, team, config)
	return true


# --- weapons and the item shop ---------------------------------------------------------------

## Character merges first (their weapons that lose their hero go to the bag), then weapon merges.
func _merge_all() -> void:
	var returned: Array[OwnedWeapon] = []
	team.merge(returned)
	for w in returned:
		bag.add(w)
	WeaponMerge.merge(bag, team, config)


## Puts a new weapon copy in the bag and merges. False (copy lost) when the bag is full and it did not merge.
func _add_weapon(weapon: OwnedWeapon) -> bool:
	bag.add(weapon)
	WeaponMerge.merge(bag, team, config)
	if bag.items.size() > bag.cap and bag.items.has(weapon):
		bag.items.erase(weapon)
		return false
	return true


## Weapons nobody holds (a fresh array; use the indexes with equip_weapon and sell_weapon).
func weapon_bag() -> Array[OwnedWeapon]:
	return bag.items.duplicate()


## Multiplier of weapon stat bonuses and normal effect at a rank.
func weapon_rank_factor(rank: int) -> float:
	return config.weapon_rank_multiplier(rank)


## The flat stat bonuses `weapon` adds at `rank`, keyed by the Combatant stat they go on. All zero for
## null (empty hands). The fight and the screens both ask this.
func weapon_bonus(weapon: WeaponData, rank: int) -> Dictionary:
	if weapon == null:
		return {"max_hp": 0, "attack": 0, "defense": 0, "speed": 0}
	var factor := weapon_rank_factor(rank)
	return {"max_hp": roundi(weapon.max_hp * factor), "attack": roundi(weapon.attack * factor),
			"defense": roundi(weapon.defense * factor), "speed": roundi(weapon.speed * factor)}


## True when `hero` also gets the weapon's normal effects: they are of the weapon's class.
static func gets_weapon_effect(weapon: WeaponData, hero: CharacterData) -> bool:
	return hero.weapon_class == weapon.weapon_class


## True when `hero` also gets the weapon's signature move: they are its signature owner.
static func gets_signature_move(weapon: WeaponData, hero: CharacterData) -> bool:
	return hero.id == weapon.signature_owner and weapon.signature_move != null


## Gives the bag weapon at bag_index to the hero in that slot (any weapon, any hero). The weapon the
## hero held goes into the freed bag slot. False when either index is empty.
func equip_weapon(bag_index: int, place: RunTeam.Place, index: int) -> bool:
	var hero := team.hero_at(place, index)
	if hero == null or bag_index < 0 or bag_index >= bag.items.size():
		return false
	var weapon := bag.items[bag_index]
	if hero.weapon != null:
		bag.items[bag_index] = hero.weapon
	else:
		bag.items.remove_at(bag_index)
	hero.weapon = weapon
	return true


## Takes the weapon off the hero in that slot and puts it in the bag. False when the hero holds none or the bag is full.
func unequip_weapon(place: RunTeam.Place, index: int) -> bool:
	var hero := team.hero_at(place, index)
	if hero == null or hero.weapon == null or bag.is_full():
		return false
	bag.add(hero.weapon)
	hero.weapon = null
	return true


## The item shop offers (null = empty slot). Only buy while item_shop_here().
func weapon_offers() -> Array[WeaponData]:
	return weapon_shop.offers


## Price of the offer in a slot after the permanent discount (never below 1); 0 for an empty slot.
func weapon_offer_price(slot: int) -> int:
	if slot < 0 or slot >= weapon_shop.offers.size() or weapon_shop.offers[slot] == null:
		return 0
	return maxi(config.weapon_price(weapon_shop.offers[slot].rarity), 1)


## True when buy_weapon_offer(slot) would work: you are in the item shop, an offer is there, you can pay and the bag has room.
func can_buy_weapon_offer(slot: int) -> bool:
	if not _shop_here or slot < 0 or slot >= weapon_shop.offers.size() or weapon_shop.offers[slot] == null:
		return false
	return can_afford(weapon_offer_price(slot)) and not bag.is_full()


## Buys the offer into the bag (merging if it completes a group). When that was the last offer the shop refreshes for free,
## at most config.free_weapon_refreshes_per_stop times a stop; after that the slots stay empty until a paid refresh.
func buy_weapon_offer(slot: int) -> bool:
	if not can_buy_weapon_offer(slot):
		return false
	var price := weapon_offer_price(slot)
	var weapon := weapon_shop.take(slot)
	gold -= price
	_add_weapon(OwnedWeapon.make(weapon))
	if weapon_shop.all_taken() and free_weapon_refreshes_used < config.free_weapon_refreshes_per_stop:
		free_weapon_refreshes_used += 1
		weapon_shop.refresh(config, _weapon_rng, rarity_boost)
	return true


func can_refresh_weapon_shop() -> bool:
	return _shop_here and can_afford(config.item_shop_refresh_cost)


## Pays item_shop_refresh_cost and draws new offers. False when the shop is closed or you cannot pay.
func refresh_weapon_shop() -> bool:
	if not can_refresh_weapon_shop():
		return false
	gold -= config.item_shop_refresh_cost
	weapon_shop.refresh(config, _weapon_rng, rarity_boost)
	return true


## What selling a weapon pays: config.sell_share of the price of one copy times the base copies in it (same rule as heroes).
func weapon_sell_value(weapon: OwnedWeapon) -> int:
	return _sale(config.weapon_price(weapon.data.rarity), config.weapon_merge_copies, weapon.rank)


## Sells the bag weapon at bag_index. False when there is none.
func sell_weapon(bag_index: int) -> bool:
	if not can_trade() or bag_index < 0 or bag_index >= bag.items.size():
		return false
	gold += weapon_sell_value(bag.items[bag_index])
	bag.items.remove_at(bag_index)
	return true


## Rolls the drops of a won fight into the bag (the rarity-3 chance includes the reward-node boost).
func _drop_weapons() -> void:
	last_weapon_drops.clear()
	last_lost_drops.clear()
	for i in config.weapon_drops_per_node:
		var dropped := WeaponShop.draw(config, _weapon_rng, rarity_boost)
		if dropped == null:
			continue
		var weapon := OwnedWeapon.make(dropped)
		if _add_weapon(weapon):
			last_weapon_drops.append(weapon)
		else:
			last_lost_drops.append(weapon)


# --- the lineup of a fight ---------------------------------------------------------------

func lineup_front() -> Array[OwnedHero]:
	return team.board.heroes_in(Board.Zone.FRONT)


func lineup_back() -> Array[OwnedHero]:
	return team.board.heroes_in(Board.Zone.BACK)


func lineup_support() -> Array[OwnedHero]:
	return team.board.heroes_in(Board.Zone.SUPPORT)


## A battle unit for an owned hero: its run base stats times the rank factor.
## zone: front, back row or support zone.
func make_combatant(hero: OwnedHero, slot: int, zone: Board.Zone) -> Combatant:
	var unit: Combatant
	match zone:
		Board.Zone.SUPPORT:
			unit = Combatant.from_supporter(hero.data, slot)
		_:
			unit = Combatant.from_character(hero.data, slot, zone == Board.Zone.BACK)
	var row := config.row_for(hero.data.id)
	var ranked := ranked_stats(hero)
	unit.max_hp = ranked["max_hp"]
	unit.attack = ranked["attack"]
	unit.defense = ranked["defense"]
	unit.speed = row.speed
	unit.max_energy = row.max_energy
	_apply_weapon(hero, unit)
	unit.hp = maxi(roundi(unit.max_hp * hero.hp_share), 1)
	return unit


## The held weapon: flat stat bonuses times the rank factor; for a hero of the weapon's class also its
## normal effects (strength times the rank factor, permanent in the fight); for the signature owner
## also the signature move as an extra move.
func _apply_weapon(hero: OwnedHero, unit: Combatant) -> void:
	if hero.weapon == null:
		return
	var weapon := hero.weapon.data
	var bonus := weapon_bonus(weapon, hero.weapon.rank)
	unit.max_hp += bonus["max_hp"]
	unit.attack += bonus["attack"]
	unit.defense += bonus["defense"]
	unit.speed += bonus["speed"]
	if gets_weapon_effect(weapon, hero.data):
		for effect in weapon.normal_effects:
			unit.innate_statuses.append(effect.scaled(weapon_rank_factor(hero.weapon.rank)))
	if gets_signature_move(weapon, hero.data):
		unit.moves.append(weapon.signature_move)


# --- fights ------------------------------------------------------------------------------

## Builds the fight of the open fight/boss node. Enemies come from the pool, scaled by layer: the steady growth of
## RunConfig times the run length's own table (RunDifficulty.enemy_growth).
## Null (nothing changes) when the run is over, no fight node is open or nobody stands in front.
func start_battle() -> BattleSim:
	var node := current()
	if is_finished() or not _node_open or node == null or not node.is_fight() or not can_fight():
		return null
	var depth := node.layer + 1
	var picks: Array[EnemyData] = []
	var count := 0
	match node.kind:
		RunNode.Kind.EASY_FIGHT:
			count = config.easy_enemies
		RunNode.Kind.HARD_FIGHT:
			count = config.hard_enemies
		RunNode.Kind.BOSS:
			picks.append(boss)
			count = config.boss_escorts
	count = mini(count + (depth - 1) / config.enemy_step_layers, maxi(config.enemy_cap, count))
	for i in count:
		var enemy := EndlessRun.pick_from_pool(config.pool, depth, _rng)
		if enemy != null:
			picks.append(enemy)
	var sim := BattleSim.new([], picks, balance, _rng.randi())
	var hp_factor := EndlessRun.growth_factor(config.hp_growth, depth)
	var attack_factor := EndlessRun.growth_factor(config.attack_growth, depth)
	var boss_hp_factor := hp_factor * config.boss_hp_mult
	var boss_attack_factor := attack_factor * config.boss_attack_mult
	var extra := difficulty.growth_row(depth)
	if extra != null:
		hp_factor *= extra.hp_mult
		attack_factor *= extra.attack_mult
		boss_hp_factor *= extra.boss_hp_mult
		boss_attack_factor *= extra.boss_attack_mult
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
			hp_mult = boss_hp_factor
			attack_mult = boss_attack_factor
		unit.max_hp = maxi(roundi(unit.max_hp * hp_mult), 1)
		unit.hp = unit.max_hp
		unit.attack = maxi(roundi(unit.attack * attack_mult), 1)
	_fighters.clear()
	var front: Array[Combatant] = []
	var back: Array[Combatant] = []
	var support: Array[Combatant] = []
	for hero in lineup_front():
		front.append(make_combatant(hero, front.size(), Board.Zone.FRONT))
		_fighters[front[-1].key] = hero
	for hero in lineup_back():
		back.append(make_combatant(hero, back.size(), Board.Zone.BACK))
		_fighters[back[-1].key] = hero
	for hero in lineup_support():
		support.append(make_combatant(hero, support.size(), Board.Zone.SUPPORT))
		_fighters[support[-1].key] = hero
	sim.adopt_party(front, back, support)
	return sim


## Call when the battle is over. Victory: pays gold (returned) and XP, counts the node, wins the run on
## the boss. Defeat: the run is over, returns 0. Statuses are cleared, unless the screen is still showing the
## last action (`clear_statuses` false; they are never saved).
func finish_battle(sim: BattleSim, clear_statuses := true) -> int:
	if not _node_open or not sim.is_over():
		return 0
	if clear_statuses:
		sim.clear_all_statuses()
	if sim.outcome != BattleSim.Outcome.VICTORY:
		over = true
		_node_open = false
		ended.emit(false, difficulty.id)
		return 0
	_save_hp(sim)
	_drop_weapons()
	var node := current()
	var reward := config.gold_easy
	if node.kind == RunNode.Kind.HARD_FIGHT:
		reward = config.gold_hard
	elif node.kind == RunNode.Kind.BOSS:
		reward = config.gold_boss
		won = true
	gold += reward
	last_fight_gold = reward
	gain_xp(config.xp_per_win)
	finish_node()
	if won:
		ended.emit(true, difficulty.id)
	return reward


func _save_hp(sim: BattleSim) -> void:
	var units: Array[Combatant] = sim.party.duplicate()
	units.append_array(sim.back_row)
	units.append_array(sim.support)
	for unit in units:
		var hero: OwnedHero = _fighters.get(unit.key)
		if hero == null:
			continue
		if config.restore_hp_after_fight:
			hero.hp_share = 1.0
		elif unit.is_alive():
			hero.hp_share = float(unit.hp) / float(unit.max_hp)
		else:
			hero.hp_share = config.fallen_hp_share
