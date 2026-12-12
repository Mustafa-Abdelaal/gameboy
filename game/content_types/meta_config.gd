class_name MetaConfig
extends Resource
## The fixed list of characters you can pick your starting squad from. One file: content/meta/meta.tres.

@export var id: StringName
## Characters offered on the squad pick screen. Keep private characters out of this list.
@export var starting_roster: Array[CharacterData] = []
