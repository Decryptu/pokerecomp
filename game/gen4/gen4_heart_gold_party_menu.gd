class_name Gen4HeartGoldPartyMenu
extends RefCounted

## The orange buttons of HeartGold's party (`party_context_menu.c`), for the pen and the pad. The way
## out has a corner of its own; after the first four, what follows goes to the left column.

const ARCHIVE: StringName = &"plist_gra"
const TILES: int = 26
const FIRST_TILE: int = 10
const ROW: int = 2 ## Of the background colours.
const PLACES: Array[Rect2i] = [ ## `sButtonRects`, in tiles: those of a first menu, the way out, and those of a menu that follows one.
	Rect2i(16, 3, 16, 4), Rect2i(16, 7, 16, 4), Rect2i(16, 11, 16, 4), Rect2i(0, 2, 16, 4), Rect2i(0, 6, 16, 4), Rect2i(0, 10, 16, 4), Rect2i(0, 14, 16, 4),
	Rect2i(25, 19, 7, 5), Rect2i(16, 2, 16, 4), Rect2i(16, 6, 16, 4), Rect2i(16, 10, 16, 4), Rect2i(16, 14, 16, 4),
]
const OUT: int = 7
const FIRST_LEFT: int = 3
const FIRST_SECOND: int = 8
const RIGHT_ROWS: int = 4 ## The three buttons on the right, and the way out.
enum Look { PLAIN, LIT, PRESSED } ## Nine tiles of frame each.
const FRAME: Array[int] = [0, 1, 2, 3, -1, 5, 6, 7, 8] ## Row by row; the middle is the text's.
const PAPERS: Array[int] = [4, 11, 4]
const INK := Vector2i(14, 15)
const MOVE_INK := Vector2i(9, 10) ## Of the field moves.
const OUT_TEXT_Y: int = 4
const PRESS_STEPS: int = 2 ## For which a chosen one is dark, and then lit.
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const LEFT: StringName = &"SEQ_SE_GS_GEARCANCEL"

var at: int = 0
var heard: StringName = &"" ## What the last [method step] sounded like.
var _data: GameData
var _layer: Gen4Layer
var _rows: Array ## `[text, value]`; the last of the first four leaves.
var _second: bool
var _windows: Array[Gen4Window] = []
var _pressed: int = -1 ## Steps since one was chosen.


func _init(surface: Gen4Surface, data: GameData, number: int, rows: Array, second: bool) -> void:
	_data = data
	_layer = surface.layer(number)
	_rows = rows
	_second = second
	_layer.load_tiles(data.gen4_files(), ARCHIVE, TILES, FIRST_TILE)
	for index: int in rows.size():
		var area: Rect2i = PLACES[place(index, rows.size(), second)]
		_windows.append(surface.window(number, area.grow(-1), ROW))
		_draw(index, Look.LIT if index == at else Look.PLAIN)


static func place(index: int, count: int, second: bool) -> int: ## `sButtonWindowIDs`: which of [constant PLACES].
	if index == way_out(count, second):
		return OUT
	if second:
		return FIRST_SECOND + index
	return index if index < RIGHT_ROWS else FIRST_LEFT + index - RIGHT_ROWS


static func way_out(count: int, second: bool) -> int:
	return count - 1 if second else mini(count, RIGHT_ROWS) - 1


static func moved(from: int, count: int, second: bool, button: int) -> int: ## `sDpadNavParam_PartyMenu` and `sDpadNavParam_ContextMenu`.
	var right: int = count if second else mini(count, RIGHT_ROWS)
	var left: int = count - right
	if button in [PokeButton.LEFT, PokeButton.RIGHT]:
		if left == 0 or from == right - 1:
			return from
		return right + mini(from, left - 1) if from < right else mini(from - right, right - 2)
	var by: int = -1 if button == PokeButton.UP else 1
	return posmod(from + by, right) if from < right else right + posmod(from - right + by, left)


func step(pad: Gen4Pad) -> int: ## A row's value once it was pressed, or [constant Gen4List.NOTHING].
	heard = &""
	if _pressed < 0:
		_listen(pad)
		return Gen4List.NOTHING
	_pressed += 1
	if _pressed == PRESS_STEPS + 1:
		_draw(at, Look.LIT)
	return int(_rows[at][1]) if _pressed == 2 * PRESS_STEPS + 1 else Gen4List.NOTHING


func _listen(pad: Gen4Pad) -> void:
	for index: int in _rows.size():
		var area: Rect2i = PLACES[place(index, _rows.size(), _second)]
		if pad.touched_in(Rect2i(area.position * Nds2d.TILE, area.size * Nds2d.TILE)):
			_choose(index)
			return
	if pad.hit(PokeButton.A):
		_choose(at)
	elif pad.hit(PokeButton.B):
		_choose(way_out(_rows.size(), _second))
	else:
		_move(pad)


func _move(pad: Gen4Pad) -> void:
	for button: int in [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if not pad.again(button):
			continue
		var next: int = moved(at, _rows.size(), _second, button)
		if next != at:
			_draw(at, Look.PLAIN)
			_draw(next, Look.LIT)
			at = next
			heard = CHOSEN
		return


func _choose(index: int) -> void:
	heard = LEFT if index == way_out(_rows.size(), _second) else CHOSEN
	_draw(at, Look.PLAIN)
	at = index
	_draw(at, Look.PRESSED)
	_pressed = 0


func _draw(index: int, look: Look) -> void:
	var out: bool = index == way_out(_rows.size(), _second)
	var area: Rect2i = PLACES[place(index, _rows.size(), _second)]
	for y: int in area.size.y:
		for x: int in area.size.x:
			var tile: int = FRAME[_third(y, area.size.y) * 3 + _third(x, area.size.x)]
			if tile >= 0:
				_layer.put_entry(area.position.x + x, area.position.y + y, FIRST_TILE + look * FRAME.size() + tile | ROW << 12)
	var window: Gen4Window = _windows[index]
	var font: Gen4Font = Gen4Font.of(_data, 4)
	var ink: Vector2i = MOVE_INK if index >= RIGHT_ROWS and not out else INK
	window.fill(PAPERS[look])
	window.colours(ink.x, ink.y, PAPERS[look])
	if out:
		window.write_centred(font, _rows[index][0], OUT_TEXT_Y)
	else:
		window.write(font, _rows[index][0])


static func _third(at_tile: int, size: int) -> int:
	return 0 if at_tile == 0 else 2 if at_tile == size - 1 else 1


func close() -> void:
	for index: int in _rows.size():
		_layer.fill(PLACES[place(index, _rows.size(), _second)], 0)
		_windows[index].get_parent().remove_child(_windows[index])
		_windows[index].free()
	_windows.clear()
