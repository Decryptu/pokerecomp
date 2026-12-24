class_name Gen3PokenavScreen
extends Gen3StepScreen # Hoenn's PokéNav: its menus and its map. The condition, trainer and ribbon pages are the host's, and refused without one.

const MATCH_CALL_FLAG: int = 0x130 # Emerald's `FLAG_ADDED_MATCH_CALL_TO_POKENAV`.
const RIBBON_FLAG: Dictionary = {&"ruby": 0x83B, &"emerald": 0x89B} # `FLAG_SYS_RIBBON_GET`.
const ROWS: Dictionary = {&"main": Vector2i(42, 20), &"condition": Vector2i(56, 20), &"search": Vector2i(40, 16)} # The first label's middle and the distance to the next.
const SEARCH: Array[String] = ["cool", "beauty", "cute", "smart", "tough"]
const EXIT_X: int = 240
const NUDGE_FRAMES: int = 4
const ZOOM_FRAMES: int = 16
const LIFT: int = 64 # Half pixels the header rises so that its button list shows.
const GONE: int = -1
const LOOKS: Dictionary = { # Frames of each slide, the labels' resting x and step out, titles' tops, the lift's half pixels and the fades' sixteenths a frame.
	&"ruby": {
		"enter": 13, "leave": 13, "wait": 13, "rest": 136, "nudge": 16, "together": false, "main": [16, 33], "sub": [14, 60], "map": [15, 1, 240, 120, 64],
		"colors": 15, "lift": 4, "open": 1.0, "page": 1.5, "off": 1.0, "blink": 7,
	},
	&"emerald": {
		"enter": 12, "leave": 8, "wait": 9, "rest": 124, "nudge": 10, "together": true, "main": [12, 32], "sub": [12, 58], "map": [12, 0, 224, 128, 56],
		"colors": 12, "lift": 3, "open": 2.0, "page": 2.0, "off": 1.5, "blink": 9,
	},
}
const GHOSTS: Dictionary = { # `BLDALPHA` as the chosen label grows away.
	&"ruby": [[8, 4], [8, 4], [7, 5], [7, 5], [6, 6], [6, 6], [5, 8], [5, 8], [4, 10], [4, 10], [3, 12], [3, 12], [2, 14], [2, 14], [0, 16], [0, 16], [0, 16]],
	&"emerald": [[16, 0], [16, 3], [13, 3], [13, 6], [10, 6], [10, 9], [7, 9], [7, 12], [4, 12], [4, 15], [1, 15], [1, 16], [0, 16], [0, 16], [0, 16], [0, 16], [0, 16]],
}

var menu: StringName = &"main"
var entries: Array[String] = []
var cursor: int = 0
var described: String = "map" # What the message box says.
var page: Gen3PokenavMap
var _art: Gen3PokenavArt
var _look: Dictionary
var _rows: Array[int] = []
var _nudges: Array[int] = []
var _entering: int = 0
var _leaving: int = GONE # Frames since the labels began to leave.
var _absent: bool = true
var _notice: bool = false
var _titles: Dictionary = {} # `main`, `sub` and `map`: how far each has come and whether it is staying.
var _color: int = 0
var _purple: bool = false
var _lift: int = 0
var _lifted: bool = false
var _help: String = ""
var _lamp: bool = false
var _dim: float = 0.0
var _shade: float = FADE_FULL


func _init(data: GameData, events: Gen3EventData, options: Dictionary = {}) -> void: # `map`, `at` and `exit` as [Gen3RegionMapScreen]; `rematch` and `trainers` override who waits for a battle here and whether Trainer's Eyes knows anybody.
	super(data, events, options)
	_look = LOOKS[engine]
	_art = Gen3PokenavArt.new(data, box)
	_set_entries(&"main", 0)
	var map: Array = options.get("map", [])
	_lamp = options.get("rematch", map.size() == 2 and Gen3Rematches.new(data, events).anybody_waiting(map))
	fade = FADE_FULL
	run([call_once(play.bind("pokenav_on")), _shaded.bind(0.0, _look["open"]), call_once(_enter.bind(&"main", 0)), _arrived])


