class_name StageCueConfig
extends Resource
## Limits and looks of the timeline cues that act on the stage around the fighters: impact (the black and white
## drawing on a normal move), light, dim, gust and jolt (TimelineCue): content/presentation/stage_cues.tres.
## Look only, never rules. Frames are the timeline's own.

## The words of a light or dim cue's lines: how many frames it takes to come, stays, and takes to go.
const TIMES: Array[StringName] = [&"in", &"hold", &"out"]

## The longest impact drawing a cue may ask for.
@export var impact_max_frames: int
@export_group("Light")
## Brightness of the light on the stage at strength 1, how far it reaches (metres), how high over the floor it
## stands, and how fast it falls off (Godot's omni attenuation).
@export var light_energy: float
@export var light_range: float
@export var light_height: float
@export var light_attenuation: float
## The share of it that reaches the fighters: low, or it washes out their own colours.
@export var light_body_share: float
## The coloured glow it leaves on the floor at strength 1 (added to the picture, so a black floor shows it too), and
## its radius and height over the floor (metres).
@export var floor_glow: float
@export var floor_glow_radius: float
@export var floor_glow_height: float
@export var light_max_strength: float
@export var light_max_frames: int
## The fewest frames a light or a dim takes to come and to go: it swells, it never blinks.
@export var fade_min_frames: int
@export_group("Dim")
## The most of the arena's light a dim cue may take away, and the most frames it may last.
@export var dim_max_share: float
@export var dim_max_frames: int
## How much of the dimming also reaches the lights that shape the fighters (0 = none, 1 = as much as the arena).
@export var dim_body_share: float
@export_group("Gust")
## The push of a gust on the cloth and hair at strength 1, and how much of it lifts them.
@export var gust_force: float
@export var gust_lift: float
## The share of its time a gust takes to reach full strength; the rest it calms down.
@export var gust_rise_share: float
@export var gust_max_strength: float
@export var gust_max_frames: int
@export_group("Jolt")
## How hard the arena shakes over the time of a jolt: left = the blast, right = the end, 1 = full. A second bump in it
## is a second kick.
@export var jolt_curve: Curve
## At strength 1: how far the floor drops and slides (metres), how high the lamps and blocks around it jump at most
## (metres), how far they lean (degrees), and how many times a second.
@export var jolt_floor_metres: float
@export var jolt_prop_metres: float
@export var jolt_prop_degrees: float
@export var jolt_per_second: float
## The camera shake at strength 1, as trauma (CameraRig: 1 = the most there is).
@export var jolt_camera: float
@export var jolt_max_strength: float
@export var jolt_max_frames: int


