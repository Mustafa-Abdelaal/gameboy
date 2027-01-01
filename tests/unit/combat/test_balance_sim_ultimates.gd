extends GdUnitTestSuite
## The balance tester fires a charged front-row ultimate and counts front-row and back-row ones apart.

const F := preload("res://tests/helpers/combat_fixtures.gd")
const Tool := preload("res://tools/balance_sim.gd")


## The tester without its start-up: the real one plays every battle as soon as it is made, then quits.
class Quiet extends Tool:
	func _init() -> void:
		pass


var _tool: Quiet


func before_test() -> void:
	_tool = Quiet.new()


func after_test() -> void:
	_tool.free()


## One front hero who moves first, one slow back-row hero and an enemy that lasts.
func _sim() -> BattleSim:
	var balance := F.balance()
	Tool._balance = balance
	return BattleSim.new([F.hero(&"front")], [F.enemy(&"e", 1000000)], balance, 1, [F.hero(&"back", 1000, 200, 50, 10)])


func test_a_charged_front_row_ultimate_is_fired() -> void:
	var sim := _sim()
	var hero := sim.party[0]
	hero.energy = hero.max_energy
	_tool._play(sim, 1)  # one step of the tester
	assert_int(_tool._front_ults).is_equal(1)
	assert_int(_tool._back_ults).is_equal(0)
	assert_int(hero.energy).is_less(hero.max_energy)


func test_a_back_row_ultimate_counts_as_back_row() -> void:
	var sim := _sim()
	var back := sim.back_row[0]
	back.energy = back.max_energy
	_tool._play(sim, 1)  # the front hero acts, then the back row fires by the game's own rules
	assert_int(_tool._back_ults).is_equal(1)
	assert_int(_tool._front_ults).is_equal(0)
