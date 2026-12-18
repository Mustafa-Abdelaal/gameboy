class_name FitLimits
extends Resource
## The numbers of the body fit that runs while a clip is imported onto another body
## (tools/anim/import_clip.sh --fit-body, tools/anim/fit_body.gd, docs/pipeline/fit-body.md):
## feet held still on the floor while planted, a two-handed grip kept together, and hands pushed
## out of the body without twisting the arm into a T-pose. File: content/clip_marks/fit_limits.tres
## (id `fit_limits`). Import-time pipeline data, never game rules.
## No field has a real default here: a missing value is 0 and the validator complains.

## Letters a wildcard pattern needs in front of its first `*` or `?` (a rule of the check, not tuning).
const MIN_LITERAL := 4  # tune-ok

@export var id: StringName

## Feet. A foot of the SOURCE clip counts as planted while its ankle is less than this far (metres,
## on the source body) above where it sits in the source's rest pose ...
@export var plant_height_m: float
## ... and it moves slower than this along the floor (metres per second, on the source body).
@export var plant_speed_mps: float
## A planted stretch shorter than this (seconds) is ignored (a foot brushing the floor mid-swing).
@export var plant_min_seconds: float
## The lock fades in before a planted stretch and out after it over this long (seconds).
@export var foot_blend_seconds: float
## A low SOURCE foot (below plant_height_m) moving faster than this (metres per second) is dragged
## along the floor: it skates. Such frames are turned into a small step ...
@export var drag_speed_mps: float
## ... by lifting the ankle at least this high above the floor (metres on our body; 0 turns it off).
@export var drag_lift_m: float
## A foot target further than this (metres) out of the leg's reach is counted in the log as missed.
@export var foot_miss_report_m: float
## A limb whose middle joint sits less than this share of the limb's length off the line from its
## root to its end counts as straight: its bend side then comes from the previous frame (0 to 1).
@export var limb_straight_share: float

## Grip. The source's two hands closer than this (wrist to wrist, metres on the source body) hold
## one weapon together ...
@export var grip_gap_max_m: float
## ... and the clip counts as two-handed when that is true on at least this share of its frames (0 to 1).
@export var grip_min_share: float
## The grip fades in and out over this long (seconds).
@export var grip_blend_seconds: float
## The hand that holds the weapon: "Right" or "Left". The other hand is placed on the grip.
@export var grip_main_side: StringName

## Hands out of the body. The hand may be pushed at most this share of the arm's length away from
## where the clip put it.
@export var clear_max_push_arm_share: float
## The elbow may be swung round the shoulder-to-wrist line by at most this many degrees.
@export var clear_max_elbow_roll_deg: float
## The upper arm may end up at most this many degrees from where the clip put it (the old
## clearance turned arms 55 to 84 degrees, which read as a T-pose).
@export var clear_max_arm_turn_deg: float
## When the elbow roll is worked out, the elbow's distance from the shoulder-to-wrist line is never
## taken as less than this share of the arm's length (a nearly straight arm would otherwise roll by
## huge angles for a tiny push; 0 to 1).
@export var clear_min_elbow_lever_share: float
## Push steps per frame and arm.
@export var clear_steps: int
## Extra push past the body's outer layer (metres at the reference rig's size, scaled by the rig).
@export var clear_margin_m: float
## The push fades in and out over this long (seconds).
@export var clear_blend_seconds: float

## What does not count as body for the hands-in-body check (here, in the motion meters and in the
## guard below): loose cloth like a wide skirt, which a hand may brush. Per character id, a list of
## name patterns (`*` matches anything, case ignored) matched against bone names (the bone and
## everything under it), mesh node names and material names. Example: Kiana's feathered skirt is
## skinned to the hips and legs (no skirt bones), so her skirt is named by its materials.
@export var body_exempt: Dictionary[StringName, PackedStringArray] = {}
## When true, the bones of the cloth chains in content/presentation/<id>_cloth.tres (skirts, coat
## tails, capes that swing) are left out of the body too.
@export var body_exempt_cloth: bool
## Names that must never be left out of the body (the validator rejects a body_exempt pattern that
## matches one of them): the humanoid bone names, `*` and `?` allowed, case ignored. tools/validate_content.gd
## also checks each listed character's real body bones (the ones its bone map calls Hips, Spine,
## Chest, an arm or a leg ...) and the materials in body_named_materials against that character's patterns.
@export var body_named: PackedStringArray
## Per character id: material names of its model that are body (skin, clothes that fit tight) and so must
## not match any body_exempt pattern of that character. Checked by tools/validate_content.gd.
@export var body_named_materials: Dictionary[StringName, PackedStringArray] = {}
## Guard: after the fit, the old arm clearance (tools/anim/body_clearance.gd) runs on the fitted clip.
## It only changes frames where an arm is still inside the body, starting from the fitted pose, so
## the fit never leaves a hand deeper than a plain import would.
@export var guard_on: bool
## The import log warns when the guard had to turn an arm more than this (degrees): look at the
## strip, that arm may be close to a T-pose.
@export var guard_warn_turn_deg: float