static func entries_of(engine_name: StringName, events: Gen3EventData, which: StringName) -> Array[String]:
	var out: Array[String] = []
	match which:
		&"condition":
			out.assign(["party", "search", "cancel"])
		&"search":
			out.assign(SEARCH + ["back"])
		_:
			out.assign(["map", "condition", "trainers", "ribbons", "off"])
			if engine_name == &"emerald" and not events.flag_get(MATCH_CALL_FLAG):
				out.erase("trainers")
			if not events.flag_get(RIBBON_FLAG[engine_name]):
				out.erase("ribbons")
	return out


func _set_entries(which: StringName, at: int) -> void: # Ruby leaves the ribbons' row empty; Emerald closes it up.
	menu = which
	cursor = at
	entries = entries_of(engine, _events, which)
	_rows.clear()
	_nudges.clear()
	for index: int in entries.size():
		_rows.append(4 if engine == &"ruby" and entries[index] == "off" else index)
		_nudges.append(0)


func idle() -> void:
	if page != null:
		_on_map()
	elif PokeButton.UP in _pressed:
		_move(-1)
	elif PokeButton.DOWN in _pressed:
		_move(1)
	elif _notice and pressed_any([PokeButton.A, PokeButton.B]):
		if engine == &"emerald":
			play("select")
		_describe(entries[cursor])
	elif PokeButton.A in _pressed or PokeButton.B in _pressed:
		if _taught(entries[cursor] if PokeButton.A in _pressed else "off"):
			play("failure")
		elif PokeButton.A in _pressed:
			choose(entries[cursor])
		else:
			_back()


func _taught(entry: String) -> bool: # Whether Mr. Stone's lesson holds [param entry] back: only a call goes, then the way out too.
	var lesson: Dictionary = _options.get("lesson", {})
	return not lesson.is_empty() and entry != "trainers" and not (entry == "off" and bool(lesson["called"]))


func _move(way: int) -> void:
	cursor = posmod(cursor + way, entries.size())
	play("select")
	_describe(entries[cursor])
	run([_arrived])


func _describe(text: String, notice: bool = false) -> void:
	described = text
	_notice = notice


func choose(entry: String) -> void:
	match entry:
		"map":
			_open_page(call_once(_show_map), [_dimmed.bind(0.0), _titled])
		"condition":
			play("select")
			_swap(&"condition", 0, [&"main"])
		"search":
			play("select")
			_swap(&"search", 0, [])
		"cancel", "back", "off":
			_back()
		"ribbons":
			if has_ribbons(_data, _events):
				_feature(&"ribbons", {})
			else:
				_refuse("no_ribbons")
		"trainers":
			if engine == &"ruby" and not bool(_options.get("trainers", not Gen3MatchCall.new(_data, _events).contacts().is_empty())):
				_refuse("no_trainers")
			else:
				_feature(&"trainers_eyes" if engine == &"ruby" else &"match_call", {"lesson": _options.get("lesson", {})})
		"party":
			_feature(&"condition", {"mode": &"party"})
		_:
			_feature(&"condition", {"mode": &"search", "category": SEARCH.find(entry)})


func _refuse(text: String) -> void:
	play("failure")
	_describe(text, true)


func _back() -> void: # A submenu's cursor goes to its last entry, then the menu before comes back.
	if menu == &"main":
		play("pokenav_off")
		run([_shaded.bind(float(FADE_FULL), _look["off"]), call_once(finish.bind({"action": "close"}))])
		return
	play("select")
	cursor = entries.size() - 1
	if engine == &"emerald":
		_describe(entries[cursor])
	var leaving: Array = [&"main"] if menu == &"condition" else [&"sub"]
	run([_arrived, call_once(_swap.bind(&"main" if menu == &"condition" else &"condition", 1, leaving))])


func _swap(to: StringName, at: int, titles: Array) -> void:
	_depart(titles)
	run([_departed, call_once(_enter.bind(to, at)), _arrived])


