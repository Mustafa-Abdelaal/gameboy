extends RefCounted
## The shared move library part of the workshop (right column, under the clip list).
## A filter over content/shared_moves/catalog.tres (moment, weapon, body type), the catalog moves that fit, a set picker and
## two buttons: "Apply whole set" and "Use this move". Both run tools/anim/apply_move_set.sh as a dry run first and show what
## would change in a popup; only the popup's confirm button runs it again with --write.
## All words, sizes and the tool's path come from WorkshopLook (content/presentation/workshop_look.tres).

const CATALOG_PATH := "res://content/shared_moves/catalog.tres"
const SETS_PATH := "res://content/shared_moves/sets.tres"

var _look: WorkshopLook
var _catalog: SharedMoveCatalog
var _sets: SharedMoveSets
var _moment_pick: OptionButton
var _weapon_pick: OptionButton
var _body_pick: OptionButton
var _set_pick: OptionButton
var _tree: Tree
var _count: Label
var _note: Label
var _use_move: Button
var _dialog: ConfirmationDialog
var _dialog_text: TextEdit
var _character := ""
var _moment: StringName = &""
var _body: StringName = &""
var _pending_spec := ""  # what the open popup would write
var _extra_args := ""  # e.g. --skin / --lib for a scratch copy (capture and tests)
var _moves: Array[SharedMove] = []
var _host: Node
var _report: Callable  # called with a line of text for the workshop's result label


## Builds the panel inside `parent`. `report` takes one String. `extra_args` is added to every tool call.
func build(parent: Control, look: WorkshopLook, host: Node, heading: Label, report: Callable, extra_args := "") -> void:
	_look = look
	_host = host
	_report = report
	_extra_args = extra_args
	_catalog = load(CATALOG_PATH) as SharedMoveCatalog
	_sets = load(SETS_PATH) as SharedMoveSets
	parent.add_child(heading)
	heading.text = look.shared_heading
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", look.row_gap)
	filters.tooltip_text = look.shared_filter_hint
	parent.add_child(filters)
	_moment_pick = _picker(filters, _catalog.moments if _catalog != null else [])
	_weapon_pick = _picker(filters, _catalog.weapons if _catalog != null else [])
	_body_pick = _picker(filters, _body_types())
	_count = Label.new()
	_count.add_theme_color_override("font_color", look.muted_color)
	parent.add_child(_count)
	_tree = Tree.new()
	_tree.columns = 2
	_tree.hide_root = true
	_tree.hide_folding = true
	_tree.select_mode = Tree.SELECT_ROW
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.size_flags_stretch_ratio = look.shared_list_share
	for c in 2:
		_tree.set_column_expand(c, true)
		_tree.set_column_expand_ratio(c, look.shared_column_ratios[c])
		_tree.set_column_clip_content(c, true)
	_tree.item_selected.connect(_on_picked)
	parent.add_child(_tree)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", look.muted_color)
	parent.add_child(_note)
	_use_move = Button.new()
	_use_move.text = look.shared_use_move_button
	_use_move.focus_mode = Control.FOCUS_NONE
	_use_move.disabled = true
	_use_move.pressed.connect(_on_use_move)
	parent.add_child(_use_move)
	var set_row := HBoxContainer.new()
	set_row.add_theme_constant_override("separation", look.row_gap)
	parent.add_child(set_row)
	var set_label := Label.new()
	set_label.text = look.shared_set_label
	set_row.add_child(set_label)
	_set_pick = OptionButton.new()
	_set_pick.focus_mode = Control.FOCUS_NONE
	_set_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _sets != null:
		for s in _sets.sets:
			_set_pick.add_item(String(s.id))
			_set_pick.set_item_tooltip(_set_pick.item_count - 1, s.description)
	set_row.add_child(_set_pick)
	var apply := Button.new()
	apply.text = look.shared_apply_set_button
	apply.focus_mode = Control.FOCUS_NONE
	apply.pressed.connect(_on_apply_set)
	set_row.add_child(apply)
	_build_dialog()
	for p in [_moment_pick, _weapon_pick, _body_pick]:
		(p as OptionButton).item_selected.connect(func(_i: int) -> void: refresh())
	refresh()


## The workshop tells the panel which character and moment are selected. The moment filter follows the moment. The body
## type filter stays on Any until the owner sets it (most moves are only measured on their own body type so far).
func set_context(character: String, moment: StringName, body_type: StringName) -> void:
	var changed := character != _character or moment != _moment
	_character = character
	_moment = moment
	_body = body_type
	if changed:
		_select_in(_moment_pick, String(moment))
		refresh()


func refresh() -> void:
	_tree.clear()
	_use_move.disabled = true
	_note.text = ""
	if _catalog == null:
		return
	_moves = _catalog.filter(_value(_moment_pick), _value(_weapon_pick), _value(_body_pick))
	_count.text = _look.shared_count_format % _moves.size() if not _moves.is_empty() else _look.shared_empty_text
	var root := _tree.create_item()
	for i in _moves.size():
		var m := _moves[i]
		var item := _tree.create_item(root)
		item.set_text(0, m.display_name)
		item.set_text(1, "%s, %s, %s" % [m.source, m.weapon, m.source_body])
		item.set_custom_color(1, _look.muted_color)
		item.set_metadata(0, i)


