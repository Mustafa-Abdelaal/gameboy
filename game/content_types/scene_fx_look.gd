class_name SceneFxLook
extends Resource
## The look of one scene effect: its layers. A scene (e.g. assets/effects/welt/welt_basic_hit.tscn)
## holds a SceneFx node that points at one of these. Presentation only.

@export var id: StringName
## Everything is scaled by this (a quick way to make the whole effect bigger or smaller).
@export var scale: float = 1.0
## Dark layers that should not be added as light use additive = false on the layer itself.
@export var layers: Array[SceneFxLayer] = []


func validate() -> Array[String]:
	var out: Array[String] = []
	if scale <= 0.0:
		out.append("scene fx %s: scale is 0 or less" % id)
	if layers.is_empty():
		out.append("scene fx %s: no layers" % id)
	for l in layers:
		if l == null:
			out.append("scene fx %s: an empty layer" % id)
		else:
			out.append_array(l.validate())
	return out


## Seconds until the last layer is gone.
func total_time() -> float:
	var t := 0.0
	for l in layers:
		if l != null:
			t = maxf(t, l.delay + l.life)
	return t
