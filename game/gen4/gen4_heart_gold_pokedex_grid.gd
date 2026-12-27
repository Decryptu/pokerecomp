class_name Gen4HeartGoldPokedexGrid
extends RefCounted

## The touch screen of Johto's Pokédex: three rows of five icons a page, and the cover that slides off them,
## with a strip of buttons of their own each (`ov18_021F6BBC`, `ov18_021F6B00`, `ov18_021F2880`).

enum Member { COVER = 0, COVER_TILES = 1, GRID_TILES = 3, STRIP_TILES = 4, COVER_STRIP = 5, GRID_STRIP = 6, JOHTO = 7, NATIONAL = 8, NAME_STRIP = 9, ROW = 10, FOUND_STRIP = 71 }
enum Line { SEEN = 0, OBTAINED = 1 }
const ACROSS: int = 5
const PAGE: int = 15
const CELL: int = 40
const FIRST := Vector2i(48, 24)
const SEEN_PARTS := Vector2i(6, 10) ## `G2_SetBlendAlpha`, for what was only seen.
const STRIP_AT: int = 19
const OFF: int = 24
const NAME_AT: int = 15
const PRESSED: int = 6 ## Rows of colours of a strip: a button just pressed, and one that cannot be.
const DEAD: int = 11
const FLASH: int = 4
const SPEED: int = 16 ## Pixels a step the cover goes.
const TURN: int = 15 ## Steps a page takes.
const TURN_STEP: int = 8
const BALL_TILE: int = 0x1002
const DIGITS := Vector2i(3, 14) ## Of what was caught, and of what was only seen.
const DIGIT_ROW: int = 0x1000
const BAR_X: int = 242
const BAR_ENDS := Vector2i(21, 131)
const BAR_COUNTS: Array[int] = [15, 45, 90, 135, 180, 225, 270, 315, 360, 405, 450, 495]
const BAR_SIZES: Array[int] = [110, 102, 94, 86, 78, 70, 62, 54, 46, 38, 30, 22]
const BAR_SEQUENCE: int = 11
const CRITERIA_SEQUENCE: int = 28 ## What stands for the search itself, before what it found.
const COUNTS: Array[Array] = [[2, 9, 12, 2], [18, 9, 12, 2], [11, 11, 3, 2], [27, 11, 3, 2]] ## Windows of the cover: two names and two numbers.
const ARROWS: Array[Vector2i] = [Vector2i(64, 136), Vector2i(184, 136)]
const FLAG := Vector2i(92, 136)
const COVER_ROW: int = 9
const NO_SWITCH: int = 0x9016 ## The tile over the switch between the two lists, until there is a second.
const NAME: Array[int] = [1, 10, 16, 11, 2, 0]
const COVER_KEYS: Dictionary[int, StringName] = {
	PokeButton.A: &"open", PokeButton.START: &"open", PokeButton.B: &"quit", PokeButton.Y: &"search", PokeButton.LEFT: &"national", PokeButton.RIGHT: &"johto",
}
const GRID_KEYS: Dictionary[int, StringName] = {PokeButton.A: &"details", PokeButton.B: &"quit", PokeButton.X: &"cry", PokeButton.Y: &"search", PokeButton.START: &"cover", PokeButton.SELECT: &"on"}
const COVER_BUTTONS: Array[Array] = [[&"national", Rect2i(96, 112, 65, 32)], [&"open", Rect2i(0, 0, 256, 152)], [&"search", Rect2i(0, 152, 64, 36)], [&"open", Rect2i(64, 152, 128, 36)], [&"quit", Rect2i(192, 152, 64, 36)]]
const GRID_BUTTONS: Array[Array] = [
	[&"cover", Rect2i(0, 0, 24, 125)], [&"above", Rect2i(231, 5, 22, 16)], [&"below", Rect2i(231, 131, 22, 16)], [&"back", Rect2i(48, 128, 32, 16)], [&"on", Rect2i(168, 128, 32, 16)],
	[&"search", Rect2i(0, 152, 64, 36)], [&"cry", Rect2i(64, 152, 64, 36)], [&"open", Rect2i(128, 152, 64, 36)], [&"quit", Rect2i(192, 152, 64, 36)],
]
const BAR_AREA := Rect2i(231, 21, 22, 110)
const GRID_AREA := Rect2i(27, 4, 200, 120)
const FLASHES: Dictionary[StringName, Vector2i] = {&"search": Vector2i(0, 8), &"cry": Vector2i(8, 8), &"details": Vector2i(16, 8), &"quit": Vector2i(24, 8), &"open": Vector2i(8, 16)} ## The part of the strip that lights up.

