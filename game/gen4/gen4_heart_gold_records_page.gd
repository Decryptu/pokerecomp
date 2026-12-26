class_name Gen4HeartGoldRecordsPage
extends Gen4FrontierRecordsPage
## Johto's (`overlay_86.s`): the sheet is on the touch screen over a RETURN button. The Battle Hall's first asks for a
## species with a streak on record, by the letter its name begins with and then out of the names, eight at a time.

enum Show { SHEET, LETTERS, NAMES }
enum Mark { BUTTON, ON_BUTTON, ON_LETTER, ON_NAME } ## Sequences of what lies under the pen.
enum Extra { CLOSE = 39, PAGE, OF, ASK, A = 56 }
enum Colours { PLAIN, EMPTY, LIT }

const TABLET := Vector3i(140, 139, 195)
const UPPER := Vector3i(142, 141, 196)
const OBJECTS: StringName = &"frontier_obj"
const CELLS := Vector4i(51, 49, 50, 64) ## Tiles, cells, animations and colours.
const ARROWS_MAP: int = 143 ## Four rows for each: the way back, the way on, and none.
const ROWS_OF: Dictionary[Hall, Array] = {Hall.TOWER: [56, 80], Hall.CASTLE: [56, 88, 112], Hall.BATTLE_HALL: [56, 80, 104], Hall.ARCADE: [56, 80]}
const JOHTO_TWO: Array[int] = [32, 56, 72, 96, 120, 136]
const JOHTO_TITLE := Rect2i(16, 8, 224, 16)
const BACKS: int = 2 ## The layer behind the text, four screens large: the sheet's, one free, the letters' and the names'.
const PLACES: Dictionary[Show, Vector2i] = {Show.SHEET: Vector2i(0, 0), Show.LETTERS: Vector2i(0, 256), Show.NAMES: Vector2i(256, 256)}
const BUTTON := Rect2i(193, 164, 62, 24)
const BUTTON_AT := Vector2i(224, 176)
const CLOSE_AT := Vector2i(224, 168)
const LETTERS: int = 26
const ACROSS: int = 7
const LETTER_PITCH: int = 32
const FIRST_LETTER := Vector2i(32, 48)
const LETTER_SIZE := Vector2i(16, 16)
const NAMES: int = 8
const NAME_PITCH := Vector2i(104, 32)
const FIRST_NAME := Vector2i(84, 48)
const NAME_SIZE := Vector2i(88, 32)
const TITLE_LETTER := Vector2i(24, 16)
const TEXT_ABOVE: int = 8 ## A text's top over the middle of what it is written on.
const ARROWS: Array[Rect2i] = [Rect2i(18, 162, 28, 28), Rect2i(50, 162, 28, 28)]
const ARROW_TILES: Array[Rect2i] = [Rect2i(34, 52, 4, 4), Rect2i(38, 52, 4, 4)]
const PAGE_AT: Array[Vector2i] = [Vector2i(128, 168), Vector2i(136, 168), Vector2i(152, 168)]
const SPEECH := Rect2i(2, 19, 27, 4)
const LIT_FOR: int = 7
const LIT_UNTIL: int = 2
const DECIDE: StringName = &"SEQ_SE_DP_DECIDE"
const MOVE: StringName = &"SEQ_SE_DP_SELECT"
const REFUSE: StringName = &"SEQ_SE_DP_CUSTOM06"
const TURN: StringName = &"SEQ_SE_DP_SELECT78"

var showing := Show.SHEET
var _button: Gen4Sprite
var _mark: Gen4Sprite
var _cursor: Gen4HeartGoldPokedexCursor
var _large: Gen4Font
var _speech: Gen4Window
var _lists: Array[Array] = [] ## The species on record, by letter.
var _letter: int = 0
var _name: int = 0
var _page: int = 0
var _lit: int = 0
var _light := Callable() ## Told whether what was chosen shows its other colours,
var _then := Callable() ## and what follows.


func _furnish() -> void:
	_texts = data.gen4_text(TEXTS[&"heartgold"])
	_lay_out(ARCHIVE, TABLET, OBJECTS, CELLS)
	bottom.layer(BACKS).resize(64, 64)
	bottom.layer(BACKS).load_map(files, ARCHIVE, TABLET.y)
	if hall == Hall.BATTLE_HALL:
		_list_species()
		_turn_to(Show.LETTERS)
	else:
		write_sheet()


