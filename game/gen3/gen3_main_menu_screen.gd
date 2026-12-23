class_name Gen3MainMenuScreen
extends Gen3Scene # main_menu.c's CONTINUE, NEW GAME and OPTION windows, the ones off the cursor darkened.

const DIM: int = 7
const PAPER: int = 10
const HEADER: Array = [11, 12]
const INFO: Array = [1, 12]
const GENDERS: Array = [0x7E04, 0x547F] # `RGB(4, 16, 31)` and `RGB(31, 3, 21)`.
const WINDOWS: Dictionary = { # Each window's inside in cells, with a save and without.
	&"ruby": [[Rect2i(2, 1, 26, 6), Rect2i(2, 9, 26, 2), Rect2i(2, 13, 26, 2)], [Rect2i(2, 1, 26, 2), Rect2i(2, 5, 26, 2)]],
	&"firered": [[Rect2i(3, 1, 24, 10), Rect2i(3, 13, 24, 2)], []],
}
const ENGINES: Dictionary = { # `values` are where a row's value starts, or ends when `right`.
	&"ruby": {
		"head": Vector2i.ZERO, "bright": [7, 7, 7, 7], "backdrop": true, "hides": true, "leave": WHITE,
		"rows": [["player", Vector2i(0, 16), 56, false], ["time", Vector2i(112, 16), 208, true], ["pokedex", Vector2i(0, 32), 56, false], ["badges", Vector2i(112, 32), 189, false]],
	},
	&"firered": {
		"head": Vector2i(2, 2), "bright": [6, 6, 6, 6], "backdrop": true, "hides": false, "leave": BLACK,
		"rows": [["player", Vector2i(2, 18), 62, false], ["time", Vector2i(2, 34), 62, false], ["pokedex", Vector2i(2, 50), 62, false], ["badges", Vector2i(2, 66), 62, false]],
	},
	&"emerald": {
		"head": Vector2i(0, 1), "bright": [7, 7, 7, 7], "backdrop": false, "hides": true, "leave": WHITE,
		"rows": [["player", Vector2i(0, 17), 100, true], ["time", Vector2i(108, 17), 208, true], ["pokedex", Vector2i(0, 33), 100, true], ["badges", Vector2i(108, 33), 208, true]],
	},
}

var cursor: int = 0
var actions: Array[StringName] = []
var _assets: Gen3Assets
var _look: Dictionary
var _windows: Array
var _save: Dictionary
var _shown: bool = false
var _chosen: StringName = &""
var _page: Image
var _dark: Image


func _init(game_data: GameData, options: Dictionary = {}) -> void: # Options: `save`, `frame` (the OPTION screen's), and `from_options`, which returns to its row.
	super(game_data)
	_assets = data.gen3_assets(&"main_menu")
	_look = ENGINES[engine]
	_save = options.get("save", {})
	var saved: bool = not _save.is_empty()
	_windows = WINDOWS.get(engine, WINDOWS[&"ruby"])[0 if saved else 1]
	actions.assign([&"continue", &"new_game", &"option"].slice(0 if saved else 1))
	actions.resize(_windows.size())
	if actions.is_empty():
		finish({"action": "new_game"})
		return
	var returns: bool = bool(options.get("from_options", false))
	cursor = actions.size() - 1 if returns else 0
	_shown = not bool(_look["hides"])
	_draw_page(int(options.get("frame", 0)))
	fade(0, 16, 0, BLACK if returns else WHITE)


func _colors_now() -> PackedInt32Array:
	var colors: PackedInt32Array = Gen3Canvas.colors(_assets.bytes("menu_text"))
	if engine == &"ruby":
		var plain_text: PackedInt32Array = colors_of("text_palette", ui)
		colors.resize(16)
		for pair: Array in [[PAPER, 15], [11, 14], [12, 8], [1, 1]]:
			colors[pair[0]] = plain_text[pair[1]]
		colors[11] = Gen3FieldVram.rgba(BLACK)
	elif engine == &"emerald":
		for pair: Array in [[PAPER, WHITE], [11, 0x318C], [12, 0x675A]]:
			colors[pair[0]] = Gen3FieldVram.rgba(pair[1])
	colors[1] = Gen3FieldVram.rgba(GENDERS[clampi(int(_save.get("gender", 0)), 0, 1)])
	return colors


func _draw_page(frame_index: int) -> void:
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var colors: PackedInt32Array = _colors_now()
	for index: int in _windows.size():
		canvas.frame(window_frame(frame_index), _windows[index], colors[PAPER])
		var corner: Vector2i = _windows[index].position * 8
		write(canvas.image, corner + _look["head"], _assets.bytes(actions[index]), colors, HEADER)
		if actions[index] == &"continue":
			_draw_save(canvas.image, corner, colors)
	_page = canvas.image
	_dark = tinted("page", _page, DIM, BLACK)


func _draw_save(target: Image, corner: Vector2i, colors: PackedInt32Array) -> void:
	var values: Dictionary = {
		"player": String(_save.get("player_name", "")), "time": played(_save.get("play_time", 0), engine == &"ruby"),
		"pokedex": str(int(_save.get("dex_count", -1))), "badges": str(int(_save.get("badges", 0))),
	}
	for row: Array in _look["rows"]:
		if row[0] == "pokedex" and values["pokedex"] == "-1":
			if engine != &"ruby":
				continue
			values["pokedex"] = "0"
		var at: Vector2i = corner + row[1]
		write(target, at, _assets.bytes(row[0]), colors, INFO)
		var left: int = int(row[2]) - (font.width(values[row[0]]) if row[3] else 0)
		write(target, Vector2i(corner.x + left, at.y), values[row[0]], colors, INFO)


func _step() -> void:
	if fading():
		return
	if _chosen != &"":
		finish({"action": String(_chosen)})
		return
	if not _shown:
		_shown = true
		return
	if hit(PokeButton.A):
		_leave(actions[cursor], BLACK)
	elif hit(PokeButton.B):
		_leave(&"title", int(_look["leave"]))
	elif hit(PokeButton.UP):
		cursor = maxi(cursor - 1, 0)
	elif hit(PokeButton.DOWN):
		cursor = mini(cursor + 1, actions.size() - 1)


func _leave(action: StringName, color: int) -> void:
	sound("select")
	_chosen = action
	fade(0, 0, 16, color)


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("menu_palette").decode_u16(0)))
	if _shown and _page != null:
		if _look["backdrop"] and _chosen != &"title":
			canvas.fade(DIM)
		_draw_windows(canvas)
	return shaded(canvas)


func _draw_windows(canvas: Gen3Canvas) -> void:
	if _chosen == &"title":
		canvas.draw(_page, Vector2i.ZERO)
		return
	var margins: Array = _look["bright"]
	var lit: Rect2i = Rect2i(_windows[cursor].position * 8, _windows[cursor].size * 8)
	lit = lit.grow_individual(margins[0], margins[1], margins[2], margins[3])
	canvas.draw(_dark, Vector2i.ZERO)
	if _look["backdrop"]:
		canvas.fill(lit, Gen3FieldVram.rgba(_assets.bytes("menu_palette").decode_u16(0)))
	canvas.draw(_page, lit.position, lit)
