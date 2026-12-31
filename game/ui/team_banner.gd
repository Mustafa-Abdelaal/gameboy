class_name TeamBanner
extends CanvasLayer
## The way from team select into a battle: the chosen heroes land on leaning strips, one after another, with their
## names, while the battle is read from disk. It is the last picture before the scene change, so it is what breaks
## when the fight begins (BattleEntry's glass). It leaves by itself, and any press sends it off at once.
##
## read_ahead() is called while the player still picks, so most of the reading is done before the start press.
## Look, times and where the faces are: TeamBannerConfig.

## Files still to be read ahead, in order. One at a time: joining a file that a thread is still reading can lock the
## whole game up, so nothing here ever waits inside a load; it looks again on the next frame.
static var _queue: Array[String] = []
static var _reading := ""
## Read ahead and not yet used by anyone.
static var _ready_files: Dictionary[String, Resource] = {}
## The last battle's scene and pictures, kept so the next start finds them in memory.
static var _held: Array[Resource] = []

var _config := TeamBannerConfig.get_config()
var _path := ""
var _strips: Array[Strip] = []
var _sheet := Control.new()
var _time := 0.0
var _drawn := 0  # frames that have shown the banner
var _pressed := false
var _gone := false


## One hero's strip.
class Strip:
	var hero: CharacterData
	var picture: Texture2D
	var picture_path := ""  # a picture that is still on its way
	var face := Rect2()
	var color := Color.WHITE
	var share := 1.0


## Shows the banner over `screen` and goes to the battle at `path`. `rest` (back row, support) gets narrower strips.
static func open(screen: Node, path: String, front: Array[CharacterData], rest: Array[CharacterData]) -> TeamBanner:
	var banner := TeamBanner.new()
	banner._path = path
	read_ahead(path, front + rest)
	for hero in front:
		banner._add_strip(hero, 1.0)
	for hero in rest:
		banner._add_strip(hero, banner._config.small_share)
	screen.add_child(banner)
	return banner


## Reads the heroes' big pictures and the battle from disk, in the background.
static func read_ahead(path: String, heroes: Array[CharacterData]) -> void:
	_queue.clear()
	for hero in heroes:
		if _has_picture(hero):
			_queue.append(_picture_path(hero))
	_queue.append(path)
	var tree := Engine.get_main_loop() as SceneTree
	if not tree.process_frame.is_connected(_read_on):
		tree.process_frame.connect(_read_on)


## Drops what is still waiting; the file being read right now finishes.
static func stop_reading() -> void:
	_queue.clear()


## Every frame while there is something to read: takes the finished file and starts the next.
static func _read_on() -> void:
	if _reading != "":
		var status := ResourceLoader.load_threaded_get_status(_reading)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_ready_files[_reading] = ResourceLoader.load_threaded_get(_reading)
		_reading = ""
	while _reading == "" and not _queue.is_empty():
		var file: String = _queue.pop_front()
		if ResourceLoader.has_cached(file):
			_ready_files[file] = load(file)
		elif ResourceLoader.load_threaded_request(file) == OK:
			_reading = file
	if _reading == "":
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_read_on)


static func _is_waiting_for(path: String) -> bool:
	return _reading == path or _queue.has(path)


static func _has_picture(hero: CharacterData) -> bool:
	return hero != null and TeamBannerConfig.get_config().faces.has(hero.id)


static func _picture_path(hero: CharacterData) -> String:
	var still: String = TeamBannerConfig.get_config().still_path % hero.id
	return still if ResourceLoader.exists(still) else TeamSelectConfig.get_config().splash_path % hero.id


func _init() -> void:
	layer = 90  # tune-ok: above the screen, below the wipe
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP  # nothing behind it can be clicked
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)


func _add_strip(hero: CharacterData, share: float) -> void:
	if hero == null:
		return
	var strip := Strip.new()
	strip.hero = hero
	strip.share = share
	if _has_picture(hero):
		strip.picture_path = _picture_path(hero)
		if ResourceLoader.has_cached(strip.picture_path):
			strip.picture = load(strip.picture_path)
		strip.face = _config.faces[hero.id]
	else:
		strip.picture = CharacterIcon.texture_for(hero)
	if not hero.elements.is_empty():
		strip.color = AttributeIcons.get_icons().colour_of(hero.elements[0])
	_strips.append(strip)


## Every press belongs to the banner: the screen behind it has done its part.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and not event is InputEventJoypadMotion:
		_pressed = true


func _process(delta: float) -> void:
	_time += minf(delta, UiStyle.get_style().wipe_max_step) if _drawn > 0 else 0.0
	_drawn += 1
	_sheet.queue_redraw()
	for strip in _strips:
		if strip.picture == null and _ready_files.has(strip.picture_path):
			strip.picture = _ready_files[strip.picture_path] as Texture2D
	if _gone or _drawn < 2:  # the glass needs one drawn picture of the banner  # tune-ok
		return
	if _pressed and _reading != _path or _time >= _config.hold_time and not _is_waiting_for(_path) \
			or _time >= _config.wait_limit:
		_go()


