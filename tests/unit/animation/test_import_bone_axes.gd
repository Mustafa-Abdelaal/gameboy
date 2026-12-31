extends GdUnitTestSuite
## tools/anim/import_clip.gd turns helper-bone positions and scales from the file's bone axes into ours.
## Copied as they were, Welt's twist bones, hair and coat flew off in his victory clip.

const Tool := preload("res://tools/anim/import_clip.gd")


func test_offset_keeps_its_place_in_the_world() -> void:
	var theirs := Quaternion.from_euler(Vector3(0.4, 1.2, -0.3))
	var ours := Quaternion.from_euler(Vector3(-1.1, 0.2, 2.0))
	var offset := Vector3(0.12, -0.03, 0.05)
	var turned := Tool.axes_turn(ours, theirs) * offset
	assert_vector(ours * turned).is_equal_approx(theirs * offset, Vector3.ONE * 0.0001)
	assert_bool(turned.is_equal_approx(offset)).is_false()


func test_same_axes_change_nothing() -> void:
	var q := Quaternion.from_euler(Vector3(0.4, 1.2, -0.3))
	var v := Vector3(0.12, -0.03, 0.05)
	assert_vector(Tool.axes_turn(q, q) * v).is_equal_approx(v, Vector3.ONE * 0.0001)


func test_scale_follows_its_axis() -> void:
	# our x is the file's y (a quarter turn about z), so the two scales swap and stay positive
	var turn := Tool.axes_turn(Quaternion(Vector3.BACK, PI / 2.0), Quaternion.IDENTITY)
	assert_vector(Tool.turned_scale(turn, Vector3(2.0, 3.0, 4.0))).is_equal_approx(Vector3(3.0, 2.0, 4.0), Vector3.ONE * 0.0001)
