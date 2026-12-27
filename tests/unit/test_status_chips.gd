extends GdUnitTestSuite
## The shared status icon row: one icon per status, at most `most`, then "+2" for the rest.

const MOST := 5


func _row() -> StatusChips:
	var config: BattlePresentationConfig = load("res://content/presentation/battle_presentation.tres")
	var row: StatusChips = auto_free(StatusChips.new())
	row.setup(config, config.hud.card_status_size, MOST)
	add_child(row)
	return row


func _statuses(count: int) -> Array[ActiveStatus]:
	var effect: StatusEffect = load("res://content/statuses/placeholder_bleed.tres")
	var list: Array[ActiveStatus] = []
	for i in count:
		list.append(ActiveStatus.new(effect, null, 0))
	return list


func test_more_than_fit_end_in_plus_two() -> void:
	var row := _row()
	row.show_list(_statuses(MOST + 2))
	assert_int(row.chip_count()).is_equal(MOST + 2)
	assert_int(row.get_child_count()).is_equal(MOST + 1)
	assert_str((row.get_child(MOST) as StatusIcon).more_text).is_equal("+2")
	assert_int((row.get_child(0) as StatusIcon).turns).is_greater(0)


func test_as_many_as_fit_have_no_plus() -> void:
	var row := _row()
	row.show_list(_statuses(MOST))
	assert_int(row.get_child_count()).is_equal(MOST)
	assert_str((row.get_child(MOST - 1) as StatusIcon).more_text).is_empty()


func test_every_status_has_a_picture() -> void:
	var icons := StatusIcons.get_icons()
	for file in ResourceLoader.list_directory("res://content/statuses"):
		var effect := load("res://content/statuses/" + file) as StatusEffect
		if effect != null:
			assert_object(icons.picture_of(effect)).override_failure_message("no picture for " + file).is_not_null()
