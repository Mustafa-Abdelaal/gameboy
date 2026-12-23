class_name BoneJumps
extends RefCounted
## Finds jumps: one body part leaving the smooth path of its own turn. A fast turn alone is no jump (real strikes turn
## 100 degrees in a frame). Same rule as jump_problems() in tools/anim/move_checks.py, with the limits for the
## measuring run's frame rate from content/clip_marks/motion_limits.tres. Used by motion_meter.gd and p16_meter.gd.


## rots[frame][bone] = local rotation. Returns [[degrees, bone, frame], ...], the worst jump per bone, biggest first.
static func find(rots: Array, bones: Array, first: int, last: int, limits: MotionLimits) -> Array:
	var steps := {}
	for b in bones:
		var s := PackedFloat32Array()
		for f in range(first + 1, last + 1):
			s.append(_deg(rots[f - 1][b], rots[f][b]))
		steps[b] = s
	var out: Array = []
	for b in bones:
		var s: PackedFloat32Array = steps[b]
		var best := 0.0
		var at := first
		for i in range(1, s.size()):
			var both := s[i - 1] + s[i]
			var size := 0.0
			if both > limits.jump_spike_degrees and both / maxf(_deg(rots[first + i - 1][b], rots[first + i + 1][b]), 1.0) > limits.jump_spike_ratio:
				size = both / 2.0
			if i < s.size() - 1 and s[i] > limits.jump_snap_degrees and s[i] / maxf(maxf(s[i - 1], s[i + 1]), 1.0) > limits.jump_snap_ratio:
				size = maxf(size, s[i])
			if size > best and _others(steps, b, i, limits.jump_calm_frames) < maxf(limits.jump_calm_degrees, limits.jump_calm_share * size):
				best = size
				at = first + i
		if best > 0.0:
			out.append([best, b, at])
	out.sort_custom(func(x, y): return x[0] > y[0])
	return out


## The fastest turn of any other bone around step i.
static func _others(steps: Dictionary, bone: Variant, i: int, reach: int) -> float:
	var top := 0.0
	for b in steps:
		if b != bone:
			var s: PackedFloat32Array = steps[b]
			for k in range(maxi(0, i - reach), mini(s.size(), i + reach + 1)):
				top = maxf(top, s[k])
	return top


static func _deg(a: Quaternion, b: Quaternion) -> float:
	return rad_to_deg(a.angle_to(b))
