class_name FaceMouth
extends Resource
## How a face speaks: the shapes that open its mouth and by how much, laid over the expression of the moment.
## Part of a FaceSet (content/presentation/face_expressions.tres). When the mouth opens is MouthTimings.

## Face shape -> its strength when the mouth is fully open.
@export var open_shapes: Dictionary[StringName, float] = {}
## The expression's own mouth shapes (their names begin like this) step back while a line sounds, so the mouth
## can close between two words of a big smile ...
@export var mouth_prefix: String = "Mouth_"
## ... to this share of their strength. 1 = the whole smile stays, 0 = only the words move the mouth.
@export var keep_expression: float = 1.0  # tune-ok
## Seconds a fully open mouth takes to close when its line is cut off, and the smile to step back and return.
@export var close_seconds: float = 0.1  # tune-ok
@export var timings: MouthTimings


func validate(library: AnimationLibrary) -> Array[String]:
	var out: Array[String] = []
	if timings == null:
		out.append("mouth has no timings (tools/voice/voice.sh <hero> mouth writes them)")
	if open_shapes.is_empty():
		out.append("mouth has no open_shapes")
	var known := _shapes_of(library)
	for shape in open_shapes:
		if not known.has(shape):
			out.append("mouth shape '%s' is not on this face" % shape)
		if open_shapes[shape] <= 0.0 or open_shapes[shape] > 1.0:
			out.append("mouth shape '%s' needs a strength above 0, at most 1" % shape)
	if keep_expression < 0.0 or keep_expression > 1.0:
		out.append("mouth keep_expression must be 0 to 1")
	if close_seconds <= 0.0:
		out.append("mouth close_seconds must be above 0")
	return out


## Every face shape the expressions key. A shape they leave out is not put back after a word, so it can't be used.
static func _shapes_of(library: AnimationLibrary) -> Dictionary:
	var out := {}
	for clip in library.get_animation_list():
		var anim := library.get_animation(clip)
		for t in anim.get_track_count():
			if anim.track_get_type(t) == Animation.TYPE_BLEND_SHAPE:
				out[StringName(anim.track_get_path(t).get_concatenated_subnames())] = true
	return out
