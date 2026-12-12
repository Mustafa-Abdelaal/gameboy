class_name MetaProfile
extends RefCounted
## The permanent profile (account progression): owned characters with a permanent star, Shards,
## slot and buff levels, wins per difficulty. No nodes; the hub screen only calls these methods.
## Saved as JSON by SaveStore.save_profile(profile.to_dict()). Numbers come from MetaConfig.
##
##   var p := MetaProfile.create(meta)            # or MetaProfile.from_dict(data, meta, registry)
##   p.stock(meta, run_config.roster)             # the hub's character stock (same until a run ends)
##   p.buy_character(meta, c) / p.sell_character(meta, c) / p.buy_squad_slot(meta) / p.buy_back_slot(meta) / p.buy_buff(meta, b)
##   p.finish_run(meta, difficulty_id, nodes_cleared, won) -> shards earned (once per run)
##   p.difficulty_unlocked(difficulty) ; p.bonus(meta) -> MetaBonus for a new RunState

## Character id (text) -> permanent star.
var owned: Dictionary = {}
var shards := 0
## Counts finished runs; seeds the stock so it rotates once per run, not per visit.
var stock_round := 0
## Difficulty id (text) -> runs won.
var wins: Dictionary = {}
var squad_slots := 0
var back_slots := 0
## Buff id (text) -> level.
var buff_levels: Dictionary = {}
## Ids of the squad picked last time.
var last_squad: PackedStringArray = []


static func create(meta: MetaConfig) -> MetaProfile:
	var p := MetaProfile.new()
	p.shards = meta.start_shards
	for c in meta.starting_roster:
		p.owned[str(c.id)] = 1
	return p


func to_dict() -> Dictionary:
	return {"version": 1, "owned": owned.duplicate(), "shards": shards, "stock_round": stock_round,
			"wins": wins.duplicate(), "squad_slots": squad_slots, "back_slots": back_slots,
			"buff_levels": buff_levels.duplicate(), "last_squad": Array(last_squad)}


## Rebuilds a profile. Unknown character or buff ids are dropped; empty or damaged data gives a new profile.
static func from_dict(data: Dictionary, meta: MetaConfig, registry: ContentRegistry) -> MetaProfile:
	if data.is_empty() or not data.get("owned") is Dictionary:
		return create(meta)
	var p := MetaProfile.new()
	for k in data["owned"]:
		if registry.character(StringName(str(k))) != null:
			p.owned[str(k)] = clampi(int(data["owned"][k]), 1, meta.max_perm_star)
	if p.owned.is_empty():
		return create(meta)
	p.shards = maxi(int(data.get("shards", 0)), 0)
	p.stock_round = maxi(int(data.get("stock_round", 0)), 0)
	var w: Variant = data.get("wins", {})
	if w is Dictionary:
		for k in w:
			p.wins[str(k)] = int(w[k])
	p.squad_slots = clampi(int(data.get("squad_slots", 0)), 0, meta.squad_slot_prices.size())
	p.back_slots = clampi(int(data.get("back_slots", 0)), 0, meta.back_slot_prices.size())
	var bl: Variant = data.get("buff_levels", {})
	if bl is Dictionary:
		for k in bl:
			var b := meta.buff(StringName(str(k)))
			if b != null:
				p.buff_levels[str(k)] = clampi(int(bl[k]), 0, b.cap)
	for id in data.get("last_squad", []):
		p.last_squad.append(str(id))
	return p


# --- characters --------------------------------------------------------------------------

func owns(character: CharacterData) -> bool:
	return owned.has(str(character.id))


func star_of(character: CharacterData) -> int:
	return int(owned.get(str(character.id), 0))


func price_of(meta: MetaConfig, character: CharacterData) -> int:
	return maxi(int(meta.price_overrides.get(str(character.id), meta.default_price)), 1)


## The characters the hub offers now: stock_size different ones from `roster`, fixed until a run ends.
func stock(meta: MetaConfig, roster: Array) -> Array[CharacterData]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([stock_round, "meta_stock"])
	var pool: Array = roster.duplicate()
	var result: Array[CharacterData] = []
	for i in mini(meta.stock_size, pool.size()):
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result


