class_name Gen4HeartGoldMailboxView
extends RefCounted
## What HeartGold's PC mailbox shows (`ov103_021ECC1C` and what follows it): ten names a page on the bottom screen, and
## the letter that is read on the top one.

enum Member { MAP, TILES, COLOURS, BUTTON, TOP_MAP, TOP_TILES, TOP_COLOURS, SPRITE_TILES, CELLS, ANIMS, SPRITE_COLOURS }
enum Text { TITLE, NUMBER, SLASH, CANCEL, CLOSE, READ, WHAT = 9, LOSE, ERASED, GIVE_IT, IN_BAG, BAG_FULL }
enum Part { BACK, ON, CURSOR, CANCEL }

const ARCHIVE: StringName = &"a/2/5/0"
const BANK: int = 232
const PLACES: int = 10
const OVER: int = 1 ## The background with the chosen name and the small texts,
const NAMES: int = 2 ## and the names'.
const BUTTON := Vector2i(14, 4)
const NAME := Rect2i(4, 1, 8, 2) ## Within its button.
const NAME_TILES: Array[int] = [7, 11] ## What is behind the name's two rows.
const NAME_INKS: Array[Vector2i] = [Vector2i(3, 2), Vector2i(5, 4)] ## By its writer's gender.
const ROW: int = 1
const LIT_ROW: int = 2
const CHOSEN_AT := Vector2i(4, 7)
const NUMBERS := Rect2i(10, 21, 5, 2)
const SLASH_X: int = 20
const LEAVE := Rect2i(25, 21, 6, 2)
const TITLE := Rect2i(1, 1, 11, 2)
const SPOTS: Array[Vector2i] = [Vector2i(24, 176), Vector2i(56, 176), Vector2i(64, 16), Vector2i(224, 176)] ## By [enum Part].
const SEQUENCES: Array[int] = [0, 1, 5, 2]
const ON_NAME: int = 5 ## The cursor's sequences.
const ON_CANCEL: int = 4
const FADED := Vector2i(4, 12) ## What is left of the names over what is behind them.
const LETTER_COLOURS: int = 2 ## Rows.

var archive: StringName = ARCHIVE
var paper: StringName = Gen4MailPage.ARCHIVE ## The letters' own archive.
var first: int = 0 ## Of [enum Member] in the archive.
var bank: int = BANK
var inks: Array[Vector2i] = NAME_INKS
var slots: Array[int] = [] ## Those with a letter in them.
var texts: PackedStringArray
var _data: GameData
var _files: Gen4Files
var _state: Gen4State
var _top: Gen4Surface
var _bottom: Gen4Surface
var _parts: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Window] = [] ## The names on them, and the chosen one's last.
var _button: Dictionary
var _behind: Image
var _numbers: Gen4Window
var _leave: Gen4Window
var _letter: Array[Node] = []


func _init(data: GameData, state: Gen4State, top: Gen4Surface, bottom: Gen4Surface) -> void:
	_data = data
	_files = data.gen4_files()
	_state = state
	_top = top
	_bottom = bottom
	_set_up()
	texts = data.gen4_text(bank)
	_load()
	_make_parts()
	for place: int in PLACES + 1:
		_buttons.append(_bottom.window(OVER if place == PLACES else NAMES, Rect2i(_corner(place) + NAME.position, NAME.size), ROW))
	_write_labels()
	count()


func _set_up() -> void: ## What is another game's own.
	pass


func _write_labels() -> void:
	_numbers = _bottom.window(OVER, NUMBERS)
	_numbers.palette.put(Gen4Font.text_colours(_data))
	_leave = _bottom.window(OVER, LEAVE)
	_leave.palette.put(Gen4Font.text_colours(_data))
	_write_title(TITLE, Gen4Font.text_colours(_data))