var order: Gen4HeartGoldPokedexOrder
var asked: StringName = &"" ## `&"search"`, `&"open"`, `&"quit"`, `&"cry"`, `&"details"`, `&"cover"`, `&"johto"`, `&"national"`, `&"back"` or `&"on"`, and `&"shut"` once the cover is back over what a search found.
var moved: bool = false ## Another species is under the cursor.
var covered: bool = true
var sound: Callable
var language: int = Gen4PokedexRecords.ENGLISH ## The entry above is in, set by the page.
var _data: GameData
var _state: Gen4State
var _art: Gen4HeartGoldPokedexArt
var _page: int = 0
var _cover: int = 0 ## Pixels it has gone, up to the screen's width.
var _way: int = 0 ## Where it goes: 1 off, -1 back on.
var _strip := Vector3i(Member.COVER_STRIP, STRIP_AT, STRIP_AT) ## Which one, where it is and where it goes.
var _turn := Vector2i.ZERO ## Which way the pages turn, and steps done.
var _flash: int = 0
var _pressed: StringName = &""
var _icons: Array[Gen4Sprite] = []
var _cursor: Gen4Sprite
var _arrow: Gen4Sprite
var _marks: Array[Gen4Sprite] = [] ## Up, down, the bar between and what it runs in.
var _on_cover: Array[Gen4Window] = []
var _languages: Array[Gen4Sprite] = [] ## The two arrows and the flag about the name.
var _name: Gen4Window
var _sheet := PackedInt32Array()
var _down: int = 0 ## Pixels under its place, for what a search found.


func _init(game_data: GameData, state: Gen4State, listed: Gen4HeartGoldPokedexOrder, art: Gen4HeartGoldPokedexArt, sounds: Callable) -> void:
	_data = game_data
	_state = state
	order = listed
	_art = art
	sound = sounds


func open(on_cover: bool = true, strip_in: bool = false) -> void: ## [param strip_in] for the strip to come in from below.
	covered = on_cover
	_down = 0
	_cover = 0 if on_cover else Gen4Surface.SIZE.x
	_way = 0
	_flash = 0
	_turn = Vector2i.ZERO
	_strip = Vector3i(Member.COVER_STRIP if on_cover else _grid_strip(), OFF if strip_in else STRIP_AT, STRIP_AT)
	_page = order.at / PAGE
	_art.clear()
	_icons.clear()
	_marks.clear()
	_art.surface.colours.load(_art.files, _art.archive, Gen4HeartGoldPokedexArt.Colours.TOUCH)
	_open_cover()
	_art.background(2, Member.STRIP_TILES, -1, 1)
	_art.background(3, Member.GRID_TILES, -1, 3)
	_art.surface.set_priority(1, 0)
	_name = _art.window(NAME)
	for index: int in 3:
		_marks.append(_art.button([5, 8, BAR_SEQUENCE][index], Vector2i(BAR_X, [12, 140, 64][index]), 20 if index < 2 else 10))
	_marks.append(_art.button(4, Vector2i(BAR_X, 76), 21))
	_cursor = _art.button(1, FIRST, 0)
	_cursor.row = 0
	_languages = [_art.button(24, ARROWS[0], 10, 0), _art.button(25, ARROWS[1], 10, 0), _art.sprite(Gen4HeartGoldPokedexArt.FLAGS, Gen4HeartGoldPokedexArt.Colours.FLAGS, 0, FLAG, 10, 0)]
	show_page()
	_place_cover()
	_draw_strip()
	_show_name()


func _grid_strip() -> int:
	return Member.FOUND_STRIP if order.filtered else Member.GRID_STRIP


func _open_cover() -> void:
	var cover: Gen4Layer = _art.surface.layer(0)
	cover.resize(64, 32)
	_art.background(0, Member.COVER_TILES, Member.COVER, 2)
	var title: Dictionary = Nds2d.screen(_art.files.unpacked(_art.archive, Member.NATIONAL if order.national else Member.JOHTO))
	cover.copy_map(title["entries"], 22, Rect2i(0, 0, 22, 4), Vector2i(5, 3))
	_on_cover.clear()
	for row: Array in COUNTS:
		_on_cover.append(_art.window([0, row[0], row[1], row[2], row[3], COVER_ROW] as Array[int]))
		_on_cover[-1].colours(15, 8, 0)
	var font: Gen4Font = Gen4Font.of(_data)
	for index: int in 2:
		_on_cover[index].write_right(font, _art.say(Line.SEEN + index), 96)
		for place: int in 3:
			Gen4Digits.number(_on_cover[2 + index], _data, [order.seen, order.caught][index] / [100, 10, 1][place] % 10, Vector2i(place * Nds2d.TILE, 4))
	_arrow = null
	if not Gen4PokedexRecords.is_national(_state):
		cover.fill(Rect2i(3, 15, 26, 2), NO_SWITCH)
	else:
		_arrow = _art.button(23, Vector2i(112 if order.national else 144, 128), 10, 0)


