class_name WeightRecipes
extends Resource
## Which ready-made effects a shared move plays (docs/plans/hit-weight-effects.md): one WeightRecipe per kind of move.
## Only a timeline that asks for it (MoveTimeline.weight_recipe) gets one, and never a move with an effect schedule of
## its own. One file: content/presentation/weight_recipes.tres. Presentation only.

const PATH := "res://content/presentation/weight_recipes.tres"

@export var id: StringName
## Kind of move (a name of MoveData.Kind in small letters) -> WeightRecipe. A kind not listed plays without one.
@export var recipes: Dictionary = {}
## Element -> palette word (FxPicks) for a hero whose skin names none (SkinData.recipe_palette), by the move's own
## element first, then the hero's.
@export var element_palettes: Dictionary = {}
## The palette word when there is no element either.
@export var default_palette: StringName
## A wind-up is squeezed to end on the blow. One that would have to fit into less than this share of its time is left out.
@export var least_pace: float


## The kinds of move every recipe file must cover.
static func needed_kinds() -> Array[StringName]:
	return [kind_name(MoveData.Kind.BASIC), kind_name(MoveData.Kind.LIGHT), kind_name(MoveData.Kind.HEAVY), kind_name(MoveData.Kind.ULTIMATE)]


static func kind_name(kind: MoveData.Kind) -> StringName:
	return StringName(String(MoveData.Kind.find_key(kind)).to_lower())


## The recipe `move` plays with on `timeline`, or null: the timeline does not ask for one, or the move has an effect
## schedule of its own.
func recipe_for(timeline: MoveTimeline, move: MoveData) -> WeightRecipe:
	if timeline == null or move == null or not timeline.weight_recipe or timeline.has_schedule():
		return null
	return recipes.get(kind_name(move.kind)) as WeightRecipe


## The palette word for a move of `unit`.
func palette_for(skin: SkinData, move: MoveData, elements: Array[StringName]) -> StringName:
	if skin != null and skin.recipe_palette != &"":
		return skin.recipe_palette
	for element: StringName in move.elements + elements:
		if element_palettes.has(element):
			return element_palettes[element]
	return default_palette


## Errors, one sentence each.
func validate(picks: FxPicks, limits: StageCueConfig) -> PackedStringArray:
	var out := PackedStringArray()
	if least_pace <= 0.0 or least_pace > 1.0:
		out.append("weight recipes: least_pace must be above 0 and at most 1")
	for kind in needed_kinds():
		if not recipes.has(kind):
			out.append("weight recipes: no recipe for a %s move" % kind)
	var kinds := MoveData.Kind.values().map(kind_name)
	for kind in recipes:
		if not kinds.has(StringName(kind)):
			out.append("weight recipes: '%s' is not a kind of move (known: %s)" % [kind, ", ".join(kinds)])
		var recipe := recipes[kind] as WeightRecipe
		if recipe == null:
			out.append("weight recipes: %s is not a WeightRecipe" % kind)
			continue
		for problem in recipe.validate(picks, limits):
			out.append("weight recipes: %s: %s" % [kind, problem])
	if picks != null:
		for word in element_palettes.values() + [default_palette]:
			if not picks.palettes.has(word):
				out.append("weight recipes: palette '%s' is not on the list %s" % [word, picks.palettes.keys()])
	return out
