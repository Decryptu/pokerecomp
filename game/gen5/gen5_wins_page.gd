class_name Gen5WinsPage
extends Gen5StoryPage

## How often each cup of the World Tournament was won (`world_tournament_win_record.c`): the player on the top screen, and a list of the
## cups that are open below. The answer is 1 when X closes it.

enum Below { WORDS, FRONT, ROWS, BACK }
enum Text { TITLE = 1, TYPES = 3, CUPS = 20, TOTAL = 33, NAME }

const ARCHIVE: StringName = &"win_record"
const TEXTS: int = 411
const CUPS: Array[Gen5Tournament.Cup] = [
	Gen5Tournament.Cup.DRIFTVEIL, Gen5Tournament.Cup.UNOVA, Gen5Tournament.Cup.KANTO, Gen5Tournament.Cup.JOHTO, Gen5Tournament.Cup.HOENN,
	Gen5Tournament.Cup.SINNOH, Gen5Tournament.Cup.WORLD, Gen5Tournament.Cup.CHAMPIONS, Gen5Tournament.Cup.RENTAL,
	Gen5Tournament.Cup.RENTAL_MASTER, Gen5Tournament.Cup.MIX, Gen5Tournament.Cup.MIX_MASTER,
]
const TYPES: Array[int] = [0, 9, 10, 11, 12, 14, 1, 3, 4, 2, 13, 6, 5, 7, 15, 16, 8] ## In the order of their names.
const MOST: int = 9999
const TITLE := Rect2i(1, 1, 30, 2)
const TITLE_ROW: int = 8
const TITLE_INKS := Vector2i(15, 2)
const FACTS: Array[Rect2i] = [Rect2i(2, 7, 16, 2), Rect2i(4, 9, 16, 2), Rect2i(2, 12, 20, 2), Rect2i(4, 14, 16, 2)]
const ROW: int = 2 ## The colours of all that is written.
const INKS := Vector2i(14, 15)
const FIGURES: String = "0000"
const PERSON := Vector2i(192, 96)
const SEEN: int = 6
const PLATE := Rect2i(1, 0, 28, 3) ## Of a row, one above those that are seen.
const PLATE_MAP: int = 9
const HIGH: int = PLATE.size.y * Nds2d.TILE
const LINE_AT := Vector2i(16, 4)
const LINE := Vector2i(26, 2)
const WINS_AT: int = 144
const PIECES := Vector3i(5, 6, 13)
const KNOB := Vector2i(248, 40)
const TRACK := Rect2i(244, 32, 8, 128)
const TRACK_AT := Vector2i(248, 96)
const TRAVEL: int = 112
const PACES: Array[int] = [3, 4, 6, 8, 12, 24] ## Dots at each vertical blank, faster by every fourth row while a button is held.
const BAR_ROW: int = 11
const BUTTONS: Dictionary[Gen5TouchBar.Round, Vector2i] = {
	Gen5TouchBar.Round.LEFT: Vector2i(136, 168), Gen5TouchBar.Round.RIGHT: Vector2i(168, 168),
	Gen5TouchBar.Round.CLOSE: Vector2i(200, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const MOVED: StringName = &"SEQ_SE_SELECT1"
const DRAGGED: StringName = &"SEQ_SE_SYS_06"
const LEFT_WITH: StringName = &"SEQ_SE_CANCEL1"
const WIPE: int = 3
const DRIFT: float = 0.5
const DRIFTS_FOR: int = 32

var _state: Gen4State
var _wins: Array[Array] = [] ## `[name, how often]`.
var _lines: Array[Gen4Window] = []
var _plate: PackedInt32Array
var _bar: Gen5TouchBar
var _knob: Gen4Sprite
var _first: int = 0
var _to: int = 0
var _off: int = 0 ## Dots that the rows have gone towards the next.
var _pace: int = PACES[0]
var _rows_held: int = 0
var _held_by: int = 0 ## The row under the pen, from 1; below 0 the knob.
var _drift: float = 0.0


func _init(game_data: GameData, state: Gen4State) -> void:
	super(game_data)
	_state = state


func _tell() -> void:
	_count()
	_draw_player()
	_draw_list()
	fade(DARK, 0, WIPE)
	var left: Gen5TouchBar.Round = Gen5TouchBar.Round.NONE
	while left == Gen5TouchBar.Round.NONE:
		await stepped
		if not _bar.flashing():
			_scroll()
		left = _bar.step(pad)
		if _bar.heard != &"":
			sound(LEFT_WITH)
		elif _wins.size() > SEEN and not _bar.pushing() and not _bar.flashing():
			_move()
	leave({"choice": int(left == Gen5TouchBar.Round.CLOSE)}, DARK, WIPE)


func step(now: Gen4Pad) -> void:
	super(now)
	_drift = fmod(_drift + DRIFT, DRIFTS_FOR)
	for surface: Gen4Surface in [top, bottom]:
		surface.layer(Below.BACK).scroll.y = -int(_drift)


func _count() -> void:
	var games := Gen5Tournament.new(data, _state)
	var texts: PackedStringArray = data.gen4_text(TEXTS)
	for index: int in CUPS.size():
		if index == 0 or games.is_open(CUPS[index]):
			_wins.append([texts[Text.CUPS + index], games.wins(games.record_of(CUPS[index]))])
	if games.is_open(Gen5Tournament.Cup.TYPE_EXPERT):
		for index: int in TYPES.size():
			_wins.append([texts[Text.TYPES + index], games.wins(TYPES[index])])


func _draw_player() -> void:
	var texts: PackedStringArray = data.gen4_text(TEXTS)
	top.colours.load(files, ARCHIVE, 1)
	for number: int in 3:
		paint(top, Below.FRONT + number, ARCHIVE, 4, 12 - number)
	var total: int = _wins.reduce(func(sum: int, row: Array) -> int: return sum + int(row[1]), 0)
	for index: int in FACTS.size():
		var window: Gen4Window = top.window(Below.WORDS, FACTS[index], ROW)
		window.colours(INKS.x, INKS.y, 0)
		if index == FACTS.size() - 1:
			_write_number(window, mini(total, MOST), 0)
		else:
			window.write(Gen5Font.of(data), [texts[Text.NAME], _state.player_name, texts[Text.TOTAL]][index])
	var still: Array = Gen5Pics.trainer_still(data, _state.gender)
	top.sprite_colours.put(still[1])
	top.sprite(still[0], 0, PERSON, 1)


func _write_number(window: Gen4Window, number: int, from: int) -> void:
	window.write_right(Gen5Font.of(data), str(number), from + Gen5Font.of(data).text_width(FIGURES), 0)


func _draw_list() -> void:
	bottom.colours.load(files, ARCHIVE, 0)
	bottom.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), TITLE_ROW * Gen4Palette.ROW)
	paint(bottom, Below.BACK, ARCHIVE, 3, 7)
	paint(bottom, Below.FRONT, ARCHIVE, 3, 8)
	var title: Gen4Window = bottom.window(Below.WORDS, TITLE, TITLE_ROW)
	title.colours(TITLE_INKS.x, TITLE_INKS.y, 0)
	title.write(Gen5Font.of(data), data.gen4_text(TEXTS)[Text.TITLE])
	bottom.layer(Below.ROWS).load_tiles(files, ARCHIVE, 3)
	_plate = Nds2d.screen(files.unpacked(ARCHIVE, PLATE_MAP))["entries"]
	for place: int in SEEN + 2:
		_lines.append(bottom.window(Below.ROWS, Rect2i(Vector2i.ZERO, LINE), ROW))
	bottom.sprite_colours.load(files, ARCHIVE, 2)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, PIECES.x, PIECES.y, PIECES.z)
	bottom.sprite(cells, 1, TRACK_AT, 2, 1)
	_knob = bottom.sprite(cells, 0, KNOB, 2)
	_bar = Gen5TouchBar.new(bottom, data, BAR_ROW, BUTTONS, 1)
	_bar.apart = [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]
	for button: Gen5TouchBar.Round in _bar.apart:
		_bar.show(button, _wins.size() > SEEN)
	_knob.visible = _wins.size() > SEEN
	_print_rows()


