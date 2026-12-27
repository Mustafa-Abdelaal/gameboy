class_name MomentFx
extends Resource
## An effect scene a skin shows at one battle moment (SkinData.appear_fx, defeat_fx and victory_fx), standing at
## the unit's feet, or at `part` of its body. Presentation only.

@export var scene: PackedScene
## Seconds the scene stays before it is removed, and seconds after the moment before it starts.
@export var seconds: float
@export var delay: float
## The sound played with it (a key of content/audio/audio.tres), empty = none.
@export var sound: StringName
## Where it stands: a body part (CameraKey.FOLLOW_PARTS, such as "L_hand") as it is when the effect starts.
## Empty = at the feet.
@export var part: StringName
## Size of a SceneFx effect, 1 = as its look says.
@export var size := 1.0


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if scene == null:
		out.append("moment fx: no scene")
	if seconds <= 0.0 or delay < 0.0:
		out.append("moment fx: seconds must be above 0 and delay not negative")
	if size <= 0.0 or (part != &"" and not CameraKey.FOLLOW_PARTS.has(part)):
		out.append("moment fx: size must be above 0, part empty or a body part")
	return out
