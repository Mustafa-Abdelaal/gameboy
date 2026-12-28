class_name AuraEmitter
extends Resource
## One stream of fire puffs of an AuraLook: on a bone, or along the line between two bones.
## Sizes and distances are metres in the world. Presentation only.

@export var bone: StringName
## With a second bone the puffs rise from the whole line between the two.
@export var bone_to: StringName
## Without a second bone: a point in the bone's own space (the tip of a blade, say); the puffs rise from the
## whole line between the bone and it. Zero = from the bone only.
@export var bone_end: Vector3
@export var offset: Vector3
@export var amount: int = 12  # tune-ok
@export var life: float = 0.6  # tune-ok
## How far round the bone (or the line) a puff may start.
@export var radius: float = 0.1  # tune-ok
## Upward speed in metres per second.
@export var rise: float = 0.4  # tune-ok
@export var size_min: float = 0.08  # tune-ok
@export var size_max: float = 0.18  # tune-ok
## Colour of a puff over its life: young, middle, and gone (alpha counts).
@export var color_young: Color = Color.WHITE
@export var color_mid: Color = Color.WHITE
@export var color_old: Color = Color(1, 1, 1, 0)
## The puffs move with the bone (or the blade), so a fast swing takes its fire along. Off = they stay where they were born.
@export var follow: bool = false


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if bone.is_empty():
		out.append("aura emitter: names no bone")
	if amount <= 0 or life <= 0.0 or size_min <= 0.0 or size_max < size_min or radius < 0.0:
		out.append("aura emitter on %s: amount, life and sizes must be above 0, size_max not under size_min" % bone)
	return out
