extends GdUnitTestSuite
## The workshop's reading of the board file: the rows for a skin come out in the look's order with the right
## marks, the complete count and colour class are right, and the real pipeline/board.json loads.

const Board := preload("res://tools/viewer/workshop_board.gd")
const LOOK_PATH := "res://content/presentation/workshop_look.tres"
const REAL_BOARD := "res://pipeline/board.json"


func _look() -> WorkshopLook:
	return load(LOOK_PATH) as WorkshopLook


## A board record with the ten board moments filled by `clip` as own, then edited by `edits` (moment -> entry).
func _record(edits: Dictionary = {}, other_moves: Dictionary = {}) -> Dictionary:
	var moments := {}
	for key in WorkshopLook.BOARD_KEYS:
		moments[String(key)] = {"clip": "custom/" + String(key), "via": "x", "status": "own"}
	for key in edits:
		moments[key] = edits[key]
	return {"id": "test_default", "character": "test", "moments": moments, "other_moves": other_moves}


func _row(rows: Array[Dictionary], id: StringName) -> Dictionary:
	for r in rows:
		if r["id"] == id:
			return r
	return {}


func test_rows_follow_the_looks_order_and_leave_out_absent_optional_moments() -> void:
	var rows := Board.rows_for(_record(), _look(), null)
	var ids: Array[StringName] = []
	for r in rows:
		ids.append(r["id"])
	assert_bool(ids.has(&"assist")).is_false()
	assert_bool(ids.has(&"signature")).is_false()
	assert_int(ids.find(&"idle")).is_less(ids.find(&"basic"))
	assert_int(ids.find(&"ultimate")).is_less(ids.find(&"light_hit"))


func test_an_extra_move_shows_when_the_character_has_one() -> void:
	var rows := Board.rows_for(_record({}, {"test_assist": ["custom/Assist"]}), _look(), null)
	var row := _row(rows, &"assist")
	assert_str(row["clip"]).is_equal("custom/Assist")
	assert_str(row["status"]).is_equal("own")


func test_board_marks_are_kept_and_a_same_clip_names_the_other_moment() -> void:
	var rec := _record({
		"light": {"clip": "custom/basic", "via": "x", "status": "same", "same_as": "basic"},
		"ultimate": {"clip": "", "via": "", "status": "missing"},
		"heavy": {"clip": "stock/Stock_Slam", "via": "x", "status": "borrowed", "from": "stock library"},
	})
	var rows := Board.rows_for(rec, _look(), null)
	assert_str(_row(rows, &"light")["status"]).is_equal("same")
	assert_str(_row(rows, &"light")["same_as"]).is_equal("Basic attack")
	assert_str(_row(rows, &"ultimate")["status"]).is_equal("missing")
	assert_str(_row(rows, &"heavy")["from"]).is_equal("stock library")


func test_a_moment_from_the_skin_table_is_own_borrowed_same_or_missing() -> void:
	var skin := SkinData.new()
	skin.moments = {&"entrance": &"custom/ready", &"revive": &"stock/Stock_Revive", &"victory": &"custom/Win"}
	var rows := Board.rows_for(_record(), _look(), skin)
	assert_str(_row(rows, &"entrance")["status"]).is_equal("same")  # the same clip as the ready pose
	assert_str(_row(rows, &"entrance")["same_as"]).is_equal("Ready pose")
	assert_str(_row(rows, &"revive")["status"]).is_equal("borrowed")
	assert_str(_row(rows, &"victory")["status"]).is_equal("own")
	assert_str(_row(rows, &"stagger_loop")["status"]).is_equal("missing")


func test_the_count_and_colour_class() -> void:
	var all_own := Board.summarize(Board.rows_for(_record(), _look(), SkinData.new()))
	assert_str(all_own["summary"]).is_equal("some_missing")  # the skin table has no entrance, revive ...
	var skin := SkinData.new()
	for moment in SkinData.MOMENTS:
		skin.moments[moment] = StringName("custom/m_" + String(moment))
	var full := Board.summarize(Board.rows_for(_record(), _look(), skin))
	assert_str(full["summary"]).is_equal("all_own")
	assert_int(full["filled"]).is_equal(full["total"])
	var shared := Board.summarize(Board.rows_for(_record({"light": {"clip": "custom/basic", "status": "same", "same_as": "basic"}}), _look(), skin))
	assert_str(shared["summary"]).is_equal("some_shared")
	var short := Board.summarize(Board.rows_for(_record({"heavy": {"clip": "", "status": "missing"}}), _look(), skin))
	assert_str(short["summary"]).is_equal("some_missing")
	assert_int(short["filled"]).is_equal(short["total"] - 1)


func test_find_skin_takes_a_character_id_too() -> void:
	var skins := [{"id": "welt_default"}, {"id": "sonic_shadow"}]
	assert_str(Board.find_skin(skins, "welt")["id"]).is_equal("welt_default")
	assert_str(Board.find_skin(skins, "sonic_shadow")["id"]).is_equal("sonic_shadow")
	assert_bool(Board.find_skin(skins, "nobody").is_empty()).is_true()


func test_a_missing_or_broken_board_file_gives_a_message_and_no_skins() -> void:
	var gone := Board.load_board("res://pipeline/no_such_board.json")
	assert_array(gone["skins"]).is_empty()
	assert_str(gone["error"]).contains("tools/pipeline.sh board")


func test_the_real_board_loads_and_every_skin_gets_rows() -> void:
	var loaded := Board.load_board(REAL_BOARD)
	assert_str(loaded["error"]).is_empty()
	assert_array(loaded["skins"]).is_not_empty()
	for rec in loaded["skins"]:
		var rows := Board.rows_for(rec, _look(), null)
		assert_bool(rows.size() >= _look().slot_count() - _look().optional_ids.size()).is_true()
