class_name MenuGlyph
extends RefCounted
## The small white pictures beside the rows and tabs of the pause menu and Options, drawn here as SVG shapes,
## and the thin line under a row.

const SHAPES := {
	"play": '<path d="M7 4 L20 12 L7 20 Z" fill="#fff"/>',
	"again": '<path d="M19 12 A7 7 0 1 1 15 5.7"/><path d="M13 2 L17 6 L12 8"/>',
	"pad": '<rect x="2" y="7" width="20" height="11" rx="5"/><path d="M8 10.5 V14.5 M6 12.5 H10"/><circle cx="16" cy="12.5" r="1"/>',
	"gear": '<circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/><path d="M12 2 V6 M12 18 V22 M2 12 H6 M18 12 H22 M5 5 L8 8 M16 16 L19 19 M19 5 L16 8 M8 16 L5 19"/>',
	"flag": '<path d="M6 22 V3 M6 4 H19 L15 8.5 L19 13 H6"/>',
	"picture": '<rect x="3" y="4" width="18" height="13" rx="1"/><path d="M8 21 H16 M12 17 V21"/>',
	"sound": '<path d="M3 9 H7 L12 4 V20 L7 15 H3 Z"/><path d="M15 9 A4 4 0 0 1 15 15 M18 6 A8 8 0 0 1 18 18"/>',
	"comfort": '<path d="M12 21 C-3 11 5 -1 12 7 C19 -1 27 11 12 21 Z"/>',
	"close": '<path d="M5 5 L19 19 M19 5 L5 19"/>',
	"coin": '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6.5"/><path d="M12 8.5 V15.5"/>',
	"sword": '<path d="M20 4 L19 9 L10 18 L6 14 L15 5 Z M5 13 L11 19 M7.5 16.5 L4 20"/>',
}
const BOX := 24.0  # the shapes' own size

static var _made := {}


static func texture(shape: String, size: int) -> Texture2D:
	var key := "%s %d" % [shape, size]
	if not _made.has(key):
		var picture := Image.new()
		picture.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" fill="none" '
				+ 'stroke="#fff" stroke-width="2" stroke-linejoin="round">%s</svg>' % SHAPES[shape], size / BOX)
		_made[key] = ImageTexture.create_from_image(picture)
	return _made[key]


## Puts the picture on `button`, dark while the gold bar is on it like the words are.
static func dress(button: Button, shape: String, size: int) -> void:
	var style := UiStyle.get_style()
	button.icon = texture(shape, size)
	button.add_theme_constant_override("h_separation", size / 2)  # tune-ok
	var tint := func(color: Color) -> void:
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			button.add_theme_color_override("icon_%s_color" % state, color)
	tint.call(style.text_main)
	button.focus_entered.connect(tint.bind(style.highlight_text))
	button.focus_exited.connect(tint.bind(style.text_main))


## A thin line along the bottom of `row`.
static func line_under(row: Control) -> void:
	var config := Content.registry.options()
	row.draw.connect(func() -> void:
		row.draw_rect(Rect2(0.0, row.size.y - config.line_height, row.size.x, config.line_height), config.line_color))