func _write_title(area: Rect2i, colours: PackedByteArray) -> void:
	var title: Gen4Window = _top.window(2, area)
	title.palette.put(colours)
	title.fill(0)
	title.colours(1, 2, 0)
	_write_centred(title, _font(), texts[Text.TITLE])


func _font() -> Gen4Font:
	return Gen4Font.of(_data)


func _name_font() -> Gen4Font:
	return Gen4Font.of(_data, Gen4Font.BUTTONS_HEARTGOLD)


func letter_in(slot: int) -> Gen4Mail:
	return Gen4Mail.in_box(_state, slot)


func _load() -> void:
	_top.layer(3).load_tiles(_files, archive, first + Member.TOP_TILES)
	_top.layer(3).load_map(_files, archive, first + Member.TOP_MAP)
	_top.colours.load(_files, archive, first + Member.TOP_COLOURS)
	for layer: int in [OVER, NAMES, 3]:
		_bottom.layer(layer).load_tiles(_files, archive, first + Member.TILES)
	_bottom.layer(3).load_map(_files, archive, first + Member.MAP)
	_bottom.colours.load(_files, archive, first + Member.COLOURS)
	_bottom.sprite_colours.load(_files, archive, first + Member.SPRITE_COLOURS)
	_button = Nds2d.screen(_files.unpacked(archive, first + Member.BUTTON))
	_behind = _name_back()


func _name_back() -> Image:
	var pixels := PackedByteArray()
	for tile: int in NAME_TILES:
		for index: int in NAME.size.x:
			pixels.append_array(_bottom.layer(3).tiles.slice(tile * Nds2d.TILE_PIXELS, (tile + 1) * Nds2d.TILE_PIXELS))
	return Nds2d.tiles_to_image(pixels, NAME.size.x)


func _make_parts() -> void:
	var cells: Gen4Cells = Gen4Cells.open(_files, archive, first + Member.SPRITE_TILES, first + Member.CELLS, first + Member.ANIMS)
	for part: int in SPOTS.size():
		var sprite: Gen4Sprite = _bottom.sprite(cells, SEQUENCES[part], SPOTS[part], 1 if part == Part.CURSOR else 3, 1 if part == Part.CURSOR else 0)
		sprite.speed = 1.0
		_parts.append(sprite)


# The letters.


func count() -> void: ## Once more, after one has gone.
	slots.clear()
	for slot: int in Gen4Mail.SLOTS:
		if Gen4Mail.in_box(_state, slot).valid():
			slots.append(slot)


func last_page() -> int:
	return maxi(slots.size() - 1, 0) / PLACES


func slot_at(page: int, place: int) -> int: ## -1 where there is no letter.
	var index: int = page * PLACES + place
	return slots[index] if index < slots.size() else -1


func draw(page: int) -> void:
	_show_turns(page)
	for place: int in PLACES:
		_draw_name(place, slot_at(page, place))


func _show_turns(page: int) -> void:
	_parts[Part.BACK].visible = page > 0
	_parts[Part.ON].visible = page < last_page()
	_draw_numbers(page)


func _draw_numbers(page: int) -> void:
	var font: Gen4Font = Gen4Font.of(_data)
	var half: int = font.text_width(texts[Text.SLASH]) / 2
	_numbers.fill(0)
	_numbers.colours(1, 2, 0)
	_numbers.write(font, texts[Text.SLASH], SLASH_X - half)
	_numbers.write_right(font, Gen4Text.filled(texts[Text.NUMBER], {0: str(page + 1)}), SLASH_X - half)
	_numbers.write(font, Gen4Text.filled(texts[Text.NUMBER], {0: str(last_page() + 1)}), SLASH_X + half)


static func _corner(place: int) -> Vector2i:
	return CHOSEN_AT if place == PLACES else Vector2i(1 + place % 2 * 16, place / 2 * 4)


