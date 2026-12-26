extends Node
## Films heroes who fight through a second model, in the practice battle: a creature that comes for one move, a companion
## that stays at the hero's side, and the companion as the one who hits. The hero's own move plays, with the cues of the
## plan added in memory only. Invisible capture only:
## tools/screenshot.sh <folder>/last.png res://game/dev/companion_bench.tscn 100000 --out=<folder>
##     --plan=creature|companion|attack [--hero=archer] [--look=<res path of a CompanionLook>] [--every=6]
## Writes one sheet <folder>/companion_<plan>.png, a picture every so many game frames (30 a second).

const BATTLE := "res://game/battle/battle.tscn"
const LOOK := "res://game/dev/companions/stand_in_look.tres"
const PROPS := "res://game/dev/props"
const TIMELINE := "res://content/presentation/timelines/heavy_melee.tres"
const SETTLE_SECONDS := 3.0
const COLUMNS := 4
const CELL := Vector2i(640, 360)

var _args := {}
var _battle: Node
var _pictures: Array[Image] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=")
		_args[parts[0]] = parts[1] if parts.size() > 1 else "1"
	_draw(false)
	RunSetup.rehearse_hero = StringName(_args.get("hero", "archer"))
	if _args.get("plan", "creature") != "creature":  # in memory only: no hero of the game has it
		Content.registry.character(RunSetup.rehearse_hero).default_skin.companion = load(_args.get("look", LOOK))
	_battle = (load(BATTLE) as PackedScene).instantiate()
	add_child(_battle)
	_run()


func _run() -> void:
	await get_tree().create_timer(SETTLE_SECONDS, true, false, false).timeout
	match String(_args.get("plan", "creature")):
		"creature":
			_battle._cues.prop_dir = PROPS
			await _film(_move_with([_cue(&"prop", &"stand_in_creature", ["-50 appear beside_hero 1 clip Ani_Skill02_Ready",
					"-30 fly straight 1 clip Ani_MazeAttack01", "-14 hover front_of_target 1 clip Ani_Skill02 hit 40", "24>40 fade front_of_target 1"])]))
		"attack":
			await _wait(1)
			await _film(_move_with([_cue(&"companion", &"", ["-24 rush front_of_target 1.0 clip Ani_Skill01 hit 32", "0 stay front_of_target 1.0",
					"16 stay front_of_target 1.0 clip Ani_Skill02 hit 40 on 32", "44>64 go home"])], [&"camera_move", &"camera_shot"]))  # the hero stays in the picture
			await _wait(COLUMNS)
		"companion":
			var hero: Combatant = _battle.sim.party[0]
			await _wait(1 + 1)  # the player's turn: is it out of the way of the markers?
			for kind in [MoveData.Kind.BASIC, MoveData.Kind.HEAVY]:
				await _film(_battle.sim.perform(hero.move_of_kind(kind), _battle.sim.enemies[0]))
				await _wait(1)
			_battle.views[hero.key].play_hit()
			await _wait(1 + 1)
			_battle.views[hero.key].play_defeat()
			await _wait(COLUMNS + 1)
			_battle.views[hero.key].restore_body()
			await _wait(COLUMNS)
	_sheet()
	print("companion_bench: RESULT ok")
	get_tree().quit()


func _cue(kind: StringName, thing: StringName, lines: Array[String]) -> TimelineCue:
	var cue := TimelineCue.new()
	cue.kind = kind
	cue.name = thing
	cue.scope = TimelineCue.Scope.MOVE
	cue.frame = int(lines[0].get_slice(" ", 0).to_float())
	cue.path = PackedStringArray(lines)
	return cue


## The hero's heavy attack, on a timeline with `cues` and nothing that walks: the hero stands, and without the
## cue kinds in `without`. Returns its events.
func _move_with(cues: Array[TimelineCue], without: Array[StringName] = []) -> Array[BattleEvent]:
	var hero: Combatant = _battle.sim.party[0]
	var move := hero.move_of_kind(MoveData.Kind.HEAVY)
	var timeline: MoveTimeline = (load(TIMELINE) as MoveTimeline).duplicate(true)
	timeline.cues.assign(timeline.cues.filter(func(c: TimelineCue) -> bool: return not c.kind in [&"travel", &"return"] + without))
	timeline.cues.append_array(cues)
	for problem in timeline.validate():
		printerr("companion_bench: %s" % problem)
	hero.skin.timelines = {move.id: timeline}  # in memory only
	return _battle.sim.perform(move, _battle.sim.enemies[0])


## Plays `events` and takes a picture every so many frames until they are over.
func _film(events: Array[BattleEvent]) -> void:
	var over := []
	var play := func() -> void:
		await _battle._play(events)
		over.append(true)
	play.call()
	while over.is_empty():
		await _picture()


func _wait(pictures: int) -> void:
	for i in pictures:
		await _picture()


func _picture() -> void:
	_draw(true)
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_pictures.append(picture)
	_draw(false)
	for i in int(_args.get("every", "6")):
		await get_tree().process_frame


func _sheet() -> void:
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * ceili(_pictures.size() / float(COLUMNS)), false, Image.FORMAT_RGB8)
	for i in _pictures.size():
		@warning_ignore("integer_division")
		sheet.blit_rect(_pictures[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLUMNS, i / COLUMNS) * CELL)
	var out: String = _args.get("out", "user://companion_bench")
	DirAccess.make_dir_recursive_absolute(out)
	var path := out.path_join("companion_%s.png" % _args.get("plan", "creature"))
	sheet.save_png(path)
	print("companion_bench: %d pictures in %s" % [_pictures.size(), path])


func _draw(on: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
			RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
