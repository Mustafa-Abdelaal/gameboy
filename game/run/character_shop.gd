class_name CharacterShop
extends RefCounted
## The offers of the character shop: RunConfig.shop_size slots, each one copy of a character (or
## null once bought). Offers are not taken out of the pool until bought. The rules for gold, bench
## room and merging are in RunState.buy_offer / refresh_shop; this class only draws and holds offers.
##
##   shop.refresh(pool, rng, boost)   draws new offers (rarity first by weight, then a character)
##   shop.offers -> Array[CharacterData]  null = empty slot (bought, or the pool ran dry)
##   shop.take(slot) -> CharacterData   empties that slot and returns what was there
##   (RunState.finish_node also redraws the offers for free after every node; the paid refresh is optional.)
##   shop.all_taken() -> bool           every slot empty (RunState.buy_offer then refreshes free, a limited number of times a stop)

var offers: Array[CharacterData] = []
var _config: RunConfig


func _init(run_config: RunConfig) -> void:
	_config = run_config
	offers.resize(_config.shop_size)


## Draws a whole new set of offers. `boost` is added to the rarity-3 weight (collected reward-node boosts).
## The same character can be offered twice, never more times than copies are left.
func refresh(pool: CharacterPool, rng: RandomNumberGenerator, boost: float) -> void:
	var taken := {}
	for i in offers.size():
		offers[i] = null
		var rarities: Array[int] = []
		var weights: Array[float] = []
		for rarity in [1, 3]:  # tune-ok: the two rarity tiers
			var w := _config.rarity_weight(rarity, boost)
			if w > 0.0 and pool.has_rarity(rarity, taken):
				rarities.append(rarity)
				weights.append(w)
		if rarities.is_empty():
			continue
		var sum := 0.0
		for w in weights:
			sum += w
		var roll := rng.randf() * sum
		var chosen := rarities[rarities.size() - 1]
		for k in rarities.size():
			if roll < weights[k]:
				chosen = rarities[k]
				break
			roll -= weights[k]
		var pick := pool.draw(chosen, rng, taken)
		if pick != null:
			offers[i] = pick
			taken[str(pick.id)] = int(taken.get(str(pick.id), 0)) + 1


## Empties a slot and returns the character that was there (null for an empty or bad slot).
func take(slot: int) -> CharacterData:
	if slot < 0 or slot >= offers.size():
		return null
	var character := offers[slot]
	offers[slot] = null
	return character


func all_taken() -> bool:
	for o in offers:
		if o != null:
			return false
	return true


func to_array() -> Array:
	return offers.map(func(o: CharacterData) -> String: return str(o.id) if o != null else "")


## Restores offers from to_array(). False when an id is unknown.
func load_array(ids: Array, registry: ContentRegistry) -> void:
	for i in offers.size():
		offers[i] = null
		var id := str(ids[i]) if i < ids.size() else ""
		if id.is_empty():
			continue
		var character := registry.character(StringName(id))
		if RunState.hero_available(_config, character):  # one that left the game leaves its place empty
			offers[i] = character
