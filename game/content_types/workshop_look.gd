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

@export_group("Changing a clip and leaving notes")
## Words. Formats with %s take the moment's label, then the clip (or the owner) where the name says so.
@export var clips_heading_format: String  ## %s = the moment's label
@export var clips_empty_text: String  ## shown while no moment is picked
@export var group_own: String  ## heading over the clips on this character's own model
@export var group_stock: String  ## heading over the stock library clips
@export var group_others: String  ## heading over other characters' clips that are not on this model yet
@export var origin_own: String  ## second column for a clip of this character
@export var origin_stock: String  ## second column for a stock clip
@export var origin_other_format: String  ## %s = the owner's character id
@export var playing_now_text: String  ## second column for the clip the moment plays now
@export var use_button: String
@export var good_button: String
@export var wrong_button: String
@export var note_hint: String  ## grey text inside the empty note box
@export var swap_saved_format: String  ## %s moment label, %s clip
@export var good_saved_format: String  ## %s moment label, %s clip
@export var wrong_saved_format: String  ## %s moment label
@export var wrong_needs_note_text: String
@export var pick_clip_text: String
@export var cannot_swap_format: String  ## %s = the reason
@export var not_on_model_format: String  ## %s clip, %s owner
@export var scratch_note: String  ## added when the write went to a scratch copy
@export var confirm_title: String
@export var confirm_format: String  ## %s moment label, %s clip
@export var confirm_ok: String
@export var tick_hint: String  ## tooltip of the tick on a moment marked good
## Moments whose clip plays round and round while the moment is selected (a stagger loop).
@export var looping_ids: Array[StringName] = []
## Where things are read and written. Skins are changed in place; notes go to pipeline/<character>/review.json.
## Scratch mode (the workshop's capture options) writes under scratch_dir instead and never touches the real files.
@export var skins_dir: String
@export var review_path_format: String  ## %s = the character id
@export var profiles_dir: String
@export var pipeline_dir: String
@export var scratch_dir: String

@export_group("Sizes and colours")
@export var left_width: int
## Width of the "n of m" column of the left list, so a long name never pushes it out.
@export var left_count_width: int
## How the right column is shared between the moment list and the clip list (stretch ratios).
@export var moments_share: int
@export var clips_share: int
## The clip list's columns: clip, where it comes from.
@export var clip_column_ratios: PackedInt32Array = PackedInt32Array()
## Height of the note box, in pixels.
@export var note_height: int
## The tick next to a moment marked good.
@export var tick_color: Color = Color.WHITE
@export var tick_thickness: int
## How strongly a button (and the selected row) is tinted with the heading colour when hovered or pressed, 0..1.
@export var button_hover_alpha: float
## A clip that is not on this model (listed for information, cannot be picked).
@export var unavailable_color: Color = Color.WHITE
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

@export_group("Shared moves")
## The shared move library part of the right column (tools/viewer/workshop_shared.gd).
@export var shared_heading: String
@export var shared_any_text: String  ## the "no filter" entry of the moment, weapon and body type pickers
@export var shared_filter_hint: String  ## tooltip over the three pickers
@export var shared_set_label: String  ## text in front of the set picker
@export var shared_apply_set_button: String
@export var shared_use_move_button: String  ## applies the one move picked in the list to the selected moment
@export var shared_pick_text: String  ## shown when a button is pressed without a pick
@export var shared_empty_text: String  ## the list when no catalog move fits the filters
@export var shared_count_format: String  ## %d = how many moves fit the filters
@export var shared_running_text: String
@export var shared_failed_text: String
@export var shared_dialog_title: String
@export var shared_dialog_write: String  ## the confirm button that does the real write
@export var shared_dialog_close: String
@export var shared_done_text: String
@export var shared_move_hint_format: String  ## %s = the move's note line shown under the list
@export var shared_script: String  ## the tool the buttons run, from the project folder
@export var shared_godot_bin: String  ## used for GODOT_BIN only when the shell has none
@export var shared_dialog_size: Vector2i = Vector2i.ZERO
@export var shared_list_share: int  ## stretch of the move list in the right column
@export var shared_column_ratios: PackedInt32Array = PackedInt32Array()
@export var shared_dialog_font_size: int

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
	out.append_array(_validate_review_part())
	if refresh_script.is_empty():
		out.append("workshop look %s: refresh_script is empty" % id)
	out.append_array(_validate_shared_part())
	return out


