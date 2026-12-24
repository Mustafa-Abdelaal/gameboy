class_name FxWake
extends RefCounted
## The puffs of one WAKE layer: smoke, embers or dust that the pieces of a DEBRIS layer leave behind. Each puff is born
## where its piece was at that moment (or where it hit the floor) and then lives on its own. Presentation only.

const TINY := 0.001  # never a zero scale  # tune-ok

var layer: SceneFxRampLayer
var _born := PackedFloat32Array()
var _at := PackedVector3Array()
var _drift := PackedVector3Array()
var _size := PackedFloat32Array()
var _roll := PackedFloat32Array()


func _init(from: SceneFxRampLayer, count: int, debris: FxDebris, rng: RandomNumberGenerator) -> void:
	layer = from
	var leaving := mini(layer.wake_chunks, debris.pieces.size()) if layer.wake_chunks > 0 else debris.pieces.size()
	var landings := roundi(count * layer.wake_landing)
	for i in count:
		var p := debris.pieces[i % leaving]
		var t := p.lands_at
		var out := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		var drift := out * layer.spark_speed
		if i >= landings:
			t = p.starts[0] + (minf(p.rests_at, layer.wake_seconds) - p.starts[0]) * (floorf(float(i) / leaving) + rng.randf()) / ceilf(float(count) / leaving)
			drift = out * layer.spark_speed * layer.spark_speed_min_share
		_born.append(clampf(t, 0.0, layer.wake_seconds))
		_at.append(debris.spot_of(p, t))
		_drift.append(drift + Vector3.UP * layer.wake_rise * rng.randf_range(0.6, 1.0))  # tune-ok
		_size.append(layer.spark_size * rng.randf_range(layer.bit_size_min, 1.0))
		_roll.append(rng.randf_range(-PI, PI))


func size() -> int:
	return _born.size()


func buffer(t: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_born.size() * FxDebris.FLOATS)
	for i in _born.size():
		var age := t - _born[i]
		var f := age / layer.life
		var wide := TINY
		if f >= 0.0 and f < 1.0:
			wide = maxf(_size[i] * SceneFxRamp._at(layer.size_curve, f, 1.0), TINY)
		f = clampf(f, 0.0, 1.0)
		var gone := _drift[i] * layer.life * (f - f * f * 0.5)  # it slows down to a stop  # tune-ok
		FxDebris.write(out, i, Transform3D(Basis.from_scale(Vector3.ONE * wide), _at[i] + gone),
				1.0 - SceneFxRamp._at(layer.erode_curve, f, 0.0), Vector4(_roll[i], f, 0.0, 0.0))
	return out
