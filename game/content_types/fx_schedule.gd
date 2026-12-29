class_name FxSchedule
extends Resource
## Effect scenes a move timeline starts at set seconds: the cue `fx_schedule` with `name` loads
## content/presentation/fx_schedules/<name>.tres by path and FxSchedulePlayer plays it.

const DIR := "res://content/presentation/fx_schedules"

@export var entries: Array[FxScheduleEntry]
## The floor, props and particles of the stage are hidden while the schedule plays.
@export var hide_arena: bool
## Another sky, ground and light in place of the arena for a part of the schedule. Null = none.
@export var backdrop: MoveBackdrop


static func path_for(schedule_name: StringName, dir := DIR) -> String:
	return "%s/%s.tres" % [dir, schedule_name]


## Seconds from the start until the last scene is removed.
func length() -> float:
	var out := 0.0
	for e in entries:
		if e != null:
			out = maxf(out, e.start + e.seconds)
	return out


## True when an entry is a ready-made effect (`preset`), so the move was made with a move form.
func has_presets() -> bool:
	return entries.any(func(e: FxScheduleEntry) -> bool: return e != null and e.preset != &"")


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if entries.is_empty():
		out.append("fx schedule: no entries")
	if backdrop != null:
		for problem in backdrop.validate():
			out.append("fx schedule: %s" % problem)
		if hide_arena:
			out.append("fx schedule: a backdrop hides the arena itself, turn hide_arena off")
		if backdrop.end > length():
			out.append("fx schedule: the backdrop ends at %.2f s, after the last entry (%.2f s)" % [backdrop.end, length()])
	for i in entries.size():
		var e := entries[i]
		if e == null:
			out.append("fx schedule: entry %d is empty" % i)
			continue
		if e.preset != &"":
			if e.scene != null:
				out.append("fx schedule: entry %d has both a scene and a preset" % i)
			continue  # its words are checked by FxPicks
		if e.scene == null:
			out.append("fx schedule: entry %d has no scene" % i)
		if e.start < 0.0 or e.seconds <= 0.0 or e.scale <= 0.0:
			out.append("fx schedule: entry %d: start must not be negative, seconds and scale above 0" % i)
		if e.delay_per_metre < 0.0:
			out.append("fx schedule: entry %d: delay_per_metre must not be negative" % i)
		if e.fly_seconds < 0.0:
			out.append("fx schedule: entry %d: fly_seconds must not be negative" % i)
		if e.attach == FxScheduleEntry.Attach.BONE and e.bone.is_empty():
			out.append("fx schedule: entry %d is on a bone but names none" % i)
	return out