## Checks the data; returns one sentence per problem.
func validate() -> Array[String]:
	var out: Array[String] = []
	for cid in body_exempt:
		for pat in body_exempt[cid]:
			var why := pattern_problem(pat, body_named)
			if why != "":
				out.append("fit limits %s: body_exempt for %s: pattern '%s' %s" % [id, cid, pat, why])
	if guard_warn_turn_deg <= 0.0:
		out.append("fit limits %s: guard_warn_turn_deg must be above 0" % id)
	if plant_height_m <= 0.0 or plant_speed_mps <= 0.0 or plant_min_seconds < 0.0:
		out.append("fit limits %s: plant_height_m and plant_speed_mps must be above 0, plant_min_seconds 0 or more" % id)
	if foot_blend_seconds < 0.0 or grip_blend_seconds < 0.0 or clear_blend_seconds < 0.0:
		out.append("fit limits %s: the blend seconds cannot be negative" % id)
	if foot_miss_report_m <= 0.0:
		out.append("fit limits %s: foot_miss_report_m must be above 0" % id)
	if limb_straight_share <= 0.0 or limb_straight_share >= 1.0 or clear_min_elbow_lever_share <= 0.0 or clear_min_elbow_lever_share >= 1.0:
		out.append("fit limits %s: limb_straight_share and clear_min_elbow_lever_share must be above 0 and below 1" % id)
	if body_named.is_empty():
		out.append("fit limits %s: body_named is empty (the exempt patterns cannot be checked)" % id)
	if drag_speed_mps < plant_speed_mps or drag_lift_m < 0.0:
		out.append("fit limits %s: drag_speed_mps must be at least plant_speed_mps and drag_lift_m 0 or more" % id)
	if grip_gap_max_m <= 0.0 or grip_min_share <= 0.0 or grip_min_share > 1.0:
		out.append("fit limits %s: grip_gap_max_m must be above 0 and grip_min_share above 0 and at most 1" % id)
	if grip_main_side not in [&"Left", &"Right"]:
		out.append("fit limits %s: grip_main_side must be Left or Right, not '%s'" % [id, grip_main_side])
	if clear_max_push_arm_share < 0.0 or clear_max_push_arm_share > 1.0:
		out.append("fit limits %s: clear_max_push_arm_share must be 0 to 1" % id)
	if clear_max_elbow_roll_deg < 0.0 or clear_max_elbow_roll_deg > 180.0 or clear_max_arm_turn_deg <= 0.0 or clear_max_arm_turn_deg > 180.0:  # half a turn, the largest angle that means anything # tune-ok
		out.append("fit limits %s: clear_max_elbow_roll_deg must be 0 to 180 and clear_max_arm_turn_deg above 0 and at most 180" % id)
	if clear_steps < 1 or clear_margin_m < 0.0:
		out.append("fit limits %s: clear_steps must be 1 or more and clear_margin_m 0 or more" % id)
	return out


## Why a body_exempt pattern is not allowed ("" when it is fine). Rules, kept simple on purpose:
## 1. not empty; 2. a pattern with `*` or `?` needs at least min_literal characters before the first one
## (so `*`, `S*` and `*Skirt` are out, `SkirtF*` is fine); 3. it may not match any name in body_named.
## tools/validate_content.gd adds the check against each character's real bone and material names.
static func pattern_problem(pat: String, named: PackedStringArray) -> String:
	if pat.strip_edges() == "":
		return "is empty"
	var wild := -1
	for i in pat.length():
		if pat[i] == "*" or pat[i] == "?":
			wild = i
			break
	if wild >= 0 and wild < MIN_LITERAL:
		return "has a wildcard after fewer than %d letters, so it could match body parts" % MIN_LITERAL
	for n in named:
		if n.matchn(pat):
			return "matches the body name %s" % n
	return ""
