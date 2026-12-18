class_name BodyProfile
extends Resource
## One character's body measured once in its rest pose (docs/pipeline/body-profiles.md).
## File: content/body_profiles/<character id>.tres, written by tools/anim/measure_bodies.sh (do not
## type the lengths by hand; measure again after a model or scale change). Used when a clip made for
## one body is moved to another (tools/anim/import_clip.sh --use-profile). Pipeline data, never rules.
## Every length is in metres in the model scene's own scale; heights are above the floor (the lowest
## point of the mesh the feet carry: soles and heels, not hair or capes that hang lower). No field has a real default: a missing value is 0 and the validator complains.

## How close the soles must be to the floor once floor_offset is applied (the validator's limit; metres).
const FLOOR_TOLERANCE := 0.01  # tune-ok

@export var id: StringName

## The model scene that was measured.
@export var model_scene: String

## Floor to the top of the head (the highest point the Head bone carries; hats and ears included
## when the model skins them to the head).
@export var height: float
## The Hips bone above the floor.
@export var hips_height: float
## The hip joints (upper-leg bones, mean of both sides) above the floor.
@export var hip_joint_height: float
## The ankles (foot bones) above the floor: high for heels, about the sole's height otherwise.
@export var ankle_height: float
## Thigh plus shin along the bones (hip joint to knee to ankle), mean of both sides.
@export var leg_length: float
## Upper arm plus forearm along the bones (shoulder joint to elbow to wrist), mean of both sides.
@export var arm_length: float
## Wrist to the farthest finger joint the rig has, mean of both sides.
@export var hand_length: float
## Left shoulder joint to right shoulder joint (upper-arm bones).
@export var shoulder_width: float
## Left hip joint to right hip joint.
@export var hip_width: float
## Hips bone to neck bone.
@export var torso_length: float
## Neck bone to the top of the head.
@export var head_height: float

## How far the model must be lowered (metres, model scene scale) so its soles touch the floor in the first
## frame of the idle clip: the height of the lowest sole point above y = 0 there. The battle view and the workshop
## lower the model by this (times the model's scale). The validator checks the soles then sit on the floor.
## Written by tools/anim/measure_soles.sh --write=1; never typed by hand. 0 for a model that stands on y = 0.
@export var floor_offset: float

## True for a body that hovers on purpose (the floating silver enemy): its soles are meant to be off the floor,
## so floor_offset stays 0 and the validator does not check the floor for it.
@export var floats: bool

## The body type this body falls into, worked out from content/body_profiles/body_types.tres.
## The measuring tool fills it in; the validator checks it still matches the thresholds.
@export var body_type: StringName


## Shoulder width divided by hips height (broad or narrow build). Hips height is the yardstick, not the
## full height, because hats, hair and ears change the full height without changing the build.
func shoulder_share() -> float:
	return shoulder_width / hips_height if hips_height > 0.0 else 0.0


## Arm length divided by hips height (long or short arms for the body's size).
func arm_share() -> float:
	return arm_length / hips_height if hips_height > 0.0 else 0.0


## The shoulder joint to the wrist with the arm held straight out sideways, measured from the body's middle.
func side_reach() -> float:
	return shoulder_width * 0.5 + arm_length  # tune-ok


## Checks the data; returns one sentence per problem.
func validate() -> Array[String]:
	var out: Array[String] = []
	if id == &"":
		out.append("body profile in %s: id is empty" % resource_path)
	var lengths := {
		"height": height, "hips_height": hips_height, "hip_joint_height": hip_joint_height,
		"leg_length": leg_length, "arm_length": arm_length, "hand_length": hand_length,
		"shoulder_width": shoulder_width, "hip_width": hip_width, "torso_length": torso_length,
		"head_height": head_height,
	}
	for key in lengths:
		if float(lengths[key]) <= 0.0:
			out.append("body profile %s: %s must be above 0 (got %s); measure again with tools/anim/measure_bodies.sh" % [id, key, lengths[key]])
	if ankle_height < 0.0:
		out.append("body profile %s: ankle_height cannot be negative" % id)
	if height > 0.0 and (hips_height >= height or hip_joint_height >= height):
		out.append("body profile %s: the hips are not below the top of the body" % id)
	if floats and floor_offset != 0.0:
		out.append("body profile %s: floats is on, so floor_offset must stay 0 (got %s)" % [id, floor_offset])
	if body_type == &"":
		out.append("body profile %s: body_type is empty" % id)
	return out
