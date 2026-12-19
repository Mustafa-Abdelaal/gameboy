class_name GravityFxLook
extends Resource
## The layers one GravityFx scene draws. Data: content/presentation/welt_ultimate_fx/.

@export var layers: Array[GravityFxLayer]


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if layers.is_empty():
		out.append("gravity fx: no layers")
	for layer in layers:
		if layer == null:
			out.append("gravity fx: an empty layer")
		else:
			out.append_array(layer.validate())
	return out
