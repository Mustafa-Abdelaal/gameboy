class_name SceneFxLook
extends Resource
## The look of one scene effect: its layers. A scene (e.g. assets/effects/welt/welt_basic_hit.tscn)
## holds a SceneFx node that points at one of these. Presentation only.

@export var id: StringName
## Everything is scaled by this (a quick way to make the whole effect bigger or smaller).
@export var scale: float = 1.0
## Dark layers that should not be added as light use additive = false on the layer itself.
## Named colours the layers pick from (SceneFxLayer.palette_color). Empty = every layer uses its own colour.
@export var palette: SceneFxPalette
@export var layers: Array[SceneFxLayer] = []
@export_group("Flash safety")
## A full-screen flash (photosensitivity): the effect asks FlashLimiter when it appears. Refused, or the player has
## screen flashes off: it plays at `flash_off_strength` (0 to 1) instead of full. Off = a normal effect.
@export var flash_gated: bool = false
## Seconds after it appears that it counts as one flash (the limiter's gap counts from there).
@export var flash_seconds: float = 0.3  # tune-ok
## The gap (real seconds) it keeps after the last big flash. The limiter's own minimum wins over a smaller number.
@export var flash_min_gap: float = 0.34  # tune-ok
## How bright it stays when refused. The limiter holds it to its safe range.
@export_range(0.0, 1.0) var flash_off_strength: float = 0.5  # tune-ok
## The last hit of an ultimate: may use the room the limiter keeps for it.
@export var flash_finisher: bool = false


func validate() -> Array[String]:
	var out: Array[String] = []
	if scale <= 0.0:
		out.append("scene fx %s: scale is 0 or less" % id)
	if flash_gated and flash_seconds <= 0.0:
		out.append("scene fx %s: flash_seconds must be above 0 when flash_gated" % id)
	if layers.is_empty():
		out.append("scene fx %s: no layers" % id)
	for l in layers:
		if l == null:
			out.append("scene fx %s: an empty layer" % id)
		else:
			out.append_array(l.validate())
			for n in l.palette_names():
				if palette == null or not palette.has_color(n):
					out.append("scene fx %s: layer %s uses palette colour %s which the palette does not have" % [id, l.name, n])
	if palette != null:
		out.append_array(palette.validate())
	return out


## Drops every layer's shared material and mesh (see SceneFxLayer.drop_runtime).
func drop_runtime() -> void:
	for l in layers:
		if l != null:
			l.drop_runtime()


## Seconds until the last layer is gone.
func total_time() -> float:
	var t := 0.0
	for l in layers:
		if l != null:
			t = maxf(t, l.delay + l.life)
	return t


## Seconds until nothing is left on screen: `total_time` plus particles that were born late and ribbon tails.
func full_time() -> float:
	var t := total_time()
	for l in layers:
		if l is SceneFxRampLayer:
			t = maxf(t, (l as SceneFxRampLayer).end_time())
	return t
