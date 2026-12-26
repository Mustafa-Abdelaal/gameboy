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
	_add_move_sets(hero)
	_add_move("Assist (back row)", hero.assist)
	_add_move("Support", hero.support_skill)
	if hero.support_skill != null:
		_add_line("    " + SupportText.describe(hero.support_skill), Color(0.7, 0.75, 0.85))
	var weapon := GalleryLogic.signature_weapon(hero.id)
	if weapon != null:
		_add_line("Signature weapon: %s" % weapon.display_name, Color(0.55, 0.9, 1.0))
		_add_move("Signature", weapon.signature_move)


## Shows a weapon: name, rarity, class, base stats, normal effect, signature owner and move.
func show_weapon(weapon: WeaponData) -> void:
	_header.visible = weapon != null
	_stats.visible = weapon != null
	_moves.visible = weapon != null
	_empty.visible = weapon == null
	for child in _icon_holder.get_children():
		child.queue_free()
	for child in _moves.get_children():
		child.queue_free()
	if weapon == null:
		return
	_icon_holder.custom_minimum_size = Vector2.ZERO
	_name.text = "%s  %s" % [weapon.display_name, WeaponText.stars(weapon)]
	_description.text = weapon.description
	_stats.text = "%s     Class: %s" % [GalleryLogic.stats_text(weapon), WeaponText.class_label(weapon.weapon_class)]
	_add_line("Normal effect (same class only): %s" % WeaponText.effects(weapon), Color.WHITE)
	var sig := WeaponText.signature(weapon)
	if not sig.is_empty():
		_add_line(sig, Color(0.55, 0.9, 1.0))
		_add_move("Signature", weapon.signature_move)


## A hero who changes during the battle shows both sets, headed by the move that does it.
func _add_move_sets(hero: CharacterData) -> void:
	var slots := ["Basic", "Light", "Heavy", "Ultimate"]
	var moves: Array[MoveData] = [hero.basic, hero.light, hero.heavy, hero.ultimate]
	var changer: MoveData = null
	for move in moves:
		if move != null and move.effects.any(func(e: EffectData) -> bool: return e is TransformEffect):
			changer = move
	if changer == null:
		for i in slots.size():
			_add_move(slots[i], moves[i])
		return
	var changed: Array[MoveData] = [hero.changed_basic, hero.changed_light, hero.changed_heavy, hero.changed_ultimate]
	_add_line("Before %s" % changer.display_name, Color(1.0, 0.85, 0.45))
	for i in slots.size():
		if moves[i] == null:
			_add_line("%s: Locked" % slots[i], Color(0.7, 0.75, 0.85))
		else:
			_add_move(slots[i], moves[i])
	_add_line("After %s" % changer.display_name, Color(1.0, 0.85, 0.45))
	for i in slots.size():
		_add_move(slots[i], changed[i])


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
