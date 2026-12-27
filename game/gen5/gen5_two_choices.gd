class_name Gen5TwoChoices
extends RefCounted

## Two answers one above the other on the lower screen (`ui_yes_no_menu.c`), the second being what B says too.

const NONE: int = -1
enum { COLOURS = 163, TILES = 164, MAP = 165 } ## Members of `app_menu`.
const FRAME: int = 2 ## Backgrounds,
const WORDS: int = 1
const ROW: int = 1 ## and the first of the frame's two rows of colours.
const HALVES: Array[Rect2i] = [Rect2i(0, 0, 32, 11), Rect2i(0, 11, 32, 13)] ## In tiles, one for each row,
const TEXTS: Array[Rect2i] = [Rect2i(0, 5, 32, 6), Rect2i(0, 11, 32, 6)]
const TEXT_Y: int = 16
const TOUCH: Array[Rect2i] = [Rect2i(8, 32, 239, 48), Rect2i(8, 80, 239, 48)]
const CORNERS: Array[Rect2i] = [Rect2i(0, 40, 255, 47), Rect2i(0, 88, 255, 47)]
const FLASH: Dictionary[int, int] = {1: 1, 2: 2, 4: 1, 5: 0, 7: 1, 8: 2, 10: 1, 11: 0} ## The colours, by tick after an answer.
const FLASHES: int = 14

var answer: int = NONE
var _page: Gen4Page
var _colours: PackedByteArray
var _cursor: Gen5BattleCursor
var _windows: Array[Gen5Window] = []
var _at: int = 0
var _chosen: int = NONE
var _tick: int = 0
var _by_pen: bool = false


func _init(page: Gen4Page, by_pen: bool) -> void:
	_page = page
	_by_pen = by_pen
	var screen: Gen4Surface = page.bottom
	_colours = Nds2d.palette(page.files.unpacked(Gen5Common.ARCHIVE, COLOURS))
	var frame: Gen4Layer = screen.layer(FRAME)
	screen.set_priority(FRAME, 1)
	screen.set_priority(WORDS, 0)
	frame.load_tiles(page.files, Gen5Common.ARCHIVE, TILES)
	frame.load_map(page.files, Gen5Common.ARCHIVE, MAP)
	for half: int in HALVES.size():
		frame.repaint(HALVES[half], ROW + half)
		_light(half, 0)
	_cursor = Gen5BattleCursor.new(page, 0, 0, 0)


func ask(texts: Array[String]) -> void:
	for number: int in TEXTS.size():
		var window: Gen5Window = Gen5Window.open(_page.bottom, _page.data, WORDS, TEXTS[number])
		window.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)
		window.fill(0)
		window.write_centred(Gen5Font.of(_page.data), texts[number], TEXT_Y)
		_windows.append(window)
	_cursor.shown = not _by_pen
	_point()


func _light(half: int, which: int) -> void:
	_page.bottom.colours.put(_colours, (ROW + half) * Gen4Palette.ROW, Gen4Palette.ROW, (which + 1) * Gen4Palette.ROW)


func _point() -> void:
	var area: Rect2i = CORNERS[_at]
	_cursor.put([area.position, Vector2i(area.end.x, area.position.y), Vector2i(area.position.x, area.end.y), area.end])


func step(pad: Gen4Pad) -> void:
	if _chosen != NONE:
		_flash()
	elif not _windows.is_empty():
		_choose(pad)


func _choose(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.B):
		_decide(1)
	elif _by_pen and not pad.pressed.is_empty():
		_by_pen = false
		_cursor.shown = true
		_point()
		_page.sound(&"SEQ_SE_SELECT1")
	elif pad.hit(PokeButton.A):
		_decide(_at)
	elif pad.hit(PokeButton.UP) and _at == 1 or pad.hit(PokeButton.DOWN) and _at == 0:
		_at = 1 - _at
		_point()
		_page.sound(&"SEQ_SE_SELECT1")
	else:
		for number: int in TOUCH.size():
			if pad.touched_in(TOUCH[number]):
				_decide(number)


func _decide(which: int) -> void:
	_chosen = which
	_tick = 0
	_cursor.clear()
	_page.sound(&"SEQ_SE_CANCEL2" if which == 1 else &"SEQ_SE_DECIDE2")


func _flash() -> void:
	for tick: int in Gen5View.FRAMES:
		_tick += 1
		if FLASH.has(_tick):
			_light(_chosen, FLASH[_tick])
	if _tick >= FLASHES:
		answer = _chosen


func close() -> void:
	_cursor.clear()
	for number: int in [FRAME, WORDS]:
		_page.bottom.drop(number)