func _print_rows() -> void:
	for place: int in _lines.size():
		var index: int = _first + place - 1
		var corner: Vector2i = PLATE.position + Vector2i(0, place * PLATE.size.y)
		var window: Gen4Window = _lines[place]
		window.fill(0)
		if index < 0 or index >= _wins.size():
			bottom.layer(Below.ROWS).fill(Rect2i(corner, PLATE.size), 0)
			continue
		bottom.layer(Below.ROWS).copy_map(_plate, PLATE.size.x, Rect2i(Vector2i.ZERO, PLATE.size), corner)
		window.colours(INKS.x, INKS.y, 0)
		window.write(Gen5Font.of(data), _wins[index][0])
		_write_number(window, mini(_wins[index][1], MOST), WINS_AT)
	_place_rows()


func _place_rows() -> void:
	bottom.layer(Below.ROWS).scroll.y = _off
	for place: int in _lines.size():
		_lines[place].position = LINE_AT + Vector2i(0, place * HIGH - _off)
	if _held_by >= 0 and _wins.size() > SEEN:
		_knob.position.y = KNOB.y + _first * TRAVEL / (_wins.size() - SEEN)


func _scroll() -> void:
	if _first == _to:
		return
	_off += signi(_to - _first) * _pace * 2
	var before: int = _first
	while absi(_off) >= HIGH and _first != _to:
		_first += signi(_off)
		_off -= signi(_off) * HIGH
	if _first == _to:
		_off = 0
	if _first == before:
		_place_rows()
	else:
		_print_rows()