# What the grid shows.


func show_page() -> void: ## `ov18_021F1620`, `ov18_021E6AEC`
	_page = order.at / PAGE
	_art.remove(_icons)
	_icons.clear()
	for index: int in PAGE + ACROSS * 2:
		_add_icon(_page * PAGE + index, index)
	_sheet = _numbers(_page * PAGE)
	_scroll_numbers(0)
	_place_cursor()


func stand(down: int) -> void: ## What a search found on its way up, [param down] pixels still to go: a row of the empty grid over it.
	if down == Gen4Surface.SIZE.y - Nds2d.TILE:
		_sheet = _numbers(-ACROSS * ACROSS)
		_cursor.visible = false
		_strip = Vector3i(_grid_strip(), OFF, OFF)
		_art.surface.layer(2).fill(Rect2i(0, 0, 32, 24), 0)
	_scroll_numbers(ACROSS * ACROSS - down / Nds2d.TILE)
	for each: Gen4Sprite in _icons + _marks:
		each.position.y += down - _down
	_down = down


func _add_icon(row: int, cell: int) -> void:
	var species: int = order.species[row] if row < order.species.size() else 0
	if species == 0:
		if order.filtered and row == 0:
			_icons.append(_art.button(CRITERIA_SEQUENCE, FIRST + Vector2i(cell % ACROSS, floori(float(cell) / ACROSS)) * CELL, 20))
		return
	var form: int = Gen4PokedexRecords.first_form(_data.id, _state, species)
	var icon: Gen4Sprite = _art.icon(species, form, FIRST + Vector2i(cell % ACROSS, floori(float(cell) / ACROSS)) * CELL, 10, 3)
	icon.parts = Gen4Palette.SOLID if _state.dex_caught.has(species) else SEEN_PARTS
	icon.playing = false
	_icons.append(icon)


func _numbers(first: int) -> PackedInt32Array: ## Ten rows of the grid's map from species [param first] of the list on.
	var row: Dictionary = Nds2d.screen(_art.files.unpacked(_art.archive, Member.ROW))
	var out := PackedInt32Array()
	for index: int in 10:
		out.append_array(row["entries"])
	for index: int in 10 * ACROSS:
		var at: int = first + index
		if at < 0 or at >= order.species.size() or order.filtered and at == 0:
			continue
		var caught: bool = _state.dex_caught.has(order.species[at])
		var place: int = index / ACROSS * 160 + 36 + 5 * (index % ACROSS)
		if caught:
			out[place] = BALL_TILE
		var number: String = "%03d" % (order.number_of(order.species[at]) if order.filtered else at + 1)
		for digit: int in 3:
			out[place + 1 + digit] = (DIGITS.x if caught else DIGITS.y) + int(number[digit]) | DIGIT_ROW
	return out


func _scroll_numbers(from: int) -> void: ## [param from] in lines of tiles.
	_art.surface.layer(3).copy_map(_sheet, 32, Rect2i(0, from, 32, 24), Vector2i.ZERO)


func _place_cursor() -> void: ## `ov18_021F2BB0`, `ov18_021F2C10`, `ov18_021F2E80`
	var cell: int = order.at % PAGE
	_cursor.visible = true
	_cursor.position = FIRST + Vector2i(cell % ACROSS, cell / ACROSS) * CELL
	_marks[0].play(7 if _page == 0 else 5)
	_marks[1].play(10 if _page == last_page() else 8)
	var size: int = BAR_COUNTS.filter(func(count: int) -> bool: return count < order.species.size()).size()
	size = mini(size, BAR_SIZES.size() - 1)
	_marks[2].play(BAR_SEQUENCE + size)
	var ends := Vector2i(BAR_ENDS.x + BAR_SIZES[size] / 2, BAR_ENDS.y - BAR_SIZES[size] / 2)
	_marks[2].position.y = ends.y if _page == last_page() else ends.x + (ends.y - ends.x) * _page / maxi(last_page(), 1)
	if last_page() == 0:
		_marks[2].position.y = ends.x


