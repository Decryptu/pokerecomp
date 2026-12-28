class_name Gen5WordsGroups
extends Gen4WordsSheet
## Unova's groups of words, or the letters that words begin with (`easy_chat_input_view_category.c`).

enum Mode { GROUPS, LETTERS }
enum Spot { SUBMIT = 27, ERASE, BACK } ## Below the letters.
enum Member { TILES = 15, LETTERS_MAP = 26, GROUPS_MAP }
enum Cursor { GROUP = 4, LETTER = 6, LETTER_TAKEN = 30, GROUP_TAKEN }

const TEXTS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 145, Gen5Layout.SECOND: 158}
const NAMES: Array[int] = [0, 1, 2, 3, 11, 5, 12, 6, 7, 8, 10, 9] ## By [enum Gen5WordLists.Group].
const UNKNOWN: int = 13
const LAYER: int = 1
const COLOURS: int = 3
const WHERE: Array[Vector2i] = [Vector2i(-4, 16), Vector2i(0, 16)] ## The background's scroll, by [enum Mode].
const SHOWN := Rect2i(0, 0, 255, 168)
const ACROSS: int = 3
const GROUPS_AT := Vector2i(1, 9)
const GROUP := Vector2i(9, 2)
const GROUP_APART := Vector2i(80, 24)
const GROUP_CURSOR := Vector2i(48, 64)
const GROUP_AREA := Rect2i(12, 56, 72, 16)
const LETTERS_AREA := Rect2i(1, 8, 30, 14)
const LETTERS_ACROSS: int = 10
const LETTERS_AT := Vector2i(5, 24)
const LETTER_CURSOR := Vector2i(18, 56)
const LETTER_AREA := Rect2i(8, 48, 16, 16)
const TYPED := Rect2i(10, 3, 11, 2)
const TYPED_INKS := Vector3i(15, 14, 1)
const ABOVE_SPOTS: Dictionary[int, Array] = { ## The letters that lead to each, the one it leads to otherwise first.
	Spot.SUBMIT: [22, 20, 21, 23], Spot.ERASE: [25, 24, 16], Spot.BACK: [26, 17, 18],
}
const BELOW_SPOTS: Dictionary[int, int] = {Spot.SUBMIT: 2, Spot.ERASE: 5, Spot.BACK: 8}

var mode: Mode = Mode.GROUPS
var at: int = 0
var _data: GameData
var _known: Gen5WordLists
var _cursor: Gen4Sprite
var _first: int ## Of the tiles that are free.
var _left: int = -1 ## The letter that the cursor went down from.


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells, known: Gen5WordLists) -> void:
	_data = data
	_known = known
	ink_row = 12
	_open(surface.layer(LAYER), data.gen4_files(), Gen5Sentence.ARCHIVE, COLOURS)
	_layer.load_tiles(data.gen4_files(), Gen5Sentence.ARCHIVE, Member.TILES)
	_layer.shown = SHOWN
	_first = _layer.tiles.size() / Nds2d.TILE_PIXELS
	_cursor = surface.sprite(cells, Cursor.GROUP, GROUP_CURSOR, LAYER, 3)
	_cursor.speed = Gen5View.FRAMES
	show_mode(mode)
	leave()
	shade(SHADE)


func show_mode(to: Mode) -> void:
	mode = to
	begin()
	_layer.scroll = WHERE[mode]
	_layer.load_map(_data.gen4_files(), Gen5Sentence.ARCHIVE, Member.GROUPS_MAP - mode)
	if mode == Mode.GROUPS:
		_draw_groups()
	else:
		_draw_letters()
		type("")


func begin() -> void:
	at = 0
	_left = -1


func _draw_groups() -> void:
	var texts: PackedStringArray = _data.gen4_text(TEXTS[Gen5Layout.family(_data.id)])
	for group: int in NAMES.size():
		var name: Gen4Window = _window(GROUP)
		var known: bool = not _known.groups[group].is_empty()
		name.colours(1 if known else 3, 2 if known else 4, PAPER)
		name.write_centred(Gen5Font.of(_data), texts[NAMES[group] if known else UNKNOWN])
		_put(name, GROUPS_AT + Vector2i(group % ACROSS, group / ACROSS) * (GROUP + Vector2i.ONE), _first + group * GROUP.x * GROUP.y)


