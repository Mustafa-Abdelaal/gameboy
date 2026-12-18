class_name SharedMoveSet
extends Resource
## A named group of shared moves that fills a whole kit at once (content/shared_moves/sets.tres):
## idle, three attacks, hits, stagger, defeat, victory. Pipeline data, never rules.

@export var id: StringName
@export var display_name: String
## One sentence for people: what kind of fighter this set is for.
@export var description: String
## Moment id -> shared move id. Each move's own `moment` must be that moment.
@export var entries: Dictionary[StringName, StringName] = {}
