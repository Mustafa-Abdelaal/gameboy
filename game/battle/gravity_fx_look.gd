class_name GravityFxLook
extends Resource
## The layers one GravityFx scene draws. Data: content/presentation/welt_ultimate_fx/.

@export var layers: Array[GravityFxLayer]
## Above 0: the `flash` layers also ask FlashLimiter (the one gate for big flashes) and need this many seconds since the
## last flash ended; too soon = they play softened. Layers that overlap in time are one flash. 0 = they don't ask.
@export var flash_min_gap: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if flash_min_gap < 0.0:
		out.append("gravity fx: flash_min_gap must not be negative")
	if layers.is_empty():
		out.append("gravity fx: no layers")
	for layer in layers:
		if layer == null:
			out.append("gravity fx: an empty layer")
		else:
			out.append_array(layer.validate())
	return out
