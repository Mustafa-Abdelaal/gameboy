class_name GripHands
extends SkeletonModifier3D
## Closes a hand round the grip of a traced weapon and opens it again, whatever the move's clip does with the fingers. The
## closed shape is one moment of a clip of the same body (TracedPair.grip_clip). A bone helper of kind "grip"
## (CombatantView._add_bone_helper), on the fighter's own clock.

## The start of the bone names of each hand (TracedWeapons.Hand), and what a finger bone has after it.
const SIDES: Dictionary[int, String] = {TracedWeapons.Hand.RIGHT: "Right", TracedWeapons.Hand.LEFT: "Left"}
const FINGERS: PackedStringArray = ["Thumb", "Index", "Middle", "Ring", "Little"]

## One hand: its finger bones closed, and how closed it is now.
class Fist:
	var bones: Dictionary[int, Quaternion] = {}
	var amount := 0.0
	var wanted := 0.0
	var seconds := 1.0

var _fists: Dictionary[int, Fist] = {}


## Reads the closed shape of both hands from `clip` at `second`. False when the clip has no finger bones of this skeleton.
func learn(skeleton: Skeleton3D, clip: Animation, second: float) -> bool:
	for hand in SIDES:
		var fist := Fist.new()
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
				continue
			var bone_name := clip.track_get_path(track).get_concatenated_subnames()
			var bone := skeleton.find_bone(bone_name)
			if bone >= 0 and is_finger(bone_name, hand):
				fist.bones[bone] = clip.rotation_track_interpolate(track, second)
		if not fist.bones.is_empty():
			_fists[hand] = fist
	return not _fists.is_empty()


static func is_finger(bone_name: String, hand: int) -> bool:
	var rest := bone_name.trim_prefix(SIDES[hand])
	return rest != bone_name and Array(FINGERS).any(func(finger: String) -> bool: return rest.begins_with(finger))


func close(hand: int, on: bool, seconds: float) -> void:
	if _fists.has(hand):
		_fists[hand].wanted = 1.0 if on else 0.0
		_fists[hand].seconds = seconds


## Straight to what is wanted (a restart).
func snap() -> void:
	for fist: Fist in _fists.values():
		fist.amount = fist.wanted


func amount_of(hand: int) -> float:
	return _fists[hand].amount if _fists.has(hand) else 0.0


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for fist: Fist in _fists.values():
		fist.amount = move_toward(fist.amount, fist.wanted, delta / maxf(fist.seconds, 0.001))  # tune-ok
		if fist.amount <= 0.0:
			continue
		var share := smoothstep(0.0, 1.0, fist.amount)
		for bone in fist.bones:
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(fist.bones[bone], share))
