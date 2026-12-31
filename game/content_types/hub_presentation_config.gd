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
## A weapon card in the equip window's bag list, and a hero row beside it.
@export var weapon_card_size: Vector2 = Vector2(400, 200)  # tune-ok
@export var hero_row_size: Vector2 = Vector2(300, 120)  # tune-ok
## Height of the two scroll lists in the equip window.
@export var weapon_list_height: float = 600.0  # tune-ok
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

@export_group("Run over and reward")
## Sides of a hero's face: in the run screens' top bar, on the run-over board row and on its bench row.
@export var top_face_size: float
@export var over_face_size: float
@export var over_bench_face_size: float
## Width kept for one hero under the face; a longer name is shortened, never wrapped.
@export var over_name_width: float
@export var over_title_font_size: int
## One stop of the progress bar; the boss stop is `over_boss_widen` times as wide.
@export var over_stop_size: Vector2
@export var over_boss_widen: float
@export var over_stop_color: Color
## How strongly the outcome colour washes the whole run-over screen.
@export var over_wash_alpha: float
@export var over_won_sound: StringName
@export var over_lost_sound: StringName
@export var over_button_size: Vector2
@export var reward_gold_font_size: int
@export var reward_coin_size: int
@export var shop_choice_size: Vector2
@export var shop_icon_size: int
## Seconds a gold number takes to count up, and the tick it makes.
@export var count_up_seconds: float
@export var count_up_sound: StringName
## Different weapons named on the run-over screen; the rest are counted as "+N more".
@export var over_weapons_shown: int

@export_group("Squad pick")
@export var pick_gap: int = 0
## How close the focused hero stands (1 = the whole body).
@export var pick_view_closeness: float = 1.0
@export var pick_rarity_font_size: int = 0
@export var pick_count_font_size: int = 0
@export var pick_button_size: Vector2
@export var pick_start_size: Vector2
## Colour of the stars of rarity 1, 2 and 3.
@export var pick_rarity_colors: Array[Color] = []

@export_group("Run length screen")
## Space left of the list of lengths.
@export var length_margin: int = 0
@export var length_entry_size: Vector2
@export var length_locked_size: Vector2
@export var length_title_size: int = 0
@export var length_hint_size: int = 0
@export var length_panel_padding: int = 0
@export var length_map_height: float = 0.0
@export var length_node_size: float = 0.0
@export var length_boss_node_size: float = 0.0
@export var length_link_width: float = 0.0
@export var length_link_color: Color
## The drawn map is one example made from this seed; every real run draws a new one.
@export var length_map_seed: int = 0
## Node colours of the drawn map: easy fight, hard fight, reward, boss.
@export var length_kind_colors: Array[Color] = []
@export var length_lock_side: float = 0.0
