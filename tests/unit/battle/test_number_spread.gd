extends GdUnitTestSuite
## Numbers that pop together never cover each other while they can be read, and stay on the screen.

const RISE := 90.0
const TIME := 1.1
const SIZE := Vector2(130, 56)
const SCREEN := Rect2(0, 0, 1920, 1080)


## Places `count` numbers on one spot, `every` seconds apart, and returns [start, born, drift] for each.
func _burst(count: int, every: float, at: Vector2) -> Array:
	var spread := NumberSpread.new(Content.registry.presentation().vfx.number_look)
	var out := []
	for i in count:
		var drift := 26.0 if i % 2 == 0 else -26.0
		out.append([spread.place(at, SIZE, drift, RISE, i * every, TIME, SCREEN), i * every, drift])
	return out


func _rect(number: Array, now: float) -> Rect2:
	return Rect2(number[0] + NumberSpread.travelled(clampf((now - number[1]) / TIME, 0.0, 1.0), number[2], RISE), SIZE)


func test_numbers_on_one_spot_never_cover_each_other() -> void:
	var readable: float = Content.registry.presentation().vfx.number_look.spread_readable_share * TIME
	for every: float in [0.0, 0.07, 0.2]:
		var numbers := _burst(8, every, Vector2(900, 400))
		for a in numbers.size():
			for b in range(a + 1, numbers.size()):
				var now: float = numbers[b][1]
				while now <= numbers[a][1] + readable:
					var shared := _rect(numbers[a], now).intersection(_rect(numbers[b], now))
					# A few pixels of the empty edge around the digits may touch between two checked moments.
					assert_float(minf(shared.size.x, shared.size.y)).override_failure_message(
							"numbers %d and %d, %.2f s apart, cover each other at %.2f s: %s" % [a, b, every, now, shared]).is_less(6.0)
					now += 1.0 / 60.0


func test_a_lone_number_keeps_its_own_spot() -> void:
	assert_vector(_burst(1, 0.0, Vector2(900, 400))[0][0]).is_equal(Vector2(900, 400))
	var late := _burst(2, TIME * 2.0, Vector2(900, 400))  # the first has gone by then
	assert_vector(late[1][0]).is_equal(Vector2(900, 400))


func test_numbers_near_the_edge_stay_on_the_screen() -> void:
	for number: Array in _burst(5, 0.05, Vector2(1770, 130)):
		assert_bool(SCREEN.encloses(_rect(number, number[1]))).override_failure_message("starts off screen: %s" % number[0]).is_true()
		assert_bool(SCREEN.encloses(_rect(number, number[1] + TIME))).override_failure_message("ends off screen: %s" % number[0]).is_true()


func test_a_number_keeps_off_a_face() -> void:
	var spread := NumberSpread.new(Content.registry.presentation().vfx.number_look)
	var face := Rect2(880, 320, 180, 180)
	var keep: Array[Rect2] = [face]
	var at := spread.place(Vector2(900, 400), SIZE, 0.0, RISE, 0.0, TIME, SCREEN, keep)
	for i in 11:
		var now := TIME * i / 11.0
		assert_bool(Rect2(at + NumberSpread.travelled(now / TIME, 0.0, RISE), SIZE).intersects(face)).is_false()