func _move() -> void:
	if _drag() or _first != _to:
		return
	pad.repeat_every(1)
	var way: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	var pages: int = int(pad.again(PokeButton.RIGHT) or _bar.touched(pad, Gen5TouchBar.Round.RIGHT))
	pages -= int(pad.again(PokeButton.LEFT) or _bar.touched(pad, Gen5TouchBar.Round.LEFT))
	if way != 0:
		_rows_held = 0 if pad.hit(PokeButton.DOWN) or pad.hit(PokeButton.UP) else _rows_held + 1
		_go(_first + way, PACES[mini(_rows_held / 4, PACES.size() - 1)])
	elif pages != 0 and _go(_first + pages * SEEN, PACES[-1]):
		_bar.flash(Gen5TouchBar.Round.RIGHT if pages > 0 else Gen5TouchBar.Round.LEFT)
	elif pad.hit(PokeButton.L) or pad.hit(PokeButton.R):
		if _go(0 if pad.hit(PokeButton.L) else _wins.size(), PACES[-1]):
			_first = _to
			_print_rows()


func _go(to: int, pace: int, heard: StringName = MOVED) -> bool:
	_to = clampi(to, 0, _wins.size() - SEEN)
	_pace = pace
	if _to != _first:
		sound(heard)
	return _to != _first


func _drag() -> bool: ## The knob, or the rows themselves.
	if pad.touch == Gen4Pad.NO_TOUCH:
		_held_by = 0
	elif pad.touched_in(TRACK):
		_held_by = -1
	elif pad.touched_in(Rect2i(PLATE.position.x * Nds2d.TILE, HIGH, PLATE.size.x * Nds2d.TILE, SEEN * HIGH)):
		_held_by = pad.touch.y / HIGH
	if _held_by < 0:
		_knob.position.y = clampi(pad.touch.y, KNOB.y, KNOB.y + TRAVEL)
		if _first == _to:
			_go((int(_knob.position.y) - KNOB.y) * (_wins.size() - SEEN) / TRAVEL, PACES[-1], DRAGGED)
	elif _held_by > 0 and _first == _to and pad.touch.y / HIGH != _held_by:
		_go(_first + _held_by - pad.touch.y / HIGH, PACES[-1], DRAGGED)
		_held_by = clampi(pad.touch.y / HIGH, 1, SEEN)
	return _held_by != 0
