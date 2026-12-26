class_name Gen4AthleticsMedalsPage
extends Gen4AthleticsPage

## The Trust Room's screen (overlay 99): the medals of every species that has any, thirty to a page.

const ORDER: Array = [&"zukan_data", 11] ## In which species are listed.
const COLUMNS: int = 6
const ON_PAGE: int = 30
const RETURN: int = ON_PAGE ## The place after the species.
const CELLS := Rect2i(32, 28, 32, 24) ## The first's box; the others are as large beside and below it.
const CURSOR_AT := Vector2i(48, 36)
const ICON_AT := Vector2i(48, 32)
const RIBBON_AT := Vector2i(6, 4) ## In tiles, over an icon; the next are 4 and 3 on.
const RIBBON_STEP := Vector2i(4, 3)
const ARROWS: Array[int] = [25, 24, 26, 27]
const ARROWS_AT: Array[Vector2i] = [Vector2i(16, 84), Vector2i(240, 84)]
const ARROW_AREAS: Array[Rect2i] = [Rect2i(0, 68, 32, 32), Rect2i(224, 68, 32, 32)]
const PICTURE_AT := Vector2i(48, 112)
const STARS_AT := Vector2i(8, 152)
const MEDALS_AT: Array[Vector2i] = [Vector2i(104, 48), Vector2i(120, 80), Vector2i(128, 112), Vector2i(120, 144), Vector2i(104, 176)]
const CURSOR: int = 14 ## Sequences of the cursor over a species, and with the pen.
const SLIDE: int = 8 ## Steps to another page, the new one shown from the half on.
const SLIDE_BY: int = 64
const RIBBON_INK: int = 3
enum Box { TITLE, COUNT, NEXT, PAGE, RETURN, NAME, MEDALS, FULL = 11 }
enum Entry { RETURN, MEDAL = 4, NEXT = 113, NAME = 124, FULL = 126, TITLE, COUNT, PAGE }
const WINDOWS: Array[Array] = [
	[1, 0, 0, 12, 2], [1, 0, 20, 18, 2], [1, 0, 22, 24, 2], [1, 15, 0, 5, 2], [1, 25, 21, 6, 2], [5, 7, 1, 20, 2],
	[5, 15, 5, 11, 2], [5, 17, 9, 11, 2], [5, 18, 13, 11, 2], [5, 17, 17, 11, 2], [5, 15, 21, 11, 2],
]
const RIBBON := Rect2i(2, 18, 8, 4)

var _listed: Array[int] = []
var _page: int = 0
var _last: int = 0
var _grid: Gen4HeartGoldPokedexCursor
var _cursor: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _icons: Array[Gen4Sprite] = []
var _medals: Array[Gen4Sprite] = []
var _picture: Gen4Sprite
var _ribbon: Gen4Layer ## Over the picture of a species with every medal.
var _moving: Array[Gen4Layer] = []
var _way: int = 0
var _slid: int = 0
var _chosen: bool = false ## What is told of a species follows the cursor by a step.


func _dress() -> void:
	bottom.colours.load(files, GRAPHICS, 42, 0, 2)
	top.colours.load(files, GRAPHICS, 43, 0, 2)
	ground(0, 3, 44, 46)
	ground(1, 0)
	for number: int in [2, 3]:
		var sliding: Gen4Layer = ground(number, 2 if number == 2 else 0)
		sliding.resize(64, 32)
		_moving.append(sliding)
	ground(2, 2, 44, 47)
	_moving[1].load_tiles(files, GRAPHICS, 48, 1)
	ground(4, 3, 45, 49)
	ground(5, 0)
	_ribbon = ground(6, 0, 45, 50)
	windows(WINDOWS)
	_list()
	_open_sprites()
	_write()
	_place(0)
	_turn_arrows()
	_show_icons()
	_tell()


func _list() -> void:
	var order: PackedByteArray = files.member(ORDER[0], ORDER[1])
	for at: int in range(0, order.size(), 2):
		if athletics.medals(order.decode_u16(at)) != 0:
			_listed.append(order.decode_u16(at))
	_last = maxi(_listed.size() - 1, 0) / ON_PAGE


func _open_sprites() -> void:
	_cursor = piece(bottom, MARKS, CURSOR, CURSOR_AT)
	for side: int in 2:
		_arrows.append(piece(bottom, ARROWS, side, ARROWS_AT[side]))
	_picture = top.sprite(Gen4Pics.icon(data, 0), 0, PICTURE_AT, 1)
	for course: int in Gen4Athletics.COURSES:
		_medals.append(piece(top, MEDALS, course, MEDALS_AT[course], 0, 0, course))
	for place: int in ON_PAGE:
		_icons.append(icon(bottom, _icon_at(place), 1, 0, false))
	star_row(bottom, STARS_AT, Gen4Athletics.stars(athletics.medalists(), Gen4Athletics.MEDALIST_STEPS))


func _write() -> void:
	var full: Gen4Window = top.window(6 % ON_ONE, RIBBON, 1)
	full.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	full.fill(RIBBON_INK)
	full.write_centred(Gen4Font.of(data), say(Entry.FULL))
	put(Box.TITLE, say(Entry.TITLE), 1)
	centre(Box.RETURN, say(Entry.RETURN), Gen4Font.BUTTONS)
	for course: int in Gen4Athletics.COURSES:
		put(Box.MEDALS + course, say(Entry.MEDAL, {0: medal_name(course)}))
	put(Box.COUNT, say(Entry.COUNT, {0: padded(athletics.medalists(), 3)}), 1)
	if athletics.reached_goals():
		put(Box.NEXT, say(Entry.NEXT + Gen4Athletics.stars(athletics.medalists(), Gen4Athletics.MEDALIST_STEPS)), 1)