func _draw_letters() -> void:
	var board: Gen4Window = _window(LETTERS_AREA.size)
	board.colours(1, 2, PAPER)
	for letter: int in Gen5WordLists.LETTERS:
		var spot: Vector2i = LETTERS_AT + _cell(letter) * GROUP_APART.y
		board.write(Gen5Font.of(_data), letter_of(letter), spot.x + LETTERS_AT.x, spot.y)
	_put(board, LETTERS_AREA.position, _first)


func type(text: String) -> void:
	var window := Gen4Window.new(TYPED.size)
	window.fill(TYPED_INKS.z)
	window.colours(TYPED_INKS.x, TYPED_INKS.y, TYPED_INKS.z)
	window.write(Gen5Font.of(_data), text, 0, 0)
	_put(window, TYPED.position, _first + LETTERS_AREA.get_area())


static func letter_of(letter: int) -> String:
	return Gen5WordLists.MARK if letter == Gen5WordLists.LETTERS - 1 else String.chr(65 + letter)


static func _cell(letter: int) -> Vector2i:
	return Vector2i(LETTERS_ACROSS - 1, 2) if letter == Gen5WordLists.LETTERS - 1 else Vector2i(letter % LETTERS_ACROSS, letter / LETTERS_ACROSS)


# The cursor.


func move(pad: Gen4Pad) -> bool:
	for button: int in [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]:
		if pad.again(button):
			var way: Vector2i = PokeButton.vector(button)
			if mode == Mode.GROUPS:
				var rows: int = NAMES.size() / ACROSS
				at = posmod(at / ACROSS + way.y, rows) * ACROSS + posmod(at % ACROSS + way.x, ACROSS)
			elif at >= Spot.SUBMIT:
				at = _beside_spot(way)
			else:
				_left = at
				at = _beside_letter(way)
			return true
	return false


func _beside_letter(way: Vector2i) -> int:
	var spot: Vector2i = _cell(at)
	if way.x != 0:
		return wrapi(at + way.x, spot.y * LETTERS_ACROSS, mini((spot.y + 1) * LETTERS_ACROSS, Gen5WordLists.LETTERS))
	if spot.y + way.y < 0:
		return Spot.SUBMIT if at < 4 else Spot.ERASE if at < 7 else Spot.BACK
	for to: int in Gen5WordLists.LETTERS:
		if _cell(to) == spot + way:
			return to
	for button: int in ABOVE_SPOTS:
		if ABOVE_SPOTS[button].has(at):
			return button
	return at


func _beside_spot(way: Vector2i) -> int:
	if way.x != 0:
		return wrapi(at + way.x, Spot.SUBMIT, Spot.BACK + 1)
	if way.y > 0:
		return BELOW_SPOTS[at]
	var bottom: int = _left
	for to: int in Gen5WordLists.LETTERS if _left >= 0 else 0:
		if _cell(to).x == _cell(_left).x:
			bottom = maxi(bottom, to)
	return bottom if ABOVE_SPOTS[at].has(bottom) else ABOVE_SPOTS[at][0]


func point(shown: bool = true) -> void:
	_cursor.visible = shown and at < Spot.SUBMIT
	_place(Cursor.GROUP, Cursor.LETTER)


func _place(on_group: Cursor, on_letter: Cursor) -> void:
	if mode == Mode.GROUPS:
		_cursor.position = GROUP_CURSOR + Vector2i(at % ACROSS, at / ACROSS) * GROUP_APART
	else:
		_cursor.position = LETTER_CURSOR + LETTERS_AT + _cell(at) * GROUP_APART.y
	_cursor.play(on_group if mode == Mode.GROUPS else on_letter, true)


func decide() -> void:
	_cursor.visible = true
	_place(Cursor.GROUP_TAKEN, Cursor.LETTER_TAKEN)


func decided() -> bool:
	return _cursor.finished()


func leave() -> void:
	_cursor.visible = false


func under(pen: Vector2i) -> int: ## The group or the letter there, or -1.
	for index: int in NAMES.size() if mode == Mode.GROUPS else Gen5WordLists.LETTERS:
		var area: Rect2i = GROUP_AREA if mode == Mode.GROUPS else LETTER_AREA
		area.position += Vector2i(index % ACROSS, index / ACROSS) * GROUP_APART if mode == Mode.GROUPS else LETTERS_AT + _cell(index) * GROUP_APART.y
		if area.has_point(pen):
			return index
	return -1