## The lines of a light or dim cue as frames: x = in, y = hold, z = out.
static func times_of(lines: PackedStringArray, problems := PackedStringArray()) -> Vector3i:
	var out := Vector3i.ZERO
	var seen: Array[StringName] = []
	for line in lines:
		var words := line.split(" ", false)
		var at := TIMES.find(StringName(words[0])) if words.size() == 2 else -1  # tune-ok
		if at < 0 or not words[1].is_valid_int() or words[1].to_int() < 0:
			problems.append("'%s' is not a time: use one of %s and a number of frames, like 'out 12'" % [line, ", ".join(TIMES)])
			continue
		out[at] = words[1].to_int()
		seen.append(TIMES[at])
	if problems.is_empty() and not (seen.has(&"in") and seen.has(&"out")):
		problems.append("its path needs the lines 'in' and 'out', so it comes and goes softly")
	return out


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if impact_max_frames <= 0 or light_max_frames <= 0 or dim_max_frames <= 0 or gust_max_frames <= 0 or fade_min_frames <= 0:
		out.append("stage cues: every number of frames must be above 0")
	if light_energy <= 0.0 or light_range <= 0.0 or light_height < 0.0 or light_attenuation <= 0.0 or light_max_strength <= 0.0:
		out.append("stage cues: light_energy, light_range, light_attenuation and light_max_strength must be above 0, light_height not below it")
	if floor_glow < 0.0 or floor_glow_radius <= 0.0 or floor_glow_height <= 0.0:
		out.append("stage cues: floor_glow must not be negative, floor_glow_radius and floor_glow_height must be above 0")
	if light_body_share < 0.0 or light_body_share > 1.0 or dim_body_share < 0.0 or dim_body_share > 1.0:
		out.append("stage cues: light_body_share and dim_body_share must be between 0 and 1")
	if dim_max_share <= 0.0 or dim_max_share >= 1.0:
		out.append("stage cues: dim_max_share must be between 0 and 1: the arena never goes black")
	if gust_force <= 0.0 or gust_lift < 0.0 or gust_max_strength <= 0.0 or gust_rise_share <= 0.0 or gust_rise_share >= 1.0:
		out.append("stage cues: gust_force and gust_max_strength must be above 0, gust_lift not below it, gust_rise_share between 0 and 1")
	if jolt_curve == null or jolt_max_frames <= 0 or jolt_max_strength <= 0.0 or jolt_per_second <= 0.0:
		out.append("stage cues: a jolt needs jolt_curve, and jolt_max_frames, jolt_max_strength and jolt_per_second above 0")
	if minf(minf(jolt_floor_metres, jolt_prop_metres), minf(jolt_prop_degrees, jolt_camera)) < 0.0:
		out.append("stage cues: the metres, degrees and camera shake of a jolt must not be negative")
	return out


## What is wrong with one cue's numbers, plain sentences (its own shape is MoveTimeline.validate's job).
func cue_problems(cue: TimelineCue) -> PackedStringArray:
	var out := PackedStringArray()
	var where := "cue %s at frame %d" % [cue.kind, cue.frame]
	match cue.kind:
		&"impact":
			_check_max(out, where, "lasts %s frames", cue.frames, impact_max_frames)
		&"gust":
			_check_max(out, where, "lasts %s frames", cue.frames, gust_max_frames)
			_check_max(out, where, "has strength %s", cue.amount, gust_max_strength)
		&"jolt":
			_check_max(out, where, "lasts %s frames", cue.frames, jolt_max_frames)
			_check_max(out, where, "has strength %s", cue.amount, jolt_max_strength)
		&"light", &"dim":
			var times := times_of(cue.path)
			_check_max(out, where, "lasts %s frames", times.x + times.y + times.z, light_max_frames if cue.kind == &"light" else dim_max_frames)
			if mini(times.x, times.z) < fade_min_frames:
				out.append("%s: 'in' and 'out' need at least %d frames each, so it never blinks" % [where, fade_min_frames])
			if cue.kind == &"dim":
				_check_max(out, where, "takes %s of the light away", cue.amount, dim_max_share)
			else:
				_check_max(out, where, "has strength %s", cue.amount, light_max_strength)
				var picks := load(FxPicks.PATH) as FxPicks
				if not picks.palettes.has(cue.name) and not picks.palettes.has(String(cue.name)):
					out.append("%s: unknown colour '%s' (known: %s)" % [where, cue.name, ", ".join(picks.palettes.keys())])
	return out


func _check_max(out: PackedStringArray, where: String, text: String, value: float, most: float) -> void:
	if value > most:
		out.append("%s %s, more than the %s allowed" % [where, text % value, most])


## The colour of a light cue: the palette's brightest role as a plain colour (effect palettes are brighter than white).
static func light_color(palette_name: StringName) -> Color:
	var picks := load(FxPicks.PATH) as FxPicks
	var palette := picks.palettes.get(palette_name, picks.palettes.get(String(palette_name))) as SceneFxPalette
	if palette == null:
		return Color.WHITE
	var color := palette.pick(&"body", palette.pick(&"core", Color.WHITE))
	var most := maxf(maxf(color.r, color.g), color.b)
	return Color(color.r / most, color.g / most, color.b / most) if most > 0.0 else Color.WHITE
