class_name MomentFx
extends Resource
## An effect scene a skin shows at one battle moment (SkinData.appear_fx and defeat_fx), standing at
## the unit's feet. Presentation only.

@export var scene: PackedScene
## Seconds the scene stays before it is removed, and seconds after the moment before it starts.
@export var seconds: float
@export var delay: float
## The sound played with it (a key of content/audio/audio.tres), empty = none.
@export var sound: StringName


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if scene == null:
		out.append("moment fx: no scene")
	if seconds <= 0.0 or delay < 0.0:
		out.append("moment fx: seconds must be above 0 and delay not negative")
	return out
