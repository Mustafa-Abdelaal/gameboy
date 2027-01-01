class_name MoveTimeline
extends Resource
## The beat sheet of one kind of attack as data (spec 07 job 3): beats (named spans, for the
## strip and for lengths) and cues (what fires, relative to the moment of contact). Files live in
## content/presentation/timelines/; defaults.tres (TimelineSet) says which move gets which, and a
## skin can override one move (`SkinData.timelines`). Look and timing only, never rules.

@export var id: StringName
## Frames per second the frame numbers are counted in (the unit of the owner's beat sheets).
@export var fps: int = 30  # tune-ok
## Frame of the first hit's contact. Used as the contact time when the clip has no hit marks.
@export var contact_frame: int
## Frames between two hits when the clip has no hit marks.
@export var fallback_hit_gap_frames: int
## One clip holds the whole move: a later hit does not start it again. Without it a clip that has no hit marks
## plays again for every hit (a gun's next shot). tools/anim/wire_move.py writes it.
@export var one_clip: bool
## A party ultimate's way to play: first the opening (every MOVE cue, at its frame before the contact),
## then each damage event from start to end before the next one begins. A blow lands when the dash or the
## blow before it is over, so the clip's hit marks and `fallback_hit_gap_frames` are not used, and
## `contact_frame` is only where the sheet puts it: a hero who does not dash hits sooner, one who pulls
## back before the dash a little later.
@export var hits_in_turn: bool
## With `hits_in_turn`: the blows of one round (the first hit on every target, then the second...) land
## together, `fallback_hit_gap_frames` after the round before, instead of one after the other. The attack
## clip is not played again for a later round, and a hit's cues do not hold up the next target.
@export var hits_in_rounds: bool
## No hit of this move gets the black and white impact drawing, not on its crit, kill or last hit of an ultimate
## (a `white_gold` finisher still flashes). tools/ult/ult.py writes it when the card's main hit does not ask.
@export var no_impact_drawing: bool
## Enemy turns: the attacker's clip is warped so its hit marks land on this sheet's frames (contact_frame,
## then every fallback_hit_gap_frames), however long the clip is. See CuePlayer.fit_keys.
@export var fit_clip: bool
## fit_clip only: the seconds into the clip that are fitted to the blows, in place of the clip's own marks
## (content/clip_marks/). For a move that lets go earlier than its clip was marked. Empty = the clip's marks.
@export var fit_marks: PackedFloat32Array
## Clip speed during the "wind-up" beat (1 = normal): low = a readable near-hold.
@export var windup_rate: float
## The fastest the clip may run into a blow; what does not fit is skipped.
@export var strike_max_rate: float
## Frames the clip plays on after a blow before it jumps ahead to the next one.
@export var follow_through_frames: int
## A move on this sheet also plays the ready-made effects of its kind (WeightRecipes): energy loads, lets go, hits and
## settles. For the shared sheets; a sheet with an `fx_schedule` cue brings its own effects and can't have both.
@export var weight_recipe: bool
@export var beats: Array[TimelineBeat] = []
@export var cues: Array[TimelineCue] = []


## The beat called `beat_name`, or null.
func beat(beat_name: StringName) -> TimelineBeat:
	for b in beats:
		if b != null and b.name == beat_name:
			return b
	return null


## True when this sheet starts effects of its own (an `fx_schedule` cue).
func has_schedule() -> bool:
	return cues.any(func(c: TimelineCue) -> bool: return c != null and c.kind == &"fx_schedule")


## Length of the beat called `beat_name` in seconds, or `fallback` when there is none.
func beat_seconds(beat_name: StringName, fallback: float) -> float:
	var b := beat(beat_name)
	if b == null or fps <= 0:
		return fallback
	return float(b.end_frame - b.start_frame) / float(fps)


## The last frame of the sheet (end of the last beat).
func total_frames() -> int:
	var last := contact_frame
	for b in beats:
		if b != null:
			last = maxi(last, b.end_frame)
	return last


## `list` without its empty entries, by frame; cues of the same frame keep the order of the file.
static func in_order(list: Array[TimelineCue]) -> Array[TimelineCue]:
	var out := list.filter(func(c: TimelineCue) -> bool: return c != null)
	out.sort_custom(func(a: TimelineCue, b: TimelineCue) -> bool:
		return a.frame < b.frame if a.frame != b.frame else list.find(a) < list.find(b))
	return out


