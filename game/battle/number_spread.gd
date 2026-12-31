class_name NumberSpread
extends RefCounted
## Keeps floating damage numbers from printing on top of each other. Every number rises and drifts the same
## way, so where two of them will be at any moment is known the moment they are made: a new number tries its
## own spot first, then spots around it, and takes the nearest one where it never crosses a number that can
## still be read. When every spot is taken it gets the one with the least overlap.

var _look: NumberLook
var _live: Array[Flight] = []


## One number in the air.
class Flight extends RefCounted:
	var from: Vector2  # top-left corner at the start
	var size: Vector2
	var drift: float  # pixels sideways over the whole flight
	var rise: float  # pixels up over the whole flight
	var born: float
	var time: float

	func rect_at(now: float) -> Rect2:
		var t := clampf((now - born) / time, 0.0, 1.0)
		return Rect2(from + NumberSpread.travelled(t, drift, rise), size)


## `from` moved so that the whole flight of a number of `size` stays in `bounds`.
static func inside(from: Vector2, size: Vector2, drift: float, rise: float, bounds: Rect2) -> Vector2:
	return Vector2(clampf(from.x, bounds.position.x - minf(drift, 0.0), bounds.end.x - size.x - maxf(drift, 0.0)),
			clampf(from.y, bounds.position.y + rise, bounds.end.y - size.y))


## How far a number has gone at `t` (0 to 1) of its flight: a quick rise that slows down, a softer drift. The
## number itself is moved with the same curves (EffectsPlayer.animate_number: cubic up, quad sideways).
static func travelled(t: float, drift: float, rise: float) -> Vector2:
	return Vector2(drift * (1.0 - pow(1.0 - t, 2.0)), -rise * (1.0 - pow(1.0 - t, 3.0)))  # tune-ok


func _init(look: NumberLook) -> void:
	_look = look


## The start position (top-left corner) for a number of `size` that wants to start at `wanted`, first seen at
## `born`. `bounds` is the screen: spots that would leave it are skipped (an empty one switches that off).
func place(wanted: Vector2, size: Vector2, drift: float, rise: float, born: float, time: float, bounds := Rect2(),
		keep_off: Array[Rect2] = []) -> Vector2:
	_live = _live.filter(func(f: Flight) -> bool: return f.born + f.time * _look.spread_readable_share > born)
	var best: Flight = null
	var least := INF
	# where two spots are as near, the one towards the side of the screen with more room comes first
	var toward := -1.0 if not bounds.has_area() or wanted.x + size.x / 2.0 > bounds.get_center().x else 1.0  # tune-ok
	for spot in _spots(size, toward):
		var flight := Flight.new()
		flight.from = wanted + spot
		flight.size = size
		flight.drift = drift
		flight.rise = rise
		flight.born = born
		flight.time = time
		var bad := _overlap(flight)
		if bounds.has_area():
			bad += _outside(flight.rect_at(born), bounds) + _outside(flight.rect_at(born + time), bounds)
		bad += _covered(flight, keep_off)
		if bad < least:
			least = bad
			best = flight
		if bad <= 0.0:
			break
	if bounds.has_area():
		best.from = inside(best.from, size, best.drift, best.rise, bounds)
	_live.append(best)
	return best.from


## Where to try, nearest first: the wanted spot, then a grid around it (a column is a number wide, a row a
## number high).
func _spots(size: Vector2, toward := -1.0) -> Array[Vector2]:
	var step := size + _look.spread_gap
	var out: Array[Vector2] = []
	for row in range(-_look.spread_rows, _look.spread_rows + 1):
		for column in range(-_look.spread_columns, _look.spread_columns + 1):
			out.append(Vector2(column * step.x, row * step.y))
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if not is_equal_approx(a.length_squared(), b.length_squared()):
			return a.length_squared() < b.length_squared()
		return a.x * toward > b.x * toward if a.y == b.y else a.y < b.y)
	return out


## The largest area `flight` shares with a readable number at any checked moment, summed over the numbers.
func _overlap(flight: Flight) -> float:
	var total := 0.0
	for other in _live:
		var until := minf(other.born + other.time * _look.spread_readable_share, flight.born + flight.time * _look.spread_readable_share)
		var worst := 0.0
		for i in _look.spread_checks + 1:
			var now := lerpf(flight.born, until, float(i) / _look.spread_checks)
			worst = maxf(worst, flight.rect_at(now).intersection(other.rect_at(now)).get_area())
		total += worst
	return total


## How much of the flight lies over a face or a panel: the largest shared area with each, at any checked moment.
func _covered(flight: Flight, keep_off: Array[Rect2]) -> float:
	var total := 0.0
	for box in keep_off:
		var worst := 0.0
		for i in _look.spread_checks + 1:
			var now := flight.born + flight.time * _look.spread_readable_share * i / _look.spread_checks
			worst = maxf(worst, flight.rect_at(now).intersection(box).get_area())
		total += worst
	return total


static func _outside(rect: Rect2, bounds: Rect2) -> float:
	return rect.get_area() - rect.intersection(bounds).get_area()
