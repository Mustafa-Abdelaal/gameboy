class_name PropCueConfig
extends Resource
## How the thing of a `prop` cue (a spark, an orb, a bomb: TimelineCue, PropPath) is held, flies, turns and
## vanishes, and the limits of its numbers: content/presentation/prop_cues.tres. Look and timing only, never rules.
##
## A thing is a scene in SCENES, 1 m wide around its own middle, its front to +Z (it faces the target). When it
## has an AnimationPlayer with a clip named like a verb (`open`, `burst`), that clip plays, stretched over the line. A scene
## whose root is a CreatureProp is a creature with a skeleton: its lines name its clips.

const SCENES := "res://content/presentation/props"

@export_group("Hands")
## The bone of each hand, and the first bone of its middle finger: the first of the list the body has.
@export var right_hand_bones: Array[StringName] = []
@export var right_finger_bones: Array[StringName] = []
@export var left_hand_bones: Array[StringName] = []
@export var left_finger_bones: Array[StringName] = []
## The bone of the hips, for a camera that follows them (CameraKey.follow).
@export var hip_bones: Array[StringName] = []
## How far from the hand bone, along the fingers, a held thing's middle is: metres, plus this share of its size.
@export var hand_reach: float
@export var hand_size_share: float
## between_hands: this share of its size further toward the target, so a big thing does not hide the face.
@export var between_push: float
@export_group("Places")
## above_target: metres over the top of the target's head.
@export var above_height: float
## above_enemies: metres over the floor in the middle of all the enemies of the move.
@export var above_enemies_height: float
## around_target: this share of the target's height.
@export var around_share: float
## floor: metres above the ground.
@export var floor_height: float
## behind_hero: metres behind the attacker's back, and up.
@export var behind_distance: float
@export var behind_height: float
## beside_hero: metres between the attacker's middle and the thing's near side, and between the floor and its underside.
@export var beside_gap: float
@export var beside_height: float
## front_of_target: metres before the target's middle.
@export var front_distance: float
## above_hero: metres over the attacker's head.
@export var above_hero_height: float
@export_group("Moves")
## Way of a flight -> how far it rises above the straight line, in metres.
@export var arc_heights: Dictionary[StringName, float] = {}
## Way of a flight -> how it speeds up: 1 = steady (also when it is not listed), above 1 = slowly at first.
@export var flight_curves: Dictionary[StringName, float] = {}
## Verb -> turns a second. A verb that is not listed does not turn.
@export var spin_turns: Dictionary[StringName, float] = {}
## rattle: how far it shakes at the start and at the end of the line (metres), and how many shakes a second.
@export var rattle_from: float
@export var rattle_to: float
@export var rattle_rate: float
## How a size changes over its line: 1 = steady, below 1 = quickly first.
@export var size_curve: float
## The verbs during which it also turns see-through.
@export var fading_verbs: Array[StringName] = []
## Verb -> how many frames it lasts when it is the last line and has no end of its own ("8>30 fade ...").
@export var last_frames: Dictionary[StringName, int] = {}
## An ultimate's dash may arrive later than planned: the thing waits this many frames for the blow, then goes on
## without it (a heal has no blow).
@export var late_frames: int
@export_group("Creatures")
## Seconds in which a creature goes over from one clip to the next.
@export var clip_blend: float
@export_group("With an effect")
## A ready-made projectile whose flight overlaps the thing's flight rides on the thing: this many metres behind it.
@export var fx_behind: float
## What gathered around a thing in the hands shrinks away within these seconds once the thing leaves them.
@export var fx_leave_seconds: float
## The layers of such an effect that draw a body of its own: left out, because the thing is the body.
@export var fx_body_layers: Array[StringName] = []
@export_group("Limits")
@export var max_size: float
@export var max_frames: int