func _feature(screen_name: StringName, options: Dictionary) -> void: # A page only a host has.
	var child: Variant = open_screen.call(screen_name, options) if open_screen.is_valid() else null
	if child == null:
		play("failure")
		return
	_open_page(call_once(attach.bind(child, func(_answer: Dictionary) -> void: _return())), [])


func _open_page(shown: Callable, then: Array) -> void: # `LoopedTask_OpenPokenavFeature`: Emerald lifts the header while the labels go, Ruby after.
	play("select")
	_depart([&"main", &"sub"])
	if _look["together"]:
		_raise()
	run([_departed, call_once(_raise), _risen, _dimmed.bind(float(FADE_FULL)), shown] + then)


func _raise() -> void:
	_help = "zoomed" if bool(_events.options.get("map_zoom", false)) else "full"
	_lifted = true


func _show_map() -> void:
	page = Gen3PokenavMap.new(_data, _events, box, _options)
	_help = "zoomed" if page.zoomed else "full"
	_titles[&"map"] = {"at": 0, "staying": true}


func _on_map() -> void:
	match page.step(_held, _pressed):
		Gen3PokenavMap.Event.ZOOM:
			play("select")
			page.start_zoom()
			run([page.change_zoom, call_once(func() -> void: _help = "zoomed" if page.zoomed else "full")])
		Gen3PokenavMap.Event.LEAVE:
			play("select")
			run([_dimmed.bind(float(FADE_FULL)), call_once(_return)])


func _return() -> void: # Back to the menu, the cursor where it was.
	page = null
	_titles.clear()
	_absent = true
	_lifted = false
	run([_risen, _dimmed.bind(0.0), call_once(_enter.bind(menu, cursor)), _arrived])


func _enter(which: StringName, at: int) -> void:
	_set_entries(which, at)
	_describe(entries[at])
	_entering = _look["enter"]
	_leaving = GONE
	_absent = false
	_purple = which != &"main"
	if engine == &"emerald":
		_nudges[at] = NUDGE_FRAMES
	else:
		play("win_open")
	for title: StringName in [&"main", &"sub"]:
		if (title == &"main" or which == &"search") and not _staying(title):
			_titles[title] = {"at": 0, "staying": true, "name": "search" if title == &"sub" else ("main" if which == &"main" else "condition")}


func _staying(title: StringName) -> bool:
	return bool((_titles.get(title, {}) as Dictionary).get("staying", false))


func _depart(titles: Array) -> void:
	_leaving = 0
	for title: StringName in titles:
		if _titles.has(title):
			_titles[title]["staying"] = false


func _departed() -> bool:
	return _leaving >= int(_look["wait"]) + ZOOM_FRAMES + 1 and not _titles.values().any(func(title: Dictionary) -> bool: return not title["staying"])


func _arrived() -> bool: # Ruby reads the buttons while the labels are still coming.
	if engine == &"ruby":
		return _color == (int(_look["colors"]) if _purple else 0)
	return _entering == 0 and _nudged() and _titled() and _color == (int(_look["colors"]) if _purple else 0)


func _nudged() -> bool:
	return range(entries.size()).all(func(index: int) -> bool: return _nudges[index] == (NUDGE_FRAMES if index == cursor else 0))


func _titled() -> bool:
	return _titles.keys().all(func(title: StringName) -> bool: return int(_titles[title]["at"]) == int(_look[title][0]))


func _risen() -> bool:
	return _lift == (LIFT if _lifted else 0)


func _shaded(to: float, rate: float) -> bool:
	_shade = move_toward(_shade, to, rate)
	fade = int(_shade)
	return _shade == to


func _dimmed(to: float) -> bool: # `PokenavFadeScreen`: all but the header and the spinning PokéNav.
	_dim = move_toward(_dim, to, _look["page"])
	return _dim == to


