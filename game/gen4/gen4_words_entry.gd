class_name Gen4WordsEntry
extends RefCounted
## What is being said with the easy chat's words, over its screen, and the box that tells what to do (`ov20_021D2EA4.c`).

enum Text { CHOOSE = 0, ANSWER = 6, INCOMPLETE, QUIT, YES, NO, MODES }
enum Cursor { WORDS = 0, LINE = 14 } ## Sequences, each followed by the one it stands still with.
enum Arrow { NEXT = 12, PREVIOUS = 13 }

const TEXTS: Dictionary[StringName, int] = {&"diamond": 386, &"platinum": 437, &"heartgold": 283}
const PANEL := Rect2i(3, 1, 27, 4)
const PANEL_PAPER: int = 13
const PLACE_PAPER: int = 14
const PLACE := Vector2i(96, 16) ## A word's.
const PLACES: Dictionary = {1: [Vector2i(56, 8)], 2: [Vector2i(0, 8), Vector2i(112, 8)]}
const PLACE_GAP: int = 2 ## On both sides of one within a sentence.
const BOX := Rect2i(2, 21, 27, 2)
const BOX_ROW: int = 11
const BOX_PAPER: int = 9
const CURSOR_FROM_PLACE := Vector2i(72, 16) ## On the screen, from a corner in the panel.
const CURSOR_ALONE := Vector2i(128, 24)

var sentence: Gen4Sentence ## What is written, unless it is only words.
var words: Array[int] = []
var slot: int = 0
var places: Array[Vector2i] = [] ## Corners of the words', in the panel.
var texts: PackedStringArray
var _data: GameData
var _surface: Gen4Surface
var _before: Variant ## The sentence or the words as they were given.
var _kinds := PackedByteArray() ## The panel's colours for each list of sentences, after those for words.
var _panel: Gen4Window
var _box: Gen4Window
var _frame: int ## The player's box.
var _cursor: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells, how: Dictionary, frame: int) -> void:
	_data = data
	_surface = surface
	texts = data.gen4_text(TEXTS[Gen4Layout.family(data.id)])
	if how.has("sentence"):
		sentence = (how["sentence"] as Gen4Sentence).copy()
		if sentence.empty():
			sentence.kind = Gen4Sentence.Kind.GENERAL
		_before = sentence.copy()
	else:
		words.resize(int(how["many"]))
		words.fill(Gen4Words.NONE)
		_before = words.duplicate()
		places.assign(PLACES[words.size()])
	_kinds = _panel_colours(data.gen4_files())
	surface.layer(0).load_tiles(data.gen4_files(), _archive(), Gen4WordsPage.Member.ENTRY_TILES)
	surface.layer(0).load_map(data.gen4_files(), _archive(), Gen4WordsPage.Member.ENTRY)
	_panel = surface.window(0, PANEL, 0)
	_frame = frame
	_open_box(BOX)
	_open_sprites(cells)
	draw()
	say(Text.CHOOSE)


func _archive() -> StringName:
	return Gen4WordsPage.ARCHIVES[Gen4Layout.family(_data.id)]


func _panel_colours(files: Gen4Files) -> PackedByteArray:
	return Nds2d.palette(files.unpacked(_archive(), Gen4WordsPage.Member.COLOURS))


func _open_box(area: Rect2i) -> void:
	if _box != null:
		_box.free()
	_box = _surface.window(0, area, BOX_ROW)
	_box.colours(1, 2, BOX_PAPER)
	_box.frame(_data, Gen4Window.Frame.MESSAGE, _frame)


func _open_sprites(cells: Gen4Cells) -> void:
	_cursor = _surface.sprite(cells, Cursor.WORDS, CURSOR_ALONE, 0, 0)
	if sentence != null:
		_arrows = [_surface.sprite(cells, Arrow.PREVIOUS, Vector2i(6, 24), 0, 1), _surface.sprite(cells, Arrow.NEXT, Vector2i(250, 24), 0, 1)]


# What is written.


func draw() -> void:
	_surface.colours.put(_kinds, 0, Gen4Palette.ROW, 0 if sentence == null else (1 + sentence.kind) * Gen4Palette.ROW)
	_panel.fill(PANEL_PAPER)
	_panel.colours(3, 4, PANEL_PAPER)
	if sentence != null:
		_draw_sentence()
	_panel.colours(5, 6, PLACE_PAPER)
	var font: Gen4Font = Gen4Font.of(_data, Gen4Font.MESSAGE)
	for index: int in places.size():
		var word: String = Gen4Words.word(_data, _said()[index])
		_panel.fill_rect(Rect2i(places[index], PLACE), PLACE_PAPER)
		_panel.write(font, word, places[index].x, places[index].y)
	set_slot(slot)


func _draw_sentence() -> void:
	var font: Gen4Font = Gen4Font.of(_data, Gen4Font.MESSAGE)
	var pen := Vector2i.ZERO
	places.clear()
	for line: String in sentence.template(_data).split("\n"):
		pen.x = 0
		for piece: String in line.replace(Gen4Sentence.BLANK, "\n" + Gen4Sentence.BLANK).split("\n"):
			if piece.begins_with(Gen4Sentence.BLANK):
				places.append(pen + Vector2i(PLACE_GAP, 0))
				pen.x += PLACE.x + PLACE_GAP * 2
				piece = piece.get_slice("}", 1)
			_panel.write(font, piece, pen.x, pen.y)
			pen.x += font.text_width(piece)
		pen.y += PLACE.y


func _said() -> Array[int]:
	return words if sentence == null else sentence.words


func put(word: int) -> void:
	_said()[slot] = word


func turn(by: int) -> void: ## To the sentence before or after, out of all five lists.
	set_number(posmod(number() + by, Gen4Sentence.Kind.size() * Gen4Sentence.LINES))


func number() -> int: ## Of the sentence, all five lists counted together.
	return sentence.kind * Gen4Sentence.LINES + sentence.line


func set_number(to: int) -> void:
	sentence.kind = to / Gen4Sentence.LINES
	sentence.line = to % Gen4Sentence.LINES
	slot = 0
	draw()


func changed() -> bool:
	return words != _before if sentence == null else not sentence.same(_before)


func complete() -> bool:
	return not _said().slice(0, places.size()).has(Gen4Words.NONE)


func answer() -> Dictionary:
	if sentence == null:
		return {"words": words}
	for index: int in range(places.size(), Gen4Sentence.WORDS):
		sentence.words[index] = Gen4Words.NONE
	return {"sentence": sentence}


# The cursor and the box.


func set_slot(to: int) -> void:
	slot = to
	_cursor.position = CURSOR_ALONE if places.is_empty() else places[slot] + CURSOR_FROM_PLACE
	stir(true)


func stir(moves: bool) -> void: ## Whether the cursor is the one that is moved.
	_cursor.play((Cursor.LINE if places.is_empty() else Cursor.WORDS) + int(not moves), true)


func show_cursor(shown: bool) -> void:
	_cursor.visible = shown
	stir(true)


func show_arrows(shown: bool) -> void:
	for arrow: Gen4Sprite in _arrows:
		arrow.visible = shown


func say(entry: int) -> void:
	_box.fill(BOX_PAPER)
	_box.write(Gen4Font.of(_data, Gen4Font.MESSAGE), texts[entry])