func _draw_name(place: int, slot: int) -> void:
	var layer: Gen4Layer = _bottom.layer(OVER if place == PLACES else NAMES)
	var window: Gen4Window = _buttons[place]
	window.visible = slot >= 0
	layer.fill(Rect2i(_corner(place), BUTTON), 0)
	if slot < 0:
		return
	var letter: Gen4Mail = letter_in(slot)
	var ink: Vector2i = inks[mini(letter.gender, 1)]
	layer.copy_map(_button["entries"], _button["width"], Rect2i(Vector2i.ZERO, BUTTON), _corner(place))
	layer.fill(Rect2i(_corner(place) + NAME.position, NAME.size), 0)
	window.fill(0)
	window.put_image(_behind, Vector2i.ZERO)
	window.colours(ink.x, ink.y, 0)
	window.write(_name_font(), letter.writer)


func light_name(place: int, lit: bool) -> void:
	var row: int = LIT_ROW if lit else ROW
	_bottom.layer(NAMES).repaint(Rect2i(_corner(place), BUTTON), row)
	_buttons[place].row = row


func choose(slot: int) -> void: ## Its name in the middle and the others faded, or, for -1, all as they were.
	_draw_name(PLACES, slot)
	fade_names(slot >= 0)


func fade_names(faded: bool) -> void:
	var mixed: Vector2i = FADED if faded else Gen4Palette.SOLID
	_bottom.layer(NAMES).mix(mixed.x, mixed.y)
	for part: Part in [Part.BACK, Part.ON] as Array[Part]:
		_parts[part].parts = mixed
	for place: int in PLACES:
		_buttons[place].parts = mixed


# The rest of the bottom screen.


func light_part(part: Part, lit: bool) -> void:
	_parts[part].row = int(lit)


func point(place: int) -> void:
	var on_name: bool = place < PLACES
	_parts[Part.CURSOR].position = Vector2(64 + place % 2 * 128, 16 + place / 2 * 32) if on_name else Vector2(SPOTS[Part.CANCEL])
	_parts[Part.CURSOR].play(ON_NAME if on_name else ON_CANCEL)


func show_cursor(shown: bool) -> void:
	_parts[Part.CURSOR].visible = shown


func name_leave(text: Text) -> void:
	_leave.fill(0)
	_leave.colours(15, 1, 0)
	_write_centred(_leave, Gen4Font.of(_data, Gen4Font.BUTTONS_HEARTGOLD), texts[text])


func _write_centred(window: Gen4Window, font: Gen4Font, text: String) -> void: ## An odd width is rounded the other way than [method Gen4Window.write_centred] does.
	window.write(font, text, window.tiles.x * Nds2d.TILE / 2 - font.text_width(text) / 2)


# The letter that is read.


func open_letter(letter: Gen4Mail) -> void:
	_top.colours.load(_files, paper, Gen4MailPage.Member.COLOURS + letter.type, 0, LETTER_COLOURS)
	_top.layer(1).load_tiles(_files, paper, Gen4MailPage.Member.TILES + letter.type)
	_top.layer(1).load_map(_files, paper, Gen4MailPage.Member.MAPS + letter.type)
	_write_letter(letter)


func _write_letter(letter: Gen4Mail) -> void:
	var font: Gen4Font = Gen4Font.of(_data, Gen4Font.MESSAGE)
	for index: int in Gen4MailPage.LINES.size():
		_paper_window(Gen4MailPage.LINES[index]).write(font, letter.sentences[index].text(_data))
	_paper_window(Rect2i(21, 20, 8, 2)).write(font, letter.writer, 0, 1)
	_letter.append_array(Gen4MailPage.draw_icons(_data, _top, letter, 1))


func _paper_window(area: Rect2i) -> Gen4Window:
	var out: Gen4Window = _top.window(0, area, Gen4MailPage.TEXT_ROW)
	out.colours(1, 2, 0)
	_letter.append(out)
	return out


func close_letter() -> void:
	_top.layer(1).clear()
	for node: Node in _letter:
		Gen4MartFlow.drop(node)
	_letter.clear()
