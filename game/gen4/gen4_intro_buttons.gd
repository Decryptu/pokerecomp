class_name Gen4IntroButtons
extends RefCounted

## The choices of Oak's speech on the touch screen (`OakSpeech_MultichoiceMenuHandleInputVertical`):
## a background of buttons, their words on the one in front and, between the two, the light that
## shows where the cursor is. The light only comes on with the first press of a button.

enum Kind { TOPICS, BOY, GIRL } ## A boy's yes and no are at the right of him, a girl's at the left of her.
const ARCHIVE: StringName = &"intro"
const WORDS: int = 0
const LIGHT: int = 1
const BUTTONS: int = 2
const COLOURS: int = 33
const ROW: int = 7
const TILES: int = 37
const LIGHT_TILES: int = 42
const FONT: int = 4
const TEXT_ROW: int = 14
const INK: int = 15
const SHADOW: int = 1
const SHOWN: int = 20 ## Steps from a choice to its answer, the light going on and off.
const FLASH: int = 3
const LOOKS: Array[Dictionary] = [
	{
		"map": 47, "light": 49, "scrolls": [0, 0x1C7, 0x18F], "text_y": 8, "touch": [Rect2i(50, 20, 163, 30), Rect2i(50, 76, 163, 30), Rect2i(50, 132, 163, 30)],
		"words": [Rect2i(7, 3, 18, 3), Rect2i(7, 10, 18, 3), Rect2i(7, 17, 18, 3)],
	},
	{
		"map": 48, "light": 50, "scrolls": [0, 0x1AF], "text_y": 4, "aside": 0x88, "touch": [Rect2i(138, 26, 115, 57), Rect2i(138, 108, 115, 56)],
		"words": [Rect2i(17, 6, 13, 3), Rect2i(17, 16, 13, 3)],
	},
	{
		"map": 48, "light": 50, "scrolls": [0, 0x1AF], "text_y": 4, "touch": [Rect2i(10, 26, 115, 57), Rect2i(10, 108, 115, 56)],
		"words": [Rect2i(2, 6, 13, 3), Rect2i(2, 16, 13, 3)],
	},
]

var pressed: bool = false ## Something was done on this step, which is heard.
var _files: Gen4Files
var _data: GameData
var _surface: Gen4Surface
var _look: Dictionary
var _windows: Array[Gen4Window] = []
var _cursor: int = 0
var _lit: bool = false
var _chosen_for: int = 0


func _init(surface: Gen4Surface, data: GameData, kind: Kind) -> void:
	_surface = surface
	_data = data
	_files = data.gen4_files()
	_look = LOOKS[kind]
	var layer: Gen4Layer = surface.layer(BUTTONS)
	layer.load_map(_files, ARCHIVE, _look["map"])
	layer.repaint(Rect2i(0, 0, 32, 24), ROW)
	surface.colours.load(_files, ARCHIVE, COLOURS, ROW, 3)
	layer.load_tiles(_files, ARCHIVE, TILES)
	for number: int in [LIGHT, BUTTONS]:
		surface.layer(number).scroll = Vector2i(_look.get("aside", 0), 0)


func write(rows: Array) -> void:
	var font: Gen4Font = Gen4Font.of(_data, FONT)
	for index: int in rows.size():
		var area: Rect2i = _look["words"][index]
		var window: Gen4Window = _surface.window(WORDS, area, TEXT_ROW)
		window.colours(INK, SHADOW, 0)
		window.write(font, rows[index], (area.size.x * Nds2d.TILE - Gen4Font.of(_data).text_width(rows[index])) / 2, _look["text_y"])
		_windows.append(window)


func erase() -> void: ## The words.
	for window: Gen4Window in _windows:
		window.get_parent().remove_child(window)
		window.free()
	_windows.clear()


func step(pad: Gen4Pad) -> int: ## The button's number once its light has flashed, or [constant Gen4List.NOTHING].
	pressed = false
	if _chosen_for > 0:
		_chosen_for += 1
		if _chosen_for > SHOWN:
			_chosen_for = 0
			return _cursor
	else:
		_take(pad)
	if _chosen_for % FLASH == 0 and _chosen_for > 0:
		_surface.layer(LIGHT).visible = _chosen_for / FLASH % 2 == 1
	return Gen4List.NOTHING


func _take(pad: Gen4Pad) -> void:
	if pad.touched:
		for index: int in (_look["touch"] as Array).size():
			if (_look["touch"][index] as Rect2i).has_point(pad.touch):
				_light()
				_move(index)
				_chosen_for = 1
	elif not _lit:
		if [PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN].any(pad.hit):
			pressed = true
			_light()
	elif pad.hit(PokeButton.UP):
		if _cursor > 0:
			_move(_cursor - 1)
	elif pad.hit(PokeButton.DOWN):
		if _cursor < _windows.size() - 1:
			_move(_cursor + 1)
	elif pad.hit(PokeButton.A):
		_move(_cursor)
		_chosen_for = 1
	elif pad.hit(PokeButton.B):
		_move(_windows.size() - 1)
		_chosen_for = 1


func _light() -> void:
	_lit = true
	var layer: Gen4Layer = _surface.layer(LIGHT)
	layer.load_map(_files, ARCHIVE, _look["light"])
	layer.load_tiles(_files, ARCHIVE, LIGHT_TILES)
	layer.visible = true


func _move(to: int) -> void:
	_cursor = to
	pressed = true
	_surface.layer(LIGHT).scroll.y = _look["scrolls"][to]
