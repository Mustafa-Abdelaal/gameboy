class_name FxPreset
extends Resource
## A finished effect that moves pick by name (FxScheduleEntry.preset): glint, bolt_small, hit_burst... Everything
## that makes it look good is in here; a move only chooses palette, size, direction, moment and weight (FxPicks).
## Files: content/presentation/fx_presets/<id>.tres. Presentation only.

const DIR := "res://content/presentation/fx_presets"

## TARGET_CHEST and TARGET_FEET are on the enemy hit, ACTOR_FEET and ACTOR_HAND on the attacker. The feet and the chest are
## where the fighter STANDS; the next three are where the body really is (it may run, fly or lie): TARGET_BODY its chest,
## ACTOR_GROUND the floor under the attacker's hips, ACTOR_BLADE the weapon in the attacker's hand (for BLADE layers).
## LENS is the camera itself, for a few things close to the lens (its -Z looks into the picture). ACTOR_MOUTH is the
## attacker's mouth (FxPicks.mouth_spots): what a fighter breathes out, its +Z towards the enemies.
enum Place { TARGET_CHEST, TARGET_FEET, ACTOR_FEET, ACTOR_HAND, TARGET_BODY, ACTOR_GROUND, ACTOR_BLADE, LENS, ACTOR_MOUTH }

## The words with which a move puts a preset somewhere else than its own place (FxScheduleEntry.on).
const PLACES := {&"chest": Place.TARGET_CHEST, &"floor": Place.TARGET_FEET, &"hero": Place.ACTOR_FEET, &"hand": Place.ACTOR_HAND, &"body": Place.TARGET_BODY, &"lens": Place.LENS, &"mouth": Place.ACTOR_MOUTH}

@export var id: StringName
## What it is for, in one line (whoever picks reads only this).
@export var use_for: String
@export var look: SceneFxLook
@export var place: Place = Place.TARGET_CHEST
## On: it stays where it appeared and does not follow the body (a cut hangs in the air where it was drawn).
@export var stays: bool = false
## Above 0: this much of its end lies on the floor after the move. The move does not wait for it, and a row's end
## (FxScheduleEntry.most_frames) only ends the waiting: the effect goes by its own curves. Needs `stays`.
@export var after_seconds: float = 0.0
## Frames (FxPicks.fps) before the contact that it starts when the move just says `contact`.
@export var lead_frames: int = 0
## Above 0: it flies from its place to the target's chest in this many frames.
@export var fly_frames: int = 0
## A flight bows out by this many metres at its middle (x to the attacker's right, y up). 0 = straight.
@export var fly_bow: Vector2 = Vector2.ZERO
## ACTOR_MOUTH only. Above 0: the look is drawn for enemies this many metres ahead (+Z at size M). In a battle it is turned
## to the middle of the move's enemies and stretched or squeezed along that way, so the drawn metres land on them from any
## place. The size word then makes it thicker or thinner, never longer, and the target's height does not count.
@export var reach_metres: float = 0.0


static func path_for(preset_name: StringName) -> String:
	return "%s/%s.tres" % [DIR, preset_name]


## A wind-up or a flight has to end on the contact, so the weight does not stretch its time.
func keeps_time() -> bool:
	return lead_frames > 0 or fly_frames > 0


## Seconds until its last piece is gone, at normal weight.
func seconds() -> float:
	return look.full_time()


func validate(picks: FxPicks) -> Array[String]:
	var out: Array[String] = []
	if id == &"" or not resource_path.is_empty() and resource_path.get_file().get_basename() != String(id):
		out.append("fx preset %s: the id must be the file's name" % id)
	if use_for.is_empty():
		out.append("fx preset %s: use_for is empty" % id)
	if lead_frames < 0 or fly_frames < 0:
		out.append("fx preset %s: lead_frames and fly_frames must not be negative" % id)
	if reach_metres < 0.0 or reach_metres > 0.0 and place != Place.ACTOR_MOUTH:
		out.append("fx preset %s: reach_metres must not be negative and needs the place ACTOR_MOUTH" % id)
	if look == null:
		out.append("fx preset %s: no look" % id)
		return out
	if after_seconds < 0.0 or after_seconds > 0.0 and (not stays or after_seconds >= seconds()):
		out.append("fx preset %s: after_seconds needs `stays` and must be shorter than the effect" % id)
	for p in look.validate():
		out.append("fx preset %s: %s" % [id, p])
	if picks == null:
		return out
	var starts := {}
	var ends := {}
	for l in look.layers:
		if l == null:
			continue
		var layer := l as SceneFxRampLayer
		if layer == null:
			out.append("fx preset %s: layer %s must be a SceneFxRampLayer (colours by role)" % [id, l.name])
			continue
		starts[snappedf(layer.delay, 0.001)] = true  # tune-ok
		ends[snappedf(layer.end_time(), 0.001)] = true  # tune-ok
		for role in layer.palette_names():
			if not picks.roles.has(role):
				out.append("fx preset %s: layer %s: '%s' is not a colour role" % [id, layer.name, role])
	if starts.size() < picks.min_layer_starts or ends.size() < picks.min_layer_ends:
		out.append("fx preset %s: layers start at %d and end at %d different times (needs %d and %d)" % [
				id, starts.size(), ends.size(), picks.min_layer_starts, picks.min_layer_ends])
	return out
