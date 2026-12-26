class_name IdleVariation
extends Resource
## One of the things a fighter does now and then while he waits (arms crossed, shifting his fan). The skin lists them
## (SkinData.idle_variations); CombatantView plays one over the normal idle and then goes back to it. Looks only.

## The clip (`library/clip`), played once. It should start and end near the normal idle.
@export var clip: StringName
## The face on the way, rows of "seconds expression [look]" in time order: an expression or word of the skin's face,
## look one of TimelineCue.LOOKS. The face goes back to normal when the variation ends.
@export var faces: PackedStringArray = []
## Where the right-hand weapon goes meanwhile (on his back...): the bone it hangs on, its place and turn there.
## Empty bone = it stays in the hand.
@export var weapon_bone: StringName
@export var weapon_offset: Vector3 = Vector3.ZERO
@export var weapon_rotation_degrees: Vector3 = Vector3.ZERO
## Seconds into the clip the weapon leaves the hand and comes back to it, and how long each way takes.
@export var weapon_from: float = 0.0  # tune-ok
@export var weapon_until: float = 0.0  # tune-ok
@export var weapon_move_seconds: float = 0.0  # tune-ok


## [seconds, expression, look] of each face row. A row that cannot be read comes out with seconds -1.
func face_rows() -> Array:
	var out := []
	for row in faces:
		var parts := row.split(" ", false)
		var ok := (parts.size() == 2 or parts.size() == 3) and parts[0].is_valid_float()  # tune-ok
		out.append([parts[0].to_float() if ok else -1.0, StringName(parts[1]) if ok else &"", StringName(parts[2]) if ok and parts.size() > 2 else &""])  # tune-ok
	return out


func validate() -> Array[String]:
	var out: Array[String] = []
	if clip == &"":
		out.append("idle variation without a clip")
	var before := 0.0
	for row: Array in face_rows():
		if row[0] < before or (row[2] != &"" and not TimelineCue.LOOKS.has(row[2])):  # tune-ok
			out.append("idle variation %s: face rows are \"seconds expression [look]\" in time order" % clip)
			break
		before = row[0]
	if weapon_bone != &"" and (weapon_move_seconds < 0.0 or weapon_until < weapon_from + weapon_move_seconds):
		out.append("idle variation %s: the weapon comes back before it has left" % clip)
	return out
