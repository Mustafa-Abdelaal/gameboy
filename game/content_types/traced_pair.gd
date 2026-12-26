class_name TracedPair
extends Resource
## The two weapons a fighter can call into its hands with a `blade` cue, and how each sits in its hand bone. They are not
## there before the first cue and go again when the move ends (TracedWeapons). Several skins share the same weapon scenes
## (assets/weapons/); only the fit in the hand is their own: content/presentation/traced/<hero>_<name>.tres.

@export var look: TracedWeaponLook
@export_group("Right hand")
## A scene with a Marker3D named Muzzle at the tip, its grip at the origin.
@export var right_weapon: PackedScene
@export var right_offset: Vector3
@export var right_rotation_degrees: Vector3
@export_group("Left hand")
@export var left_weapon: PackedScene
@export var left_offset: Vector3
@export var left_rotation_degrees: Vector3
@export_group("Fingers")
## The clip of this body, and the second in it, whose fingers are closed as round a grip: a hand with a traced weapon takes
## that shape. Empty = the fingers stay as the move's own clip has them.
@export var grip_clip: StringName
@export var grip_clip_second: float


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if look == null:
		out.append("traced pair: it needs a look")
	else:
		out.append_array(look.validate())
	if right_weapon == null and left_weapon == null:
		out.append("traced pair: neither hand has a weapon")
	if grip_clip_second < 0.0:
		out.append("traced pair: grip_clip_second must not be negative")
	return out
