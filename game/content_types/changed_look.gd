class_name ChangedLook
extends Resource
## How a fighter looks after a move has changed it for good ("Trace On", Combatant.transformed): another waiting clip, lines of
## light on the arm, a glow on the weapon in its hand. ChangedBody shows it, the skin's `changed_look` names it:
## content/presentation/changed/<hero>_<name>.tres. A skin without one looks the same before and after.

## The waiting clip after the change (`library/clip`). Empty = the normal one.
@export var idle_clip: StringName
@export_group("Lines of light")
## The name of a mesh of the model -> its picture of the lines (circuits.gdshader says what each colour means).
@export var circuits: Dictionary[StringName, Texture2D] = {}
## The name of a mesh -> how much of the light gets through it, 0 to 1. A mesh that is not named lets all through.
@export var shares: Dictionary[StringName, float] = {}
@export var line_color: Color
@export var core_color: Color
## Half the width of a line, and how far the soft light round it reaches, in metres.
@export var line_half: float
@export var halo_width: float
## How strong the soft light is beside the line, and the light on the whole arm at a flare. 0 to 1.
@export var halo: float
@export var wash: float
## How much brighter than its colour a line burns at a flare. 1 = just the colour.
@export var energy: float
## The slow wave of light while waiting: how much darker it gets between two waves (0 to 1), and seconds from wave to wave.
@export var pulse: float
@export var pulse_seconds: float
@export_group("Weapon")
@export var weapon_color: Color
## How narrow the light at the outline is (bigger = narrower), and the share of it on the middle of the weapon.
@export var weapon_rim_power: float
@export var weapon_body_share: float
@export var weapon_settled: float
@export var weapon_flare: float
## Bright lines that climb the weapon like a circuit: how strong (0 = none), their colour, half their width, and the metres
## of weapon from one step aside to the next.
@export var weapon_lines := 0.0
@export var weapon_line_color := Color.WHITE
@export var weapon_line_half: float
@export var weapon_line_step: float
@export_group("Time")
## The brightness while nothing asks for more, and at a full flare (a `circuits` cue with amount 1).
@export var settled: float
@export var flare: float
## Seconds: the light runs out from the wrist at the change, a flare comes, a flare goes, all of it goes out.
@export var spread_seconds: float
@export var flare_in_seconds: float
@export var flare_out_seconds: float
@export var fade_seconds: float


func share_of(mesh: StringName) -> float:
	return shares.get(mesh, 1.0)


## Errors, one sentence each. `clips` and `meshes` = what the skin's model has.
func validate(clips: PackedStringArray, meshes: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	if idle_clip != &"" and not clips.has(String(idle_clip)):
		out.append("changed look: the model has no clip '%s'" % idle_clip)
	for mesh in circuits:
		if not meshes.has(String(mesh)):
			out.append("changed look: the model has no mesh '%s' for the lines of light" % mesh)
		if circuits[mesh] == null:
			out.append("changed look: the picture of the lines on '%s' is missing" % mesh)
	for mesh in shares:
		if not circuits.has(mesh) or shares[mesh] <= 0.0 or shares[mesh] > 1.0:
			out.append("changed look: the share of '%s' must be above 0, at most 1, and for a mesh with lines" % mesh)
	for field: StringName in [&"line_half", &"halo_width", &"energy", &"pulse_seconds", &"weapon_rim_power", &"settled", &"flare",
			&"spread_seconds", &"flare_in_seconds", &"flare_out_seconds", &"fade_seconds"]:
		if get(field) <= 0.0:
			out.append("changed look: %s must be above 0" % field)
	for field: StringName in [&"halo", &"wash", &"pulse", &"weapon_body_share", &"weapon_settled", &"weapon_flare", &"weapon_lines"]:
		if get(field) < 0.0:
			out.append("changed look: %s must not be negative" % field)
	if weapon_lines > 0.0 and (weapon_line_half <= 0.0 or weapon_line_step <= 0.0):
		out.append("changed look: lines on the weapon need a width and a step above 0")
	if flare < settled or weapon_flare < weapon_settled:
		out.append("changed look: a flare must be at least as bright as the settled light")
	return out
