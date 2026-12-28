class_name Gen5SummaryView
extends RefCounted

## What every page of Unova's summary has (`p_sta_sys.c`, `p_sta_sub.c`): the backgrounds, the mosaic between two
## pages, the Pokémon with its name, item, marks and condition, and the buttons under it.

const ARCHIVE: StringName = &"pst_gra"
const BACKDROPS: Dictionary[StringName, Vector2i] = { ## The colours of the lower and the upper screen; the sequels hold those of both.
	RomRegistry.BLACK: Vector2i(0, 1), RomRegistry.WHITE: Vector2i(0, 1), RomRegistry.BLACK2: Vector2i(1, 3), RomRegistry.WHITE2: Vector2i(0, 2),
}
enum Member {
	CURSOR_COLOURS = 2, SPRITE_COLOURS, PLATE_TEXT_COLOURS, PLATE_COLOURS, RIBBON_COLOURS, LOWER_TILES = 8, HEADER_TILES, UPPER_TILES, BUTTON_TILES, ROW_TILES,
	RIBBON_CURSOR_TILES, CURSOR_TILES, PLATE_TILES, FIRST_RIBBON, INFO_LOWER = 63, INFO_UPPER, INFO_HEADER, RIBBON_LOWER, RIBBON_UPPER, RIBBON_DETAIL,
	RIBBON_HEADER, LOWER_BACKDROP, UPPER_BACKDROP, PLAIN_LOWER, STATS_UPPER, MOVE_UPPER, STATS_HEADER, MOVE_HEADER, BUTTON_CELLS = 78, RIBBON_CURSOR_CELLS,
	CURSOR_CELLS, PLATE_CELLS, RIBBON_CELLS,
}
const MOTIONS: int = 51 ## From cells to their sequences.
enum Row { SPRITES = 0, BLINKING = 3, STATUS, POKERUS, MARKS, BALL, TYPES, PLATES = 11, PLATE_TEXT = 13, CURSORS }
enum UpperRow { RIBBONS = 0, TYPES = 5, HP = 8 }
enum { TEXT, HEADER, PANEL, BACKDROP } ## The backgrounds, from the nearest; the lower screen has no header.
const TEXT_ROW: int = 14
const BAR_ROW: int = 9
const HP_ROW: int = 13
const HP_BAR := Rect2i(17, 6, 6, 1)
const RAISED: int = 9 ## Colours of the stats a nature changes,
const LOWERED: int = 10
const STAT_COLOURS: Array[Color] = [Color8(25 * 255 / 31, 18 * 255 / 31, 19 * 255 / 31), Color8(18 * 255 / 31, 18 * 255 / 31, 26 * 255 / 31)]
const PANEL_PARTS := Vector2i(13, 16) ## Sixteenths of a panel and of the backdrop.
const INK := Vector2i(1, 2)
const LABEL := Vector2i(15, 2)
const MALE := Vector2i(5, 6)
const FEMALE := Vector2i(3, 4)
enum Entry { NICKNAME, MALE, FEMALE, LEVEL, ITEM, NO_ITEM = 6 }
const NAME_AREA := Rect2i(19, 0, 13, 4)
const ITEM_AREA := Rect2i(19, 17, 13, 4)
const BALL_AT := Vector2i(168, 8)
const POKERUS_AT := Vector2i(236, 26)
const STATUS_AT := Vector2i(241, 31)
const MARKS_AT: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(208, 128), Gen5Layout.SECOND: Vector2i(179, 127)}
const MARK_WIDE: Dictionary[StringName, int] = {Gen5Layout.FIRST: 8, Gen5Layout.SECOND: 11}
const MARKS: int = 6
const MARK_HIGH: int = 17
const SHINY_AT: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(168, 128), Gen5Layout.SECOND: Vector2i(152, 127)}
const CURED_AT: Dictionary[StringName, Vector2i] = {Gen5Layout.FIRST: Vector2i(176, 128), Gen5Layout.SECOND: Vector2i(160, 127)}
enum Mark { SHINY = 12, CURED }
const TYPES_AT: Array[Array] = [[Vector2i(96, 48), Vector2i(130, 48)], [Vector2i(208, 120), Vector2i(240, 120)]] ## On the page, and beside a move.
const PAGE_BUTTONS: int = 3
const PAGE_BUTTON := Rect2i(0, 168, 40, 25)
const PLACES: Dictionary[Gen5TouchBar.Round, Vector2i] = {
	Gen5TouchBar.Round.CHECK: Vector2i(124, 172), Gen5TouchBar.Round.UP: Vector2i(144, 168), Gen5TouchBar.Round.DOWN: Vector2i(168, 168),
	Gen5TouchBar.Round.CLOSE: Vector2i(200, 168), Gen5TouchBar.Round.RETURN: Vector2i(232, 168),
}
const CHECK_AREA := Rect2i(120, 168, 24, 24)
const DRIFT_TICKS: int = 4
const MOST_GRAIN: int = 3