## Errors, one sentence each. Unknown cue kinds are not errors (see `warnings`).
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if weight_recipe and has_schedule():
		out.append("weight_recipe is on, but an fx_schedule cue brings this sheet's own effects: choose one")
	if fps <= 0:
		out.append("fps must be above 0")
	if fit_clip and (windup_rate < 0.0 or strike_max_rate <= 0.0 or follow_through_frames < 0 or hits_in_turn):
		out.append("fit_clip needs windup_rate >= 0, strike_max_rate above 0, follow_through_frames >= 0 and no hits_in_turn")
	if fallback_hit_gap_frames < 0:
		out.append("fallback_hit_gap_frames must not be negative")
	if hits_in_rounds and not (hits_in_turn and fallback_hit_gap_frames > 0):
		out.append("hits_in_rounds needs hits_in_turn and fallback_hit_gap_frames above 0")
	var previous_end := -1
	var contact_inside := false
	for b in beats:
		if b == null:
			out.append("a beat is empty")
			continue
		if b.end_frame < b.start_frame:
			out.append("beat %s ends before it starts" % b.name)
		if b.start_frame < previous_end:
			out.append("beat %s overlaps or comes before the beat above it" % b.name)
		previous_end = maxi(previous_end, b.end_frame)
		if contact_frame >= b.start_frame and contact_frame <= b.end_frame:
			contact_inside = true
	if beats.is_empty():
		out.append("has no beats")
	elif not contact_inside:
		out.append("contact_frame %d is not inside any beat" % contact_frame)
	var has_number := false
	for cue in cues:
		if cue == null:
			out.append("a cue is empty")
			continue
		if int(cue.scope) < 0 or int(cue.scope) >= TimelineCue.Scope.size():
			out.append("cue %s has an unknown scope" % cue.kind)
		if (cue.kind == &"hitstop" or cue.kind == &"shake") and not cue.tier.is_empty() and FeedbackLibrary.tier_from_name(cue.tier) < 0:
			out.append("cue %s has an unknown tier '%s'" % [cue.kind, cue.tier])
		if cue.distance < 0.0 or cue.amount < 0.0:
			out.append("cue %s: distance and amount must not be negative" % cue.kind)
		if cue.kind == &"number":
			has_number = true
		if TimelineCue.PAIRS.has(cue.kind) and not TimelineCue.PAIRS[cue.kind].has(cue.name):
			out.append("cue %s needs the name %s, not '%s'" % [cue.kind, " or ".join(TimelineCue.PAIRS[cue.kind]), cue.name])
		if cue.own_shake and cue.kind != &"vfx":
			out.append("cue %s: own_shake belongs to vfx cues" % cue.kind)
		if cue.place != TimelineCue.Place.TARGET and cue.kind != &"light" and (cue.kind != &"vfx" or cue.name.is_empty()):
			out.append("cue %s: a place belongs to light cues and vfx cues with a named effect" % cue.kind)
		# The battle display may also hide during any move told in close-ups; everything else belongs to an opening.
		# A clip may also start after the first or the last blow: an ultimate whose body acts between its hits.
		var between_hits := hits_in_turn and cue.kind == &"clip" and cue.scope in [TimelineCue.Scope.FIRST_HIT, TimelineCue.Scope.LAST_HIT]
		if cue.is_opening_kind() and not between_hits and not (cue.scope == TimelineCue.Scope.MOVE and (hits_in_turn or cue.kind == &"hud")):
			out.append("cue %s is part of an opening: it needs scope MOVE and a timeline with hits_in_turn" % cue.kind)
	if not has_number:
		out.append("has no number cue: the damage number and HP bars would never update")
	_validate_bodies(out)
	if hits_in_turn:
		_validate_turns(out)
	_validate_pairs(out)
	return out