## The checks for the shared move part.
func _validate_shared_part() -> Array[String]:
	var out: Array[String] = []
	for pair in [["shared_heading", shared_heading], ["shared_any_text", shared_any_text],
			["shared_filter_hint", shared_filter_hint], ["shared_set_label", shared_set_label],
			["shared_apply_set_button", shared_apply_set_button], ["shared_use_move_button", shared_use_move_button],
			["shared_pick_text", shared_pick_text], ["shared_empty_text", shared_empty_text],
			["shared_running_text", shared_running_text], ["shared_failed_text", shared_failed_text],
			["shared_dialog_title", shared_dialog_title], ["shared_dialog_write", shared_dialog_write],
			["shared_dialog_close", shared_dialog_close], ["shared_done_text", shared_done_text],
			["shared_script", shared_script], ["shared_godot_bin", shared_godot_bin]]:
		if String(pair[1]).strip_edges().is_empty():
			out.append("workshop look %s: %s is empty" % [id, pair[0]])
	for pair in [["shared_count_format", shared_count_format], ["shared_move_hint_format", shared_move_hint_format]]:
		if not "%" in String(pair[1]):
			out.append("workshop look %s: %s needs a %% for what it shows" % [id, pair[0]])
	if shared_dialog_size.x <= 0 or shared_dialog_size.y <= 0 or shared_list_share <= 0 or shared_dialog_font_size <= 0:
		out.append("workshop look %s: the shared move sizes must be above 0" % id)
	if shared_column_ratios.size() != 2:  # tune-ok
		out.append("workshop look %s: the shared move list has 2 column ratios" % id)
	return out


## The checks for the clip swap and note part.
func _validate_review_part() -> Array[String]:
	var out: Array[String] = []
	for pair in [["clips_heading_format", clips_heading_format], ["swap_saved_format", swap_saved_format],
			["good_saved_format", good_saved_format], ["wrong_saved_format", wrong_saved_format],
			["cannot_swap_format", cannot_swap_format], ["not_on_model_format", not_on_model_format],
			["confirm_format", confirm_format], ["origin_other_format", origin_other_format]]:
		if not "%s" in String(pair[1]):
			out.append("workshop look %s: %s needs a %%s for the name it shows" % [id, pair[0]])
	for pair in [["clips_empty_text", clips_empty_text], ["group_own", group_own], ["group_stock", group_stock],
			["group_others", group_others], ["origin_own", origin_own], ["origin_stock", origin_stock],
			["playing_now_text", playing_now_text], ["use_button", use_button], ["good_button", good_button],
			["wrong_button", wrong_button], ["note_hint", note_hint], ["wrong_needs_note_text", wrong_needs_note_text],
			["pick_clip_text", pick_clip_text], ["scratch_note", scratch_note], ["confirm_title", confirm_title],
			["confirm_ok", confirm_ok], ["tick_hint", tick_hint], ["skins_dir", skins_dir],
			["review_path_format", review_path_format], ["profiles_dir", profiles_dir], ["pipeline_dir", pipeline_dir],
			["scratch_dir", scratch_dir]]:
		if String(pair[1]).strip_edges().is_empty():
			out.append("workshop look %s: %s is empty" % [id, pair[0]])
	if not review_path_format.contains("%s"):
		out.append("workshop look %s: review_path_format needs a %%s for the character id" % id)
	for pair in [["left_count_width", left_count_width], ["moments_share", moments_share], ["clips_share", clips_share],
			["note_height", note_height], ["tick_thickness", tick_thickness]]:
		if int(pair[1]) <= 0:
			out.append("workshop look %s: %s must be above 0" % [id, pair[0]])
	if clip_column_ratios.size() != 2:  # tune-ok
		out.append("workshop look %s: the clip list has 2 column ratios" % id)
	for r in clip_column_ratios:
		if r <= 0:
			out.append("workshop look %s: a column ratio must be above 0" % id)
	if button_hover_alpha <= 0.0 or button_hover_alpha > 1.0:  # tune-ok
		out.append("workshop look %s: button_hover_alpha must be above 0 and at most 1" % id)
	if tick_color.a <= 0.0 or unavailable_color.a <= 0.0:
		out.append("workshop look %s: tick_color and unavailable_color must be visible" % id)
	for l in looping_ids:
		if not moment_ids.has(l):
			out.append("workshop look %s: looping moment '%s' is not in the moment list" % [id, l])
	return out