## The scene of thing `prop` in the hands of `owner` (a character's or enemy's id): its own, else the shared one,
## empty when there is neither.
static func scene_path(prop: StringName, owner: StringName, dir := SCENES) -> String:
	for path: String in ["%s/%s_%s.tscn" % [dir, owner, prop], "%s/%s.tscn" % [dir, prop]]:
		if ResourceLoader.exists(path):
			return path
	return ""


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for bones in [right_hand_bones, right_finger_bones, left_hand_bones, left_finger_bones, hip_bones]:
		if bones.is_empty():
			out.append("prop cues: each hand needs its hand bones and finger bones, and hip_bones a name")
	if hand_reach < 0.0 or hand_size_share < 0.0 or between_push < 0.0 or above_height < 0.0 or floor_height < 0.0 or behind_distance < 0.0 or behind_height < 0.0 or beside_gap < 0.0 or beside_height < 0.0 or above_enemies_height < 0.0:
		out.append("prop cues: the distances from hands, floor and bodies must not be negative")
	if front_distance <= 0.0 or above_hero_height < 0.0 or clip_blend < 0.0:
		out.append("prop cues: front_distance must be above 0, above_hero_height and clip_blend must not be negative")
	if around_share <= 0.0 or around_share > 1.0:
		out.append("prop cues: around_share must be above 0 and at most 1")
	for way in PropPath.WAYS:
		if arc_heights.get(way, -1.0) < 0.0:
			out.append("prop cues: arc_heights needs a height of 0 or more for '%s'" % way)
	for way in flight_curves:
		if not way in PropPath.WAYS or flight_curves[way] <= 0.0:
			out.append("prop cues: flight_curves needs a known way and a number above 0, not '%s'" % way)
	for verb in PropPath.VERBS:
		if last_frames.get(verb, 0) <= 0:
			out.append("prop cues: last_frames needs a number above 0 for '%s'" % verb)
	for verb: StringName in spin_turns.keys() + last_frames.keys() + fading_verbs:
		if not verb in PropPath.VERBS:
			out.append("prop cues: unknown verb '%s' (known: %s)" % [verb, ", ".join(PropPath.VERBS)])
	if rattle_from < 0.0 or rattle_to < 0.0 or rattle_rate <= 0.0 or size_curve <= 0.0:
		out.append("prop cues: the rattle must not be negative, rattle_rate and size_curve must be above 0")
	if late_frames < 0 or max_size <= 0.0 or max_frames <= 0:
		out.append("prop cues: late_frames must not be negative, max_size and max_frames must be above 0")
	if fx_leave_seconds < 0.0:
		out.append("prop cues: fx_leave_seconds must not be negative")
	if fx_behind < 0.0:
		out.append("prop cues: fx_behind must not be negative")
	return out


## The clips the lines of `cue` ask for that the scene `file` lacks, one sentence each.
static func clip_problems(cue: TimelineCue, file: String) -> PackedStringArray:
	var out := PackedStringArray()
	var asked := PropPath.parse(cue.path).clips.filter(func(c: ClipWords) -> bool: return c != null)
	if asked.is_empty():
		return out
	var scene := (load(file) as PackedScene).instantiate()
	var player := scene.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var known: Array = Array(player.get_animation_list()) if player != null else []
	var look := scene.get("look") as CompanionLook  # a CreatureProp, whose model is not built before it stands on the stage
	if look != null:
		known = look.clip_names()
	scene.free()
	for clip: ClipWords in asked:
		if ClipWords.full_name(clip.name, known).is_empty():
			out.append("the prop '%s' has no clip '%s'. It has: %s" % [cue.name, clip.name, ", ".join(known)])
	return out


## What is wrong with one cue's numbers, plain sentences (its shape is MoveTimeline.validate's job).
func cue_problems(cue: TimelineCue) -> PackedStringArray:
	var out := PackedStringArray()
	if cue.kind != &"prop":
		return out
	var path := PropPath.parse(cue.path)
	if not path.problems.is_empty():
		return out
	var where := "cue prop %s at frame %d" % [cue.name, cue.frame]
	for i in path.frames.size():
		if maxf(path.sizes_from[i], path.sizes_to[i]) > max_size:
			out.append("%s is too big in its line at frame %s: at most %s m" % [where, path.frames[i], max_size])
	var length := path.end_of(path.frames.size() - 1, last_frames) - path.frames[0]
	if length > max_frames:
		out.append("%s lasts %s frames, more than the %d allowed" % [where, length, max_frames])
	return out
