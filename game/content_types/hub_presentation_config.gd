class_name HubPresentationConfig
extends Resource
## How the run hub looks: the compact node map strip, the 3D board seen from above, the bench
## cards and the shop window. Presentation only: nothing here changes the rules. The values live in
## content/presentation/hub_presentation.tres. Sizes are in design pixels (1920x1080 at 16:9).

@export var id: StringName

@export_group("Layout")
## Height of the node map strip at the top.
@export var map_strip_height: float
@export var section_gap: int

@export_group("Map strip")
@export var map_column_width: float
@export var map_row_height: float
@export var map_button_size: Vector2
@export var map_font_size: int
@export var map_link_width: float

@export_group("Board camera and light")
## 0 looks straight along the ground, 90 straight down. The hub looks down at 55 to 70.
@export var camera_pitch_degrees: float
@export var camera_distance: float
@export var camera_fov: float
## Width over height of the board below which the view keeps its width instead of its height.
@export var board_min_aspect: float
## Added to the middle of the board to get the point the camera looks at.
@export var camera_target: Vector3
@export var sun_energy: float
@export var sun_angle_degrees: Vector3
@export var ambient_color: Color
@export var ambient_energy: float
@export var board_background_color: Color
@export var floor_color: Color

@export_group("Board tiles and heroes")
@export var tile_size: float
@export var tile_gap: float
@export var tile_thickness: float
## Distance between the middles of the front row and the back row.
@export var row_gap: float
## Free space between the end of the rows and the support tile.
@export var support_gap: float
@export var hero_scale: float
## Turn of a hero around the up axis (0 faces away from the camera, 180 faces it).
@export var hero_yaw_degrees: float
## How far in front of a tile (towards the camera) its name tag is anchored.
@export var tag_front_offset: float
@export var tile_front_color: Color
@export var tile_back_color: Color
@export var tile_support_color: Color
@export var tile_hover_color: Color
@export var tile_selected_color: Color
@export var tile_valid_color: Color
## How much brighter an occupied tile is than an empty one (0 to 1).
@export var tile_empty_dim: float
@export var tag_font_size: int
@export var caption_font_size: int
@export var caption_color: Color

@export_group("Cards")
@export var bench_card_size: Vector2
@export var shop_card_size: Vector2
@export var icon_size: float
@export var card_font_size: int
@export var card_small_font_size: int
@export var card_color: Color
@export var card_empty_color: Color
@export var card_selected_color: Color
@export var card_corner_radius: int

@export_group("Text and effects")
@export var title_font_size: int
@export var body_font_size: int
@export var hint_font_size: int
@export var gold_color: Color
@export var message_font_size: int
## Seconds the "merged!" or error message stays before it fades.
@export var message_seconds: float
@export var modal_dim_color: Color
@export var modal_panel_color: Color

@export_group("Shop and weapon cards")
## Frame colour of rarity 1, 2 and 3.
@export var rarity_colors: Array[Color]
## How much of the frame colour tints a card's background (0 to 1).
@export var rarity_tint: float
## Height of the portrait on a shop card.
@export var shop_art_height: float
## Height of the words under the shop cards.
@export var shop_detail_height: float
## A weapon in the equip window's bag, one in the item shop, and a hero beside the bag.
@export var weapon_card_size: Vector2
@export var item_card_size: Vector2
@export var hero_tile_size: Vector2
## Columns and whole visible rows of the two lists in the equip window, and the space between tiles.
@export var bag_columns: int
@export var weapon_rows_shown: int
@export var hero_columns: int
@export var hero_rows_shown: int
@export var tile_spacing: int
@export var weapon_detail_height: float
## The weapon picture's side as a share of its card's height.
@export var glyph_share: float
## The signature owner's face on a weapon card, and the held weapon on a hero.
@export var owner_face_size: float
## The price coin and the attribute badge.
@export var coin_size: float
@export var stat_change_font_size: int
## What a card you can't buy is multiplied with.
@export var dim_modulate: Color
@export var merge_glow_color: Color
## Seconds: half a pulse of the merge glow, a card turning over, the wait between cards, the face
## flying to the bench, the gold counting down.
@export var pulse_time: float
@export var flip_time: float
@export var flip_stagger: float
@export var fly_time: float
@export var count_time: float
