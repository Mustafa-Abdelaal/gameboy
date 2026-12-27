class_name SceneFxRampLayer
extends SceneFxLayer
## One layer of a ready-made effect (FxPreset). Its picture says where the shape is, how hot each spot is and
## in which order it appears and dies; the colours are palette ROLES (core, body, deep...), so any palette fits.
## It dies by breaking apart (`erode_curve`) or shrinking, not by turning see-through.
## Used from the parent: name, texture, additive, delay, life, size_start, size_end, offset(s), moves, the
## spark_* numbers, rotation_degrees and turn_degrees.z (a turn that ends: over `move_share` of the life, by
## `move_power`). Sizes are metres at size M. Presentation only.

## CARD faces the camera. PLATE lies in the effect's own X-Y plane (its +Z is where the hit goes).
## NEEDLE keeps its long side (the picture's top) along the effect's +Z and turns around it to face the camera.
## BITS are particles. TRAIL is a ribbon through the places the effect has been. LAMP is a short light.
## BLADE is the ribbon the fighter's real weapon leaves from grip to tip (FxPreset.Place.ACTOR_BLADE).
## DEBRIS are thick pieces with weight (FxDebris): thrown, they bounce on the floor, roll out, lie there and sink; with
## `heaves` they are the plates of a crater's rim. WAKE are the puffs the pieces of the DEBRIS layer `wake_of` leave.
enum Kind { CARD, PLATE, NEEDLE, BITS, TRAIL, LAMP, BLADE, DEBRIS, WAKE }

## What the pieces of a DEBRIS layer are. SPARK is a streak of light and DROP a wet drop that ends as a flat spot.
enum Chunk { ROCK, PLATE, SPLINTER, SPARK, DROP }

