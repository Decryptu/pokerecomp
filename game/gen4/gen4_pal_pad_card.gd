class_name Gen4PalPadCard
extends RefCounted

## What Platinum's Pal Pad knows of a friend who was met (`ov64_02230904`): their picture and what was played, then,
## for who has been to the Battle Park, how far the two of them came at each place of the Battle Frontier.

enum Align { LEFT, MIDDLE, RIGHT }
enum Kind { GENERAL, PLAZA, TOWER, FACTORY, CASTLE, HALL, ARCADE }
const TITLE: int = 13
const BATTLE_PARK: int = 53 ## `FIRST_ARRIVAL_BATTLE_PARK`
const PAGES_BEFORE: int = 2
const FIRST_MAP: int = 4
const MARKS := Rect2i(22, 0, 9, 3)
const MARKS_FROM := Vector2i(16, 4)
const FEW_MARKS_FROM := Vector2i(16, 7)
const MARKS_GONE := Vector2i(16, 0)
const MARK_NOW := Vector2i(5, 0)
const MARK_BEFORE := Vector2i(5, 1)
const SCROLL_STEPS: int = 4
const SCROLL: int = 256
const HELD_WAIT: int = 4
const MOST_DIGITS: int = 4
const PICTURE_AT := Vector2i(52, 84) ## Its middle.
const PICTURE_ROW: int = 10
const NAME_AT := Vector3i(52, 128, 0)
const DATE_Y: int = 174
const PLAZA_GAMES: int = 651
const GOING: int = 30 ## `CURRENT STREAK`; the text after it is for one that is over.
const TOLD: Array = [ ## Text, place, side, then a field of the friend's, or a number at the Battle Frontier; for [constant GOING] the facility.
	[[14, 112, 36, Align.LEFT], [15, 112, 60, Align.LEFT], [16, 176, 84, Align.LEFT], [18, 240, 84, Align.RIGHT, "wins"], [17, 176, 100, Align.LEFT],
			[18, 240, 100, Align.RIGHT, "losses"], [19, 112, 124, Align.LEFT], [20, 240, 124, Align.RIGHT, "trades"]],
	[[43, 16, 40, Align.LEFT], [45, 176, 64, Align.RIGHT, "plaza_0"], [45, 176, 88, Align.RIGHT, "plaza_1"], [45, 176, 112, Align.RIGHT, "plaza_2"]],
	[[25, 16, 40, Align.LEFT], [30, 16, 64, Align.LEFT, 0], [38, 176, 64, Align.RIGHT, 1], [32, 16, 88, Align.LEFT], [38, 176, 88, Align.RIGHT, 0]],
	[[26, 16, 40, Align.LEFT], [33, 16, 64, Align.LEFT], [35, 240, 64, Align.RIGHT], [30, 16, 88, Align.LEFT, 1], [38, 128, 88, Align.MIDDLE, 3], [39, 240, 88, Align.RIGHT, 5],
			[32, 16, 104, Align.LEFT], [38, 128, 104, Align.MIDDLE, 2], [39, 240, 104, Align.RIGHT, 4], [34, 16, 128, Align.LEFT], [35, 240, 128, Align.RIGHT],
			[30, 16, 152, Align.LEFT, 2], [38, 128, 152, Align.MIDDLE, 7], [39, 240, 152, Align.RIGHT, 9], [32, 16, 168, Align.LEFT], [38, 128, 168, Align.MIDDLE, 6], [39, 240, 168, Align.RIGHT, 8]],
	[[27, 16, 40, Align.LEFT], [36, 240, 60, Align.RIGHT], [30, 16, 88, Align.LEFT, 4], [41, 128, 88, Align.MIDDLE, 23], [40, 240, 88, Align.RIGHT, 24],
			[32, 16, 112, Align.LEFT], [41, 128, 112, Align.MIDDLE, 22], [40, 240, 112, Align.RIGHT, 26]],
	[[28, 16, 40, Align.LEFT], [30, 16, 88, Align.LEFT, 3], [38, 176, 88, Align.RIGHT, 11], [32, 16, 112, Align.LEFT], [38, 176, 112, Align.RIGHT, 10]],
	[[29, 16, 40, Align.LEFT], [30, 16, 64, Align.LEFT, 5], [42, 176, 64, Align.RIGHT, 31], [32, 16, 88, Align.LEFT], [42, 176, 88, Align.RIGHT, 30]],
]
const SPECIES_STAT: int = 12
const SPECIES_AT := Vector2i(16, 64)

var page: Gen4PalPadPage
var places: Array[int]
var friend: int = 0
var number: int = 0
var _pieces: Dictionary
var _pages: int
var _board: Gen4Window ## What is being written on.
var _picture: Gen4Window


func _init(shown_on: Gen4PalPadPage, all: Array[int]) -> void:
	page = shown_on
	places = all
	_pieces = page.pieces(Gen4PalPadRoster.PIECES)
	_pages = TOLD.size() if page.state.flag(Gen4FieldFlags.FLY_POINTS + BATTLE_PARK) else PAGES_BEFORE


func run(first: int) -> int: ## Until it is left; answers whom it showed last.
	friend = first
	_open()
	var held: bool = false
	while true:
		await page.clock.stepped
		var pad: Gen4Pad = page.pad
		if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
			page.sound(page.shape["decide"])
			await page.clock.stepped
			_close()
			return friend
		if pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
			await _turn(-1 if pad.again(PokeButton.LEFT) else 1)
			continue
		var way: int = int(pad.down(PokeButton.DOWN)) - int(pad.down(PokeButton.UP))
		held = held and way != 0
		if way != 0:
			await page.clock.steps(HELD_WAIT if held else 1)
			held = await _go(way)
	return friend


