class_name BlowTotal
extends RefCounted
## Adds up the hits of a move that must look like one single blow (a `number` cue with the name `one`): only its last hit,
## or the one that ends the target, shows a number, and that number is the sum. The HP bars still move with each hit.

var _so_far := {}  # target -> [damage, was any of it critical]


## The [damage, critical] to show for this hit, or an empty list while the blow is not complete.
func add(ev: BattleEvent) -> Array:
	var sum: Array = _so_far.get(ev.target, [0, false])
	sum = [sum[0] + ev.amount, sum[1] or ev.is_crit]
	if ev.value > 0 and ev.move != null and ev.hit_index < ev.move.hit_count() - 1:
		_so_far[ev.target] = sum
		return []
	_so_far.erase(ev.target)
	return sum


func clear() -> void:
	_so_far.clear()