var data: GameData
var top: Gen4Surface
var bottom: Gen4Surface
var bar: Gen5TouchBar
var picture: Gen5SummaryMon
var texts: PackedStringArray
var font: Gen4Font
var below: Gen4Window ## All that is written on the touch screen,
var above: Gen4Window ## and on the upper one.
var hp_bar: Gen4Window
var _files: Gen4Files
var _family: StringName
var _buttons: Array[Gen4Sprite] = []
var _marks: Array[Gen4Sprite] = []
var _types: Array[Gen4Sprite] = []
var _own: Array[Gen4Sprite] = [] ## Of the Pokémon that is shown.
var _blinks: Array[Gen5Blink] = []
var _ticks: int = 0
var _grain: int = 0
var _redraw: Callable


func _init(page: Gen4Page) -> void:
	data = page.data
	_files = page.files
	_family = Gen5Layout.family(data.id)
	top = page.top
	bottom = page.bottom
	texts = data.gen4_text(158 if _family == Gen5Layout.FIRST else 179)
	font = Gen5Font.of(data)
	_open_backgrounds()
	_open_colours()
	_open_sprites()
	picture = Gen5SummaryMon.new(data, bottom)


func member(number: int) -> int: ## The sequels have two more sets of colours at the front.
	return number + 2 * int(_family == Gen5Layout.SECOND)


func cells(tiles: Member, cell: Member) -> Gen4Cells:
	return Gen4Cells.open(_files, ARCHIVE, member(tiles), member(cell), member(cell + MOTIONS))


func ribbon_cells(number: int) -> Gen4Cells: ## By the table's own number of its picture.
	return Gen4Cells.open(_files, ARCHIVE, number, member(Member.RIBBON_CELLS), member(Member.RIBBON_CELLS + MOTIONS))


func _open_backgrounds() -> void:
	var colours: Vector2i = BACKDROPS[data.id]
	for screen: int in 2:
		var surface: Gen4Surface = [bottom, top][screen]
		surface.colours.load(_files, ARCHIVE, colours[screen], 0, Gen4Palette.ROW)
		surface.colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.TALK), TEXT_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
		for number: int in [PANEL, BACKDROP]:
			surface.layer(number).load_tiles(_files, ARCHIVE, member([Member.LOWER_TILES, Member.UPPER_TILES][screen]))
		surface.layer(BACKDROP).load_map(_files, ARCHIVE, member([Member.LOWER_BACKDROP, Member.UPPER_BACKDROP][screen]))
		surface.layer(PANEL).mix(PANEL_PARTS.x, PANEL_PARTS.y)
	top.layer(HEADER).load_tiles(_files, ARCHIVE, member(Member.HEADER_TILES))
	Gen5Common.load_colours(data, top.colours, Gen5Common.Icons.HP, HP_ROW)
	for index: int in STAT_COLOURS.size():
		top.colours.set_colour(TEXT_ROW * Gen4Palette.ROW + RAISED + index, STAT_COLOURS[index])
	Gen5Common.load_bar(bottom, data, TEXT, BAR_ROW)
	below = bottom.window(TEXT, Rect2i(0, 0, 32, 21), TEXT_ROW)
	above = top.window(TEXT, Rect2i(0, 0, 32, 24), TEXT_ROW)
	hp_bar = top.window(TEXT, HP_BAR, HP_ROW)
	below.fill(0)
	above.fill(0)


