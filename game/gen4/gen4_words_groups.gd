class_name Gen4WordsGroups
extends RefCounted
## The kinds of words and, right of them on the same background, the letters words begin with (`categories.c`,
## `abc_mode.c`). One that no word was learnt of is grey.

enum Mode { KINDS, LETTERS }

const TEXTS: Dictionary[StringName, int] = {&"diamond": 385, &"platinum": 436, &"heartgold": 282}
const UNKNOWN: int = 12 ## Of the texts, after the kinds.
const CANCEL_NAME: int = 13
const CANCEL: int = -1 ## Of [member at].
const LAYER: int = 1
const ROWS: int = 14
const ROW: int = 11
const PAPER: int = 15
const KINDS_ACROSS: int = 3
const KINDS_AT := Vector2i(1, 9)
const KIND := Vector2i(9, 2)
const LETTERS_AREA := Rect2i(34, 10, 25, 8)
const LETTERS_ACROSS: int = 10
const LAST: int = 26 ## The letter that is none, under the last column.
const LETTER_APART: int = 16
const CANCEL_SIZE := Vector2i(8, 2)
const SIDES: Array[int] = [-4, 252] ## Of the background, across, by [enum Mode].
const SHADE: int = 10 ## Sixteenths, while something else is chosen from.
const CLEAR: int = 16
const KIND_CURSOR: int = 4
const LETTER_CURSOR: int = 6
const CANCEL_CURSOR: int = 16

var low: int = 2 ## Where the background is while it waits, and open.
var high: int = 26
var shown := Rect2i(0, 0, 255, 160)
var letters_from := Vector2i(28, 12) ## The first one's corner in its window, less three pixels.
var kinds_at := Vector2i(48, 54) ## The cursor's places.
var letters_at := Vector2i(26, 62)
var cancel_at := Vector2i(132, 150)
var cancels: Array[Vector2i] = [Vector2i(12, 21), Vector2i(44, 21)] ## The word's, below either.
var plane: int = 1 ## The cursor's priority.
var mode: int = Mode.KINDS
var at: int = 0
var _data: GameData
var _words: Gen4Words
var _layer: Gen4Layer
var _colours := Gen4Palette.new()
var _unshaded: PackedByteArray
var _cursor: Gen4Sprite
var _left: int = 0 ## What the cursor went to [constant CANCEL] from.


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells, words: Gen4Words) -> void:
	_data = data
	_words = words
	_place()
	var archive: StringName = Gen4WordsPage.ARCHIVES[Gen4Layout.family(data.id)]
	_colours.load(data.gen4_files(), archive, Gen4WordsPage.Member.COLOURS, 0, ROWS)
	_unshaded = _colours.bytes.duplicate()
	_layer = surface.layer(LAYER)
	_layer.palette = _colours
	_layer.resize(64, 32)
	_layer.load_tiles(data.gen4_files(), archive, Gen4WordsPage.Member.KINDS_TILES)
	_layer.load_map(data.gen4_files(), archive, Gen4WordsPage.Member.KINDS)
	_layer.shown = shown
	_draw_names()
	_draw_letters()
	_cursor = surface.sprite(cells, KIND_CURSOR, kinds_at, plane, 2)
	_cursor.visible = false
	_layer.scroll = Vector2i(SIDES[mode], low)
	shade(SHADE)


func _place() -> void: ## Where a region has things elsewhere.
	pass


func _window(size: Vector2i) -> Gen4Window:
	var out := Gen4Window.new(size)
	out.fill(PAPER)
	return out


func _put(window: Gen4Window, to: Vector2i) -> void: ## Into the background's own tiles, which scroll with it.
	var first: int = _layer.tiles.size() / Nds2d.TILE_PIXELS
	_layer.put_tiles(Nds2d.image_to_tiles(window.pixels), first)
	_layer.fill(Rect2i(to, window.tiles), first | ROW << 12, window.tiles.x)
	window.free()


func _ink(window: Gen4Window, known: bool) -> void:
	window.colours(1 if known else 3, 2 if known else 4, PAPER)


func _draw_names() -> void:
	var font: Gen4Font = Gen4Font.of(_data)
	var texts: PackedStringArray = _data.gen4_text(TEXTS[Gen4Layout.family(_data.id)])
	for kind: int in _words.groups.size():
		var name: Gen4Window = _window(KIND)
		var known: bool = not _words.groups[kind].is_empty()
		_ink(name, known)
		name.write_centred(font, texts[kind if known else UNKNOWN])
		_put(name, KINDS_AT + Vector2i(kind % KINDS_ACROSS, kind / KINDS_ACROSS) * (KIND + Vector2i.ONE))
	for corner: Vector2i in cancels:
		var name: Gen4Window = _window(CANCEL_SIZE)
		_ink(name, true)
		name.write_centred(font, texts[CANCEL_NAME])
		_put(name, corner)