func _lay_out(archive: StringName, tablet: Vector3i, objects: StringName, cells: Vector4i, backs: int = BACKS) -> void: ## [param cells] by [constant CELLS].
	paint_backdrop(top, BACKS, ARCHIVE, UPPER)
	paint_backdrop(bottom, backs, archive, tablet)
	bottom.sprite_colours.load(files, objects, cells.w)
	var drawn: Gen4Cells = Gen4Cells.open(files, objects, cells.x, cells.y, cells.z)
	bottom.set_priority(TEXT_LAYER, 0)
	bottom.set_priority(backs, 1)
	_button = bottom.sprite(drawn, Mark.BUTTON, BUTTON_AT, 1, 1)
	_mark = bottom.sprite(drawn, Mark.ON_BUTTON, BUTTON_AT)
	_large = Gen4Font.of(data, Gen4Font.BUTTONS)
	sheet = text_window(bottom, TEXT_LAYER, Rect2i(0, 0, 32, 24))


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	if _lit > 0:
		_lit -= 1
		if _lit == LIT_UNTIL:
			_light.call(false)
		elif _lit == 0:
			_then.call()
	elif not fading():
		if _cursor != null:
			_choose(pad)
		elif pad.touched_in(BUTTON) or pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
			sound(DECIDE)
			_flash(_light_button, leave if hall != Hall.BATTLE_HALL else _turn_to.bind(Show.NAMES))


func _flash(light: Callable, then: Callable) -> void:
	_lit = LIT_FOR
	_light = light
	_then = then
	light.call(true)


func _light_button(on: bool) -> void:
	_button.row = int(on)


# --- The sheet ---------------------------------------------------------------------------------------------------

func write_sheet() -> void:
	_clear()
	_write_title(JOHTO_TITLE)
	var rows: Array[int] = []
	rows.assign(JOHTO_TWO if _two_kinds() else ROWS_OF[hall])
	_write_lines(rows)


func _clear() -> void:
	sheet.fill(0)
	sheet.colours(Gen4Font.PAPER, Gen4Font.INK, 0)
	put(_texts[Extra.CLOSE], CLOSE_AT, Align.MIDDLE, _large)
	sheet.colours(Gen4Font.PAPER, Gen4Font.SHADOW, 0)


func _half(wide: int) -> int:
	return wide / 2


func _trades(_open: int) -> String:
	return word(Entry.TRADES)


func word(entry: Entry) -> String:
	return _texts[entry + (LATER if entry > Entry.CURRENT else 0)]


# --- The Battle Hall's species -----------------------------------------------------------------------------------

func _list_species() -> void:
	var rules := Gen4FrontierBattleHall.new(data, state)
	for letter: int in LETTERS:
		_lists.append(Array(Gen4PokedexOrder.members(files, Gen4HeartGoldPokedexOrder.LETTER_LISTS + letter)).filter(
			func(number: int) -> bool: return rules.record(mode, number) > 0))


func _turn_to(shown: Show) -> void:
	showing = shown
	bottom.layer(BACKS).scroll = PLACES[shown]
	_cursor = null
	_ask(shown != Show.SHEET)
	match shown:
		Show.SHEET:
			_mark.position = BUTTON_AT
			_mark.play(Mark.ON_BUTTON)
			write_sheet()
		Show.LETTERS:
			_show_letters()
		Show.NAMES:
			_show_arrows()
			_show_names()
			_cursor = _grid(NAMES, 2, NAMES - 1, func(index: int) -> Rect2i:
				return Rect2i(FIRST_NAME + Vector2i(index % 2, index / 2) * NAME_PITCH - NAME_SIZE / 2, NAME_SIZE), _name)
	_show_mark()


func _ask(asking: bool) -> void: ## The upper screen's message.
	if asking and _speech == null:
		_speech = top.window(TEXT_LAYER, SPEECH)
		_speech.palette.put(Gen4Font.battle_colours(data))
		_speech.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
		_speech.fill(Gen4Font.PAPER)
		_speech.write(Gen4Font.of(data, Gen4Font.MESSAGE), _texts[Extra.ASK])
	elif not asking and _speech != null:
		_speech.queue_free()
		_speech = null


## Items and the button under them, which an item of the last rows leads to and which leads back to [param home].
func _grid(count: int, across: int, home: int, box: Callable, at: int) -> Gen4HeartGoldPokedexCursor:
	var boxes: Array[Rect2i] = []
	var ways: Array[Array] = []
	for index: int in count:
		boxes.append(box.call(index))
		var last: bool = index % across == across - 1 or index == count - 1
		ways.append([index - across if index >= across else index, mini(index + across, count), index - int(index % across > 0), index + int(not last)])
	boxes.append(BUTTON)
	ways.append([home + Gen4HeartGoldPokedexCursor.BACK, count, count, count])
	var out := Gen4HeartGoldPokedexCursor.new(boxes, ways)
	out.at = at
	out.holds = false
	return out


func _show_mark() -> void:
	if _cursor == null:
		return
	var on_button: bool = _cursor.at == _cursor.boxes.size() - 1
	_mark.play(Mark.ON_BUTTON if on_button else Mark.ON_LETTER if showing == Show.LETTERS else Mark.ON_NAME)
	_mark.position = BUTTON_AT if on_button else _cursor.boxes[_cursor.at].get_center()