## The checks of the cues that move, hide or knock over a body, and of speed and finisher. The limits of
## their numbers are in BodyCueConfig.cue_problems.
func _validate_bodies(out: PackedStringArray) -> void:
	var finishers := 0
	var drawings := 0
	var stops := 0
	var runs := 0
	for cue in cues:
		if cue == null:
			continue
		var where := "cue %s at frame %d" % [cue.kind, cue.frame]
		if cue.who != TimelineCue.Who.TARGET and not TimelineCue.BODY_KINDS.has(cue.kind):
			out.append("%s: 'who' belongs to %s cues" % [where, ", ".join(TimelineCue.BODY_KINDS)])
		if not cue.path.is_empty() and not cue.kind in [&"path", &"prop", &"camera_move", &"light", &"dim", &"set", &"wear", &"steer", &"companion", &"music"]:
			out.append("%s: a path belongs to path, prop, camera_move, light, dim, set, wear, steer, companion and music cues" % where)
		if cue.frames != 0 and not cue.kind in TimelineCue.LASTING_KINDS:
			out.append("%s: 'frames' belongs to %s cues" % [where, ", ".join(TimelineCue.LASTING_KINDS)])
		if cue.frames < 0:
			out.append("%s: 'frames' must not be negative" % where)
		if cue.muffled and cue.kind != &"sfx":
			out.append("%s: 'muffled' belongs to sfx cues" % where)
		if cue.holds_hits and not (cue.kind == &"world_stop" and cue.name == TimelineCue.TIME_STOPS):
			out.append("%s: 'holds_hits' belongs to the world_stop cue named %s" % [where, TimelineCue.TIME_STOPS])
		match cue.kind:
			&"music":
				var problems := PackedStringArray()
				TimelineCue.music_times(cue.path, problems)
				for problem in problems:
					out.append("%s: %s" % [where, problem])
				if cue.name != TimelineCue.MUSIC_OUT or cue.frames <= 0:
					out.append("%s needs the 'name' %s and 'frames' above 0: how long the music stays away" % [where, TimelineCue.MUSIC_OUT])
			&"path":
				var way := BodyPath.parse(cue.path)
				for problem in way.problems:
					out.append("%s: %s" % [where, problem])
				if way.planned_gap > 0.0 and cue.who != TimelineCue.Who.ACTOR:
					out.append("%s: a 'for' line belongs to the attacker's own path (who = ACTOR)" % where)
			&"camera_move":
				var problems := PackedStringArray()
				CameraMove.times_of(cue.path, problems)
				for problem in problems:
					out.append("%s: %s" % [where, problem])
			&"speed":
				if cue.frames <= 0:
					out.append("%s needs 'frames' above 0: how long the speed lasts" % where)
			&"hide":
				if not cues.any(func(c: TimelineCue) -> bool: return _undoes(cue, c, [&"show"])):
					out.append("%s: the body never comes back. Add a show cue at a later frame with the same 'who' and scope" % where)
			&"show":
				if not cues.any(func(c: TimelineCue) -> bool: return c != null and c.kind == &"hide" and _undoes(c, cue, [&"show"])):
					out.append("%s: nothing was hidden before it with the same 'who'" % where)
			&"react":
				if not BodyCueConfig.REACTIONS.has(cue.name):
					out.append("%s: unknown reaction '%s' (known: %s)" % [where, cue.name, ", ".join(BodyCueConfig.REACTIONS)])
				elif cue.name in [&"launch", &"knockdown"] and not cues.any(func(c: TimelineCue) -> bool: return _undoes(cue, c, [&"react"]) and c.name == &"get_up"):
					out.append("%s: after %s the target must get up. Add a react cue named get_up at a later frame with the same scope" % [where, cue.name])
			&"face":
				if cue.name.is_empty():
					out.append("%s: which expression? Give it a 'name', like half_smile" % where)
				if cue.look != &"" and not TimelineCue.LOOKS.has(cue.look):
					out.append("%s: unknown look '%s' (known: %s)" % [where, cue.look, ", ".join(TimelineCue.LOOKS)])
			&"prop":
				_validate_prop(cue, where, out)
			&"set":
				_validate_set(cue, where, out)
			&"companion":
				_validate_companion(cue, where, out)
				if cues.filter(func(c: TimelineCue) -> bool: return c != null and c.kind == &"companion").size() > 1:
					out.append("%s: a move has one companion cue. Write everything it does in the lines of one" % where)
			&"impact":
				drawings += 1
				if cue.frame != 0 or not cue.scope in [TimelineCue.Scope.FIRST_HIT, TimelineCue.Scope.LAST_HIT] or hits_in_turn or cue.frames <= 0:
					out.append("%s: the impact drawing is a normal move's first or last hit: frame 0, scope FIRST_HIT or LAST_HIT, 'frames' above 0, not in a timeline with hits_in_turn (an ultimate uses finisher)" % where)
			&"light", &"dim":
				var problems := PackedStringArray()
				StageCueConfig.times_of(cue.path, problems)
				for problem in problems:
					out.append("%s: %s" % [where, problem])
				if cue.amount <= 0.0 or (cue.kind == &"light" and cue.name.is_empty()):
					out.append("%s needs an 'amount' above 0%s" % [where, " and a 'name', the colour" if cue.kind == &"light" else ""])
			&"lights_up":
				if not cue.scope in [TimelineCue.Scope.MOVE, TimelineCue.Scope.FIRST_HIT]:
					out.append("%s: the lights come back once, scope MOVE or FIRST_HIT" % where)
				if not cues.any(func(c: TimelineCue) -> bool: return c != null and c.kind == &"takeover"):
					out.append("%s: nothing made the stage dark. It needs a takeover cue earlier" % where)
			&"gust":
				if not TimelineCue.GUSTS.has(cue.name) or cue.amount <= 0.0 or cue.frames <= 0:
					out.append("%s needs a 'name' (%s), and 'amount' and 'frames' above 0" % [where, " or ".join(TimelineCue.GUSTS)])
			&"wear":
				var problems := PackedStringArray()
				StageCueConfig.times_of(cue.path, problems)
				for problem in problems:
					out.append("%s: %s" % [where, problem])
				if not TimelineCue.WORN.has(cue.name):
					out.append("%s: unknown thing to wear '%s' (known: %s)" % [where, cue.name, ", ".join(TimelineCue.WORN)])
			&"blade":
				if not TimelineCue.BLADE_VERBS.has(cue.name):
					out.append("%s: unknown thing to do with a blade '%s' (known: %s)" % [where, cue.name, ", ".join(TimelineCue.BLADE_VERBS)])
				if cue.who != TimelineCue.Who.ACTOR:
					out.append("%s: only the attacker makes and breaks its own blades (who = ACTOR)" % where)
			&"circuits":
				if cue.who != TimelineCue.Who.ACTOR or cue.amount <= 0.0 or cue.frames <= 0:
					out.append("%s: the light under the attacker's own skin: who = ACTOR, 'amount' (1 = a full flare) and 'frames' above 0" % where)
			&"steer":
				for problem in SteerPath.parse(cue.path).problems:
					out.append("%s: %s" % [where, problem])
				if cue.who != TimelineCue.Who.ACTOR:
					out.append("%s: only the attacker steers its own weapon (who = ACTOR)" % where)
			&"look":
				if cue.frames <= 0:
					out.append("%s needs 'frames' above 0: how long the head stays turned" % where)
			&"jolt":
				if cue.amount <= 0.0 or cue.frames <= 0:
					out.append("%s needs 'amount' and 'frames' above 0: how hard and how long the arena shakes" % where)
			&"world_stop":
				var starts := cue.name == TimelineCue.TIME_STOPS
				stops += int(starts)
				runs += int(cue.name == TimelineCue.TIME_RUNS)
				if not starts and cue.name != TimelineCue.TIME_RUNS:
					out.append("%s needs the name %s or %s, not '%s'" % [where, TimelineCue.TIME_STOPS, TimelineCue.TIME_RUNS, cue.name])
				elif not hits_in_turn or cue.scope != (TimelineCue.Scope.MOVE if starts else TimelineCue.Scope.LAST_HIT):
					out.append("%s: time stops in the opening (scope MOVE) and runs on after the last hit (scope LAST_HIT), in a timeline with hits_in_turn" % where)
			&"finisher":
				finishers += 1
				if not TimelineCue.FINISHERS.has(cue.name):
					out.append("%s: unknown finisher '%s' (known: %s)" % [where, cue.name, ", ".join(TimelineCue.FINISHERS)])
				if cue.frame != 0 or cue.scope != TimelineCue.Scope.LAST_HIT or not hits_in_turn:
					out.append("%s: a finisher is the last hit of a hero's ultimate: frame 0, scope LAST_HIT, in a timeline with hits_in_turn" % where)
	if no_impact_drawing and (drawings > 0 or cues.any(func(c: TimelineCue) -> bool: return c != null and c.kind == &"finisher" and c.name == &"impact")):
		out.append("no_impact_drawing is on, but a cue asks for the drawing (impact, or finisher impact): keep one of the two")
	if stops != runs or stops > 1:
		out.append("time stops %d times and runs on %d times: a move has one world_stop cue named start and one named end, or none" % [stops, runs])
	if drawings > 1:
		out.append("has %d impact cues: a move shows one drawing" % drawings)
	if finishers > 1:
		out.append("has %d finisher cues: only one can play" % finishers)


