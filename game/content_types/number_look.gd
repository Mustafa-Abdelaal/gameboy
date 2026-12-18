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