func last_page() -> int:
	return maxi(order.species.size() - 1, 0) / PAGE


func _show_name() -> void: ## Its strip and the name in it, gone while anything moves.
	var species: int = order.current() if not covered and _way == 0 and _turn.x == 0 else 0
	_name.fill(0)
	_draw_strip()
	var abroad: bool = species != 0 and bool((_state.extra.get("dex", {}) as Dictionary).get("languages", false))
	var others: bool = abroad and Gen4PokedexText.ORDER.any(func(each: int) -> bool: return each != Gen4PokedexRecords.ENGLISH and Gen4PokedexRecords.has_language(_state, species, each))
	_languages[0].visible = others
	_languages[1].visible = others
	_languages[2].visible = abroad
	if species != 0:
		var name: String = Gen4PokedexText.name(_data, species)
		var font: Gen4Font = Gen4Font.of(_data)
		_name.write(font, name, (56 if abroad else 44) - font.text_width(name) / 2)


func read_in(chosen: int) -> void: ## The flag of the language of the entry above.
	language = chosen
	_languages[2].play(Gen4PokedexRecords.LANGUAGES.find(chosen))


func _draw_strip() -> void:
	var layer: Gen4Layer = _art.surface.layer(2)
	layer.fill(Rect2i(0, 0, 32, 24), 0)
	if not covered and _way == 0 and _turn.x == 0:
		_art.strip(2, Member.NAME_STRIP, NAME_AT)
	_art.strip(2, _strip.x, _strip.y)
	if _strip.x == _grid_strip():
		layer.repaint(Rect2i(8, _strip.y, 16, 5), DEAD if order.current() == 0 else 0)
	if _flash > 0 and FLASHES.has(_pressed):
		var part: Vector2i = FLASHES[_pressed]
		layer.repaint(Rect2i(part.x, _strip.y, part.y, 5), PRESSED)


# Steps.


func step(pad: Gen4Pad) -> void:
	asked = &""
	moved = false
	if _strip.y != _strip.z:
		_strip.y += signi(_strip.z - _strip.y)
		_draw_strip()
	if _way != 0:
		_slide()
	elif _turn.x != 0:
		_turn_page()
	elif _flash > 0:
		_flash -= 1
		if _flash == 0:
			asked = _pressed
			_draw_strip()
	elif covered:
		_press_cover(pad)
	else:
		_press_grid(pad)


func press(name: StringName) -> void: ## A strip's button lights up, then [member asked] is it.
	_pressed = name
	_flash = FLASH
	_draw_strip()


func _press_cover(pad: Gen4Pad) -> void:
	var name: StringName = &""
	for row: Array in COVER_BUTTONS:
		if name == &"" and pad.touched_in(row[1]):
			name = row[0]
	for button: int in COVER_KEYS:
		if name == &"" and pad.hit(button):
			name = COVER_KEYS[button]
	if name in [&"johto", &"national"]:
		var wanted: bool = name == &"national" if not pad.touched else not order.national
		if _arrow != null and wanted != order.national:
			sound.call(&"SEQ_SE_GS_ZKN_BUTTON8")
			asked = &"national" if wanted else &"johto"
	elif name != &"":
		sound.call({&"open": &"SEQ_SE_GS_BUTTON01", &"search": &"SEQ_SE_GS_ZKN04", &"quit": &"SEQ_SE_GS_GEARCANCEL"}[name])
		press(name)


func uncover(off: bool = true) -> void: ## `PokedexApp_MainSeq_09` and `_12`
	_way = 1 if off else -1
	_strip.z = OFF
	covered = not off
	_show_name()


func _slide() -> void:
	_cover = clampi(_cover + _way * SPEED, 0, Gen4Surface.SIZE.x)
	_place_cover()
	if _strip.y == OFF and _strip.z == OFF and (_way > 0 and _cover >= 192 or _way < 0 and _cover < 64):
		_strip = Vector3i(_grid_strip() if _way > 0 else Member.COVER_STRIP, OFF, STRIP_AT)
	if _strip.y == STRIP_AT and _strip.z == STRIP_AT and _cover in [0, Gen4Surface.SIZE.x]:
		_way = 0
		if covered and order.filtered:
			asked = &"shut"
		_show_name()


func cover_at() -> int:
	return _cover