@export var kind: Kind = Kind.CARD
@export_group("Colour roles")
## The palette roles painted on the picture's dark, middle and hot tones (LAMP uses `tone_mid`).
@export var tone_low: StringName = &"deep"
@export var tone_mid: StringName = &"body"
@export var tone_high: StringName = &"core"
## Multiplies the three tones (x dark, y middle, z hot), so one role can give three shades.
@export var tone_gain: Vector3 = Vector3.ONE
## The picture is a soft glow: drawn see-through by its shape, in the middle tone, never cut or eroded.
@export var soft: bool = false
## The ground's own colours instead of the roles above (thrown earth, dust). Empty = the move's palette.
@export var matter: FxMatter
@export_group("Over its life (x = share of the life)")
## 0 = size_start, 1 = size_end. Empty = steady.
@export var size_curve: Curve
## How much of the shape has appeared, in the picture's own order. Empty = all of it.
@export var reveal_curve: Curve
## How far it has broken apart. Empty = never.
@export var erode_curve: Curve
## Brightness of a glow or lamp (and opacity of the others). Empty = full.
@export var strength_curve: Curve
## Brightness of the hot tone alone: white for a few frames, then the palette's own colour. Empty = full.
@export var heat_curve: Curve
## Width alone, against the size: a column of light that thins away. Empty = steady.
@export var width_curve: Curve
@export_group("Breaking apart")
@export var noise: Texture2D
@export var noise_tiles: float = 1.0
## How much the picture's order decides what dies first, against the noise (1 = order only).
@export_range(0.0, 1.0) var erode_by_order: float = 0.3  # tune-ok
## Width of the hot rim around the holes (0 = none).
@export_range(0.0, 0.5) var erode_rim: float = 0.06  # tune-ok
## On: the holes stay where they opened and only grow (big clouds). Off: they jump with every redraw (small, flickering shapes).
@export var holes_stay: bool = false
@export_group("Drawing")
## The outline is redrawn every so many seconds (0 = never), like hand-drawn frames, and by how much
## (share of the picture). Needs `noise`.
@export var redraw_seconds: float = 0.0
@export_range(0.0, 0.3) var boil: float = 0.0  # tune-ok
## Which layer covers which: -2 behind, 0 middle, 1 front.
@export var draw_order: int = 0
## Metres the layer is pulled toward the camera, so a body does not swallow it.
@export var pull: float = 0.0
## Width and height against the size (CARD, PLATE, NEEDLE, TRAIL width).
@export var stretch: Vector2 = Vector2.ONE
## CARD: turned so the picture's right side points along the hit (or the picked direction).
@export var follows_aim: bool = false
## CARD with follows_aim: the picture bulges up, and is mirrored where needed so that it bulges away from the attacker.
@export var bulges_away: bool = false
## CARD and PLATE: a random turn per spawn.
@export var random_roll: bool = false
## The picture wavers like a flame toward its bottom: how far (share of the width) and how fast.
@export var waver: float = 0.0
@export var waver_speed: float = 3.0  # tune-ok
## Metres above the floor over which the layer fades in (0 = off), so smoke has no hard line on the ground.
@export var floor_fade: float = 0.0
## Metres in front of a body, a wall or the floor over which it fades in (0 = off), so nothing cuts it with a line.
@export var body_fade: float = 0.0
## How soft the outline is (0 = a clean cut). Needs a picture with a wide soft border. The slider ends at half
## because the shader cuts a picture's 0 to 1 shape in the middle: there is nothing further out to soften.
@export_range(0.0, 0.5) var edge_soft: float = 0.0  # tune-ok
## How solid the whole layer is (1 = you can't see through it).
@export_range(0.0, 1.0) var opacity: float = 1.0
## With flashes switched off only the hot tone gets dimmer and the shape stays solid, instead of all of it
## turning see-through. For big shapes.
@export var dims_heat_only: bool = false
@export_group("Living fire")
## CARD and PLATE: noise climbs and curls through the picture and moves its heat about, so one cloud holds a bright core,
## orange, the body tone, the dark tone and smoke. 0 = off (the picture's own flat tones), 1 = strong. Needs `noise`.
@export_range(0.0, 2.0) var churn: float = 0.0  # tune-ok
## Pictures of noise across the card, how many climb past in a second, and how far they curl.
@export var churn_tiles: float = 1.0
@export var churn_speed: float = 0.3  # tune-ok
@export var churn_curl: float = 0.2  # tune-ok
## How far it has burnt out over its life: 0 = as hot as painted, 1 = all smoke, in the role `tone_ash`.
@export var cooling_curve: Curve
@export var tone_ash: StringName = &"smoke"
@export var ash_gain: float = 0.2  # tune-ok
@export_group("Little pictures")
## Little pictures in the texture, columns and rows, played once over the life of the layer (or of each bit).
@export var flipbook: Vector2i = Vector2i.ONE
@export_group("Bits (particles)")
## The bits start on a ball of `spark_emit_radius` and fly to its middle, arriving as they die (their speed
## follows from that): power being drawn in. The spark speed, damping and gravity numbers are not used.
@export var gathers: bool = false
## Bits point where they fly, this many times longer than wide (0 = round, facing the camera).
@export var bit_stretch: float = 0.0
## Smallest bit against `spark_size`, and the share of the life by which some die earlier.
@export_range(0.05, 1.0) var bit_size_min: float = 0.5  # tune-ok
@export_range(0.0, 0.9) var bit_life_spread: float = 0.0  # tune-ok
## Main way they fly, in the effect's own axes (+Z along the hit), and how flat they spread (1 = on the floor).
@export var bit_direction: Vector3 = Vector3.UP
@export_range(0.0, 1.0) var bit_flatness: float = 0.0
## How fast they tumble, degrees per second (either way).
@export var bit_tumble: float = 0.0
## They go along with the place the effect sits on (a hand, the lens) instead of staying where they were born.
@export var rides_along: bool = false
## How far the air carries each bit from side to side by the end of its life, in metres, and how often.
@export var sway: float = 0.0
@export var sway_turns: float = 1.5  # tune-ok
## How often a bit flashes up and nearly vanishes over its life (0 = it shines steadily).
@export var twinkles: float = 0.0
@export_group("Debris")
## Thrown pieces use the spark_* numbers: count, speed, biggest size, spread (0 = a jet along `bit_direction`), gravity,
## the disc they start on (`spark_emit_radius`), with `bit_size_min`, `bit_tumble` and `bit_life_spread`.
@export var chunk: Chunk = Chunk.ROCK
## 0 = the pieces start anywhere within spark_emit_radius, 1 = only on its edge (they shoot out from under the rim of
## something heavy that lies on the middle).
@export_range(0.0, 1.0) var emit_ring: float = 0.0
## How many small ones for each big one (1 = evenly mixed), and how uneven a piece is (0 = as wide as high).
@export var size_bias: float = 1.6  # tune-ok
@export_range(0.0, 0.9) var uneven: float = 0.4  # tune-ok
@export_range(0, 4) var bounces: int = 2  # tune-ok
## What a bounce leaves of the speed up and of the speed along the floor. Slower than `bounce_least` m/s: no more bounce.
@export_range(0.0, 0.9) var bounce_height: float = 0.35  # tune-ok
@export_range(0.0, 1.0) var bounce_speed: float = 0.55  # tune-ok
@export var bounce_least: float = 0.6  # tune-ok
## The last roll, in seconds.
@export var roll_seconds: float = 0.4  # tune-ok
## Nothing is thrown towards the attacker within this many degrees to either side (those pieces fly the other way), so
## no lump lands on the hero or in front of a face shot. 0 = all around.
@export_range(0.0, 90.0) var hero_gap_degrees: float = 0.0  # tune-ok
## How deep it lies: 1 = on the floor, less = pressed into it.
@export_range(0.0, 1.0) var lies_at: float = 0.8  # tune-ok
## The last share of its life, in which it sinks into the ground.
@export_range(0.01, 1.0) var leave_share: float = 0.25  # tune-ok
## Seconds until its glowing edges are cold (0 = never hot), how wide they are, and how much the whole piece glows at first.
@export var hot_seconds: float = 0.0
@export_range(0.0, 1.0) var hot_edge: float = 0.22  # tune-ok
@export var glow_through: float = 0.0
## Wax and ink: a hard bright spot. A DROP on the floor is this many times wider than in the air.
@export var gloss: float = 0.0
@export var splat: float = 2.5  # tune-ok
@export var casts_shadow: bool = false
@export_subgroup("Heaved plates")
## On: the pieces are plates on a ring of `spark_emit_radius` that are pushed out of the ground, or anywhere inside it.
@export var heaves: bool = false
@export var heave_loose: bool = false
## Degrees they tip (least, most), metres they come up at most, in how many seconds, and how far they shoot past it first.
@export var heave_tilt: Vector2 = Vector2(25, 50)  # tune-ok
@export var heave_height: float = 0.2  # tune-ok
@export var heave_seconds: float = 0.12  # tune-ok
@export var heave_past: float = 1.7  # tune-ok
@export_subgroup("Wake")
## The DEBRIS layer (above this one, same `delay`) whose pieces leave these puffs, only its biggest so many (0 = all),
## during the first `wake_seconds`. Each puff lives `life`, drifts `spark_speed` and rises.
@export var wake_of: StringName
@export var wake_chunks: int = 0
@export var wake_seconds: float = 0.8  # tune-ok
## The share of the puffs that is kicked up where a piece first hits the floor.
@export_range(0.0, 1.0) var wake_landing: float = 0.0
@export var wake_rise: float = 0.3  # tune-ok
@export_group("Trail and lamp")
## TRAIL: seconds a spot of the ribbon stays.
@export var trail_seconds: float = 0.2  # tune-ok
@export var lamp_energy: float = 2.0  # tune-ok
@export_group("Blade")
## The ribbon begins this far from the hand (share of the blade). `trail_seconds` is how long a slice stays,
## `erode_curve` and `width_curve` run over that time (width: how much of the blade's length still shows).
@export_range(0.0, 0.9) var blade_from: float = 0.15  # tune-ok
## Where the ribbon ends, share of the blade from the hand: 1 = at the tip, 1.4 = the light flies out past the tip.
@export_range(1.0, 2.0) var blade_reach: float = 1.0  # tune-ok
## 0 = every edge is cut sharp, like paint. Above 0 the edges melt over this share of the ribbon: it glows like light.
@export_range(0.0, 1.0) var blade_soft: float = 0.0
## The brush threads: pictures of noise per metre travelled, and across the blade.
@export var blade_threads: Vector2 = Vector2(0.35, 2.5)  # tune-ok
## Width of the razor edge along the tip, share of the blade, and how many metres behind the blade are bright while it is fast.
@export_range(0.0, 0.5) var blade_edge: float = 0.04  # tune-ok
@export var blade_lead: float = 0.2  # tune-ok
## Metres the tip travels before the ribbon is whole: its first end is torn, not cut off.
@export var blade_run_in: float = 0.8  # tune-ok
## Where the dark inside turns into the body colour (0 = at the hand side, 1 = at the tip).
@export_range(0.0, 1.0) var blade_body: float = 0.5  # tune-ok
## Metres a second the tip needs for a full ribbon; at half of it there is none.
@export var blade_min_speed: float = 4.0  # tune-ok
## Seconds the ribbon waits at most while the blade is frozen on a hit.
@export var blade_hold: float = 0.1  # tune-ok
## Width in metres when there is no weapon (a bare hand or foot).
@export var limb_width: float = 0.16  # tune-ok

