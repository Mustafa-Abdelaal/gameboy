class_name TracedWeaponLook
extends Resource
## How a weapon is made out of magic and breaks again (TracedWeapons): first its outline in lines of light, from the
## grip to the tip, then the weapon fills in behind the lines; when it breaks, it flies apart in shards that turn to
## light. Look and timing only: content/presentation/traced/*.tres.

@export_group("Lines")
@export var line_color: Color
@export var line_energy: float
## Width of a line in metres, and how sharp a fold of the metal must be (degrees) to get one.
@export var line_width: float
@export var fold_degrees: float
@export_group("Making")
## Seconds a tracing takes when the cue gives no frames.
@export var trace_seconds: float
## The lines have reached the tip after this share of that time; the filling starts at this share of it.
@export var lines_done: float
@export var fill_starts: float
## The glowing edge of the filling: its colour, its strength and its length in metres.
@export var edge_color: Color
@export var edge_energy: float
@export var edge_length: float
## Seconds the lines glow on when the weapon is whole.
@export var lines_fade_seconds: float
## The metal on the side away from the sun, as a share of its own colour. See-through (alpha 0) = the shader's own dark tone.
## A white weapon needs a light one, or it looks black from its shaded side.
@export var shade_color := Color(0, 0, 0, 0)
@export_group("Breaking")
## Seconds the shards live when the cue gives no frames.
@export var shatter_seconds: float
## The longest side of a shard in metres. Smaller means more shards.
@export var shard_size: float
## Metres a second away from the weapon, turns a second, and metres a second downward gained each second.
@export var shard_speed: float
@export var shard_turns: float
@export var shard_fall: float
## The shards are pure light after this share of their life.
@export var shard_light_at: float
@export_group("Hands")
## Seconds the fingers take to close on the grip and to let go.
@export var grip_seconds: float
## A weapon still held when the move ends goes back into light in this many seconds.
@export var leave_seconds: float


## Errors, one sentence each.
func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for field: StringName in [&"line_energy", &"line_width", &"trace_seconds", &"edge_energy", &"edge_length", &"lines_fade_seconds",
			&"shatter_seconds", &"shard_size", &"shard_speed", &"grip_seconds", &"leave_seconds"]:
		if get(field) <= 0:
			out.append("traced weapon look: %s must be above 0" % field)
	if fold_degrees <= 0.0 or fold_degrees >= 90.0:  # tune-ok
		out.append("traced weapon look: fold_degrees must be between 0 and 90")
	if lines_done <= 0.0 or lines_done > 1.0 or fill_starts < 0.0 or fill_starts >= 1.0:
		out.append("traced weapon look: lines_done must be above 0 and at most 1, fill_starts from 0 to below 1")
	if shard_light_at <= 0.0 or shard_light_at >= 1.0 or shard_turns < 0.0 or shard_fall < 0.0:
		out.append("traced weapon look: shard_light_at must be between 0 and 1, shard_turns and shard_fall not negative")
	return out
