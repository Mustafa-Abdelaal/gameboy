class_name WorkshopLook
extends Resource
## How the workshop screen (tools/viewer/workshop.tscn) looks and which battle moments it lists, in
## which order: content/presentation/workshop_look.tres. Look and tool settings only, nothing here
## touches gameplay. The workshop reads these values and holds no numbers or colours of its own.

## The moment keys pipeline/board.json has (tools/pipeline/board.py MOMENTS). A source "board:<key>" must be one of these.
const BOARD_KEYS: Array[StringName] = [
	&"idle", &"basic", &"light", &"heavy", &"ultimate", &"hit", &"hit_heavy", &"stun", &"ready", &"death",
]
## How a board.json moment is marked: the five statuses board.py writes.
const STATUSES: Array[StringName] = [&"own", &"borrowed", &"same", &"missing", &"unknown"]
## How a character's complete count is coloured.
const SUMMARIES: Array[StringName] = [&"all_own", &"some_shared", &"some_missing"]

@export var id: StringName

@export_group("Moments (fight order)")
## One entry per row of the right list, top to bottom. Same length as moment_labels and moment_sources.
@export var moment_ids: Array[StringName] = []
## The words the list shows for each moment.
@export var moment_labels: PackedStringArray = PackedStringArray()
## Where the clip comes from. "board:<key>" = that moment in pipeline/board.json (BOARD_KEYS).
## "skin:<moment>" = SkinData.moments (one of SkinData.MOMENTS). "move:<suffix>" = the character's extra
## move whose id ends in _<suffix> (assist, signature), its first clip.
@export var moment_sources: PackedStringArray = PackedStringArray()
## Moments that are listed only when the character has a clip for them (and counted only then).
@export var optional_ids: Array[StringName] = []

@export_group("Marks")
## One entry per status (STATUSES): the words, the colour of the mark and a one-line explanation.
@export var mark_ids: Array[StringName] = []
@export var mark_labels: PackedStringArray = PackedStringArray()
@export var mark_colors: PackedColorArray = PackedColorArray()
@export var mark_hints: PackedStringArray = PackedStringArray()
## The colour of a character in the left list (SUMMARIES): all moments own, some borrowed or shared, some missing.
@export var summary_ids: Array[StringName] = []
@export var summary_colors: PackedColorArray = PackedColorArray()

@export_group("Words")
@export var title: String
@export var characters_heading: String
@export var enemies_heading: String
@export var moments_heading: String
@export var count_format: String  ## two %d: filled and total
@export var no_model_text: String  ## shown instead of a model when the skin has none
@export var no_clip_text: String  ## shown for a moment without a clip
@export var model_lacks_clip_text: String  ## %s = the clip name
@export var playing_format: String  ## %s moment, %s clip, %.2f seconds
@export var refresh_button: String
@export var refresh_done_text: String
@export var refresh_failed_text: String
@export var replay_button: String
@export var repeat_text: String
@export var speed_text: String

@export_group("Sizes and colours")
@export var left_width: int
## How the columns of the two lists share their width: left (name, count), right (moment, mark, clip).
@export var left_column_ratios: PackedInt32Array = PackedInt32Array()
@export var right_column_ratios: PackedInt32Array = PackedInt32Array()
@export var right_width: int
@export var font_size: int
@export var heading_font_size: int
@export var row_gap: int
@export var background_color: Color = Color.BLACK
@export var panel_color: Color = Color.BLACK
@export var text_color: Color = Color.WHITE
@export var muted_color: Color = Color.WHITE
@export var heading_color: Color = Color.WHITE

@export_group("3D view")
@export var view_background_color: Color = Color.BLACK
@export var floor_color: Color = Color.BLACK
@export var floor_radius: float
@export var ambient_color: Color = Color.WHITE
@export var ambient_energy: float
@export var light_energy: float
@export var light_pitch_degrees: float
@export var light_yaw_degrees: float
@export var camera_fov: float
@export var camera_distance: float
## The nearest and the farthest the camera can go, as a share of the distance that fits the whole model.
@export var zoom_min_share: float
@export var zoom_max_share: float
## How much room around the model the fitted camera leaves (1 = the model just fills the view).
@export var camera_fit_margin: float
## How far up or down the camera can swing, in degrees.
@export var camera_pitch_limit_degrees: float
@export var camera_yaw_degrees: float
@export var camera_pitch_degrees: float
@export var orbit_speed: float
@export var zoom_step: float

@export_group("Playback")
@export var speed_min: float
@export var speed_max: float
@export var speed_start: float
@export var repeat_start: bool = false
## Seconds of idle between the end of a move and its replay while "repeat" is on.
@export var repeat_gap_seconds: float
## Where the board file is (the workshop only reads it) and the command that rewrites it.
@export var board_path: String
@export var refresh_script: String
@export var refresh_arguments: PackedStringArray = PackedStringArray()


func slot_count() -> int:
	return moment_ids.size()


## The part before the colon of moment_sources[index] ("board", "skin" or "move").
func source_kind(index: int) -> String:
	var parts := moment_sources[index].split(":", true, 1)
	return parts[0]


## The part after the colon of moment_sources[index].
func source_name(index: int) -> String:
	var parts := moment_sources[index].split(":", true, 1)
	return parts[1] if parts.size() > 1 else ""


func is_optional(index: int) -> bool:
	return optional_ids.has(moment_ids[index])