func _open_colours() -> void:
	var rows: Gen4Palette = bottom.sprite_colours
	rows.load(_files, ARCHIVE, member(Member.SPRITE_COLOURS), Row.SPRITES, 4)
	rows.load(_files, ARCHIVE, member(Member.PLATE_COLOURS), Row.PLATES, 2)
	rows.load(_files, ARCHIVE, member(Member.PLATE_TEXT_COLOURS), Row.PLATE_TEXT, 1)
	rows.load(_files, ARCHIVE, member(Member.CURSOR_COLOURS), Row.CURSORS, 1)
	Gen5Common.load_colours(data, rows, Gen5Common.Icons.STATUS, Row.STATUS)
	Gen5Common.load_colours(data, rows, Gen5Common.Icons.POKERUS, Row.POKERUS)
	Gen5Common.load_colours(data, rows, Gen5Common.Icons.MARKS, Row.MARKS)
	Gen5Common.load_colours(data, rows, Gen5Common.Icons.TYPE, Row.TYPES)
	Gen5Common.load_colours(data, top.sprite_colours, Gen5Common.Icons.TYPE, UpperRow.TYPES)
	Gen5Common.load_colours(data, top.sprite_colours, Gen5Common.Icons.HP, UpperRow.HP)
	top.sprite_colours.load(_files, ARCHIVE, member(Member.RIBBON_COLOURS), UpperRow.RIBBONS, 5)
	_add_blink(Row.BLINKING * Gen4Palette.ROW + 6, _bytes([Vector3i(20, 20, 22), Vector3i(16, 16, 18), Vector3i(12, 12, 14), Vector3i(13, 13, 14)]),
			_bytes([Vector3i(31, 31, 31), Vector3i(31, 31, 31), Vector3i(18, 18, 23), Vector3i(17, 17, 20)]))
	var plates: PackedByteArray = Nds2d.palette(_files.unpacked(ARCHIVE, member(Member.PLATE_COLOURS)))
	var row: int = Gen4Palette.ROW * 4
	_add_blink((Row.PLATES + 1) * Gen4Palette.ROW, plates.slice(0, row), plates.slice(row, row * 2))
	var inks: PackedByteArray = Nds2d.palette(_files.unpacked(ARCHIVE, member(Member.PLATE_TEXT_COLOURS))).slice(12 * 4, 15 * 4)
	var bright: PackedByteArray = inks.duplicate()
	for index: int in bright.size():
		bright[index] = mini(bright[index] / 8 + 10, 31) * 8
	_add_blink(Row.PLATE_TEXT * Gen4Palette.ROW + 12, inks, bright)


func _add_blink(first: int, low: PackedByteArray, high: PackedByteArray) -> void:
	_blinks.append(Gen5Blink.new(bottom.sprite_colours, first, low, high))
	_blinks[-1].turn = 0xC000


static func _bytes(colours: Array[Vector3i]) -> PackedByteArray:
	var out := PackedByteArray()
	for colour: Vector3i in colours:
		out.append_array([colour.x * 8, colour.y * 8, colour.z * 8, 255])
	return out


func _open_sprites() -> void:
	bar = Gen5TouchBar.new(bottom, data, Row.SPRITES, PLACES)
	bar.cover(Gen5TouchBar.Round.CHECK, CHECK_AREA)
	bottom.sprite_colours.load(_files, ARCHIVE, member(Member.SPRITE_COLOURS), Row.SPRITES, 4)
	var buttons: Gen4Cells = cells(Member.BUTTON_TILES, Member.BUTTON_CELLS)
	for index: int in PAGE_BUTTONS:
		_buttons.append(bottom.sprite(buttons, index, PAGE_BUTTON.position + Vector2i(index * PAGE_BUTTON.size.x, 0), 0, 0))
	for index: int in MARKS:
		_marks.append(put(bottom, Gen5Common.cells(data, Gen5Common.Icons.MARKS), index * 2, _mark_at(index), Row.MARKS, 1))


