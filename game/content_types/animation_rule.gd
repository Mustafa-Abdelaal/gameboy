class_name AnimationRule
extends Resource
## One line of an AnimationMap: in this slot, when every condition holds, play this clip.
## No conditions = the default for the slot.

## The moments that need an animation, with what each one means.
const SLOTS := {
	&"idle": "Standing around between actions.",
	&"basic": "Using the basic move.",
	&"light": "Using the light move.",
	&"heavy": "Using the heavy move.",
	&"ultimate": "Using the ultimate.",
	&"signature": "Using the weapon's signature move.",
	&"follow_up": "A follow-up attack, which the hero makes by itself.",
	&"support": "The support-zone skill firing (nothing plays it yet).",
	&"hit": "Being hit and surviving.",
	&"death": "Being defeated.",
	&"victory": "The battle is won: the hero's own pose.",
	&"block": "Guarding or defending (nothing plays it yet).",
}

@export var slot: StringName
## Clip name as `library/clip`, for example `stock/Stock_Block` or `custom/Slash`.
@export var clip: StringName
@export var conditions: Array[AnimationCondition] = []
@export var note: String = ""


func matches(context: Dictionary) -> bool:
	for c in conditions:
		if c == null or not c.matches(context):
			return false
	return true
