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
@export var camera_fov: float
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
## The back row stands in lines of this many tiles.
@export var back_line_size: int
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
## The bar with the player level and its XP.
@export var level_bar_size: Vector2
@export var level_bar_color: Color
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
## A reward node paying out, the squad moving to a map node, and the player level going up.
@export var reward_sound: StringName
@export var arrive_sound: StringName
@export var level_up_sound: StringName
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

@export_group("Hub map marks")
@export var map_easy_color: Color
@export var map_hard_color: Color
@export var map_reward_color: Color
@export var map_boss_color: Color
## The boss node's size as a multiple of the other nodes.
@export var map_boss_scale: Vector2
@export var map_icon_size: int
## The arrow beside a node you can fight now, its size, and the seconds of one pulse.
@export var map_ready_color: Color
@export var map_ready_arrow: Vector2
@export var map_pulse_seconds: float

@export_group("Hub board")
## A tile's length towards the camera (tile_size is its width).
@export var tile_depth: float
## How far a tile's darker base sticks out around it, and its colour.
@export var tile_rim: float
@export var tile_rim_color: Color
## Width and length of the floor, which fades out towards its edge.
@export var floor_size: Vector2
## Pixels kept free left and right of the board for the row names, and below it for the name tags.
@export var board_side_pad: float
@export var board_top_pad: float  # pixels kept above the front heads for their tags
@export var board_head_margin: float  # the camera leaves this much over a model's measured height
@export var board_tag_pad: float
@export var tag_plate_color: Color
@export var tag_icon_size: int
## How much the tiles a carried hero cannot go to are darkened (0 to 1).
@export var tile_carry_dim: float

@export_group("Hub hero panel")
@export var panel_slant: float
@export var panel_pad: float
@export var panel_width: float
@export var panel_face_size: float
@export var panel_font_size: int

@export_group("Hub feedback")
@export var bounce_scale: float
@export var bounce_seconds: float
@export var flash_color: Color
@export var flash_seconds: float
@export var pick_sound: StringName
@export var drop_sound: StringName
@export var denied_sound: StringName
@export var merge_sound: StringName
@export var sell_sound: StringName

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
## Behind a cut-out portrait on a shop card: light enough that black hair still stands out, dimmed too.
@export var portrait_back_color: Color
## Weapon class id -> what its heroes are called together, where the class id is too narrow a word.
@export var weapon_group_names: Dictionary
@export var merge_glow_color: Color
## Seconds: half a pulse of the merge glow, a card turning over, the wait between cards, the face
## flying to the bench, the gold counting down.
@export var pulse_time: float
@export var flip_time: float
@export var flip_stagger: float
@export var fly_time: float
@export var count_time: float
