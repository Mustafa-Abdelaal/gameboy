class_name WeightRecipe
extends Resource
## The effects of a move that has no effect schedule of its own (WeightRecipes): energy is loaded, let go, hits and
## settles. Every entry is a ready-made effect (FxPreset). Its palette word is not used: the hero's colours go in.
## Presentation only.

## Once, at the attacker: what loads before the first blow and lets go on it. `at` is `contact` or `contact-N`.
@export var windup: Array[FxScheduleEntry] = []
## At every blow, on whoever it hits. `at` is `contact` or `contact+N`.
@export var each_hit: Array[FxScheduleEntry] = []
## At the last blow each enemy takes: what is left behind. Same moments as `each_hit`.
@export var settle: Array[FxScheduleEntry] = []
## Glows on the stage (`light` cues; 'frame' and the lines count in FxPicks.fps, the 'name' is not used). Scope MOVE comes
## before the first blow, EACH_HIT, FIRST_HIT and LAST_HIT with a blow.
@export var lights: Array[TimelineCue] = []


## A copy in the colours `palette`. Wind-up effects that would have to run faster than `least_pace` of their time to fit
## into `windup_seconds` are left out. This recipe itself is never changed.
func made_for(palette: StringName, windup_seconds: float, least_pace: float, picks: FxPicks) -> WeightRecipe:
	var out := WeightRecipe.new()
	for e in windup:
		if windup_seconds >= lead_seconds(e, picks) * least_pace:
			out.windup.append(_painted(e, palette))
	for e in each_hit:
		out.each_hit.append(_painted(e, palette))
	for e in settle:
		out.settle.append(_painted(e, palette))
	for cue in lights:
		if cue.scope != TimelineCue.Scope.MOVE or windup_seconds >= -cue.frame / picks.fps * least_pace:
			out.lights.append(_painted(cue, palette))
	return out


static func _painted(thing: Resource, palette: StringName) -> Resource:
	var out := thing.duplicate()
	out.set(&"name" if thing is TimelineCue else &"palette", palette)
	return out


## How fast the wind-up has to run to end on the blow: 1 = its own speed, 0.5 = in half the time.
func pace(windup_seconds: float, picks: FxPicks) -> float:
	var longest := 0.0
	for e in windup:
		longest = maxf(longest, lead_seconds(e, picks))
	for cue in lights:
		if cue.scope == TimelineCue.Scope.MOVE:
			longest = maxf(longest, -cue.frame / picks.fps)
	return clampf(windup_seconds / longest, 0.0, 1.0) if longest > 0.0 else 1.0


## Seconds before the blow that `e` starts at its own speed.
static func lead_seconds(e: FxScheduleEntry, picks: FxPicks) -> float:
	return maxf(-offset_seconds(e, picks), 0.0)


static func offset_seconds(e: FxScheduleEntry, picks: FxPicks) -> float:
	var preset := load(FxPreset.path_for(e.preset)) as FxPreset if ResourceLoader.exists(FxPreset.path_for(e.preset)) else null
	return picks.offset_of(e.at, preset.lead_frames if preset != null else 0)


## Errors, one sentence each.
func validate(picks: FxPicks, limits: StageCueConfig) -> PackedStringArray:
	var out := PackedStringArray()
	if each_hit.is_empty():
		out.append("nothing happens at a blow: each_hit is empty")
	_check(windup, "windup", -1, picks, out)
	_check(each_hit, "each_hit", 1, picks, out)
	_check(settle, "settle", 1, picks, out)
	for cue in lights:
		if cue == null or cue.kind != &"light":
			out.append("lights holds something that is not a light cue")
			continue
		if cue.scope == TimelineCue.Scope.MOVE and cue.frame >= 0 or cue.scope != TimelineCue.Scope.MOVE and cue.frame != 0:
			out.append("a light of the wind-up (scope MOVE) starts before the blow, any other light on frame 0, not at %d" % cue.frame)
		if cue.amount <= 0.0:
			out.append("a light needs an 'amount' above 0")
		if cue.scope == TimelineCue.Scope.MOVE and cue.place != TimelineCue.Place.ACTOR:
			out.append("a light of the wind-up belongs to the attacker (place ACTOR)")
		var problems := PackedStringArray()
		StageCueConfig.times_of(cue.path, problems)
		out.append_array(problems)
		if problems.is_empty() and limits != null and picks != null and not picks.palettes.is_empty():
			out.append_array(limits.cue_problems(_painted(cue, picks.palettes.keys()[0])))
	return out


## `side`: -1 = may not start after the blow, 1 = not before it.
static func _check(entries: Array[FxScheduleEntry], list: String, side: int, picks: FxPicks, out: PackedStringArray) -> void:
	for i in entries.size():
		var e := entries[i]
		if e == null or e.preset == &"" or e.scene != null:
			out.append("%s entry %d must be a ready-made effect (preset)" % [list, i])
			continue
		if picks == null:
			continue
		var problems := picks.problems_of(_painted(e, picks.palettes.keys()[0]) as FxScheduleEntry) if not picks.palettes.is_empty() else ([] as Array[String])
		for problem in problems:
			out.append("%s entry %d: %s" % [list, i, problem])
		if problems.is_empty() and offset_seconds(e, picks) * side < 0.0:
			out.append("%s entry %d (%s) starts %s the blow" % [list, i, e.preset, "after" if side < 0 else "before"])
