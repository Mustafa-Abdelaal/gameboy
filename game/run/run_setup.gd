class_name RunSetup
extends RefCounted
## What the team select screen hands to the battle: the chosen squad (in
## standing order) and the seed. Kept in memory only. EndlessRun uses the squad
## when it is set, otherwise the squad in content/endless/endless.tres.
## The last squad is also saved by team select (SaveStore).

static var squad: Array[CharacterData] = []
## The chosen back row (can be empty). Used together with `squad`.
static var back_row: Array[CharacterData] = []
## The chosen support zone (can be empty). Every entry needs a support skill (BattleSim.can_be_support).
static var support: Array[CharacterData] = []
## Negative: use the seed in content/endless/endless.tres.
static var rng_seed := -1


## After a content reload the heroes are new objects: look them up again by id.
static func refresh(registry: ContentRegistry) -> void:
	var fresh: Array[CharacterData] = []
	for hero in squad:
		var found := registry.character(hero.id)
		fresh.append(found if found != null else hero)
	squad = fresh
	var fresh_back: Array[CharacterData] = []
	for hero in back_row:
		var found := registry.character(hero.id)
		fresh_back.append(found if found != null else hero)
	back_row = fresh_back
	var fresh_support: Array[CharacterData] = []
	for hero in support:
		var found := registry.character(hero.id)
		fresh_support.append(found if found != null else hero)
	support = fresh_support

## Rehearsal mode (developer): the hero id to practise with. Empty = a normal battle.
## Set by the main menu button or the `--rehearse=<id>` user arg; cleared when the menu opens.
static var rehearse_hero: StringName = &""

## A fixed fight to play in the battle scene instead of endless: the id of an EncounterData with waves
## (the golden battle is &"golden"). Empty = endless. Set by the `--golden` flag (main menu) or a screen.
static var fixed_encounter: StringName = &""
## True once the `--golden` command-line flag has been used (by the main menu or the battle scene),
## so it starts the golden battle only the first time and later battles are endless again.
static var golden_flag_used := false

## True when the player picks the squad for the next battle (team select): a fixed fight then plays with
## `squad` instead of its own heroes. False for `--golden`, the capture tools and the benches.
static var picked_squad := false

## Which battle the next one is, golden or endless waves, both with the squad the player picks. The one
## place a screen chooses, so the switch can move (team select).
static func choose_battle(golden: bool) -> void:
	fixed_encounter = &"golden" if golden else &""
	picked_squad = true


const REHEARSE_ARG := "--rehearse="
## True once the main menu has used `--rehearse=<hero>`, so later battles are normal again.
static var rehearse_flag_used := false


## The hero named by `--rehearse=<hero>` among `args`, empty when the flag is not there.
static func rehearse_arg(args: PackedStringArray) -> StringName:
	for arg in args:
		if arg.begins_with(REHEARSE_ARG):
			return StringName(arg.trim_prefix(REHEARSE_ARG))
	return &""


## What to print when `--rehearse=` names a hero the game does not have. Takes the registry because
## tools/check_run.gd loads this script before the Content autoload exists.
static func unknown_hero_message(hero_id: StringName, registry: ContentRegistry) -> String:
	var names := PackedStringArray()
	for id in registry.ids_of(&"CharacterData"):
		names.append(String(id))
	names.sort()
	return "rehearsal: there is no hero '%s'. Valid names: %s" % [hero_id, ", ".join(names)]
