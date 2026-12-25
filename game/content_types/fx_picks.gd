class_name FxPicks
extends Resource
## The words a move may use when it picks a ready-made effect (FxPreset), and the number behind each word.
## One file: content/presentation/fx_picks.tres. Presentation only.

const PATH := "res://content/presentation/fx_picks.tres"
## The direction word that follows the hit itself; the other words are in `directions`.
const AUTO := &"auto"

@export var id: StringName
## Frames per second of `contact-24` and of the presets' frame numbers.
@export var fps: float = 60.0  # tune-ok
## The colour roles every palette must have. Values are plain light amounts, above 1 = glows.
@export var roles: Array[StringName] = []
## Palette word -> SceneFxPalette.
@export var palettes: Dictionary = {}
## Size word -> multiplier, on a target `reference_height` metres tall (taller targets get bigger effects).
@export var sizes: Dictionary = {}
@export var reference_height: float = 1.7  # tune-ok
## Share of a fighter's height where the chest is.
@export var chest_share: float = 0.62  # tune-ok
## Direction word -> degrees on the screen, counted from "to the right" and turning left (up = 90).
@export var directions: Dictionary = {}
## Weight word -> x size, y duration, z number of particles.
@export var weights: Dictionary = {}
## Hand bones tried for effects that start in the attacker's hand when the move names no bone.
@export var hand_bones: Array[StringName] = []
## Bones tried for the ribbon behind a blade: the first one with a visible weapon wins, else the first bare limb.
@export var blade_bones: Array[StringName] = []
## Bones that say where the chest and the hips really are, for effects that go with a moving or thrown body.
@export var chest_bones: Array[StringName] = []
@export var hip_bones: Array[StringName] = []
## Where the mouth is, for effects a fighter breathes out: bone name -> Vector3 metres from that bone to the lips, on a
## fighter `reference_height` metres tall (x to the fighter's left, y up, z out of the face; it turns with the head).
## The first name in this order that the body has wins: lip bones first, then the jaw, then the head alone.
@export var mouth_spots: Dictionary = {}
## A preset's layers must start and end at this many different times at least, or it pops like one flat card.
@export var min_layer_starts: int = 3  # tune-ok
@export var min_layer_ends: int = 3  # tune-ok


## Seconds from the contact for `contact`, `contact-24` or `contact+6`. Plain `contact` starts `lead_frames`
## earlier, so a wind-up ends and a flight lands on the blow; a written number is the start itself.
func offset_of(at: String, lead_frames: int) -> float:
	if at == "contact":
		return -lead_frames / fps
	return at.trim_prefix("contact").to_int() / fps


static func is_moment(at: String) -> bool:
	if at == "contact":
		return true
	var rest := at.trim_prefix("contact")
	return rest != at and (rest.begins_with("-") or rest.begins_with("+")) and rest.substr(1).is_valid_int()


func validate() -> Array[String]:
	var out: Array[String] = []
	if fps <= 0.0 or reference_height <= 0.0:
		out.append("fx picks: fps and reference_height must be above 0")
	if roles.is_empty() or hand_bones.is_empty():
		out.append("fx picks: roles and hand_bones must not be empty")
	if blade_bones.is_empty() or chest_bones.is_empty() or hip_bones.is_empty():
		out.append("fx picks: blade_bones, chest_bones and hip_bones must not be empty")
	if mouth_spots.is_empty():
		out.append("fx picks: mouth_spots must not be empty")
	for bone in mouth_spots:
		if not mouth_spots[bone] is Vector3:
			out.append("fx picks: mouth_spots %s must be a Vector3" % bone)
	for word in palettes:
		var palette := palettes[word] as SceneFxPalette
		if palette == null:
			out.append("fx picks: palette %s is not a SceneFxPalette" % word)
			continue
		for role in roles:
			if not palette.has_color(role):
				out.append("fx picks: palette %s has no colour for the role %s" % [word, role])
	for word in sizes:
		if float(sizes[word]) <= 0.0:
			out.append("fx picks: size %s must be above 0" % word)
	for word in weights:
		var w: Variant = weights[word]
		if not w is Vector3 or w.x <= 0.0 or w.y <= 0.0 or w.z <= 0.0:
			out.append("fx picks: weight %s needs three numbers above 0" % word)
	if palettes.is_empty() or sizes.is_empty() or weights.is_empty() or directions.has(AUTO):
		out.append("fx picks: palettes, sizes and weights must not be empty, and 'auto' is not a direction with a number")
	return out


## Problems with one schedule entry's words (empty = fine).
func problems_of(e: FxScheduleEntry) -> Array[String]:
	var out: Array[String] = []
	if not ResourceLoader.exists(FxPreset.path_for(e.preset)):
		out.append("no preset named '%s'" % e.preset)
	for pair in [["palette", e.palette, palettes], ["size", e.size, sizes], ["weight", e.weight, weights]]:
		if not (pair[2] as Dictionary).has(pair[1]):  # tune-ok
			out.append("%s '%s' is not on the list %s" % [pair[0], pair[1], (pair[2] as Dictionary).keys()])  # tune-ok
	if e.direction != AUTO and not directions.has(e.direction):
		out.append("direction '%s' is not on the list %s" % [e.direction, directions.keys()])
	if e.on != &"" and not FxPreset.PLACES.has(e.on):
		out.append("on '%s' is not on the list %s" % [e.on, FxPreset.PLACES.keys()])
	if not is_moment(e.at):
		out.append("at '%s' must be contact, contact-N or contact+N" % e.at)
	return out
