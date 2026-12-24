extends GdUnitTestSuite
## The name of a move and the short notes stand on their own box over a bright arena: they must be readable there.
## 4.5 is the usual limit for text against what is behind it (WCAG AA), a test limit and not a game number.

const HUD_PATH := "res://content/presentation/battle_hud.tres"
const READABLE := 4.5


func _light(c: Color) -> float:
	var linear := c.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _contrast(a: Color, b: Color) -> float:
	return (maxf(_light(a), _light(b)) + 0.05) / (minf(_light(a), _light(b)) + 0.05)


func test_the_move_name_and_notes_can_be_read_over_a_white_and_a_black_arena() -> void:
	var hud: HudConfig = load(HUD_PATH)
	for box: Color in [hud.banner_color, hud.toast_color]:
		for arena: Color in [Color.WHITE, Color.BLACK]:
			var behind := arena.lerp(Color(box, 1.0), box.a)
			assert_float(_contrast(hud.text_color, behind)).override_failure_message(
					"text %s on box %s over %s" % [hud.text_color, box, arena]).is_greater_equal(READABLE)