## Extra time a particle burst needs before its last bit is surely gone.
const BITS_GRACE := 0.05  # tune-ok

var runtime_ramp: Gradient


func drop_runtime() -> void:
	super()
	runtime_ramp = null


## When this layer is completely gone (seconds after the effect starts), with late bits and the ribbon's tail.
func end_time() -> float:
	match kind:
		Kind.BITS:
			return delay + life * (2.0 - spark_explosiveness) + BITS_GRACE  # tune-ok
		Kind.TRAIL:
			return delay + life + trail_seconds
		Kind.BLADE:
			return delay + life + trail_seconds + blade_hold
		Kind.WAKE:
			return delay + life + wake_seconds
	return delay + life


func palette_names() -> Array[StringName]:
	if kind == Kind.LAMP or soft:
		return [tone_mid]
	if churn > 0.0:
		return [tone_low, tone_mid, tone_high, tone_ash]
	return [tone_low, tone_mid, tone_high]


func validate() -> Array[String]:
	var out: Array[String] = []
	if life <= 0.0 or delay < 0.0:
		out.append("layer %s: life must be above 0 and delay not negative" % name)
	if kind == Kind.BLADE and (noise == null or blade_min_speed <= 0.0 or blade_hold < 0.0 or limb_width <= 0.0):
		out.append("layer %s: a blade needs a noise texture, blade_min_speed and limb_width above 0" % name)
	var is_solid := kind == Kind.DEBRIS and chunk != Chunk.SPARK
	if kind != Kind.LAMP and kind != Kind.BLADE and not is_solid and texture == null:
		out.append("layer %s: no texture" % name)
	if (erode_curve != null or boil > 0.0 or waver > 0.0 or churn > 0.0) and noise == null:
		out.append("layer %s: erode_curve, boil, waver and churn need a noise texture" % name)
	if churn > 0.0 and kind != Kind.CARD and kind != Kind.PLATE:
		out.append("layer %s: churn needs a CARD or a PLATE" % name)
	var counted := kind == Kind.BITS or kind == Kind.DEBRIS or kind == Kind.WAKE
	if not counted and kind != Kind.BLADE and (size_start < 0.0 or size_end < 0.0 or maxf(size_start, size_end) <= 0.0):
		out.append("layer %s: size_start and size_end must not be negative or both 0" % name)
	if counted and (spark_count <= 0 or spark_size <= 0.0):
		out.append("layer %s: spark_count and spark_size must be above 0" % name)
	if kind == Kind.DEBRIS and not heaves and (spark_gravity <= 0.0 or spark_speed <= 0.0):
		out.append("layer %s: thrown debris needs spark_gravity and spark_speed above 0, or it never lands" % name)
	if kind == Kind.DEBRIS and heaves and heave_seconds <= 0.0:
		out.append("layer %s: heave_seconds must be above 0" % name)
	if kind == Kind.WAKE and (wake_of == &"" or wake_seconds <= 0.0):
		out.append("layer %s: a wake needs wake_of and wake_seconds above 0" % name)
	if matter != null:
		out.append_array(matter.validate())
	if flipbook.x < 1 or flipbook.y < 1:
		out.append("layer %s: flipbook needs at least 1 column and 1 row" % name)
	if bulges_away and (kind != Kind.CARD or not follows_aim):
		out.append("layer %s: bulges_away needs a CARD with follows_aim" % name)
	if gathers and (kind != Kind.BITS or spark_emit_radius <= 0.0):
		out.append("layer %s: gathers needs bits and a spark_emit_radius" % name)
	if edge_soft < 0.0 or body_fade < 0.0 or opacity <= 0.0:
		out.append("layer %s: edge_soft and body_fade must not be negative, opacity must be above 0" % name)
	if (kind == Kind.TRAIL or kind == Kind.BLADE) and trail_seconds <= 0.0:
		out.append("layer %s: trail_seconds is 0 or less" % name)
	if kind == Kind.LAMP and lamp_energy <= 0.0:
		out.append("layer %s: lamp_energy is 0 or less" % name)
	return out
