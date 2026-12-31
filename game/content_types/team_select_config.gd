class_name TeamSelectConfig
extends Resource
## Sizes, colours and times of the team select's parts (roster grid, hero view, hero info).
## Values: content/ui/team_select.tres. Gold ("selected") and the text colours come from UiStyle.

const PATH := "res://content/ui/team_select.tres"
static var _cached: TeamSelectConfig

@export var font: Font
## Model scenes that are stand-in dummies: heroes wearing one come after the finished heroes.
@export var dummy_models: Array[PackedScene] = []

@export_group("Panels")
@export var panel_color: Color
@export var panel_border: Color
@export var panel_border_width: int = 0
@export var corner_radius: int = 0
@export var padding: int = 0
@export var row_gap: int = 0
@export var button_height: float = 0.0

@export_group("Roster")
@export var columns: int = 0
@export var tile_size: Vector2
@export var tile_gap: int = 0
## Empty edge around the grid, so the focus brackets are not cut off.
@export var grid_padding: int = 0
@export var name_font_size: int = 0
@export var badge_side: float = 0.0
@export var element_side: float = 0.0
@export var picked_border_width: int = 0
@export var focus_border_width: int = 0
@export var focus_gap: float = 0.0
@export var focus_corner_length: float = 0.0
@export var weapon_tile_size: Vector2
## The dark strip at the bottom of a weapon tile: stars and class, then the name on up to two lines.
@export var weapon_strip_height: float = 0.0
## How much of the element's colour the lower part of a tile takes (0 to 1).
@export var tile_tint: float = 0.0
@export var tile_name_height: float = 0.0
## Every hero's face, brows to chin, is this tall in a tile, and its middle sits this far under the tile's top.
@export var face_size: float = 0.0
@export var face_middle: float = 0.0
## How far a badge sits inside the tile's corner.
@export var badge_inset: float = 0.0
## How strongly a tile lights up at the moment it is picked (0 to 1).
@export var tile_flash: float = 0.0
@export var blocked_opacity: float = 0.0
@export var shake_distance: float = 0.0
@export var shake_time: float = 0.0

@export_group("Filter chips")
@export var chip_size: Vector2
@export var chip_gap: int = 0
@export var chip_icon_side: float = 0.0
## How light the chip in use is behind its icon (0 to 1).
@export var chip_on_light: float = 0.0
@export var filter_button_size: Vector2  ## the "Filter" button
@export var filter_tag_size: Vector2  ## the chosen filter's icon with its x, beside the button
@export var filter_tag_icon_side: float = 0.0
@export var filter_sheet_drop: float = 0.0  ## gap between the button and the sheet under it
@export var filter_caption_width: float = 0.0  ## room for "Element" and "Class" before the chips

@export_group("Looks panel")
## How much the rest of the screen darkens while the looks panel is open (0 to 1).
@export var look_dim: float = 0.0
@export var look_portrait: float = 0.0
## Top and bottom edge of the panel and model where the picker brings its own.
@export var look_margin: float = 0.0

@export_group("Hero view")
@export var view_element_side: float = 0.0
@export var view_size: Vector2
## Seconds the highlight must rest before the model is built.
@export var model_rest_time: float = 0.0
@export var model_fade_time: float = 0.0
@export var standin_side: float = 0.0
## Where the view swaps heroes (team select): the highlight's rest before the next hero is made, the
## seconds the two take to change places, and how far they slide.
@export var swap_rest_time: float = 0.0
@export var swap_time: float = 0.0
@export var swap_slide: float = 0.0
## Another look of the same hero: how white the figure flashes (1 = plain white) and how long it takes to fade.
@export var look_flash: float = 0.0
@export var look_flash_time: float = 0.0
## Picture shown for a hero without a portrait; %s is the hero id.
@export var splash_path: String
@export var view_name_font_size: int = 0
@export var drag_degrees_per_pixel: float = 0.0
@export var stick_degrees_per_second: float = 0.0
@export var stick_deadzone: float = 0.0

@export_group("Squad places")
@export var place_size: Vector2
@export var small_place_side: float = 0.0
@export var place_portrait: float = 0.0
@export var small_place_portrait: float = 0.0
## The same two for a face in a squad place.
@export var place_face_size: float = 0.0
@export var place_face_middle: float = 0.0
## The number in an empty front place.
@export var place_mark_font_size: int = 0
## A hero arriving grows from this scale in this many seconds.
@export var place_pop_scale: float = 0.0
@export var place_pop_time: float = 0.0
## One pulse of the gold edge of the place the next hero goes to, and how faint it gets.
@export var target_pulse_time: float = 0.0
@export var target_pulse_low: float = 0.0

@export_group("Screen")
## How close the hero stands (1 = the whole body, more = seen from about the thigh up).
@export var stage_closeness: float = 0.0
## How much of the hero's element colour the background takes (0 to 1).
@export var backdrop_share: float = 0.0
## The tiles pop in one after another, this far apart, all started within `pop_total` seconds.
@export var pop_stagger: float = 0.0
@export var pop_total: float = 0.0
## Start brightens once when the squad is full.
@export var start_flash: float = 0.0
@export var start_flash_time: float = 0.0
## The battle line's subtitle over the model: its width and how far it sits above the view's bottom.
@export var subtitle_width: float = 0.0
@export var subtitle_bottom: float = 0.0

@export_group("Hero info")
@export var info_width: float = 0.0
@export var heading_font_size: int = 0
@export var body_font_size: int = 0
@export var caption_font_size: int = 0
## The coloured line down the left side of the info panel.
@export var info_edge_width: int = 0
## Space beside the text in a leaning box (stat boxes, tags).
@export var slant_box_side: float = 0.0
@export var stat_box_height: float = 0.0
@export var kind_width: float = 0.0
@export var details_scroll_step: int = 0
## The full kit text (CharacterPanel): the portrait and the picture beside each move.
@export var kit_portrait_side: float = 0.0
@export var kit_icon_side: float = 0.0
## The last lines fade out over this height while there is more to scroll to.
@export var kit_more_fade: float = 0.0

@export_group("Characters page")
## How close the hero stands, and the free space above the head (share of the view's height): the page's view reaches
## up behind the filter chips.
@export var page_closeness: float = 0.0
@export var page_headroom: float = 0.0
## Wide hair and wings melt away over this share of the view's width at both sides.
@export var page_side_fade: float = 0.0
## How visible the hero stays behind the open kit text.
@export var page_details_dim: float = 0.0
## From one line to the next on a weapon tile.
@export var weapon_line_height: float = 0.0


## After a content reload: the next call reads the new file (Content.reload).
static func forget() -> void:
	_cached = null


static func get_config() -> TeamSelectConfig:
	if _cached == null:
		_cached = load(PATH) as TeamSelectConfig
	return _cached


## The navy panel with a border, as cards, tiles and panels use it.
func panel_box(border: Color, width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = panel_color
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(corner_radius)
	box.set_content_margin_all(padding)
	return box


## The same box leaning like everything else on the menus, for a word or a number. The text stays upright.
func slant_box(border: Color, width: int) -> StyleBoxFlat:
	var box := panel_box(border, width)
	box.skew.x = UiStyle.get_style().slant
	box.content_margin_left = slant_box_side
	box.content_margin_right = slant_box_side
	return box