## The limits of a prop's numbers are in PropCueConfig.cue_problems.
static func _validate_prop(cue: TimelineCue, where: String, out: PackedStringArray) -> void:
	if cue.name.is_empty():
		out.append("%s: which thing? Give it a 'name', like spark" % where)
	var path := PropPath.parse(cue.path)
	for problem in path.problems:
		out.append("%s: %s" % [where, problem])
	if path.problems.is_empty() and absf(path.frames[0] - cue.frame) >= 1.0:
		out.append("%s: its first line starts at frame %s. Both count from the hit, so the cue's 'frame' must be that number too (without the half)" % [where, path.frames[0]])


## The clips are checked against the model by tools/validate_content.gd.
static func _validate_companion(cue: TimelineCue, where: String, out: PackedStringArray) -> void:
	if cue.scope != TimelineCue.Scope.MOVE:
		out.append("%s: the companion goes once in a move: scope must be MOVE" % where)
	var path := CompanionPath.parse(cue.path)
	for problem in path.problems:
		out.append("%s: %s" % [where, problem])
	if path.problems.is_empty() and absf(path.frames[0] - cue.frame) >= 1.0:
		out.append("%s: its first line starts at frame %s. Both count from the hit, so the cue's 'frame' must be that number too (without the half)" % [where, path.frames[0]])


