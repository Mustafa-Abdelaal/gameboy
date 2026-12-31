class_name MenuSquad
extends Node
## The rest of the saved squad in the menu place: heroes 2 to 4 arrive beside the leader while the main menu
## asks which battle, and leave if the player backs out. Their models are read ahead. Times: menu_place.tres.

var _place: MenuPlace
var _config := MenuPlaceConfig.get_config()
var _heroes: Array[CharacterData] = []  # without the leader
var _reading := {}  # model path -> true, asked for and not collected
var _read: Array[Resource] = []  # kept, so that they stay in memory
var _asked := false
var _views: Array[HeroView] = []
var _round := 0  # a new bring() or leave() drops the arrivals still waiting


func setup(place: MenuPlace, squad: PackedStringArray) -> void:
	_place = place
	for i in range(1, mini(squad.size(), _config.places.size())):
		var hero := Content.registry.character(StringName(squad[i]))
		if hero != null:
			_heroes.append(hero)


## Starts reading the models from disk, in the background.
func read() -> void:
	if _asked:
		return
	_asked = true
	for hero in _heroes:
		var skin := HeroLooks.chosen(hero)
		if skin == null or skin.worn().model_scene == null:
			continue
		var path := skin.worn().model_scene.resource_path
		if not path.is_empty() and not ResourceLoader.has_cached(path) \
				and ResourceLoader.load_threaded_request(path) == OK:
			_reading[path] = true


## The places the squad stands on beside the leader, in the squad's order.
func places() -> Array[int]:
	var out: Array[int] = []
	for i in _config.places.size():
		if i != _config.hero_place:
			out.append(i)
	return out


## One after another, each when its model is ready.
func bring() -> void:
	read()
	_round += 1
	var mine := _round
	var free := places()
	for i in _heroes.size():
		if i > 0:
			await get_tree().create_timer(_config.arrive_gap).timeout
		if mine != _round:
			return
		var view := HeroView.new()
		view.swaps = true  # made beside the game, and no name of its own
		view.place = _place
		view.place_index = free[i]
		view.visible = false
		view.model_shown.connect(func(_who: CharacterData) -> void: view.set_process(false))
		add_child(view)
		view.show_hero(_heroes[i])
		_views.append(view)


func leave() -> void:
	_round += 1
	for view in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()
	send_away()


## Whoever still stands beside the leader goes.
func send_away() -> void:
	for at in places():
		if _place.is_inside_tree():
			_place.dismiss(at, _config.leave_time)


func _process(_delta: float) -> void:
	for path: String in _reading.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_read.append(ResourceLoader.load_threaded_get(path))
		_reading.erase(path)