static func put(surface: Gen4Surface, picture_cells: Gen4Cells, sequence: int, at: Vector2i, row: int, priority: int = 0, order: int = 1) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(picture_cells, sequence, at, priority, order)
	out.row = row
	out.speed = Gen4Sprite.SPEED
	return out


# --- Texts and backgrounds ------------------------------------------------------------------------------------

func write(window: Gen4Window, text: String, at: Vector2i, inks: Vector2i = INK) -> void:
	window.colours(inks.x, inks.y, 0)
	Gen5Printer.new(window, font, text, at).finish()


func write_right(window: Gen4Window, text: String, right: int, y: int, inks: Vector2i = INK) -> void:
	write(window, text, Vector2i(right - font.text_width(text), y), inks)


func show_backgrounds(lower: Member, upper: Member, header: Member) -> void:
	bottom.layer(PANEL).load_map(_files, ARCHIVE, member(lower))
	show_upper(upper, header)


func show_upper(upper: Member, header: Member) -> void:
	top.layer(PANEL).load_map(_files, ARCHIVE, member(upper))
	top.layer(HEADER).load_map(_files, ARCHIVE, member(header))
	above.fill(0)
	hp_bar.fill(0)


# --- The Pokémon ----------------------------------------------------------------------------------------------

func show_mon(mon: Dictionary, front: bool) -> void:
	for old: Gen4Sprite in _own:
		Gen4Talk.drop(old)
	_own.clear()
	var egg: bool = bool(mon["egg"])
	picture.show_mon(mon, front)
	below.fill_rect(_dots(NAME_AREA), 0)
	below.fill_rect(_dots(ITEM_AREA), 0)
	var corner: Vector2i = NAME_AREA.position * Nds2d.TILE
	write(below, name_of(data, mon), corner + Vector2i(25, 1))
	var gender: int = Gen4Mon.gender(data, mon)
	if not egg:
		if gender != Gen4Mon.GENDERLESS:
			var female: bool = gender == Gen4Mon.GENDER_FEMALE
			write(below, texts[Entry.FEMALE if female else Entry.MALE], corner + Vector2i(89, 1), FEMALE if female else MALE)
		write(below, Gen4Text.filled(texts[Entry.LEVEL], {0: int(mon["level"])}), corner + Vector2i(9, 17))
	corner = ITEM_AREA.position * Nds2d.TILE
	write(below, texts[Entry.ITEM], corner + Vector2i(10, 1))
	write(below, texts[Entry.NO_ITEM] if int(mon["item"]) == 0 else String(data.item(int(mon["item"]))["name"]), corner + Vector2i(6, 17))
	Gen5Common.load_colours(data, bottom.sprite_colours, Gen5Common.Icons.BALL, Row.BALL, int(mon["ball"]))
	_own.append(put(bottom, Gen5Common.cells(data, Gen5Common.Icons.BALL, int(mon["ball"])), 0, BALL_AT, Row.BALL, 1))
	_show_condition(mon, egg)
	show_marks(mon)


static func name_of(game: GameData, mon: Dictionary) -> String:
	return game.gen4_names(&"species_names")[Gen5PartyPanels.EGG_NAME_HERE] if bool(mon["egg"]) else String(mon["nickname"])


func _show_condition(mon: Dictionary, egg: bool) -> void:
	var status: int = Gen5Common.status_of(mon)
	if status not in [Gen5Common.Status.NONE, Gen5Common.Status.FAINTED] and not egg:
		_own.append(put(bottom, Gen5Common.cells(data, Gen5Common.Icons.STATUS), status, STATUS_AT, Row.STATUS, 1))
	elif int(mon["pokerus"]) & 15 != 0:
		_own.append(put(bottom, Gen5Common.cells(data, Gen5Common.Icons.POKERUS), 0, POKERUS_AT, Row.POKERUS, 1))
	var marks: Gen4Cells = Gen5Common.cells(data, Gen5Common.Icons.MARKS)
	if Gen4Mon.is_shiny(mon) and not egg:
		_own.append(put(bottom, marks, Mark.SHINY, SHINY_AT[_family], Row.MARKS, 1))
	if Gen4SummaryRules.is_cured(mon):
		_own.append(put(bottom, marks, Mark.CURED, CURED_AT[_family], Row.MARKS, 1))