static func _validate_set(cue: TimelineCue, where: String, out: PackedStringArray) -> void:
	if cue.name.is_empty():
		out.append("%s: which scenery? Give it a 'name', like storybook" % where)
	if cue.scope == TimelineCue.Scope.EACH_HIT:
		out.append("%s would start again at every hit: scope must be MOVE, FIRST_HIT or LAST_HIT" % where)
	var path := SetPath.parse(cue.path)
	for problem in path.problems:
		out.append("%s: %s" % [where, problem])
	if path.problems.is_empty() and absf(path.frames[0] - cue.frame) >= 1.0:
		out.append("%s: its first line starts at frame %s. Both count from the hit, so the cue's 'frame' must be that number too" % [where, path.frames[0]])


## True when `later`, of one of `kinds`, comes after `first` for the same body. A MOVE or FIRST_HIT cue counts
## from the first contact, which no other scope can come before.
static func _undoes(first: TimelineCue, later: TimelineCue, kinds: Array) -> bool:
	return later != null and kinds.has(later.kind) and later.who == first.who and later.frame > first.frame \
			and (later.scope == first.scope or first.scope in [TimelineCue.Scope.MOVE, TimelineCue.Scope.FIRST_HIT])


## The finisher this timeline chose for the last hit of an ultimate (TimelineCue.FINISHERS), empty = none.
func finisher() -> StringName:
	for cue in cues:
		if cue != null and cue.kind == &"finisher":
			return cue.name
	return &""


## The checks of a timeline with `hits_in_turn`: nothing may fall outside the opening or before a blow.
func _validate_turns(out: PackedStringArray) -> void:
	var opening := in_order(cues).filter(func(c: TimelineCue) -> bool: return c.scope == TimelineCue.Scope.MOVE)
	for cue in cues:
		if cue == null:
			continue
		if cue.scope == TimelineCue.Scope.MOVE and (cue.frame > 0 or contact_frame + cue.frame < 0):
			out.append("cue %s at frame %d is outside the opening (%d to 0)" % [cue.kind, cue.frame, -contact_frame])
		elif cue.scope != TimelineCue.Scope.MOVE and cue.frame < 0:
			out.append("cue %s at frame %d: with hits_in_turn a hit's cue cannot come before its blow" % [cue.kind, cue.frame])
		if cue.kind == &"travel" and (opening.is_empty() or opening.back() != cue):
			out.append("the travel cue must be the last one of the opening: the blow waits for it")


## What a cue of the move switches on, a later one must switch off again.
func _validate_pairs(out: PackedStringArray) -> void:
	var opening := in_order(cues).filter(func(c: TimelineCue) -> bool: return c.scope == TimelineCue.Scope.MOVE)
	for kind: StringName in TimelineCue.PAIRS:
		var on := false
		for cue: TimelineCue in opening:
			if cue.kind != kind:
				continue
			if (cue.name == TimelineCue.PAIRS[kind][0]) == on:
				out.append("cue %s %s at frame %d changes nothing: it already is" % [kind, cue.name, cue.frame])
			on = cue.name == TimelineCue.PAIRS[kind][0]
		if on:
			out.append("cue %s %s is never followed by %s" % [kind, TimelineCue.PAIRS[kind][0], TimelineCue.PAIRS[kind][1]])


## Guideline breaks that are not errors: cue kinds this build does not know.
func warnings() -> PackedStringArray:
	var out := PackedStringArray()
	for cue in cues:
		if cue != null and not cue.is_known_kind():
			out.append("cue kind '%s' is unknown and will be skipped" % cue.kind)
	return out
