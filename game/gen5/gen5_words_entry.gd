class_name Gen5WordsEntry
extends RefCounted
## The words or the phrase being made, on the lower screen and, while a word is looked up, on the upper one (`easy_chat_input_view_edit.c`).

enum Member { MAP = 25, TILES = 14, ROWS = 6 }
enum Cursor { PLACE = 0, PHRASE = 14 } ## Motions, each followed by the one it stands still with.

const LAYERS: Array[int] = [0, 1] ## On the lower screen and on the upper.
const AREA := Rect2i(3, 1, 28, 4)
const PAPER: int = 15
const PLACE_PAPER: int = 14
const PLACE := Vector2i(96, 16) ## What a word covers,
const PLACE_WIDE: int = 100 ## and what it takes in a phrase.
const PLACES: Dictionary[int, Array] = {1: [Vector2i(56, 8)], 2: [Vector2i(0, 8), Vector2i(112, 8)]}
const CURSOR_FROM_PLACE := Vector2i(72, 16) ## On the screen, from a corner in the window.
const CURSOR_ALONE := Vector2i(128, 24)
const HIGH: int = 48 ## What moves from one screen to the other,
const PACE: int = 8 ## dots a vertical blank.
const PICTURE_ROW: int = 7
const LINES: int = 20 ## Phrases to a list.

var phrase: Gen5Sentence ## Unless these are only words.
var words: Array[int] = []
var slot: int = 0
var places: Array[Vector2i] = [] ## Corners of the words', in the window.
var _slots: Array[int] = [] ## Which of the phrase's words each of them is.
var _data: GameData
var _screens: Array[Gen4Surface]
var _rows: PackedByteArray ## The colours for words, then for each list of phrases.
var _windows: Array[Gen4Window] = []
var _cursors: Array[Gen4Sprite] = []
var _pictures: Array[Gen4Sprite] = []
var _picture_cells: Gen4Cells
var _raised: int = 0


func _init(data: GameData, screens: Array[Gen4Surface], cells: Gen4Cells, pictures: Gen4Cells, how: Dictionary) -> void:
	_data = data
	_screens = screens
	_picture_cells = pictures
	_rows = Nds2d.palette(data.gen4_files().unpacked(Gen5Sentence.ARCHIVE, Member.ROWS))
	if int(how.get("many", 0)) > 0:
		words.assign((how.get("words", []) as Array).slice(0, how["many"]))
		while words.size() < int(how["many"]):
			words.append(Gen5Sentence.NONE)
		places.assign(PLACES[words.size()])
	else:
		phrase = how["sentence"]
	for index: int in screens.size():
		var layer: Gen4Layer = screens[index].layer(LAYERS[index])
		layer.load_tiles(data.gen4_files(), Gen5Sentence.ARCHIVE, Member.TILES)
		layer.load_map(data.gen4_files(), Gen5Sentence.ARCHIVE, Member.MAP)
		_windows.append(screens[index].window(LAYERS[index], AREA, 0))
		_cursors.append(screens[index].sprite(cells, index, CURSOR_ALONE, index, 0))
		_cursors[index].speed = Gen5View.FRAMES
	raise(0)
	draw()


func said() -> Array[int]:
	return words if phrase == null else phrase.words


func complete() -> bool:
	return range(places.size()).all(func(index: int) -> bool: return said()[_slot(index)] != Gen5Sentence.NONE)


func put(word: int) -> void: ## Not drawn yet.
	said()[_slot(slot)] = word


func _slot(place: int) -> int:
	return place if phrase == null else _slots[place]


func turn(by: int) -> void: ## To the phrase before or after, out of all five lists.
	var line: int = phrase.line + by
	var kinds: int = Gen5Sentence.List.LETTER
	if line < 0:
		phrase.kind = posmod(phrase.kind - 1, kinds)
		line = LINES - 1
	elif line >= LINES:
		phrase.kind = (phrase.kind + 1) % kinds
		line = 0
	set_phrase(phrase.kind, line)


func set_phrase(kind: int, line: int) -> void:
	phrase.kind = kind
	phrase.line = line
	slot = 0
	draw()


