class_name Gen4PalPadFirstRoster
extends Gen4PalPadRoster

## The FRIEND ROSTER of Diamond and Pearl (`ov55_021D8A7C`), whose pages are drawn anew in one place, and what it
## knows of a friend (`ov55_021D95EC`): one page.

const ROSTER_MAP: int = 5
const CARD_MAP: int = 6
const FACE_AT := Vector2i(1, 1) ## Two by two tiles, from a plate's corner.
const FACES: Array = [[0x2E, 0x2F, 0x33, 0x34], [0x008, 0x042, 0x808, 0x842]] ## The mark of who was not met, and the ground for the others.
const FIRST_NAME_AT := Vector2i(33, 9)
const FIRST_PERSON_AT := Vector2i(14, 11)
const PEOPLE_ARCHIVE: StringName = &"record"
const PEOPLE_FILES: Array[int] = [9, 10, 11] ## Tiles, cells and sequences.
const PEOPLE_COLOURS: int = 7
const CANCEL_AT := Vector2i(120, 168)
const MARK_FROM := Vector2i(23, 1) ## Of the pages, two tiles apart.
const MARKS_TILES := Vector2i(22, 2) ## Another page's, and that of the one shown.
const TILE_BITS: int = 0x3FF
const CARD_TITLE: int = 13
const NAME_PLATE := Rect2i(0, 16, 12, 5) ## In other colours for a girl.
const CARD_NAME := Vector3i(16, 145, 64)
const CARD_PICTURE := Vector2i(54, 84)
const CARD_RIGHT: int = 240
const CARD_LEFT: int = 120
const HEADINGS: Array = [[14, 34], [15, 56], [18, 106], [20, 145]] ## Texts, and how far down.
const ONE_TRADE: int = 19
const TRADES: int = 43
const BACK_STEPS: int = 3


func _init(shown_on: Gen4PalPadPage) -> void:
	page = shown_on
	_colours.load(page.files, PEOPLE_ARCHIVE, PEOPLE_COLOURS)


func _open() -> void:
	places = page.friends.known()
	page.title(5)
	page.show_map(ROSTER_MAP)
	_point()
	_show()


func _close() -> void:
	page.wipe_page()
	_dismiss()
	page.show_arrows(false)


func _point() -> void:
	page.show_arrows(true)


func _mark_page() -> void:
	var plates: Gen4Layer = page.sheet.layer(page.shape["plates"])
	for mark: int in PAGES:
		var at_tile: Vector2i = MARK_FROM + Vector2i(mark * 2, 0)
		var before: int = plates.entries[at_tile.y * plates.size.x + at_tile.x]
		plates.put_entry(at_tile.x, at_tile.y, before & ~TILE_BITS | (MARKS_TILES.y if mark == number else MARKS_TILES.x))


func _light(place: int) -> void:
	for other: int in PLACES + 1:
		page.sheet.layer(page.shape["plates"]).repaint(Rect2i(CANCEL_CORNER if other == CANCEL else _corner(other), PLATE), int(other == place))


func _draw(board: Gen4Window, of_page: int, _column: int) -> void:
	var font: Gen4Font = Gen4Font.of(page.data)
	board.colours(Gen4PalPadPage.INK.x, Gen4PalPadPage.INK.y, 0)
	board.write(font, page.text(7), CANCEL_AT.x, CANCEL_AT.y)
	for place: int in PLACES:
		var index: int = of_page * PLACES + place
		var friend: int = places[index] if index < places.size() else -1
		var met: bool = friend >= 0 and page.friends.has_met(friend)
		var corner: Vector2i = _corner(place)
		for part: int in 4:
			page.sheet.layer(page.shape["plates"]).put_entry(corner.x + FACE_AT.x + part % 2, corner.y + FACE_AT.y + part / 2, FACES[int(met)][part])
		if met:
			_add_person(friend, corner * Nds2d.TILE + FIRST_PERSON_AT)
		if friend >= 0:
			var inks: Vector2i = page.inks_of(friend)
			var name_at: Vector2i = corner * Nds2d.TILE + FIRST_NAME_AT
			board.colours(inks.x, inks.y, 0)
			board.write(font, page.friends.given(friend), name_at.x, name_at.y)


func _add_person(friend: int, middle: Vector2i) -> void: ## One sequence for each look, in its own row of colours.
	var cells: Gen4Cells = Gen4Cells.open(page.files, PEOPLE_ARCHIVE, PEOPLE_FILES[0], PEOPLE_FILES[1], PEOPLE_FILES[2])
	var person: Gen4Sprite = page.sheet.sprite(cells, _look_of(friend), middle, 2, 9)
	person.palette = _colours
	_people.append(person)


func _turn(way: int) -> void:
	number = posmod(number + way, PAGES)
	page.sound(page.shape["move"])
	_show()


func _tell_code(friend: int) -> void:
	await _say_code(friend, true)


func _delete(friend: int) -> void:
	if await _is_sure(friend):
		page.friends.remove(friend)
		_close()
		_open()


# --- What is known of one -------------------------------------------------------------------------------------------

func _look(friend: int) -> void:
	var pad_page: Gen4PalPadFirst = page
	page.board.fill(0)
	await pad_page.shade(0, Gen4Page.DARK)
	_close()
	var picture: Gen4Sprite = _open_card(friend)
	await pad_page.shade(Gen4Page.DARK, 0)
	await page.clock.until(func() -> bool: return page.pad.hit(PokeButton.A) or page.pad.hit(PokeButton.B))
	page.sound(page.shape["decide"])
	await pad_page.shade(0, Gen4Page.DARK)
	picture.get_parent().remove_child(picture)
	picture.queue_free()
	page.wipe_page()
	_open()
	await pad_page.shade(Gen4Page.DARK, 0, BACK_STEPS)


func _open_card(friend: int) -> Gen4Sprite:
	var name: Dictionary = {0: page.friends.given(friend)}
	page.title(CARD_TITLE, name)
	page.show_map(CARD_MAP)
	if page.friends.value(friend, "gender") == 1:
		page.sheet.layer(page.shape["plates"]).repaint(NAME_PLATE, 1)
	page.write(page.text(6, name), CARD_NAME, page.shape["title_ink"])
	page.board.colours(Gen4PalPadPage.INK.x, Gen4PalPadPage.INK.y, 0)
	for heading: Array in HEADINGS:
		page.board.write(Gen4Font.of(page.data), page.text(heading[0]), CARD_LEFT, heading[1])
	var trades: int = page.friends.value(friend, "trades")
	_tell(42, page.friends.own_name(friend), 34)
	_tell(16, Gen4SummaryText.padded(page.friends.value(friend, "wins"), 4), 71)
	_tell(17, Gen4SummaryText.padded(page.friends.value(friend, "losses"), 4), 85)
	_tell(ONE_TRADE if trades == 1 else TRADES, Gen4SummaryText.padded(trades, 4), 124)
	if page.friends.value(friend, "day") != 0:
		_write_right(page.text(21, page.dated(friend)), 161)
	var portrait: Array = page.portrait(friend)
	var picture: Gen4Sprite = page.sheet.sprite(portrait[0], 0, CARD_PICTURE, 1, 9)
	var colours := Gen4Palette.new()
	colours.put(portrait[1], 0, Gen4Palette.ROW)
	picture.palette = colours
	return picture


func _tell(entry: int, value: String, y: int) -> void:
	_write_right(page.text(entry, {0: value}), y)


func _write_right(words: String, y: int) -> void:
	var font: Gen4Font = Gen4Font.of(page.data)
	page.board.write(font, words, CARD_RIGHT - font.text_width(words), y)