func show_marks(mon: Dictionary) -> void:
	for index: int in MARKS:
		_marks[index].play(index * 2 + (int(mon["markings"]) >> index & 1))


func _mark_at(index: int) -> Vector2i:
	return MARKS_AT[_family] + Vector2i(index * MARK_WIDE[_family], 0)


func mark_under(pad: Gen4Pad) -> int:
	for index: int in MARKS:
		if pad.touched_in(Rect2i(_mark_at(index), Vector2i(MARK_WIDE[_family], MARK_HIGH))):
			return index
	return -1


func show_types(mon: Dictionary, beside_move: bool) -> void:
	hide_types()
	var types: Array = Gen4Mon.types(data, mon)
	for index: int in 1 if types[0] == types[1] else 2:
		_types.append(type_icon(bottom, int(types[index]), TYPES_AT[int(beside_move)][index], Row.TYPES, int(not beside_move)))


func hide_types() -> void:
	for icon: Gen4Sprite in _types:
		Gen4Talk.drop(icon)
	_types.clear()


## A type's, or from [constant Gen5Common.FIRST_CLASS] on that of a class of moves.
func type_icon(surface: Gen4Surface, number: int, at: Vector2i, first_row: int, priority: int = 0, order: int = 1) -> Gen4Sprite:
	number = data.type_like(number)
	var kind: int = number - Gen5Common.FIRST_CLASS
	var row: int = Gen5Common.CLASS_ROWS[kind] if kind >= 0 else Gen5Common.type_row(data, number)
	return put(surface, Gen5Common.cells(data, Gen5Common.Icons.TYPE, number), 0, at, first_row + row, priority, order)


static func _dots(area: Rect2i) -> Rect2i:
	return Rect2i(area.position * Nds2d.TILE, area.size * Nds2d.TILE)


# --- Buttons and time -----------------------------------------------------------------------------------------

func show_buttons(on: bool, menu: bool) -> void: ## Without them, only the way back.
	for button: Gen5TouchBar.Round in PLACES:
		bar.show(button, on and (menu or button not in [Gen5TouchBar.Round.CLOSE, Gen5TouchBar.Round.CHECK]) or button == Gen5TouchBar.Round.RETURN)
	if not on:
		show_pages(-1, [])


func show_pages(shown: int, there: Array) -> void:
	for index: int in PAGE_BUTTONS:
		_buttons[index].visible = index in there
		_buttons[index].play(index + PAGE_BUTTONS * int(index == shown))


func page_under(pad: Gen4Pad) -> int:
	for index: int in PAGE_BUTTONS:
		if _buttons[index].visible and pad.touched_in(Rect2i(PAGE_BUTTON.position + Vector2i(index * PAGE_BUTTON.size.x, 0), PAGE_BUTTON.size)):
			return index
	return -1


func change_page(redraw: Callable) -> void: ## [param redraw] is called when the squares are at their largest.
	_redraw = redraw
	_grain = 0


func changing() -> bool:
	return _redraw.is_valid() or _grain > 0


func step(pad: Gen4Pad) -> void: ## Twice a vertical blank.
	for tick: int in 2:
		_ticks += 1
		if _ticks % DRIFT_TICKS == 0:
			for surface: Gen4Surface in [bottom, top]:
				surface.layer(BACKDROP).scroll -= Vector2i.ONE
		if changing():
			_step_grain()
	for blink: Gen5Blink in _blinks:
		blink.step()
	picture.step(pad)


func _step_grain() -> void:
	_grain += 1 if _redraw.is_valid() else -1
	if _grain == MOST_GRAIN:
		var redraw: Callable = _redraw
		_redraw = Callable()
		redraw.call()
	for layer: Gen4Layer in [bottom.layer(PANEL), top.layer(PANEL), top.layer(HEADER)]:
		layer.grain = Vector2i(_grain + 1, _grain * 2 + 1)
