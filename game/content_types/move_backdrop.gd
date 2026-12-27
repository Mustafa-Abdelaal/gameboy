class_name MoveBackdrop
extends Resource
## The arena disappears for a move: another sky, another ground and another light, with the fighters and their
## effects still in front of it. An FxSchedule names one (`backdrop`); BackdropPlayer shows it and gives the arena
## back. Data: content/presentation/backdrops/. Seconds count from the start of the schedule. Presentation only.

## When it starts to come in and when it is gone again.
@export var start: float
@export var end: float = 1.0  # tune-ok
## How long it takes to come in and to leave, inside start and end (0 = a cut, best on a camera cut).
@export var in_seconds: float = 0.1  # tune-ok
@export var out_seconds: float = 0.1  # tune-ok
## The colour steps, in order of time. Before the first and after the last one that key holds.
@export var keys: Array[BackdropKey]

@export_group("Sky and ground")
## How fast the clouds turn around the target, and how much they are wound into a spiral (0 = straight drift).
@export var cloud_speed: float = 0.1  # tune-ok
@export var cloud_twist: float = 0.0
## How big the clouds are (above 1 = bigger).
@export var cloud_size: float = 1.0  # tune-ok
## How rough the ground looks (0 = one even colour).
@export_range(0.0, 1.0, 0.01) var ground_grain: float = 0.5  # tune-ok


## 0 = the arena, 1 = the backdrop alone, at second `t` of the schedule.
func share_at(t: float) -> float:
	if t < start or t >= end:
		return 0.0
	var share := 1.0
	if in_seconds > 0.0:
		share = minf(share, (t - start) / in_seconds)
	if out_seconds > 0.0:
		share = minf(share, (end - t) / out_seconds)
	return clampf(share, 0.0, 1.0)


## The look at second `t`. Null without keys.
func look_at(t: float) -> BackdropKey:
	if keys.is_empty():
		return null
	var before := keys[0]
	for key in keys:
		if key.at > t:
			if key == keys[0]:
				return key
			return BackdropKey.mix(before, key, (t - before.at) / (key.at - before.at))
		before = key
	return before


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if keys.is_empty():
		out.append("backdrop: no keys")
	if start < 0.0 or end <= start:
		out.append("backdrop: start must not be negative and end must be after it")
	if in_seconds < 0.0 or out_seconds < 0.0 or in_seconds + out_seconds > end - start:
		out.append("backdrop: in_seconds and out_seconds must not be negative and must fit between start and end")
	if cloud_size <= 0.0:
		out.append("backdrop: cloud_size must be above 0")
	var last := 0.0
	for i in keys.size():
		if keys[i] == null:
			out.append("backdrop: key %d is empty" % i)
			continue
		out.append_array(keys[i].validate())
		if keys[i].at < last:
			out.append("backdrop: key %d is earlier than the one before it" % i)
		last = keys[i].at
	return out
