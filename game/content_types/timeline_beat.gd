class_name TimelineBeat
extends Resource
## One named span of a move's beat sheet (wind-up, travel, contact, hold, reaction, return), in
## frames at the timeline's fps counted from the start of the move. Used by the rehearsal strip
## and for lengths (the return walk takes the length of the "return" beat). Look only.

@export var name: StringName
## First frame of the span.
@export var start_frame: int
## Last frame of the span (equal to start_frame for a single-frame beat such as the contact).
@export var end_frame: int
## Colour of the block on the rehearsal strip.
@export var color: Color = Color.WHITE
