class_name WeaponHolds
extends Resource
## How a fighter's big weapon is steered by itself during a move (a `steer` cue, WeaponSteer): the named holds, and what
## the helper must know about the weapon and the arm: content/presentation/weapon_holds/<hero>.tres, named by the skin
## (SkinData.weapon_holds). A hero without such a file keeps the weapon as it hangs in the hand.

enum Hand { RIGHT, LEFT }

## The hold that gives the weapon back to the hand: it hangs there as the clip has it.
const FREE := &"free"

@export var holds: Dictionary[StringName, WeaponHold]
## The hand whose weapon is steered: RIGHT = the skin's weapon_scene, LEFT = its offhand_weapon_scene. A hold's place
## stays in body terms (x to the right), so a left hand's holds are the mirror image: x, yaw and roll the other way.
## "The left hand" below (WeaponHold.left_hand, palm) is then the right one.
@export var hand: Hand = Hand.RIGHT
@export_group("The weapon")
## Directions on the weapon scene: the way its face looks, and its long end.
@export var face: Vector3
@export var long_end: Vector3
## The bar the fist closes round: its middle, and the direction it runs.
@export var grip: Vector3
@export var grip_along: Vector3
@export_group("The arm")
## Where the elbow points when the right arm reaches straight at the enemy: x to the right, y up, z toward the enemy
## (the left arm mirrors it, whichever hand holds the weapon). It turns along with the arm.
@export var elbow: Vector3
## The share of its full length an arm may be stretched to. A weapon asked for further away stays this near.
@export_range(0.5, 1.0) var reach: float  # tune-ok
## The most a wrist bends, in degrees. Past it the hand slides on the grip; the weapon still looks where it should.
@export_range(0.0, 120.0) var wrist_bend_max: float  # tune-ok
## The share of the hand's own turn the forearm takes over.
@export_range(0.0, 1.0) var forearm_share: float  # tune-ok
## From the wrist to the middle of the left palm that lies on the weapon: x along the fingers, y out of the palm.
@export var palm: Vector2
@export_group("Timing")
## A broken off move gives the weapon back to the hand in this many seconds.
@export var leave_seconds: float


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if holds.is_empty():
		out.append("weapon holds: there is no hold")
	for hold_name in holds:
		if holds[hold_name] == null:
			out.append("weapon holds: %s is empty" % hold_name)
		elif holds[hold_name].in_fist and (holds[hold_name].stands or holds[hold_name].let_go or holds[hold_name].left_hand):
			out.append("weapon holds: %s turns in the fist (in_fist), so it cannot stand on the floor, let go or take the other hand" % hold_name)
		if hold_name == FREE or String(hold_name).contains(" ") or StringName(hold_name) in SteerPath.EASES:
			out.append("weapon holds: '%s' cannot be the name of a hold" % hold_name)
	if face.is_zero_approx() or long_end.is_zero_approx() or grip_along.is_zero_approx() or absf(face.normalized().dot(long_end.normalized())) > 0.01:  # tune-ok
		out.append("weapon holds: face, long_end and grip_along must be directions, and long_end square to face")
	if elbow.is_zero_approx() or Vector2(elbow.x, elbow.y).is_zero_approx():
		out.append("weapon holds: elbow must point to a side, up or down")
	if reach <= 0.0 or leave_seconds <= 0.0 or wrist_bend_max <= 0.0:
		out.append("weapon holds: reach, wrist_bend_max and leave_seconds must be above 0")
	return out


## The holds a cue asks for that are not here, one sentence each.
func missing(path: SteerPath) -> PackedStringArray:
	var out := PackedStringArray()
	for hold_name in path.holds:
		if hold_name != FREE and not holds.has(hold_name):
			out.append("there is no hold '%s' (known: %s, %s)" % [hold_name, FREE, ", ".join(holds.keys())])
	return out
