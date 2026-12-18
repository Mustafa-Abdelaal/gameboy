class_name HsrGuessLimits
extends Resource
## The numbers the one-command Star Rail import (tools/pipeline.sh hsr, docs/pipeline/hsr-one-command-design.md)
## uses when it GUESSES: which cloth chains to spring, which clips get an in-place dash, a start trim or a
## camera-cut trim. Read by tools/pipeline/cloth_propose.py, tools/pipeline/propose_clip_options.py and
## tools/anim/hip_scan.gd. File: content/clip_marks/hsr_guess_limits.tres (id `hsr_guess_limits`).
## Import-time pipeline data, never game rules. A value written by hand in a hero's manifest beats every guess.
## No field has a real default here: a missing value is 0 and the validator complains.

@export var id: StringName

@export_group("Hip scan")
## hip_scan.gd lists the hips position this often (seconds) ...
@export var hip_sample_seconds: float
## ... and the hips yaw this many times per second.
@export var yaw_fps: int

@export_group("In place (a dash that leaves the spot, or a lunge)")
## The hips get this far (metres along the floor) from the straight line between where the clip starts and where it ends.
@export var in_place_out_m: float

@export_group("Root motion")
## Clip names (without Ani_) that start with one of these keep their hips travel (death clips fall and slide).
@export var root_motion_prefixes: PackedStringArray = PackedStringArray()

@export_group("Start trim")
## A hips yaw jump bigger than this (degrees in one sample) ...
@export var start_jump_deg: float
## ... within this many seconds of the start counts as a snap at the start ...
@export var start_window_seconds: float
## ... and the clip is trimmed to start this many seconds in.
@export var start_trim_seconds: float

@export_group("Camera cut")
## A baked camera cut is a single-sample hips yaw jump over this many degrees (it is not a spin) ...
@export var cut_jump_deg: float
## ... whose neighbours on each side turn by less than this (degrees), so the clip is not spinning.
@export var cut_calm_deg: float
## A cut within this many seconds of the clip's start or end is ignored (a start snap, not a cut).
@export var cut_edge_seconds: float
## After the cut the kept part starts / before it ends this many seconds away from it (the cut frame itself is junk).
@export var cut_margin_seconds: float
## The kept side of a cut must be at least this long (seconds), else the clip is left whole and the report says so.
@export var cut_min_part_seconds: float
## A blow found by tools/anim/detect_hits.gd counts when its score is at least this (0 to 1). Blows on both sides of a cut: the owner is asked.
@export var cut_blow_score: float
## A clip longer than this (seconds) that a battle move plays is cut down to its action: the strongest blow found by
## detect_hits.gd, the blows within blow_cluster_seconds of it, blow_lead_seconds before the first and blow_tail_seconds after the last.
@export var long_clip_seconds: float
@export var blow_cluster_seconds: float
@export var blow_lead_seconds: float
@export var blow_tail_seconds: float

@export_group("Cloth chains")
## The height (metres) the collider sizes below are written for. A hero's colliders are scaled by his height over this.
@export var cloth_reference_height_m: float
## A chain needs at least this many bones.
@export var cloth_min_chain_bones: int
## Shared settings of every proposed cloth.json (cloth_setup.py reads them).
@export var cloth_end_bone_length: float
## One entry per bone family, first match wins: name, pattern (a regular expression searched in the chain's first bone
## name, case ignored), stiffness, drag, gravity, radius (metres, scaled by height). Archer's and Saber's numbers.
@export var cloth_families: Array[Dictionary] = []
## Body colliders the cloth bounces off: bone (humanoid name), radius, height, offset (metres at the reference height).
@export var cloth_colliders: Array[Dictionary] = []

@export_group("Moments")
## The standard clip per battle moment (names without Ani_), used when the manifest says nothing else.
## Keys are the SkinData moment names plus: idle, basic, light, heavy, ultimate, assist, signature, support, hit, defeat.
@export var standard_moments: Dictionary[StringName, StringName] = {}
## Moments the game exports no clip for, so the standard clip is a borrow and is listed in the manifest's
## borrowed_moments (Star Rail has no entrance or victory clip).
@export var borrowed_moment_keys: PackedStringArray = PackedStringArray()