func mark_color(status: StringName) -> Color:
	var i := mark_ids.find(status)
	return mark_colors[i] if i >= 0 and i < mark_colors.size() else muted_color


func mark_label(status: StringName) -> String:
	var i := mark_ids.find(status)
	return mark_labels[i] if i >= 0 and i < mark_labels.size() else String(status)


func mark_hint(status: StringName) -> String:
	var i := mark_ids.find(status)
	return mark_hints[i] if i >= 0 and i < mark_hints.size() else ""


func summary_color(summary: StringName) -> Color:
	var i := summary_ids.find(summary)
	return summary_colors[i] if i >= 0 and i < summary_colors.size() else muted_color


## Problems with the data, as sentences. Empty = fine.
func validate() -> Array[String]:
	var out: Array[String] = []
	var n := moment_ids.size()
	if n == 0:
		out.append("workshop look %s: no moments listed" % id)
	if moment_labels.size() != n or moment_sources.size() != n:
		out.append("workshop look %s: moment_ids (%d), moment_labels (%d) and moment_sources (%d) must be the same length"
				% [id, n, moment_labels.size(), moment_sources.size()])
		return out
	var seen := {}
	for i in n:
		var mid := moment_ids[i]
		if seen.has(mid):
			out.append("workshop look %s: moment '%s' is listed twice" % [id, mid])
		seen[mid] = true
		if moment_labels[i].strip_edges().is_empty():
			out.append("workshop look %s: moment '%s' has no label" % [id, mid])
		var kind := source_kind(i)
		var what := source_name(i)
		if what.is_empty():
			out.append("workshop look %s: moment '%s' source '%s' needs a name after the colon" % [id, mid, moment_sources[i]])
		elif kind == "board":
			if not BOARD_KEYS.has(StringName(what)):
				out.append("workshop look %s: moment '%s' source board:%s is not in board.json (known: %s)"
						% [id, mid, what, ", ".join(BOARD_KEYS)])
		elif kind == "skin":
			if not SkinData.MOMENTS.has(StringName(what)):
				out.append("workshop look %s: moment '%s' source skin:%s is not a SkinData moment (known: %s)"
						% [id, mid, what, ", ".join(SkinData.MOMENTS)])
		elif kind != "move":
			out.append("workshop look %s: moment '%s' source '%s' must start with board:, skin: or move:" % [id, mid, moment_sources[i]])
	for opt in optional_ids:
		if not moment_ids.has(opt):
			out.append("workshop look %s: optional moment '%s' is not in the moment list" % [id, opt])
	# marks: one of each status, with words and a visible colour
	if mark_labels.size() != mark_ids.size() or mark_colors.size() != mark_ids.size() or mark_hints.size() != mark_ids.size():
		out.append("workshop look %s: mark_ids, mark_labels, mark_colors and mark_hints must be the same length" % id)
	for status in STATUSES:
		if not mark_ids.has(status):
			out.append("workshop look %s: no mark for status '%s'" % [id, status])
	for i in mini(mark_colors.size(), mark_ids.size()):
		if mark_colors[i].a <= 0.0:
			out.append("workshop look %s: mark '%s' has an invisible colour" % [id, mark_ids[i]])
	if summary_colors.size() != summary_ids.size():
		out.append("workshop look %s: summary_ids and summary_colors must be the same length" % id)
	for s in SUMMARIES:
		if not summary_ids.has(s):
			out.append("workshop look %s: no colour for summary '%s'" % [id, s])
	# sizes and playback
	for pair in [["left_width", left_width], ["right_width", right_width], ["font_size", font_size], ["heading_font_size", heading_font_size]]:
		if int(pair[1]) <= 0:
			out.append("workshop look %s: %s must be above 0" % [id, pair[0]])
	for pair in [["camera_fov", camera_fov], ["camera_distance", camera_distance], ["floor_radius", floor_radius],
			["orbit_speed", orbit_speed], ["zoom_step", zoom_step], ["speed_min", speed_min], ["speed_max", speed_max]]:
		if float(pair[1]) <= 0.0:
			out.append("workshop look %s: %s must be above 0" % [id, pair[0]])
	if speed_max < speed_min:
		out.append("workshop look %s: speed_max is below speed_min" % id)
	if speed_start < speed_min or speed_start > speed_max:
		out.append("workshop look %s: speed_start is outside speed_min..speed_max" % id)
	if zoom_max_share < zoom_min_share:
		out.append("workshop look %s: zoom_max_share is below zoom_min_share" % id)
	if left_column_ratios.size() != 2 or right_column_ratios.size() != 3:  # tune-ok
		out.append("workshop look %s: the left list has 2 column ratios and the right list 3" % id)
	for pair in [["zoom_min_share", zoom_min_share], ["camera_fit_margin", camera_fit_margin], ["camera_pitch_limit_degrees", camera_pitch_limit_degrees]]:
		if float(pair[1]) <= 0.0:
			out.append("workshop look %s: %s must be above 0" % [id, pair[0]])
	for r in left_column_ratios:
		if r <= 0:
			out.append("workshop look %s: a column ratio must be above 0" % id)
	for r in right_column_ratios:
		if r <= 0:
			out.append("workshop look %s: a column ratio must be above 0" % id)
	if board_path.is_empty():
		out.append("workshop look %s: board_path is empty" % id)
	if refresh_script.is_empty():
		out.append("workshop look %s: refresh_script is empty" % id)
	return out