func can_buy_character(meta: MetaConfig, character: CharacterData) -> bool:
	return shards >= price_of(meta, character) and star_of(character) < meta.max_perm_star


## A new character joins the collection; a duplicate adds one permanent star.
func buy_character(meta: MetaConfig, character: CharacterData) -> bool:
	if not can_buy_character(meta, character):
		return false
	shards -= price_of(meta, character)
	owned[str(character.id)] = star_of(character) + 1 if owns(character) else 1
	return true


func sell_value(meta: MetaConfig, character: CharacterData) -> int:
	return floori(price_of(meta, character) * star_of(character) * meta.sell_refund_share)


func can_sell(meta: MetaConfig, character: CharacterData) -> bool:
	return owns(character) and owned.size() > meta.min_owned


func sell_character(meta: MetaConfig, character: CharacterData) -> bool:
	if not can_sell(meta, character):
		return false
	shards += sell_value(meta, character)
	owned.erase(str(character.id))
	last_squad = PackedStringArray(Array(last_squad).filter(func(id: String) -> bool: return id != str(character.id)))
	return true


# --- slots and buffs ---------------------------------------------------------------------

## Price of the next +1 starting squad slot, or -1 when at the cap.
func squad_slot_price(meta: MetaConfig) -> int:
	return meta.squad_slot_prices[squad_slots] if squad_slots < meta.squad_slot_prices.size() else -1


func back_slot_price(meta: MetaConfig) -> int:
	return meta.back_slot_prices[back_slots] if back_slots < meta.back_slot_prices.size() else -1


func buy_squad_slot(meta: MetaConfig) -> bool:
	var price := squad_slot_price(meta)
	if price < 0 or shards < price:
		return false
	shards -= price
	squad_slots += 1
	return true


func buy_back_slot(meta: MetaConfig) -> bool:
	var price := back_slot_price(meta)
	if price < 0 or shards < price:
		return false
	shards -= price
	back_slots += 1
	return true


func buff_level(buff: MetaBuff) -> int:
	return int(buff_levels.get(str(buff.id), 0))


func buy_buff(buff: MetaBuff) -> bool:
	if buff_level(buff) >= buff.cap or shards < buff.price:
		return false
	shards -= buff.price
	buff_levels[str(buff.id)] = buff_level(buff) + 1
	return true


# --- runs --------------------------------------------------------------------------------

## How many heroes the run starts with: the run's starting size plus bought slots, at most what you own.
func squad_size(run_config: RunConfig) -> int:
	return mini(run_config.starting_squad_size + squad_slots, owned.size())


## What a run is worth in Shards (no profile change).
static func reward_for(meta: MetaConfig, nodes_cleared: int, won: bool) -> int:
	if won:
		return nodes_cleared * meta.shards_per_node + meta.shards_boss_bonus
	return floori(nodes_cleared * meta.shards_per_node * meta.defeat_share)


## Pays the Shards of a finished run, counts a win, and rotates the stock. Returns the Shards earned.
func finish_run(meta: MetaConfig, difficulty_id: StringName, nodes_cleared: int, won: bool) -> int:
	var earned := reward_for(meta, nodes_cleared, won)
	shards += earned
	stock_round += 1
	if won:
		wins[str(difficulty_id)] = int(wins.get(str(difficulty_id), 0)) + 1
	return earned


func difficulty_unlocked(difficulty: RunDifficulty) -> bool:
	return difficulty.unlock_requires == &"" or int(wins.get(str(difficulty.unlock_requires), 0)) > 0


func bonus(meta: MetaConfig) -> MetaBonus:
	var b := MetaBonus.new()
	b.squad_slots = squad_slots
	b.back_slots = back_slots
	b.perm_star = owned.duplicate()
	for buff in meta.buffs:
		var levels := buff_level(buff)
		match buff.kind:
			MetaBuff.Kind.STARTING_GOLD:
				b.gold += roundi(buff.amount * levels)
			MetaBuff.Kind.MAX_HP_PERCENT:
				b.hp_share += buff.amount * levels
			MetaBuff.Kind.ATTACK_PERCENT:
				b.attack_share += buff.amount * levels
			MetaBuff.Kind.SHOP_DISCOUNT_PERCENT:
				b.discount += buff.amount * levels
	return b