## Checks the data; returns one sentence per problem.
func validate() -> Array[String]:
	var out: Array[String] = []
	var who := "hsr guess limits %s: " % id
	if hip_sample_seconds <= 0.0 or yaw_fps <= 0:
		out.append(who + "hip_sample_seconds and yaw_fps must be above 0")
	if in_place_out_m <= 0.0:
		out.append(who + "in_place_out_m must be above 0")
	if start_jump_deg <= 0.0 or start_window_seconds <= 0.0 or start_trim_seconds <= 0.0:
		out.append(who + "start_jump_deg, start_window_seconds and start_trim_seconds must be above 0")
	if cut_jump_deg <= 0.0 or cut_calm_deg <= 0.0 or cut_calm_deg >= cut_jump_deg:
		out.append(who + "cut_calm_deg must be above 0 and below cut_jump_deg")
	if cut_blow_score <= 0.0 or cut_blow_score > 1.0:
		out.append(who + "cut_blow_score must be above 0 and at most 1")
	for pair in [["long_clip_seconds", long_clip_seconds], ["blow_cluster_seconds", blow_cluster_seconds], ["blow_lead_seconds", blow_lead_seconds], ["blow_tail_seconds", blow_tail_seconds]]:
		if pair[1] <= 0.0:
			out.append(who + "%s must be above 0" % pair[0])
	if cut_edge_seconds < 0.0 or cut_margin_seconds < 0.0 or cut_min_part_seconds <= 0.0:
		out.append(who + "cut_edge_seconds and cut_margin_seconds cannot be negative, cut_min_part_seconds must be above 0")
	if cloth_reference_height_m <= 0.0 or cloth_min_chain_bones < 2 or cloth_end_bone_length < 0.0:  # tune-ok
		out.append(who + "cloth_reference_height_m must be above 0, cloth_min_chain_bones at least 2")
	var seen := {}
	for fam in cloth_families:
		var nm := String(fam.get("name", ""))
		if nm == "" or seen.has(nm):
			out.append(who + "cloth family name '%s' is empty or listed twice" % nm)
		seen[nm] = true
		var rx := RegEx.create_from_string(String(fam.get("pattern", "")))
		if rx == null or not rx.is_valid():
			out.append(who + "cloth family %s: pattern is not a valid regular expression" % nm)
		for k in ["stiffness", "drag", "gravity", "radius"]:
			if float(fam.get(k, 0.0)) <= 0.0:
				out.append(who + "cloth family %s: %s must be above 0" % [nm, k])
	if cloth_families.is_empty():
		out.append(who + "cloth_families is empty")
	for c in cloth_colliders:
		var off = c.get("offset")
		if String(c.get("bone", "")) == "" or float(c.get("radius", 0.0)) <= 0.0 or float(c.get("height", 0.0)) <= 0.0 or not (off is Vector3):
			out.append(who + "a cloth collider needs bone, radius above 0, height above 0 and an offset Vector3 (%s)" % c.get("bone", "?"))
	if standard_moments.is_empty():
		out.append(who + "standard_moments is empty")
	for key in [&"idle", &"basic", &"light", &"heavy", &"ultimate", &"assist", &"signature", &"support", &"hit", &"defeat"]:
		if not standard_moments.has(key):
			out.append(who + "standard_moments has no '%s'" % key)
	for key in standard_moments:
		if String(standard_moments[key]) == "":
			out.append(who + "standard_moments '%s' is empty" % key)
	for key in borrowed_moment_keys:
		if not standard_moments.has(StringName(key)):
			out.append(who + "borrowed_moment_keys '%s' is not in standard_moments" % key)
	if root_motion_prefixes.is_empty():
		out.append(who + "root_motion_prefixes is empty")
	return out