static func _icon_at(place: int) -> Vector2i:
	return ICON_AT + Vector2i(place % COLUMNS, place / COLUMNS) * CELLS.size


func _place(at: int) -> void: ## The cursor on another square, whatever led there forgotten.
	var boxes: Array[Rect2i] = []
	var beside: Array[Array] = []
	for place: int in ON_PAGE:
		var column: int = place % COLUMNS
		boxes.append(Rect2i(CELLS.position + Vector2i(column, place / COLUMNS) * CELLS.size, CELLS.size))
		beside.append([maxi(place - COLUMNS, column), mini(place + COLUMNS, RETURN), place - mini(column, 1), place + int(column < COLUMNS - 1)])
	boxes.append(RETURN_AREA)
	beside.append([Gen4HeartGoldPokedexCursor.BACK + RETURN - 1, RETURN, RETURN, RETURN])
	_grid = Gen4HeartGoldPokedexCursor.new(boxes, beside)
	_grid.at = at
	_cursor.position = Vector2(RETURN_AT if at == RETURN else CURSOR_AT + Vector2i(at % COLUMNS, at / COLUMNS) * CELLS.size)


func _answer(pad: Gen4Pad) -> void:
	if _chosen:
		_chosen = false
		_tell()
	if _way != 0:
		_slide()
		return
	if _hear(pad) or pad.hit(PokeButton.B) or pad.touched_in(RETURN_AREA):
		turn_back()


func _hear(pad: Gen4Pad) -> bool: ## Whether A was pressed on the way back.
	var was: int = _grid.at
	_grid.step(pad)
	if pad.touched:
		for side: int in 2:
			if pad.touched_in(ARROW_AREAS[side]):
				_turn(side * 2 - 1, was if was == RETURN else 0)
				return false
		if _grid.boxes.any(func(box: Rect2i) -> bool: return box.has_point(pad.touch)):
			_moved(true)
	elif _grid.moved:
		_moved(false)
	elif was < RETURN and pad.repeated == [PokeButton.LEFT]:
		_turn(-1, was + COLUMNS - 1)
	elif was < RETURN and pad.repeated == [PokeButton.RIGHT]:
		_turn(1, was - COLUMNS + 1)
	return was == RETURN and pad.hit(PokeButton.A)


func _moved(by_pen: bool) -> void:
	_cursor.position = Vector2(RETURN_AT if _grid.at == RETURN else CURSOR_AT + Vector2i(_grid.at % COLUMNS, _grid.at / COLUMNS) * CELLS.size)
	_cursor.play((Mark.RETURN if _grid.at == RETURN else CURSOR) + int(by_pen))
	sound(SOUND)
	if _grid.at == RETURN:
		_tell()
	else:
		_chosen = true


func _turn(way: int, to: int) -> void:
	if clampi(_page + way, 0, _last) == _page:
		return
	_page += way
	_way = way
	_slid = 0
	_place(to)
	_cursor.visible = false
	sound(SOUND)


func _slide() -> void:
	if _slid == 0:
		_turn_arrows()
		_tell()
	elif _slid == SLIDE / 2:
		_show_icons()
	_slid += 1
	var gone: int = _slid * SLIDE_BY * _way if _slid <= SLIDE else 0
	for sliding: Gen4Layer in _moving:
		sliding.scroll.x = gone
	var across: int = gone if _slid <= SLIDE / 2 or gone == 0 else gone - SLIDE * SLIDE_BY * _way
	for place: int in ON_PAGE:
		_icons[place].position = Vector2(_icon_at(place) - Vector2i(across, 0))
	if _slid > SLIDE:
		_way = 0
		_cursor.visible = true


func _turn_arrows() -> void:
	_arrows[0].visible = _page > 0
	_arrows[1].visible = _page < _last
	put(Box.PAGE, say(Entry.PAGE, {0: padded(_page + 1, 2), 1: padded(_last + 1, 2)}))


func _show_icons() -> void:
	_moving[1].clear()
	for place: int in ON_PAGE:
		var index: int = _page * ON_PAGE + place
		_icons[place].visible = false
		if index >= (ON_PAGE if _listed.is_empty() else _listed.size()):
			continue
		var species: int = _species(index)
		change_icon(_icons[place], species, _form(species)) # Question marks fill the page while nobody has a medal.
		if athletics.medals(species) == Gen4Athletics.ALL_MEDALS:
			var corner: Vector2i = RIBBON_AT + Vector2i(place % COLUMNS, place / COLUMNS) * RIBBON_STEP
			for tile: int in 4:
				_moving[1].put_entry(corner.x + tile % 2, corner.y + tile / 2, tile + 1)


func _species(index: int) -> int:
	return _listed[index] if index < _listed.size() else 0


func _form(species: int) -> int:
	return Gen4PokedexRecords.first_form(data.id, athletics.state, species)


func _tell() -> void: ## Of the species under the cursor.
	var species: int = _species(_page * ON_PAGE + _grid.at) if _grid.at < RETURN else 0
	var medals: int = athletics.medals(species)
	_picture.visible = species != 0
	if species != 0:
		var last: int = Gen4PokedexRecords.gender(data, athletics.state, species, true)
		var gender: int = last if last != Gen4PokedexRecords.NONE else Gen4PokedexRecords.gender(data, athletics.state, species)
		picture(_picture, species, _form(species), gender, false, Gen4PokedexRecords.spinda(athletics.state) if species == Gen4PokedexRecords.SPINDA else 0)
	put(Box.NAME, say(Entry.NAME, {0: species_name(species)}) if species != 0 else "")
	for course: int in Gen4Athletics.COURSES:
		_medals[course].visible = medals >> course & 1 != 0
	_ribbon.visible = medals == Gen4Athletics.ALL_MEDALS
