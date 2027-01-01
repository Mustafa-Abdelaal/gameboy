class_name WeaponShop
extends RefCounted
## The offers of the item shop: RunConfig.item_shop_size slots, each one weapon (or null once bought).
## Weapons have no limited stock. The rules for gold and bag room are in RunState; this class only
## draws and holds offers. `draw` is also what weapon drops use.
##
##   WeaponShop.draw(config, rng, boost) -> WeaponData   rarity by weight, then a random weapon of it
##   shop.refresh(config, rng, boost)                    draws a whole new set of offers
##   shop.take(slot) / shop.all_taken() / shop.to_array() / shop.load_array(ids, registry, config)

var offers: Array[WeaponData] = []


func _init(run_config: RunConfig) -> void:
	offers.resize(run_config.item_shop_size)


## One random weapon: a rarity is picked by RunConfig.weapon_weight (`boost` is added to rarity 3),
## then a weapon of that rarity uniformly. Null when the config has no weapons.
static func draw(config: RunConfig, rng: RandomNumberGenerator, boost: float) -> WeaponData:
	var rarities: Array[int] = []
	var weights: Array[float] = []
	var sum := 0.0
	for rarity in range(1, WeaponData.MAX_RARITY + 1):
		var w := config.weapon_weight(rarity, boost)
		if w > 0.0 and not config.weapons_of_rarity(rarity).is_empty():
			rarities.append(rarity)
			weights.append(w)
			sum += w
	if rarities.is_empty():
		return null
	var roll := rng.randf() * sum
	var chosen := rarities[rarities.size() - 1]
	for k in rarities.size():
		if roll < weights[k]:
			chosen = rarities[k]
			break
		roll -= weights[k]
	var options := config.weapons_of_rarity(chosen)
	return options[rng.randi_range(0, options.size() - 1)]


func refresh(config: RunConfig, rng: RandomNumberGenerator, boost: float) -> void:
	for i in offers.size():
		offers[i] = WeaponShop.draw(config, rng, boost)


func take(slot: int) -> WeaponData:
	if slot < 0 or slot >= offers.size():
		return null
	var weapon := offers[slot]
	offers[slot] = null
	return weapon


func all_taken() -> bool:
	for o in offers:
		if o != null:
			return false
	return true


func to_array() -> Array:
	return offers.map(func(o: WeaponData) -> String: return str(o.id) if o != null else "")


## Restores offers from to_array(). A weapon that left the game or the run's weapon list leaves its place empty.
func load_array(ids: Array, registry: ContentRegistry, config: RunConfig) -> void:
	for i in offers.size():
		offers[i] = null
		var id := str(ids[i]) if i < ids.size() else ""
		if id.is_empty():
			continue
		var weapon := registry.weapon(StringName(id))
		if weapon != null and config.weapon_for(weapon.id) != null:
			offers[i] = weapon