func _choose(pad: Gen4Pad) -> void:
	var asked: int = _cursor.step(pad)
	_show_mark()
	if _cursor.moved:
		sound(MOVE)
	elif asked == Gen4HeartGoldPokedexCursor.CANCELLED or asked == _cursor.boxes.size() - 1:
		sound(DECIDE)
		_flash(_light_button, leave if showing == Show.LETTERS else _turn_to.bind(Show.LETTERS))
	elif asked >= 0:
		_take(asked)
	elif showing == Show.NAMES:
		_leaf(pad)


func _take(item: int) -> void:
	var letters: bool = showing == Show.LETTERS
	var there: int = _lists[item].size() if letters else _lists[_letter].size() - _page * NAMES - item
	if there <= 0:
		sound(REFUSE)
		return
	sound(DECIDE)
	if letters:
		_letter = item
		_name = 0
		_page = 0
		_flash(_paint.bind(_letter_tiles(item)), _turn_to.bind(Show.NAMES))
	else:
		_name = item
		species = _lists[_letter][_page * NAMES + item]
		_flash(_paint.bind(_name_tiles(item)), _turn_to.bind(Show.SHEET))


func _paint(on: bool, area: Rect2i) -> void:
	bottom.layer(BACKS).repaint(area, Colours.LIT if on else Colours.PLAIN)


func _leaf(pad: Gen4Pad) -> void: ## By the arrows, or on from either column.
	var pages: int = _pages()
	if pages < 2:
		return
	for way: int in 2:
		var pen: bool = pad.touched_in(ARROWS[way])
		if pen or (_cursor.at < NAMES and _cursor.at % 2 == way and pad.hit([PokeButton.LEFT, PokeButton.RIGHT][way])):
			_page = posmod(_page + way * 2 - 1, pages)
			sound(TURN if pen else MOVE)
			if pen:
				_flash(_paint.bind(ARROW_TILES[way]), _show_names)
			else:
				_show_names()
			return


func _pages() -> int:
	return (_lists[_letter].size() - 1) / NAMES + 1


func _letter_tiles(letter: int) -> Rect2i:
	return Rect2i(3 + letter % ACROSS * 4, 37 + letter / ACROSS * 4, 2, 2)


func _name_tiles(place: int) -> Rect2i:
	return Rect2i(38 + place % 2 * 13, 37 + place / 2 * 4, 9, 2)


func _show_letters() -> void:
	_clear()
	sheet.colours(Gen4Font.PAPER, Gen4Font.INK, 0)
	for letter: int in LETTERS:
		var middle: Vector2i = FIRST_LETTER + Vector2i(letter % ACROSS, letter / ACROSS) * LETTER_PITCH
		put(_texts[Extra.A + letter], middle - Vector2i(0, TEXT_ABOVE), Align.MIDDLE, _large)
		bottom.layer(BACKS).repaint(_letter_tiles(letter), Colours.EMPTY if _lists[letter].is_empty() else Colours.PLAIN)
	_cursor = _grid(LETTERS, ACROSS, 4, func(index: int) -> Rect2i:
		return Rect2i(FIRST_LETTER + Vector2i(index % ACROSS, index / ACROSS) * LETTER_PITCH - LETTER_SIZE / 2, LETTER_SIZE), _letter)


func _show_names() -> void:
	_clear()
	sheet.colours(Gen4Font.PAPER, Gen4Font.INK, 0)
	put(_texts[Extra.A + _letter], TITLE_LETTER, Align.MIDDLE, _large)
	var names: PackedStringArray = data.gen4_names(&"species_names")
	for place: int in NAMES:
		var index: int = _page * NAMES + place
		var there: bool = index < _lists[_letter].size()
		if there:
			put(names[_lists[_letter][index]], FIRST_NAME + Vector2i(place % 2, place / 2) * NAME_PITCH - Vector2i(0, TEXT_ABOVE), Align.MIDDLE, _large)
		bottom.layer(BACKS).repaint(_name_tiles(place), Colours.PLAIN if there else Colours.EMPTY)
	sheet.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	put(Gen4Text.filled(_texts[Extra.PAGE], {0: str(_page + 1)}), PAGE_AT[0], Align.RIGHT)
	put(_texts[Extra.OF], PAGE_AT[1], Align.MIDDLE)
	put(Gen4Text.filled(_texts[Extra.PAGE], {0: str(_pages())}), PAGE_AT[2], Align.RIGHT)


func _show_arrows() -> void:
	var map: Dictionary = Nds2d.screen(files.unpacked(ARCHIVE, ARROWS_MAP))
	for way: int in ARROW_TILES.size():
		bottom.layer(BACKS).copy_map(map["entries"], map["width"], Rect2i(0, (way if _pages() > 1 else 2) * 4, 4, 4), ARROW_TILES[way].position)
