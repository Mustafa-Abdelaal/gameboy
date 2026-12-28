extends GdUnitTestSuite
## The gold mark that travels over a grid, and the leaning shape it and the tiles share.


func test_the_mark_travels_and_arrives_within_its_time() -> void:
	var box: Control = auto_free(Control.new())
	add_child(box)
	var mark := GridMark.new()
	box.add_child(mark)
	var tiles: Array[Control] = []
	for i in 2:
		var tile := Control.new()
		tile.position = Vector2(200.0 * i, 0.0)
		tile.size = Vector2(120, 140)
		box.add_child(tile)
		tiles.append(tile)
	mark.go_to(tiles[0])
	await await_idle_frame()
	mark.go_to(tiles[1])
	assert_bool(mark.is_travelling()).is_true()
	await await_millis(int(UiStyle.get_style().highlight_time * 1000.0) + 150)
	assert_bool(mark.is_travelling()).is_false()
	assert_vector(mark._now.position).is_equal(tiles[1].position)


func test_the_leaning_shape_leaves_two_corners_out() -> void:
	var box := Rect2(0, 0, 100, 100)
	assert_bool(Slant.has(box, Vector2(50, 50))).is_true()
	assert_bool(Slant.has(box, Vector2(1, 1))).is_false()
	assert_bool(Slant.has(box, Vector2(99, 99))).is_false()
	assert_bool(Slant.has(box, Vector2(98, 1))).is_true()
