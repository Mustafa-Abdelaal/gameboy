class_name UiTheme
extends RefCounted
## The one shared look (buttons, tabs, inputs) lives in content/ui/ui_theme.tres. Set it on a
## screen's root Control (or a popup Window); children inherit it. Not project-wide on purpose.

const THEME := preload("res://content/ui/ui_theme.tres")


static func apply(node: Node) -> void:
	node.set("theme", THEME)
