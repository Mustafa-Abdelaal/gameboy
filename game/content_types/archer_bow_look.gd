class_name ArcherBowLook
extends Resource
## How Archer's great bow is drawn and let go in one move (ArcherBowFx): when it is traced in, how far the
## string goes, when the arrow leaves. Seconds count from the moment the effect scene starts.
## Data: content/presentation/archer_heavy_fx/bow_rig.tres. Presentation only.

## Left = the bow, right = the arrow (TracedWeapons draws both in light and breaks the bow).
@export var pair: TracedPair
@export var bow_at: float
@export var arrow_at: float
## The string leaves its rest and follows the drawing hand from here, over `draw_seconds`.
@export var draw_from: float
@export var draw_seconds: float
@export var release_at: float
## The bow breaks into shards here.
@export var break_at: float
## Seconds the string and limbs take to spring back after the shot.
@export var snap_seconds: float
## Where a fist holds: 0 = the wrist bone, 1 = the first joint of the middle finger.
@export var grip_share: float
@export var bow_scale: float = 1.0  # tune-ok
## The bow's lean around the arrow line (positive = top toward the archer's right).
@export var cant_degrees: float
## How far behind the nock the arrow's grip end sits, in metres.
@export var arrow_back: float
@export var arrow_scale: float = 1.0  # tune-ok
## Its thickness as a share of that size.
@export var arrow_thickness: float = 1.0  # tune-ok
## The longest the string goes back from the grip, in metres.
@export var max_draw: float
## How far each of the four joints of a limb turns when the string is at `max_draw`.
@export var bend_degrees: float


@export_group("Arrow glow")
## Laid over the arrow while it charges (arrow_heat.gdshader). Null = it stays plain metal.
@export var arrow_heat: ShaderMaterial
## It starts to glow, is at its hottest, starts to turn to the second colour, and has it.
@export var heat_from: float
@export var heat_full: float
@export var cool_from: float
@export var cool_full: float
## An effect scene that hangs on the arrow (its Y runs to the tip), from `arrow_fx_at` until the shot. Null = none.
@export var arrow_fx: PackedScene
@export var arrow_fx_at: float


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	if pair == null:
		out.append("archer bow: it needs a pair (the bow and the arrow)")
	else:
		out.append_array(pair.validate())
	if draw_seconds <= 0.0 or snap_seconds <= 0.0:
		out.append("archer bow: draw_seconds and snap_seconds must be above 0")
	if release_at < draw_from or break_at < release_at:
		out.append("archer bow: draw_from, release_at and break_at must be in that order")
	if bow_scale <= 0.0 or arrow_scale <= 0.0 or arrow_thickness <= 0.0 or max_draw <= 0.0:
		out.append("archer bow: scales and max_draw must be above 0")
	if grip_share < 0.0 or grip_share > 1.0:
		out.append("archer bow: grip_share must be between 0 and 1")
	if arrow_heat != null and (heat_full <= heat_from or cool_full <= cool_from):
		out.append("archer bow: heat_from and heat_full, and cool_from and cool_full, must be in that order")
	return out