func _go() -> void:
	stop_reading()
	if _reading != "":
		if _time < _config.wait_limit:
			return  # the battle's own loading must not run into it; next frame again
		push_warning("TeamBanner: gave up after %.1f s waiting for %s to be read; starting the battle anyway."
				% [_time, _reading])
	_gone = true
	_held.assign(_ready_files.values())
	_ready_files.clear()
	UiNav.cut(get_tree(), _path)


func _draw_sheet() -> void:
	var area := _sheet.size
	_sheet.draw_rect(Rect2(Vector2.ZERO, area), _config.back_color)
	var lean := UiStyle.get_style().slant * area.y
	var shares := 0.0
	for strip in _strips:
		shares += strip.share
	var room := area.x - _config.gap * (_strips.size() - 1)
	var left := -lean / 2.0  # tune-ok: the outer strips are wider by the part that hangs out of the window
	for i in _strips.size():
		var strip := _strips[i]
		var width := room * strip.share / maxf(shares, 1.0)
		for end: int in [0, _strips.size() - 1]:
			width += lean / 2.0 if i == end else 0.0  # tune-ok
		var since := _time - i * _config.land_step
		if since >= 0.0:
			_draw_strip(strip, Rect2(left, 0.0, width, area.y), since, -1.0 if i % 2 == 0 else 1.0)  # tune-ok
		left += width + _config.gap


## `side` -1 comes down from above, 1 comes up from below, always along the strip's own slant.
func _draw_strip(strip: Strip, place: Rect2, since: float, side: float) -> void:
	var landed := ease(clampf(since / _config.land_time, 0.0, 1.0), _config.land_curve)
	var way := side * _config.land_slide * (1.0 - landed)
	_sheet.draw_set_transform(Vector2(-UiStyle.get_style().slant * way, way))
	Slant.fill(_sheet, place, _config.back_color.lerp(strip.color, _config.tint))
	var foot := place.size.y
	var fade := _config.shade_height
	if strip.picture != null and strip.face.has_area():
		var middle := _config.face_middle + side * _config.drift * since
		_draw_picture(place, strip.picture, strip.face, _config.face_size, middle)
	elif strip.picture != null:
		# A hero with only the small square portrait: it fills the upper part of the strip and fades out below.
		var slant := UiStyle.get_style().slant
		var upper := Rect2(place.position + Vector2(slant * (place.size.y / 2.0 - _config.icon_middle),  # tune-ok
				_config.icon_middle - _config.icon_height / 2.0), Vector2(place.size.x, _config.icon_height))  # tune-ok
		var tall := upper.size.x + slant * upper.size.y
		_draw_picture(upper, strip.picture, Rect2(0.0, 0.0, 1.0, 1.0), tall, tall / 2.0)  # tune-ok
		foot = upper.end.y
		fade = _config.icon_fade
	_sheet.draw_polygon(Slant.slice(place, foot - fade, foot), PackedColorArray([Color(_config.back_color, 0.0),
			Color(_config.back_color, 0.0), _config.back_color, _config.back_color]))
	if foot < place.size.y:
		_sheet.draw_colored_polygon(Slant.slice(place, foot, place.size.y), _config.back_color)
	_draw_name(strip, place)
	Slant.fill(_sheet, Rect2(place.position, Vector2(_config.edge_width, place.size.y)), strip.color)
	var flash := 1.0 - (since - _config.land_time) / _config.flash_time
	if since >= _config.land_time and flash > 0.0:
		Slant.fill(_sheet, place, Color(1.0, 1.0, 1.0, flash * flash / 2.0))  # tune-ok: look only
	_sheet.draw_set_transform(Vector2.ZERO)


## The picture with its face in the middle of what the window shows of the box; the outer strips hang half outside.
func _draw_picture(box: Rect2, texture: Texture2D, face: Rect2, face_size: float, middle: float) -> void:
	var left := box.position.x + UiStyle.get_style().slant * (box.size.y / 2.0 - middle)  # tune-ok
	var seen := (maxf(left, 0.0) + minf(left + box.size.x, _sheet.size.x)) / 2.0  # tune-ok
	var wide := face_size / face.size.y * texture.get_width() / maxf(texture.get_height(), 1.0)
	face.position.x -= (seen - left - box.size.x / 2.0) / wide  # tune-ok
	Slant.picture(_sheet, box, texture, Color.WHITE, face, face_size, middle, box.size.y)


func _draw_name(strip: Strip, place: Rect2) -> void:
	var text := RosterGrid.short_name(strip.hero).to_upper()
	var foot := place.size.y - _config.name_bottom
	var edge := place.position.x + UiStyle.get_style().slant * (place.size.y / 2.0 - foot)  # tune-ok
	var left := maxf(edge + _config.edge_width, 0.0) + _config.name_side
	var room := minf(edge + place.size.x, _sheet.size.x) - _config.name_side - left
	var wide := _config.name_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _config.name_size).x
	var size := int(_config.name_size * minf(1.0, room / maxf(wide, 1.0)))
	_sheet.draw_string(_config.name_font, Vector2(left, foot), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