# =====================================================================
func _picker(parent: Control, values: Array) -> OptionButton:
	var p := OptionButton.new()
	p.focus_mode = Control.FOCUS_NONE
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_item(_look.shared_any_text)
	for v in values:
		p.add_item(String(v))
	parent.add_child(p)
	return p


func _body_types() -> Array:
	var seen := {}
	if _catalog != null:
		for m in _catalog.moves:
			if m == null:
				continue
			seen[m.source_body] = true
			for b in m.body_types:
				seen[StringName(b)] = true
	var out: Array = seen.keys()
	out.sort()
	return out


func _value(p: OptionButton) -> StringName:
	return &"" if p.selected <= 0 else StringName(p.get_item_text(p.selected))


func _select_in(p: OptionButton, text: String) -> void:
	for i in p.item_count:
		if p.get_item_text(i) == text:
			p.select(i)
			return
	p.select(0)


func _picked_move() -> SharedMove:
	var item := _tree.get_selected()
	if item == null or item.get_metadata(0) == null:
		return null
	return _moves[int(item.get_metadata(0))]


func _on_picked() -> void:
	var m := _picked_move()
	_use_move.disabled = m == null or _character == "" or _moment == &""
	if m != null:
		_note.text = _look.shared_move_hint_format % (m.note if m.note != "" else m.display_name)


func _on_use_move() -> void:
	var m := _picked_move()
	if m == null or _moment == &"":
		_report.call(_look.shared_pick_text)
		return
	_dry_run("%s=%s" % [_moment, m.id])


func _on_apply_set() -> void:
	if _set_pick.item_count == 0:
		return
	_dry_run(_set_pick.get_item_text(_set_pick.selected))


## Capture and tests: picks the set by name and presses "Apply whole set".
func apply_set_named(set_id: String) -> void:
	for i in _set_pick.item_count:
		if _set_pick.get_item_text(i) == set_id:
			_set_pick.select(i)
	_on_apply_set()


func _build_dialog() -> void:
	_dialog = ConfirmationDialog.new()
	_dialog.title = _look.shared_dialog_title
	_dialog.ok_button_text = _look.shared_dialog_write
	_dialog.cancel_button_text = _look.shared_dialog_close
	_dialog.size = _look.shared_dialog_size
	_dialog.confirmed.connect(_on_write)
	_dialog_text = TextEdit.new()
	_dialog_text.editable = false
	_dialog_text.wrap_mode = TextEdit.LINE_WRAPPING_NONE
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "DejaVu Sans Mono", "monospace"])
	_dialog_text.add_theme_font_override("font", mono)
	_dialog_text.add_theme_font_size_override("font_size", _look.shared_dialog_font_size)
	_dialog_text.add_theme_color_override("font_readonly_color", _look.text_color)
	_dialog_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialog.add_child(_dialog_text)
	_host.add_child(_dialog)


## Runs the tool without --write and shows its table in the popup; the popup's confirm button writes.
func _dry_run(spec: String) -> void:
	if _character == "":
		_report.call(_look.shared_pick_text)
		return
	_report.call(_look.shared_running_text)
	var out := _run(spec, false)
	_report.call("")
	if out.code != 0 and out.text.strip_edges() == "":
		_report.call(_look.shared_failed_text)
		return
	_pending_spec = spec if out.code == 0 else ""
	_dialog.get_ok_button().disabled = out.code != 0
	_dialog_text.text = out.text
	_dialog.popup_centered(_look.shared_dialog_size)


func _on_write() -> void:
	if _pending_spec == "":
		return
	_report.call(_look.shared_running_text)
	var out := _run(_pending_spec, true)
	_pending_spec = ""
	_report.call(_look.shared_done_text if out.code == 0 else _look.shared_failed_text)
	_dialog_text.text = out.text
	_dialog.get_ok_button().disabled = true
	_dialog.popup_centered(_look.shared_dialog_size)


## Calls the shell tool, through wsl.exe when this is the Windows Godot. Returns {code, text}.
func _run(spec: String, write: bool) -> Dictionary:
	var root := ProjectSettings.globalize_path("res://").rstrip("/")
	var bin := _look.shared_godot_bin
	var wsl := OS.get_name() == "Windows"
	if wsl:
		root = "/mnt/%s%s" % [root.substr(0, 1).to_lower(), root.substr(2)]
	var command := "cd '%s' && GODOT_BIN=\"${GODOT_BIN:-%s}\" %s %s '%s'%s%s 2>&1" % [
		root, bin, _look.shared_script, _character, spec, " --write" if write else "",
		(" " + _extra_args) if _extra_args != "" else ""]
	var output := []
	var code := OS.execute("wsl.exe", ["sh", "-c", command], output, true) if wsl else OS.execute("sh", ["-c", command], output, true)
	return {"code": code, "text": "".join(output).replace("\r", "")}
