class_name SubtitleEntry
extends Resource
## The words of one voice sound key (AudioEntry): who speaks and what each of its files says.

@export var key: StringName  # tune-ok
@export var speaker: String
## Colour of the speaker's name.
@export var color: Color = Color.WHITE
## File name without folder and extension -> the line. An empty line is a sound with no words.
@export var lines: Dictionary = {}
