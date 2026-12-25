class_name Gen4IntroYesNo
extends RefCounted

## `oaks_speech_yesnomenu.c`: whether the controls were understood, by pen or by button.

const ARCHIVE: StringName = &"a/2/3/7"
const COLOURS: int = 0
const TILES: int = 1
const MAP: int = 10
const ROW: int = 7
const CURSOR: Array[int] = [12, 13, 14] ## Characters, cells, animations.
const CURSOR_COLOURS: int = 11
const CURSOR_ROW: int = 4
const CURSOR_AT: Array[Vector2i] = [Vector2i(128, 72), Vector2i(128, 120)]
const LYING: int = 1
const PRESSED: int = 3
const AREAS: Array[Rect2i] = [Rect2i(4, 8, 24, 2), Rect2i(4, 14, 24, 2)]
const TOUCH: Array[Rect2i] = [Rect2i(3, 50, 248, 42), Rect2i(3, 99, 248, 41)]

var pressed: bool = false ## Something was done on this step, which is heard.
var _surface: Gen4Surface
var _windows: Array[Gen4Window] = []
var _cursor: Gen4Sprite
var _at: int = 0


func _init(surface: Gen4Surface, data: GameData, rows: Array) -> void: ## Yes and no in [param rows].
	_surface = surface
	var files: Gen4Files = data.gen4_files()
	var back: Gen4Layer = surface.layer(Gen4IntroButtons.BUTTONS)
	surface.colours.load(files, ARCHIVE, COLOURS, ROW, 1)
	back.load_tiles(files, ARCHIVE, TILES)
	back.load_map(files, ARCHIVE, MAP)
	back.repaint(Rect2i(0, 0, 32, 24), ROW)
	back.scroll = Vector2i.ZERO
	for index: int in AREAS.size():
		var window: Gen4Window = surface.window(Gen4IntroButtons.WORDS, AREAS[index], Gen4IntroButtons.TEXT_ROW)
		window.colours(Gen4IntroButtons.INK, Gen4IntroButtons.SHADOW, 0)
		window.write(Gen4Font.of(data, Gen4IntroButtons.FONT), rows[index])
		_windows.append(window)
	surface.sprite_colours.load(files, ARCHIVE, CURSOR_COLOURS, CURSOR_ROW, 1)
	_cursor = surface.sprite(Gen4Cells.open(files, ARCHIVE, CURSOR[0], CURSOR[1], CURSOR[2]), LYING, CURSOR_AT[0])
	_cursor.row = CURSOR_ROW
	_cursor.speed = Gen4Sprite.SPEED
	_show(true)


func step(pad: Gen4Pad) -> int: ## 0 for yes and 1 for no once the cursor has flashed, or [constant Gen4List.NOTHING].
	pressed = false
	if _cursor.sequence == PRESSED:
		if not _cursor.finished():
			return Gen4List.NOTHING
		_show(false)
		for window: Gen4Window in _windows:
			window.get_parent().remove_child(window)
			window.free()
		_surface.remove_child(_cursor)
		_cursor.free()
		return _at
	for index: int in TOUCH.size():
		if pad.touched_in(TOUCH[index]):
			_choose(index)
			return Gen4List.NOTHING
	if pad.hit(PokeButton.UP) or pad.hit(PokeButton.DOWN):
		_move(0 if pad.hit(PokeButton.UP) else 1)
	elif pad.hit(PokeButton.A):
		_choose(_at)
	elif pad.hit(PokeButton.B):
		_choose(1)
	return Gen4List.NOTHING


func _move(to: int) -> void:
	pressed = pressed or to != _at
	_at = to
	_cursor.position = CURSOR_AT[to]


func _choose(index: int) -> void:
	_move(index)
	pressed = true
	_cursor.play(PRESSED)


func _show(on: bool) -> void:
	_surface.layer(Gen4IntroButtons.BUTTONS).visible = on
	_surface.layer(Gen4IntroButtons.WORDS).visible = on
