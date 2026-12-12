class_name RunTeam
extends RefCounted
## Everything the player owns in a run: the bench and the board, plus moving heroes around and
## merging. No gold, no shop (that is RunState).
##
##   team.add_to_bench(hero) -> bool        false when the bench is full
##   team.move(Place.BENCH, 2, Place.BOARD, 0) -> bool   moves, or swaps when the target is taken.
##                                          False when a hero may not stand in the slot it would get
##   team.merge() -> int                    merges every group of merge_copies same-rank copies into one
##                                          copy of the next rank (any mix of bench and board); returns
##                                          how many merges happened. Run it after every new copy.
##                                          Weapons of merged-away copies are appended to `returned_weapons`.
##   team.auto_arrange()                    fills free board slots from the bench with sensible heroes
##   team.all_heroes() / team.count_of(id, rank)

enum Place { BENCH, BOARD }

var bench: Bench
var board: Board
var _config: RunConfig


func _init(run_config: RunConfig, back_extra := 0) -> void:
	_config = run_config
	bench = Bench.new(_config.bench_size)
	board = Board.new(_config.front_size, _config.back_size + back_extra, _config.support_size)


## Puts a new copy on the bench. False when the bench is full.
func add_to_bench(hero: OwnedHero) -> bool:
	return bench.add(hero) >= 0


## Puts a new copy straight on the board (start of a run), or on the bench when no board slot fits.
## False when neither has room.
func add_anywhere(hero: OwnedHero) -> bool:
	var slot := board.free_slot_for(hero.data)
	if slot >= 0:
		board.slots[slot] = hero
		return true
	return add_to_bench(hero)


func all_heroes() -> Array[OwnedHero]:
	var result := board.heroes()
	result.append_array(bench.heroes())
	return result


## How many copies of this character at this rank you own (bench and board).
func count_of(character_id: StringName, rank: int) -> int:
	var n := 0
	for h in all_heroes():
		if h.data.id == character_id and h.rank == rank:
			n += 1
	return n


func hero_at(place: Place, index: int) -> OwnedHero:
	var list := _slots(place)
	return list[index] if index >= 0 and index < list.size() else null


## Takes the hero out of a slot (selling). Returns it, or null when the slot was empty.
func remove_at(place: Place, index: int) -> OwnedHero:
	var hero := hero_at(place, index)
	if hero != null:
		_slots(place)[index] = null
	return hero


## Moves the hero at (from_place, from_index) to the target slot. A hero already there swaps places.
## False (nothing changes) when the source is empty, a slot does not exist, or a hero may not stand
## in the slot it would get (back row needs an assist, support needs a support skill).
func move(from_place: Place, from_index: int, to_place: Place, to_index: int) -> bool:
	var from_list := _slots(from_place)
	var to_list := _slots(to_place)
	if from_index < 0 or from_index >= from_list.size() or to_index < 0 or to_index >= to_list.size():
		return false
	if from_place == to_place and from_index == to_index:
		return false
	var mover := from_list[from_index]
	var other := to_list[to_index]
	if mover == null:
		return false
	if to_place == Place.BOARD and not board.can_place(mover.data, to_index):
		return false
	if from_place == Place.BOARD and other != null and not board.can_place(other.data, from_index):
		return false
	from_list[from_index] = other
	to_list[to_index] = mover
	return true


## Merges until nothing more can merge. Keeps the merged copy on the board, in the slot of the first
## board copy, when one of the copies stood on the board; otherwise on the bench where the first copy was.
func merge(returned_weapons: Array[OwnedWeapon] = []) -> int:
	var merges := 0
	var again := true
	while again:
		again = false
		for row in _config.characters:
			for rank in range(1, _config.max_rank):
				if _merge_one(row.character.id, rank, returned_weapons):
					merges += 1
					again = true
	return merges


func _merge_one(character_id: StringName, rank: int, returned_weapons: Array[OwnedWeapon]) -> bool:
	var found: Array = []  # [place, index]
	for i in board.slots.size():
		var h := board.slots[i]
		if h != null and h.data.id == character_id and h.rank == rank:
			found.append([Place.BOARD, i])
	for i in bench.slots.size():
		var h := bench.slots[i]
		if h != null and h.data.id == character_id and h.rank == rank:
			found.append([Place.BENCH, i])
	if found.size() < _config.merge_copies:
		return false
	var keep: Array = found[0]
	var survivor := _slots(keep[0])[keep[1]]
	# The survivor keeps its own weapon, else the first weapon of the other copies; the rest go to returned_weapons.
	var weapons: Array[OwnedWeapon] = []
	if survivor.weapon != null:
		weapons.append(survivor.weapon)
	for k in range(1, _config.merge_copies):
		var gone := _slots(found[k][0])[found[k][1]]
		if gone.weapon != null:
			weapons.append(gone.weapon)
		_slots(found[k][0])[found[k][1]] = null
	survivor.weapon = weapons[0] if not weapons.is_empty() else null
	for i in range(1, weapons.size()):
		returned_weapons.append(weapons[i])
	survivor.rank = rank + 1
	survivor.hp_share = 1.0
	return true


## Fills free board slots from the bench: first the front row, then back-row and support slots with
## heroes that fit there. Never moves a hero already on the board. Simple helper for starts and bots.
func auto_arrange() -> void:
	for i in board.slots.size():
		if board.slots[i] != null:
			continue
		for b in bench.slots.size():
			var h := bench.slots[b]
			if h != null and board.can_place(h.data, i):
				board.slots[i] = h
				bench.slots[b] = null
				break


## Makes sure someone stands in the front row (a fight needs one): moves the first hero found there.
## False when you own nobody.
func ensure_front_fighter() -> bool:
	if not board.heroes_in(Board.Zone.FRONT).is_empty():
		return true
	for i in board.slots.size():
		if board.slots[i] != null:
			board.slots[0] = board.slots[i]
			board.slots[i] = null
			return true
	for b in bench.slots.size():
		if bench.slots[b] != null:
			board.slots[0] = bench.slots[b]
			bench.slots[b] = null
			return true
	return false


func _slots(place: Place) -> Array[OwnedHero]:
	return board.slots if place == Place.BOARD else bench.slots
