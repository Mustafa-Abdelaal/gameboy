class_name BodyCueConfig
extends Resource
## Limits and looks of the timeline cues that act on a whole body or on the whole picture: path, speed, react
## finisher and wear (TimelineCue): content/presentation/body_cues.tres. Look and timing only, never rules.

## The words a `react` cue takes.
const REACTIONS: Array[StringName] = [&"brace", &"light", &"heavy", &"launch", &"knockdown", &"get_up"]

@export_group("Path")
## The furthest a path may put a body from its place, in metres.
@export var path_max_height: float
@export var path_max_sideways: float
## The longest path, in frames of its timeline.
@export var path_max_frames: int
## A hero on a path with a `for` line turns to the other fighter in this many frames, and back in the last ones.
@export var path_turn_frames: int
## A tumbling body (`spin` on a path) turns round a point this high up in it, in metres.
@export var spin_height: float
## The round shadow shrinks as the body rises: this high up (metres) it has its smallest size ...
@export var shadow_shrink_height: float
## ... which is this share of its normal size.
@export var shadow_smallest: float
@export_group("Body size")
## Metres from a human fighter's centre to his front. What a skin's front_depth has above this is added to the
## distance an attacker keeps from it.
@export var human_front_depth: float
## A target of size_class huge is not tossed: its path keeps only this share of its height (0 = stays on the floor),
## it does not tumble, and a launch reaction plays as a heavy hit.
@export var huge_lift_share: float
## A path that lays the body flat on its back (BodyPath.lies_down) does not tip over a target that is this many metres
## deeper in front than a human: a crawler or a toad would stand on its tail. It is treated like a huge one.
@export var lies_down_front_extra: float
@export_group("Speed")
## The slowest and the fastest world speed a speed cue may ask for (1 = normal), and its most frames.
@export var speed_min: float
@export var speed_max: float
@export var speed_max_frames: int
@export_group("React")
## Reaction -> the skin moments (SkinData.moments) tried for it, best first. Anything but the first is a
## stand-in, and the battle says so once.
@export var reaction_moments: Dictionary[StringName, PackedStringArray] = {}
## Reaction -> the skin moments tried for the loop held after its clip, best first. No loop: the clip itself is
## held, see below.
@export var reaction_loops: Dictionary[StringName, PackedStringArray] = {}
## A held clip plays normally up to this share of its length, then goes on at `hold_rate` of its speed: the
## body hangs in the pose but never stands still.
@export var hold_share: float
@export var hold_rate: float
## Seconds into a reaction's clip during which the blow's own hit clip may not replace it.
@export var react_keep_seconds: float
## Bracing just before a blow, for a body without a clip for it: it leans this far away from the blow (degrees) and
## sinks into its knees by this share of its height ...
@export var brace_lean_degrees: float
@export var brace_sink: float
## ... within these seconds, waits this long at most for the blow, and straightens up again in these, also after the blow.
@export var brace_in_seconds: float
@export var brace_hold_seconds: float
@export var brace_out_seconds: float
@export_group("Worn")
## The smudges of a `wear` cue `soot` (red = where they are, seen from the front, as high as the face) and what colour the
## skin is multiplied with there. The meshes of a hero's face and the bones of its hat are in SkinData.
@export var soot_picture: Texture2D
@export var soot_color: Color
## `crooked_hat`: how far it leans to the side and back (degrees), and where it slides (metres: to the body's left, up,
## forward).
@export var hat_tilt_degrees: float
@export var hat_back_degrees: float
@export var hat_shift: Vector3
## The fewest frames it takes to come and to go, the most it lasts, and the seconds in which it goes when the move ends early.
@export var worn_fade_min_frames: int
@export var worn_max_frames: int
@export var worn_leave_seconds: float
## The longest a `blade` cue may take to make or break the weapons, in frames of its timeline (its look: TracedWeaponLook).
@export var blade_max_frames: int
@export_group("White-gold finisher")
## The flash starts in the first colour, turns into the second during the hold, then fades (frames at 30 per second).
@export var finisher_white: Color
@export var finisher_gold: Color
@export var finisher_hold_frames: int
@export var finisher_fade_frames: int


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if path_max_height <= 0.0 or path_max_sideways <= 0.0 or path_max_frames <= 0:
		out.append("body cues: the path limits must be above 0")
	if path_turn_frames <= 0:
		out.append("body cues: path_turn_frames must be above 0")
	if shadow_shrink_height <= 0.0 or shadow_smallest <= 0.0 or shadow_smallest > 1.0:
		out.append("body cues: shadow_shrink_height must be above 0, shadow_smallest above 0 and at most 1")
	if speed_min <= 0.0 or speed_max < speed_min or speed_max_frames <= 0:
		out.append("body cues: speed_min must be above 0, speed_max not below it, speed_max_frames above 0")
	if human_front_depth <= 0.0 or huge_lift_share < 0.0 or huge_lift_share > 1.0:
		out.append("body cues: human_front_depth must be above 0, huge_lift_share between 0 and 1")
	if lies_down_front_extra <= 0.0:
		out.append("body cues: lies_down_front_extra must be above 0")
	for reaction in REACTIONS:
		if reaction_moments.get(reaction, PackedStringArray()).is_empty():
			out.append("body cues: reaction_moments has nothing for '%s'" % reaction)
	for list: Dictionary in [reaction_moments, reaction_loops]:
		for reaction: StringName in list:
			if not REACTIONS.has(reaction):
				out.append("body cues: unknown reaction '%s' (known: %s)" % [reaction, ", ".join(REACTIONS)])
			for moment in list[reaction]:
				if not SkinData.MOMENTS.has(StringName(moment)):
					out.append("body cues: reaction '%s' names an unknown moment '%s'" % [reaction, moment])
	if hold_share <= 0.0 or hold_share >= 1.0 or hold_rate <= 0.0 or hold_rate > 1.0:
		out.append("body cues: hold_share must be between 0 and 1, hold_rate above 0 (a held pose must keep drifting) and at most 1")
	if brace_lean_degrees < 0.0 or brace_sink < 0.0 or brace_sink >= 1.0 or brace_in_seconds <= 0.0 or brace_hold_seconds < 0.0 or brace_out_seconds <= 0.0:
		out.append("body cues: brace_in_seconds and brace_out_seconds must be above 0, the other brace numbers not negative, brace_sink below 1")
	if react_keep_seconds < 0.0:
		out.append("body cues: react_keep_seconds must not be negative")
	if soot_picture == null:
		out.append("body cues: a wear cue needs soot_picture")
	if worn_fade_min_frames <= 0 or worn_max_frames <= 0 or worn_leave_seconds <= 0.0:
		out.append("body cues: worn_fade_min_frames, worn_max_frames and worn_leave_seconds must be above 0")
	if blade_max_frames <= 0:
		out.append("body cues: blade_max_frames must be above 0")
	if finisher_hold_frames < 0 or finisher_fade_frames <= 0:
		out.append("body cues: finisher_hold_frames must not be negative, finisher_fade_frames must be above 0")
	return out


