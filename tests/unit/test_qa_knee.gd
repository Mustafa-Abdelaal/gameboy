extends GdUnitTestSuite
## The clip check's knee rule (tools/anim/qa_library.gd): a knee folds backwards or not, however the whole leg is turned.

const Qa := preload("res://tools/anim/qa_library.gd")


func _backwards(leg_turn: Basis, bend_deg: float) -> bool:
	var upper := Vector3.DOWN
	var lower := Basis(Vector3.RIGHT, deg_to_rad(bend_deg)) * Vector3.DOWN
	return Qa.knee_backwards(leg_turn, Basis.IDENTITY, leg_turn * upper, leg_turn * lower)


func test_natural_bend_passes_however_the_leg_is_turned() -> void:
	for yaw: float in [0.0, 120.0, 180.0]:
		assert_bool(_backwards(Basis(Vector3.UP, deg_to_rad(yaw)), 90.0)).is_false()


func test_hyperextended_knee_fails_however_the_leg_is_turned() -> void:
	for yaw: float in [0.0, 120.0, 180.0]:
		assert_bool(_backwards(Basis(Vector3.UP, deg_to_rad(yaw)), -40.0)).is_true()