func finished() -> Gen5Sentence: ## Without the words that it does not show.
	for index: int in Gen5Sentence.WORDS:
		if not _slots.has(index):
			phrase.words[index] = Gen5Sentence.NONE
	return phrase


# The picture.


func draw() -> void:
	for picture: Gen4Sprite in _pictures:
		Gen4Talk.drop(picture)
	_pictures.clear()
	var row: int = phrase.kind + 1 if phrase != null and phrase.kind < Gen5Sentence.List.LETTER else 0
	for screen: Gen4Surface in _screens:
		screen.colours.put(_rows, 0, Gen4Palette.ROW, row * Gen4Palette.ROW)
	for index: int in _windows.size():
		_windows[index].fill(PAPER)
		if phrase != null:
			_write_phrase(_windows[index])
		for place: int in places.size():
			_write_word(index, place)
	point(slot)


func _write_phrase(window: Gen4Window) -> void:
	var font: Gen4Font = Gen5Font.of(_data)
	var pen := Vector2i.ZERO
	places.clear()
	_slots.clear()
	window.colours(1, 2, PAPER)
	for line: String in phrase.template(_data).split("\n"):
		pen.x = 0
		for piece: String in line.replace(Gen5Sentence.BLANK, "\n" + Gen5Sentence.BLANK).split("\n"):
			if piece.begins_with(Gen5Sentence.BLANK):
				places.append(pen + Vector2i((PLACE_WIDE - PLACE.x) / 2, 0))
				_slots.append(int(piece.get_slice("}", 0).get_slice(",", 1)))
				pen.x += PLACE_WIDE
				piece = piece.get_slice("}", 1)
			window.write(font, piece, pen.x, pen.y)
			pen.x += font.text_width(piece)
		pen.y += PLACE.y


func _write_word(index: int, place: int) -> void:
	var window: Gen4Window = _windows[index]
	var word: int = said()[_slot(place)]
	window.fill_rect(Rect2i(places[place], PLACE), PLACE_PAPER)
	if word == Gen5Sentence.NONE:
		return
	if word & Gen5Sentence.PICTURE == 0:
		window.colours(3, 4, PLACE_PAPER)
		window.write(Gen5Font.of(_data), Gen5Words.word(_data, word), places[place].x, places[place].y)
		return
	var spot: Vector2i = Vector2i(window.position) + places[place]
	var sprite: Gen4Sprite = _screens[index].sprite(_picture_cells, (word & Gen5Sentence.PICTURE - 1) - 1, spot, LAYERS[index], 2)
	sprite.row = PICTURE_ROW
	sprite.speed = Gen5View.FRAMES
	_pictures.append(sprite)


func raise(to: int) -> void: ## So many dots of it are gone to the upper screen.
	for index: int in _screens.size():
		var down: int = index * Gen4Surface.SIZE.y - to
		_screens[index].layer(LAYERS[index]).scroll.y = -down
		_windows[index].position.y = AREA.position.y * Nds2d.TILE + down
	for index: int in _pictures.size():
		_pictures[index].position.y += _raised - to
	_raised = to
	_place_cursors()


# The cursor.


func point(to: int) -> void:
	slot = to
	_place_cursors()
	stir(true)


func _place_cursors() -> void:
	var at: Vector2i = CURSOR_ALONE if places.is_empty() else places[slot] + CURSOR_FROM_PLACE
	for index: int in _cursors.size():
		_cursors[index].position = at + Vector2i(0, index * Gen4Surface.SIZE.y - _raised)


func stir(moves: bool) -> void: ## Whether the lower one goes on moving.
	_cursors[0].play((Cursor.PHRASE if places.is_empty() else Cursor.PLACE) + int(not moves), true)


func show_cursor(shown: bool) -> void:
	for cursor: Gen4Sprite in _cursors:
		cursor.visible = shown
	stir(true)


func under(pen: Vector2i) -> int: ## The word there, or -1.
	return places.find_custom(func(place: Vector2i) -> bool: return Rect2i(place + AREA.position * Nds2d.TILE, PLACE).has_point(pen))
