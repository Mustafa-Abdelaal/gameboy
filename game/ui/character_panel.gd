class_name CharacterPanel
extends PanelContainer
## Info panel for one character: icon, name, description, stats and the list of moves
## (Basic, Light, Heavy, Ultimate, assist, support) with their text and hit counts.
## Everything is read from the CharacterData; show_hero() fills it. Used by the team
## select screen and the gallery.

const ICON_SIDE := 112.0
const NAME_FONT_SIZE := 32
const TEXT_FONT_SIZE := 20
const MOVE_FONT_SIZE := 20
const EMPTY_TEXT := "Hover or click a hero to see their stats and moves."

@onready var _header: HBoxContainer = %Header
@onready var _icon_holder: Control = %IconHolder
@onready var _name: Label = %NameLabel
@onready var _description: Label = %DescriptionLabel
@onready var _stats: Label = %StatsLabel
@onready var _moves: VBoxContainer = %Moves
@onready var _empty: Label = %EmptyLabel


func _ready() -> void:
	_empty.text = EMPTY_TEXT
	_name.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_description.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	_stats.add_theme_font_size_override("font_size", TEXT_FONT_SIZE)
	show_hero(null)


## Shows `hero`, or the empty hint when null.
func show_hero(hero: CharacterData) -> void:
	_header.visible = hero != null
	_stats.visible = hero != null
	_moves.visible = hero != null
	_empty.visible = hero == null
	for child in _icon_holder.get_children():
		child.queue_free()
	for child in _moves.get_children():
		child.queue_free()
	if hero == null:
		return
	_icon_holder.add_child(CharacterIcon.make(hero, ICON_SIDE))
	_icon_holder.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
	_name.text = hero.display_name
	_description.text = hero.description
	_stats.text = "HP %d     Attack %d     Defense %d     Speed %d     Energy %d" % [
		hero.max_hp, hero.attack, hero.defense, hero.speed, hero.max_energy]
	_add_move("Basic", hero.basic)
	_add_move("Light", hero.light)
	_add_move("Heavy", hero.heavy)
	_add_move("Ultimate", hero.ultimate)
	_add_move("Assist (back row)", hero.assist)
	_add_move("Support", hero.support_skill)
	if hero.support_skill != null:
		_add_line("    " + SupportText.describe(hero.support_skill), Color(0.7, 0.75, 0.85))


func _add_move(slot: String, move: MoveData) -> void:
	if move == null:
		return
	var line := "%s: %s" % [slot, move.display_name]
	var hits := move.hit_count()
	if hits > 0:
		line += "  (%d hit%s)" % [hits, "" if hits == 1 else "s"]
	if move.kind == MoveData.Kind.ULTIMATE:
		line += "  costs %d energy" % move.energy_cost
	elif move.skill_point_change != 0:
		line += "  %+d skill points" % move.skill_point_change
	_add_line(line, Color.WHITE)
	if not move.description.is_empty():
		_add_line("    " + move.description, Color(0.7, 0.75, 0.85))


func _add_line(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", MOVE_FONT_SIZE)
	label.add_theme_color_override("font_color", color)
	_moves.add_child(label)