func _draw_letters() -> void:
	var board: Gen4Window = _window(LETTERS_AREA.size)
	for letter: int in _words.letters.size():
		var spot: Vector2i = letters_from + _cell(letter) * LETTER_APART
		_ink(board, not _words.letters[letter].is_empty())
		board.write(Gen4Font.of(_data), "!" if letter == LAST else String.chr(65 + letter), spot.x + 3, spot.y)
	_put(board, LETTERS_AREA.position)


static func _cell(letter: int) -> Vector2i:
	return Vector2i(LETTERS_ACROSS - 1, 2) if letter == LAST else Vector2i(letter % LETTERS_ACROSS, letter / LETTERS_ACROSS)


func words() -> PackedInt32Array: ## Of what the cursor is on.
	if at == CANCEL:
		return []
	return _words.groups[at] if mode == Mode.KINDS else _words.letters[at]


# The cursor.


func turn_over() -> void: ## To the other mode.
	mode = 1 - mode
	at = 0


func move(pad: Gen4Pad) -> bool:
	for button: int in [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if pad.again(button):
			var before: int = at
			if at != CANCEL:
				_left = at
			at = _beside_kind(PokeButton.vector(button)) if mode == Mode.KINDS else _beside_letter(PokeButton.vector(button))
			return at != before
	return false


func _beside_kind(way: Vector2i) -> int:
	var rows: int = _words.groups.size() / KINDS_ACROSS
	if at == CANCEL:
		return CANCEL if way.y == 0 else _left % KINDS_ACROSS + (0 if way.y > 0 else (rows - 1) * KINDS_ACROSS)
	var spot := Vector2i(posmod(at % KINDS_ACROSS + way.x, KINDS_ACROSS), at / KINDS_ACROSS + way.y)
	return spot.y * KINDS_ACROSS + spot.x if spot.y >= 0 and spot.y < rows else CANCEL


func _beside_letter(way: Vector2i) -> int:
	if way.x != 0:
		if at == CANCEL:
			return CANCEL
		var row: int = _cell(at).y
		var last: int = LAST if row == 2 else row * LETTERS_ACROSS + LETTERS_ACROSS - 1
		return wrapi(at + way.x, row * LETTERS_ACROSS, last + 1)
	var column: int = _cell(_left).x
	var down: Array = range(column, LAST, LETTERS_ACROSS)
	if column == LETTERS_ACROSS - 1:
		down.append(LAST)
	if at == CANCEL:
		return down[0 if way.y > 0 else -1]
	var next: int = down.find(at) + way.y
	return down[next] if next >= 0 and next < down.size() else CANCEL


func point() -> void:
	_cursor.visible = true
	if at == CANCEL:
		_cursor.position = cancel_at
		_cursor.play(CANCEL_CURSOR, true)
	elif mode == Mode.KINDS:
		_cursor.position = kinds_at + Vector2i(at % KINDS_ACROSS * 80, at / KINDS_ACROSS * 24)
		_cursor.play(KIND_CURSOR, true)
	else:
		_cursor.position = letters_at + letters_from + _cell(at) * LETTER_APART
		_cursor.play(LETTER_CURSOR, true)


func leave() -> void:
	_cursor.visible = false


# What moves, by ticks of a sixtieth of a second.


func shade(sixteenths: int) -> void: ## `G2_SetBlendBrightness`
	_layer.modulate.a = 1.0
	_colours.blend(0, ROWS * Gen4Palette.ROW, Color.BLACK, sixteenths, _unshaded)
	_colours.flush()


func light_up(tick: int) -> void: ## In 16.
	shade(SHADE - SHADE * tick / 16)


func darken(tick: int) -> void:
	shade((SHADE * tick + 15) / 16)


func rise(tick: int) -> void: ## In 6.
	_layer.scroll.y = low + (high - low) * tick / 6


func sink(tick: int) -> void:
	_layer.scroll.y = high - (high - low) * tick / 6


func slide(tick: int) -> void: ## In 16, to the side of [member mode].
	_layer.scroll.x = SIDES[mode] + (SIDES[1 - mode] - SIDES[mode]) * (16 - tick) / 16


func fade_out(tick: int) -> void: ## In 12, like [method fade_in].
	_blend(Gen4WordsList.FULL - tick * 10)


func fade_in(tick: int) -> void:
	_blend(tick * 10)


func _blend(eighths: int) -> void:
	_layer.visible = eighths > Gen4WordsList.GONE
	_layer.modulate.a = float(eighths >> 3) / CLEAR
