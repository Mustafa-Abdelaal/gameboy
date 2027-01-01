class_name CharacterPool
extends RefCounted
## The shared stock the character shop draws from: copies left per character. Starts with
## RunConfig.pool_copies of each character that has a run row. Sold copies come back (a merged hero holds several).
##
##   var pool := CharacterPool.new(config)
##   pool.count(id) -> int          copies left (0 for an unknown id)
##   pool.remove(id) -> bool        takes one copy; false when none is left
##   pool.put_back(id, copies)      returns copies, never above pool_copies
##   pool.draw(rarity, rng, taken)  a random character of that rarity weighted by copies left, or null
##   pool.to_dict() / pool.load_dict(data)   for the run save

var counts: Dictionary = {}  # character id (text) -> copies left
var _config: RunConfig


func _init(run_config: RunConfig) -> void:
	_config = run_config
	for row in _config.characters:
		counts[str(row.character.id)] = _config.pool_copies


## Copies left of a character.
func count(character_id: StringName) -> int:
	return int(counts.get(str(character_id), 0))


## Total copies left over all characters.
func total() -> int:
	var sum := 0
	for k in counts:
		sum += int(counts[k])
	return sum


## Takes one copy out of the pool. False when none is left.
func remove(character_id: StringName) -> bool:
	if count(character_id) <= 0:
		return false
	counts[str(character_id)] -= 1
	return true


## Returns copies to the stock, never above pool_copies.
func put_back(character_id: StringName, copies: int) -> void:
	counts[str(character_id)] = mini(count(character_id) + copies, _config.pool_copies)


## True when at least one character of that rarity has a copy left (not counting `taken`).
func has_rarity(rarity: int, taken: Dictionary = {}) -> bool:
	return not _candidates(rarity, taken).is_empty()


## A random character of this rarity, more likely the more copies are left. `taken` (id -> copies
## already set aside, for example by offers on screen) is subtracted. Null when none is left.
func draw(rarity: int, rng: RandomNumberGenerator, taken: Dictionary = {}) -> CharacterData:
	var options := _candidates(rarity, taken)
	var sum := 0
	for o in options:
		sum += o["left"]
	if sum <= 0:
		return null
	var roll := rng.randi_range(0, sum - 1)
	for o in options:
		if roll < o["left"]:
			return o["character"]
		roll -= o["left"]
	return null


func _candidates(rarity: int, taken: Dictionary) -> Array:
	var result := []
	for row in _config.characters:
		if row.rarity != rarity:
			continue
		var left := count(row.character.id) - int(taken.get(str(row.character.id), 0))
		if left > 0:
			result.append({"character": row.character, "left": left})
	return result


func to_dict() -> Dictionary:
	return counts.duplicate()


## Restores counts from to_dict(). False when it names a character without a run row.
func load_dict(data: Dictionary) -> bool:
	for k in data:
		if _config.row_for(StringName(str(k))) == null:
			return false
	for k in counts:
		counts[k] = clampi(int(data.get(k, _config.pool_copies)), 0, _config.pool_copies)
	return true