func animate() -> void:
	if page != null:
		page.tick()
	if _entering > 0:
		_entering -= 1
	elif _leaving == GONE:
		for index: int in _nudges.size():
			_nudges[index] = move_toward(_nudges[index], NUDGE_FRAMES if index == cursor else 0, 1)
	if _leaving != GONE:
		_leaving += 1
		_absent = _absent or _leaving > int(_look["wait"]) + ZOOM_FRAMES
	_color = move_toward(_color, int(_look["colors"]) if _purple else 0, 1)
	_lift = move_toward(_lift, LIFT if _lifted else 0, _look["lift"])
	for title: StringName in _titles.keys():
		var row: Dictionary = _titles[title]
		row["at"] = move_toward(row["at"], int(_look[title][0]) if row["staying"] else 0, 1)
		if int(row["at"]) == 0 and not row["staying"]:
			_titles.erase(title)


static func has_ribbons(data: GameData, events: Gen3EventData) -> bool: # The party's and the boxes' Pokémon.
	return not Gen3PokenavMons.new(data, events).winners().is_empty()


func compose() -> Image:
	var canvas := Gen3Canvas.new()
	if page != null:
		page.draw(canvas)
	else:
		_draw_menu(canvas)
	for title: StringName in _titles:
		_draw_title(canvas, title)
	canvas.fade(int(_dim))
	var lift: int = _lift / 2
	canvas.draw(_art.header(_help), Vector2i(0, -lift))
	canvas.draw(_art.spinner(clock), (_art.look["spinner"] as Vector2i) - Vector2i(0, lift))
	return canvas.image


func _draw_menu(canvas: Gen3Canvas) -> void:
	canvas.image.blit_rect(_art.dots(_color, _look["colors"]), Rect2i(Vector2i(clock / 2 % 8, 0), Gen3Canvas.SIZE), Vector2i.ZERO)
	canvas.draw(_art.outline(), Vector2i.ZERO)
	canvas.draw(_art.message(described), Vector2i.ZERO)
	if _lamp and clock / int(_look["blink"]) % 2 == 0:
		canvas.draw(_art.light(), _art.look["light"])
	if _absent:
		return
	for index: int in entries.size():
		_draw_label(canvas, index)


func _draw_label(canvas: Gen3Canvas, index: int) -> void:
	var row: Vector2i = ROWS[menu]
	var at := Vector2i(int(_look["rest"]) - _nudges[index] * int(_look["nudge"]) / NUDGE_FRAMES, row.x + _rows[index] * row.y - 8)
	if index == cursor and _leaving != GONE:
		_draw_leaving(canvas, entries[index], at, _leaving - int(_look["wait"]))
		return
	var away: float = float(_entering) / float(_look["enter"])
	if _leaving != GONE:
		away = minf(float(_leaving) / float(_look["leave"]), 1.0)
	at.x += floori((EXIT_X - at.x) * away)
	var lit: bool = index == cursor and (engine == &"ruby" or _entering == 0)
	canvas.draw(_art.label(entries[index], int(sin((clock * 3 & 0x7F) * TAU / 256.0) * 256.0) >> 5 if lit else 0), at)


func _draw_leaving(canvas: Gen3Canvas, entry: String, at: Vector2i, step: int) -> void: # The chosen label doubles in size and fades out.
	if step > ZOOM_FRAMES:
		return
	var weights: Array = GHOSTS[engine][maxi(step, 0)] if step >= 0 else [16, 0]
	var grown: Vector2i = Gen3PokenavArt.LABEL * (ZOOM_FRAMES + maxi(step, 0)) / ZOOM_FRAMES
	for part: Image in _art.ghost(entry, weights[0], weights[1]):
		canvas.draw(Gen3Canvas.scaled(part, grown), at + (Gen3PokenavArt.LABEL - grown) / 2)


func _draw_title(canvas: Gen3Canvas, title: StringName) -> void:
	var row: Dictionary = _titles[title]
	var look: Array = _look[title]
	var way: float = float(row["at"]) / float(look[0])
	if title == &"map":
		var x: int = floori(lerpf(look[2], look[3], way))
		var halves: Array[Image] = _art.title("map", false, page != null and page.zoomed)
		canvas.draw(halves[1], Vector2i(x + int(look[4]), look[1]))
		canvas.draw(halves[0], Vector2i(x, look[1]))
		return
	_art.draw_title(canvas, row["name"], title == &"sub", way, look[1])
