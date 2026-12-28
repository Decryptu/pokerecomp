class_name Gen5Buttons
extends RefCounted
## Generation 5's menus made of buttons (`app_taskmenu`): the one chosen blinks before it answers, and B chooses the last.

const NOTHING: int = Gen4List.NOTHING
const FRAME: int = 32
const FRAME_COLOURS: int = 31
const ICON: int = 9 ## Three tiles for the arrow that leaves, on the middle row.
const WIDE: int = 13
const HIGH: int = 3
const TEXT := Vector2i(10, 6)
const INK: int = 14
const MOVE_INK: int = 13
const SHADOW: int = 15
const PULSE: int = 6 ## The colour that comes and goes on the button under the cursor.
const PULSE_PACE: int = 0x400 ## Of a turn of 0x10000, at each vertical blank.
const DARK := Vector3i(5, 10, 13)
const LIGHT := Vector3i(12, 25, 30)
const BLINK: int = 4 ## Vertical blanks.
const BLINKS: int = 16
const MOVED: StringName = &"SEQ_SE_SELECT1"
const CHOSEN: StringName = &"SEQ_SE_DECIDE1"
const LEFT: StringName = &"SEQ_SE_CANCEL1"

var at: int = 0
var heard: StringName = &"" ## What the last [method step] sounded like.
var by_pen: bool = false ## No button is lit until the pad is used.
var locked: bool = false ## Only the pen counts.
var lit: bool = true: ## Whether the cursor is on this menu at all.
	set(value):
		lit = value
		_light(value)
var shown: bool = true:
	set(value):
		shown = value
		for window: Gen4Window in _windows:
			window.visible = value
var _rows: Array ## `[text, value, ink]`, the ink if it is another; the last leaves if its fourth is true.
var _area: Rect2i ## Of the first, in tiles.
var _windows: Array[Gen4Window] = []
var _colours := Gen4Palette.new(Gen4Palette.ROW * 2)
var _own: PackedByteArray ## Its colours as they are.
var _turn: int = 0
var _blink: int = -1


## [param corner] is the menu's bottom right one in tiles, or its top left one with [param downward].
func _init(
		surface: Gen4Surface, data: GameData, number: int, rows: Array, corner := Vector2i(32, 24), wide: int = WIDE, downward: bool = false,
		high: int = HIGH) -> void:
	_rows = rows
	_area = Rect2i(corner if downward else corner - Vector2i(wide, high * rows.size()), Vector2i(wide, high))
	_draw(surface, data, number)
	_light(true)


func _draw(surface: Gen4Surface, data: GameData, number: int) -> void:
	_own = Nds2d.palette(data.gen4_files().unpacked(Gen5Common.ARCHIVE, FRAME_COLOURS))
	_colours.put(_own, 0, Gen4Palette.ROW * 2)
	var tiles: PackedByteArray = Nds2d.characters(data.gen4_files().unpacked(Gen5Common.ARCHIVE, FRAME))["pixels"]
	for index: int in _rows.size():
		var window: Gen4Window = surface.window(number, _place(index))
		window.palette = _colours
		_windows.append(window)
		_write(index, tiles, Gen5Font.of(data))


func _write(index: int, tiles: PackedByteArray, font: Gen4Font) -> void:
	var window: Gen4Window = _windows[index]
	window.show_pixels(Gen5Window.tiled(tiles, _frame(leaves(index)), _area.size))
	window.colours(int(_rows[index][2]) if _rows[index].size() > 2 else INK, SHADOW, 0)
	window.write(font, _rows[index][0], TEXT.x, TEXT.y)


func _place(index: int) -> Rect2i: ## In tiles.
	return Rect2i(_area.position + Vector2i(0, index * _area.size.y), _area.size)


func _frame(leaving: bool) -> PackedInt32Array:
	var out := PackedInt32Array()
	for y: int in _area.size.y:
		for x: int in _area.size.x:
			var icon: int = x - _area.size.x + 3
			var within: bool = y > 0 and y < _area.size.y - 1
			out.append(ICON + icon if leaving and within and icon in [0, 1] else Gen5Window.box_tile(Vector2i(x, y), _area.size - Vector2i.ONE))
	return out


func leaves(index: int) -> bool:
	return _rows[index].size() > 3 and bool(_rows[index][3])


func _light(on: bool) -> void:
	for index: int in _windows.size():
		_windows[index].row = 0 if on and index == at else 1


func point(index: int) -> void: ## The cursor, without a sound.
	at = clampi(index, 0, _rows.size() - 1)
	_light(not by_pen)


func step(pad: Gen4Pad) -> int: ## A row's value once it has blinked, or [constant NOTHING].
	heard = &""
	pulse()
	if _blink >= 0:
		_blink += 2
		_light(_blink / BLINK % 2 == 0)
		return int(_rows[at][1]) if _blink >= BLINKS else NOTHING
	if not _pen(pad) and not locked:
		_keys(pad)
	return NOTHING


func pulse() -> void: ## The colour under the cursor comes and goes.
	_turn = (_turn + PULSE_PACE * 2) & 0xFFFF
	var share: float = (cos(_turn * TAU / 0x10000) + 1.0) / 2.0
	var bits := Vector3i((Vector3(LIGHT - DARK) * share).floor()) + DARK
	_colours.set_colour(PULSE, Gen4Palette.colour_of(bits.x | bits.y << 5 | bits.z << 10))


func _pen(pad: Gen4Pad) -> bool:
	for index: int in _rows.size():
		var area: Rect2i = _place(index)
		if pad.touched_in(Rect2i(area.position * Nds2d.TILE, area.size * Nds2d.TILE)):
			by_pen = true
			choose(index)
			return true
	return false


func touched(pad: Gen4Pad) -> bool:
	return pad.touched_in(Rect2i(_area.position * Nds2d.TILE, _area.size * Vector2i(1, _rows.size()) * Nds2d.TILE))


func _ways() -> Array[int]: ## To the button before and to the one after.
	return [PokeButton.UP, PokeButton.DOWN]


func _keys(pad: Gen4Pad) -> void:
	var ways: Array[int] = _ways()
	if pad.hit(PokeButton.B):
		by_pen = false
		choose(_rows.size() - 1)
		heard = LEFT
	elif by_pen:
		if pad.hit(PokeButton.A) or ways.any(pad.hit):
			by_pen = false
			heard = MOVED
			_light(true)
	elif pad.hit(PokeButton.A):
		choose(at)
	elif ways.any(pad.again):
		at = posmod(at + (-1 if pad.again(ways[0]) else 1), _rows.size())
		_turn = 0
		heard = MOVED if _rows.size() > 1 else &""
		_light(true)


func choose(index: int) -> void: ## As the pad does.
	at = index
	_blink = 0
	heard = LEFT if leaves(index) else CHOSEN
	_light(true)


func is_chosen() -> bool: ## It blinks.
	return _blink >= 0


func settle() -> void: ## It has blinked, and may again.
	_blink = -1
	_light(lit)


func wear(colours: Gen4Palette) -> void: ## Two other rows, or its own again.
	for window: Gen4Window in _windows:
		window.palette = colours if colours != null else _colours


func lighten(sixteenths: int) -> void: ## Towards white, as `G2_SetBlendBrightness` does behind a question.
	_colours.blend(0, Gen4Palette.ROW * 2, Color.WHITE, sixteenths, _own)


func close() -> void:
	for window: Gen4Window in _windows:
		Gen4Talk.drop(window)
	_windows.clear()
