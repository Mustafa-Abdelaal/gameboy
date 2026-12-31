class_name NumberLook
extends Resource
## One NumberStyle per kind of floating number, and the pop for a hit that does no damage.
## One file: content/presentation/number_look.tres (referenced by vfx.tres).

@export var damage: NumberStyle
@export var crit: NumberStyle
@export var heal: NumberStyle
@export var shield: NumberStyle
@export var dot: NumberStyle
@export var status: NumberStyle
@export var blocked: NumberStyle

@export_group("Blocked")
@export var blocked_text: String
@export var blocked_color: Color
@export var blocked_font_size: int

## Numbers that pop together are moved apart (NumberSpread): the empty pixels kept between two of them, how many
## columns and rows around the hit may be used, the share of its flight a number counts as readable (after that
## it has faded and another may cross it), and at how many moments two flights are compared.
@export_group("Spread")
@export var spread_gap: Vector2
@export var spread_columns: int
@export var spread_rows: int
@export var spread_readable_share: float
@export var spread_checks: int

## The part of the 1920x1080 screen numbers stay inside (clear of the cards and buttons), how many one unit may
## have in the air, and how fast the oldest one goes when there is one too many.
@export_group("Faces")
## A number starts this far above the head bone; `face_radius` around that bone is a face no number lies over.
@export var above_head: float
@export var face_radius: float
@export var panel_gap: float  # pixels a number stays from the target plate
## A head box taller than this share of the screen is a close-up: no numbers and no move name then.
@export var close_up_share: float

@export_group("Limits")
@export var area: Rect2
@export var max_per_unit: int
@export var capped_fade_time: float
