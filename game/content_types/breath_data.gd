class_name BreathData
extends Resource
## The breathing and posture layer (BreathLayer): small hand-made clips laid on top of whatever clip a fighter plays, and
## which clips get them. One file for all heroes: content/presentation/breath.tres. Look only, never rules.
##
## The clips are ordinary Animations that never touch a real skeleton. Their value tracks are named after a part of the
## body ("Body:chest", see PARTS) and hold degrees, so one set fits every skeleton:
##   spine, chest, neck, head = (leaning back, turning to the own left, tilting to the own left)
##   shoulders                = (raised, pulled back, 0), both sides alike
## The arms and the head keep the direction the hero's own clip gives them; only what the head track says is added.

const TRACK := "Body:%s"
const PARTS: Array[StringName] = [&"spine", &"chest", &"shoulders", &"neck", &"head"]
## A part never turns further than this in the layer's clips: it is a breath, not an action.
const MOST_DEGREES := 6.0  # tune-ok

@export var id: StringName = &"breath"
## Everything at once: 1 = as written, 0 = the layer is off for everybody.
@export_range(0.0, 1.0) var strength: float

@export_group("Which clips")
## What a clip gets that `skins` doesn't name: a loop he waits in, and a move. 0 = off.
@export_range(0.0, 1.5) var other_loops: float  # tune-ok
@export_range(0.0, 1.5) var other_moves: float  # tune-ok
## The choice per clip: skin id -> {clip name: strength}. 0 = off (it breathes by itself, or must stay as it is). A skin
## with a base takes over the rows of its base.
@export var skins: Dictionary = {}
## Seconds of a clip in which the layer is silent, because the hero has a breath of his own there:
## skin id -> {clip name: PackedFloat32Array(from, until, from, until...)}
@export var pauses: Dictionary = {}

@export_group("The clips")
## Laid over a loop: a calm breath, and a slow change of posture that takes far longer than a breath.
@export var calm: Animation
@export var posture: Animation
## Laid over a pose that a move holds: starts to breathe in at once.
@export var held: Animation
## How much faster or slower than written a fighter breathes (0.1 = up to 10 percent), so that a team never breathes in step.
@export_range(0.0, 0.3) var spread: float  # tune-ok

@export_group("When")
## Seconds until the layer is fully there, and until it is gone.
@export var fade_in: float
@export var fade_out: float
## In a move the layer waits for a held pose: it is fully there while chest and arms turn slower than `still_speed`
## degrees a second and gone from `moving_speed` on.
@export var still_speed: float
@export var moving_speed: float

@export_group("Bones")
## Names of the bones in the skeletons we have; the first one a skeleton has is used. The chest is the bone both
## collarbones hang from, the spine the one below it, the neck the one between chest and head. A skeleton without
## collarbones or arms by these names is left alone.
@export var collar_left: Array[StringName] = []
@export var collar_right: Array[StringName] = []
@export var arm_left: Array[StringName] = []
@export var arm_right: Array[StringName] = []
@export var head: Array[StringName] = []


## How strong the layer is over `clip`; `skin_ids` = the skin and its bases (SkinData.lineage_ids), the first one that names it counts.
func strength_for(skin_ids: Array[StringName], clip: StringName, loops: bool) -> float:
	var own = _entry(skins, skin_ids, clip)
	return strength * (float(own) if own != null else (other_loops if loops else other_moves))


## The silent seconds of `clip` (from, until, from, until...).
func pauses_for(skin_ids: Array[StringName], clip: StringName) -> PackedFloat32Array:
	var own = _entry(pauses, skin_ids, clip)
	return own if own != null else PackedFloat32Array()


static func _entry(table: Dictionary, skin_ids: Array[StringName], clip: StringName) -> Variant:
	for skin_id in skin_ids:
		var rows: Dictionary = table.get(skin_id, {})
		if rows.has(clip):
			return rows[clip]
	return null


func validate() -> PackedStringArray:
	var out := PackedStringArray()
	for clip_name: String in ["calm", "posture", "held"]:
		var clip := get(clip_name) as Animation
		if clip == null or clip.length <= 0.0:
			out.append("breath: the clip '%s' is missing" % clip_name)
			continue
		for t in clip.get_track_count():
			var part := String(clip.track_get_path(t)).trim_prefix(TRACK % "")
			if clip.track_get_type(t) != Animation.TYPE_VALUE or not PARTS.has(StringName(part)):
				out.append("breath: %s has a track '%s' that is no part of the body (%s)" % [clip_name, clip.track_get_path(t), ", ".join(PARTS)])
				continue
			for k in clip.track_get_key_count(t):
				var value = clip.track_get_key_value(t, k)
				if not value is Vector3 or (value as Vector3).length() > MOST_DEGREES:
					out.append("breath: %s, %s, key %d must be a Vector3 of at most %d degrees" % [clip_name, part, k, MOST_DEGREES])
	if fade_in <= 0.0 or fade_out <= 0.0:
		out.append("breath: fade_in and fade_out must be above 0")
	if still_speed <= 0.0 or moving_speed <= still_speed:
		out.append("breath: moving_speed must be above still_speed, and still_speed above 0")
	for bones: String in ["collar_left", "collar_right", "arm_left", "arm_right", "head"]:
		if (get(bones) as Array).is_empty():
			out.append("breath: %s names no bone" % bones)
	for skin_id in skins:
		for clip in skins[skin_id]:
			var much = skins[skin_id][clip]
			if not (much is float or much is int) or much < 0.0 or much > 1.5:  # tune-ok
				out.append("breath: skins[%s][%s] must be a number from 0 to 1.5" % [skin_id, clip])
	for skin_id in pauses:
		for clip in pauses[skin_id]:
			var times = pauses[skin_id][clip]
			var good: bool = times is PackedFloat32Array and times.size() > 0 and times.size() % 2 == 0  # tune-ok
			if good:
				for i in range(1, times.size()):
					good = good and times[i] > times[i - 1]
			if not good:
				out.append("breath: pauses[%s][%s] needs pairs of rising seconds (from, until)" % [skin_id, clip])
	return out
