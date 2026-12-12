extends GdUnitTestSuite


func test_theme_has_button_normal_style() -> void:
	var theme := load("res://content/ui/ui_theme.tres") as Theme
	assert_object(theme).is_not_null()
	assert_bool(theme.has_stylebox("normal", "Button")).is_true()


func test_apply_sets_theme_on_control() -> void:
	var c: Control = auto_free(Control.new())
	UiTheme.apply(c)
	assert_object(c.theme).is_not_null()