## What is wrong with one cue's numbers, plain sentences (its own shape is MoveTimeline.validate's job).
func cue_problems(cue: TimelineCue) -> PackedStringArray:
	var out := PackedStringArray()
	if cue.kind == &"speed":
		if cue.amount < speed_min or cue.amount > speed_max:
			out.append("cue speed at frame %d: amount %s is out of range: 1 is normal speed, allowed is %s to %s" % [cue.frame, cue.amount, speed_min, speed_max])
		if cue.frames > speed_max_frames:
			out.append("cue speed at frame %d lasts %d frames, more than the %d allowed" % [cue.frame, cue.frames, speed_max_frames])
	elif cue.kind == &"blade":
		if cue.frames > blade_max_frames:
			out.append("cue blade at frame %d lasts %d frames, more than the %d allowed" % [cue.frame, cue.frames, blade_max_frames])
	elif cue.kind == &"wear":
		var times := StageCueConfig.times_of(cue.path)
		if times.x + times.y + times.z > worn_max_frames:
			out.append("cue wear at frame %d lasts %d frames, more than the %d allowed" % [cue.frame, times.x + times.y + times.z, worn_max_frames])
		if mini(times.x, times.z) < worn_fade_min_frames:
			out.append("cue wear at frame %d: 'in' and 'out' need at least %d frames each" % [cue.frame, worn_fade_min_frames])
	elif cue.kind == &"path":
		var path := BodyPath.parse(cue.path)
		if path.last_frame() > path_max_frames:
			out.append("cue path at frame %d lasts %d frames, more than the %d allowed" % [cue.frame, path.last_frame(), path_max_frames])
		for i in path.points.size():
			var point := path.points[i]
			if point.y < -spin_height * (1.0 - cos(path.spins[i] * TAU)):
				out.append("cue path at frame %d goes below the floor at its frame %d" % [cue.frame, path.frames[i]])
			if point.y > path_max_height or Vector2(point.x, point.z).length() > path_max_sideways:
				out.append("cue path at frame %d goes too far at its frame %d: at most %s m up and %s m sideways" % [cue.frame, path.frames[i], path_max_height, path_max_sideways])
	return out