func _go(way: int) -> bool: ## To the next one who was met.
	var index: int = places.find(friend)
	for step: int in places.size() - 1:
		index = posmod(index + way, places.size())
		if page.friends.has_met(places[index]):
			friend = places[index]
			page.sound(page.shape["move"])
			_close()
			await page.clock.steps(page.shape["rest"])
			_open()
			return true
	return false


func _open() -> void:
	page.title(TITLE, {0: page.friends.given(friend)})
	_picture = page.sheet.window(page.shape["text"], Rect2i(1, 5, 11, 13), PICTURE_ROW)
	_draw(page.board, 0)
	_mark_page()
	page.show_arrows(true)


func _close() -> void:
	page.show_arrows(false)
	page.wipe_page()
	_picture.get_parent().remove_child(_picture)
	_picture.queue_free()
	_put(MARKS_GONE, MARKS)


func _put(from: Vector2i, to: Rect2i) -> void:
	page.sheet.layer(page.shape["back"]).copy_map(_pieces["entries"], _pieces["width"], Rect2i(from, to.size), to.position)


func _mark_page() -> void:
	_put(FEW_MARKS_FROM if _pages == PAGES_BEFORE else MARKS_FROM, MARKS)
	_mark(number, MARK_NOW)


func _mark(which: int, from: Vector2i) -> void:
	_put(from, Rect2i(MARKS.position + Vector2i(which + 1, 1), Vector2i.ONE))


func _turn(way: int) -> void:
	var before: int = number
	var layers: Array[Gen4Layer] = [page.sheet.layer(page.shape["plates"]), page.sheet.layer(page.shape["text"])]
	number = posmod(number + way, _pages)
	await page.clock.stepped
	var beside: Gen4Window = page.add_board(32 * way)
	_draw(beside, 32 * way)
	page.hold_arrows(true)
	page.sound(&"SEQ_SE_DP_SELECT5")
	for step: int in SCROLL_STEPS + 1:
		var moved: int = step * SCROLL / SCROLL_STEPS * way
		for layer: Gen4Layer in layers:
			layer.scroll.x = moved
		page.board.position.x = -moved
		beside.position.x = SCROLL * way - moved
		_picture.position.x = _picture_column(before, way) - moved
		if step == 1:
			_mark(before, MARK_BEFORE)
		elif step == 3:
			_mark_page()
		await page.clock.stepped
	for layer: Gen4Layer in layers:
		layer.scroll.x = 0
	beside.get_parent().remove_child(beside)
	beside.queue_free()
	page.board.position.x = 0
	page.board.fill(0)
	_picture.position.x = Nds2d.TILE
	_draw(page.board, 0)
	_mark_page()
	page.hold_arrows(false)


func _picture_column(before: int, way: int) -> int: ## On the page that goes, or on the one that comes.
	return Nds2d.TILE + (0 if before == Kind.GENERAL else SCROLL * way)


func _draw(board: Gen4Window, column: int) -> void:
	page.show_map(FIRST_MAP + number, absi(column))
	_board = board
	if column == 0 or number == Kind.GENERAL:
		_picture.fill(0)
	for row: Array in TOLD[number]:
		var entry: int = row[0]
		var what: Variant = row[4] if row.size() > 4 else null
		if entry == GOING:
			entry += int(page.friends.is_active(friend, what))
		_tell(page.text(entry, {0: "" if what == null else _figures(what)}), Vector2i(row[1], row[2]), row[3])
	match number:
		Kind.GENERAL: _draw_general()
		Kind.PLAZA:
			var games: PackedStringArray = page.data.gen4_text(PLAZA_GAMES)
			for game: int in 3:
				_tell(page.text(44, {0: games[game]}), Vector2i(16, 64 + game * 24))
		Kind.HALL: _tell(page.data.gen4_names(&"species_names")[page.friends.stat(friend, SPECIES_STAT)], SPECIES_AT)


func _figures(what: Variant) -> String:
	var value: int = page.friends.value(friend, what) if what is String else page.friends.stat(friend, what)
	return Gen4SummaryText.padded(value, MOST_DIGITS)


func _tell(words: String, at: Vector2i, side: Align = Align.LEFT, inks: Vector2i = Gen4PalPadPage.INK) -> void:
	var font: Gen4Font = Gen4Font.of(page.data)
	var wide: int = font.text_width(words)
	_board.colours(inks.x, inks.y, 0)
	_board.write(font, words, at.x - [0, (wide + 1) / 2, wide][side], at.y)


func _draw_general() -> void:
	var white: Vector2i = page.shape["title_ink"]
	_tell(page.text(61, {0: page.friends.own_name(friend)}), Vector2i(240, 36), Align.RIGHT)
	if Gen4Bag.count(page.data, page.state, Gen4BagRules.POFFIN_CASE) > 0:
		_tell(page.text(21), Vector2i(112, 140))
		_tell(page.text(22, {0: _figures("poffins")}), Vector2i(240, 140), Align.RIGHT)
	_tell(page.text(23), Vector2i(16, DATE_Y), Align.LEFT, white)
	if page.friends.value(friend, "day") != 0:
		_tell(page.text(24, page.dated(friend)), Vector2i(240, DATE_Y), Align.RIGHT, white)
	var picture: Array = page.portrait(friend)
	page.sheet.colours.put(picture[1], PICTURE_ROW * Gen4Palette.ROW, Gen4Palette.ROW)
	_picture.put_image((picture[0] as Gen4Cells).image(0), PICTURE_AT + (picture[0] as Gen4Cells).offset(0) - Vector2i(Nds2d.TILE, 5 * Nds2d.TILE))
	_tell(page.text(6, {0: page.friends.given(friend)}), Vector2i(NAME_AT.x, NAME_AT.y), Align.MIDDLE, page.inks_of(friend))
