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
## Other clip names a moment may take when the standard one is missing, in order of preference.
@export var moment_fallbacks: Dictionary[StringName, PackedStringArray] = {}
@export var borrowed_moment_keys: PackedStringArray = PackedStringArray()


@export_group("Weapon (step 9)")
## The mesh name that means "his one weapon" in the Others file; a file with just this one mesh needs no question.
@export var weapon_mesh_name: String
## The hand bone the weapon sits on, and the first finger joints (index first, little finger last) that tell where the fist is.
@export var weapon_hand_bone: StringName
@export var weapon_finger_bones: PackedStringArray = PackedStringArray()
## The pose the fist is measured in: this clip (name without the library) at this second.
@export var weapon_pose_clip: String
@export var weapon_pose_seconds: float
## A weapon whose origin is at one end (cane hook, hilt) is held this far (metres) along its length from that end.
@export var weapon_grip_from_end_m: float
## The weapon's origin counts as "at one end" when it is within this fraction of the weapon's length from that end.
@export var weapon_end_fraction: float
## Columns of the review sheets of the weapon.
@export var weapon_sheet_frames: int

@export_group("Toon (step 10)")
## From this height (metres) a hero uses the default adult face shadow map; shorter heroes need hsr.face_map in the manifest.
@export var toon_adult_face_map_min_height_m: float
## The default face map picture (repo path) and the other body types: answer name -> picture file name in the export's face_maps folder.
@export var toon_default_face_map: String
@export var toon_face_maps: Dictionary[StringName, String] = {}

@export_group("Hit marks (step 12)")
## A blow found by detect_hits.gd with a score under this (0 to 1) is listed as a guess in the report.
@export var marks_guess_score: float
## The ultimate's strike should land between these seconds into the trimmed clip (hero ultimates play a fixed timeline); else the owner is asked.
@export var marks_ultimate_min_seconds: float
@export var marks_ultimate_max_seconds: float
## Two found blows closer than this (seconds) count as one mark.
@export var marks_merge_seconds: float
## Marks are written to the clip as this many hundredths of precision (see detect_hits.gd); compare_hero.py treats marks this close (seconds) as the same.
@export var marks_compare_seconds: float
## When the detector finds fewer blows than the template hero's move has, it looks again with this lower score threshold
## (a fast dash can hide a weak second blow); those weak blows are listed as guesses.
@export var marks_retry_min_score: float

@export_group("Check (step 15)")
## Sheets drawn for the report (clip names without Ani_), their columns and views.
@export var check_sheet_clips: PackedStringArray = PackedStringArray()
@export var check_sheet_frames: int
@export var check_sheet_views: String
## Moves whose motion is measured by motion_meter.sh.
@export var check_motion_moves: PackedStringArray = PackedStringArray()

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
	if weapon_mesh_name == "" or String(weapon_hand_bone) == "" or weapon_finger_bones.size() < 2 or weapon_pose_clip == "": # tune-ok
		out.append(who + "weapon_mesh_name, weapon_hand_bone, weapon_pose_clip and at least two weapon_finger_bones are needed")
	if weapon_pose_seconds < 0.0 or weapon_grip_from_end_m < 0.0 or weapon_end_fraction <= 0.0 or weapon_end_fraction >= 0.5 or weapon_sheet_frames <= 0: # tune-ok
		out.append(who + "weapon_pose_seconds and weapon_grip_from_end_m cannot be negative, weapon_end_fraction must be in (0, 0.5), weapon_sheet_frames must be above 0")
	if toon_adult_face_map_min_height_m <= 0.0 or toon_default_face_map == "" or toon_face_maps.is_empty():
		out.append(who + "toon_adult_face_map_min_height_m must be above 0, toon_default_face_map and toon_face_maps are needed")
	if marks_guess_score <= 0.0 or marks_guess_score > 1.0 or marks_merge_seconds <= 0.0 or marks_compare_seconds <= 0.0:
		out.append(who + "marks_guess_score must be in (0, 1], marks_merge_seconds and marks_compare_seconds above 0")
	if marks_retry_min_score <= 0.0 or marks_retry_min_score >= marks_guess_score:
		out.append(who + "marks_retry_min_score must be above 0 and below marks_guess_score")
	if marks_ultimate_min_seconds <= 0.0 or marks_ultimate_max_seconds <= marks_ultimate_min_seconds:
		out.append(who + "marks_ultimate_max_seconds must be above marks_ultimate_min_seconds, which must be above 0")
	if check_sheet_clips.is_empty() or check_sheet_frames <= 0 or check_sheet_views == "" or check_motion_moves.is_empty():
		out.append(who + "check_sheet_clips, check_sheet_frames, check_sheet_views and check_motion_moves are needed")
	return out