func _place_cover() -> void:
	_art.surface.layer(0).scroll = Vector2i(_cover, 0)
	_art.surface.layer(0).visible = not order.filtered or _cover < Gen4Surface.SIZE.x # Its edge is not seen beside what a search found.
	for index: int in _on_cover.size():
		_on_cover[index].position.x = int(COUNTS[index][0]) * Nds2d.TILE - _cover
	if _arrow != null:
		_arrow.position.x = (112 if order.national else 144) - _cover


func _press_grid(pad: Gen4Pad) -> void:
	if pad.touched:
		_touch(pad.touch)
	elif pad.again(PokeButton.UP):
		_go(-ACROSS)
	elif pad.again(PokeButton.DOWN):
		_go(ACROSS)
	elif pad.again(PokeButton.LEFT):
		_go(-1)
	elif pad.again(PokeButton.RIGHT):
		_go(1)
	elif pad.again(PokeButton.L):
		_turn_to(-1)
	elif pad.again(PokeButton.R):
		_turn_to(1)
	else:
		for button: int in GRID_KEYS:
			if pad.hit(button):
				_ask(GRID_KEYS[button])
				return


func _touch(at: Vector2i) -> void:
	if GRID_AREA.has_point(at):
		var cell: Vector2i = (at - GRID_AREA.position) / CELL
		var row: int = _page * PAGE + cell.y * ACROSS + cell.x
		if row == order.at:
			_ask(&"details")
		else:
			_stand(row, &"SEQ_SE_GS_ZKN04")
		return
	if BAR_AREA.has_point(at) and last_page() > 0:
		_jump(roundi(float(at.y - BAR_AREA.position.y) * last_page() / BAR_AREA.size.y))
		return
	for row: Array in GRID_BUTTONS:
		if (row[1] as Rect2i).has_point(at):
			match row[0]:
				&"above": _turn_to(-1)
				&"below": _turn_to(1)
				&"open": _ask(&"details")
				_: _ask(row[0])
			return


func _ask(name: StringName) -> void: ## `PokedexApp_MainSeq_11`
	match name:
		&"details", &"cry":
			if order.current() != 0:
				if name == &"details":
					sound.call(&"SEQ_SE_GS_ZKN04")
				press(name)
		&"search":
			sound.call(&"SEQ_SE_GS_ZKN04")
			press(name)
		&"quit":
			sound.call(&"SEQ_SE_GS_GEARCANCEL")
			press(name)
		&"cover":
			if not order.filtered:
				sound.call(&"SEQ_SE_GS_BUTTON01")
				asked = name
		_: asked = name


func _go(by: int) -> void:
	var cell: int = order.at % PAGE
	if by in [-1, 1] and (cell + by < 0 or cell + by >= PAGE):
		_turn_to(by, order.at + by)
	elif by in [-ACROSS, ACROSS] and (cell + by < 0 or cell + by >= PAGE):
		_turn_to(signi(by), order.at + by)
	else:
		_stand(order.at + by, &"SEQ_SE_GS_ZKN03")


func _stand(row: int, by_sound: StringName) -> void:
	order.at = row
	sound.call(by_sound)
	_place_cursor()
	_show_name()
	moved = true


func _jump(page: int) -> void:
	if page != _page:
		order.at = page * PAGE + order.at % PAGE
		sound.call(&"SEQ_SE_GS_ZKN03")
		show_page()
		_show_name()
		moved = true


func _turn_to(way: int, row: int = -1) -> void: ## `PokedexApp_MainSeq_13` and `_14`: the other page follows this one.
	if _page + way < 0 or _page + way > last_page():
		return
	sound.call(&"SEQ_SE_GS_ZKN04")
	order.at = row if row >= 0 else order.at + way * PAGE
	_turn = Vector2i(way, 0)
	_cursor.visible = false
	_marks[0 if way < 0 else 1].play(6 if way < 0 else 9)
	for index: int in PAGE + ACROSS:
		if way > 0 and index >= ACROSS or way < 0 and index < PAGE:
			_add_icon((_page + way) * PAGE + index, index + PAGE * way)
	_sheet = _numbers((_page + mini(way, 0)) * PAGE)
	_show_name()


func _turn_page() -> void:
	_turn.y += 1
	_scroll_numbers(_turn.y if _turn.x > 0 else TURN - _turn.y)
	for icon: Gen4Sprite in _icons:
		icon.position.y -= _turn.x * TURN_STEP
	if _turn.y == TURN:
		_turn = Vector2i.ZERO
		show_page()
		_show_name()
		moved = true
