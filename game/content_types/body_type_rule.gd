class_name BodyTypeRule
extends Resource
## One named body type and the measured ranges a body must fall in to be it
## (part of content/body_profiles/body_types.tres, docs/pipeline/body-profiles.md).
## Each range is min (included) to max (not included); a max of 0 means no upper end.
## Shares are a length divided by the body's hips height (see BodyProfile.shoulder_share()).

@export var id: StringName
## A short sentence for people: what this body looks like.
@export var description: String

## Hips height above the floor, in metres (the body's size without hats or hair).
@export var min_hips_height: float
@export var max_hips_height: float
## Shoulder width divided by hips height (narrow or broad build).
@export var min_shoulder_share: float
@export var max_shoulder_share: float
## Arm length divided by hips height (short or long arms).
@export var min_arm_share: float
@export var max_arm_share: float


## True when the profile falls inside every range of this rule.
func matches(p: BodyProfile) -> bool:
	return _in(p.hips_height, min_hips_height, max_hips_height) \
		and _in(p.shoulder_share(), min_shoulder_share, max_shoulder_share) \
		and _in(p.arm_share(), min_arm_share, max_arm_share)


static func _in(v: float, lo: float, hi: float) -> bool:
	return v >= lo and (hi <= 0.0 or v < hi)


func validate() -> Array[String]:
	var out: Array[String] = []
	if id == &"":
		out.append("body type rule: id is empty")
	_check_range(out, min_hips_height, max_hips_height, "hips_height")
	_check_range(out, min_shoulder_share, max_shoulder_share, "shoulder_share")
	_check_range(out, min_arm_share, max_arm_share, "arm_share")
	return out


func _check_range(out: Array[String], lo: float, hi: float, name: String) -> void:
	if lo < 0.0 or hi < 0.0:
		out.append("body type %s: the %s range cannot be negative" % [id, name])
	elif hi > 0.0 and hi <= lo:
		out.append("body type %s: max_%s must be above min_%s (or 0 for no upper end)" % [id, name, name])
