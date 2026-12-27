class_name Gen5NamingKeys
extends RefCounted

## The four keyboards of Generation 5's naming screen (`namein.c`): what is on each place, where that
## is on the screen, and where the cursor goes from there. Three have thirteen columns, one is a QWERTY.

enum Board { UPPER, LOWER, SYMBOLS, QWERTY }
enum Cap { NONE, CHARACTER, UPPER, LOWER, SYMBOLS, QWERTY, DELETE, OK, SHIFT, SPACE } ## What a key is; the four boards in their order.
const ARCHIVE: StringName = &"namein_data"
const OTHER_CASES: int = 8 ## The member with what R turns a character into,
const CASES: int = 3 ## of so many each,
const NO_CASE: int = 0x3000 ## or fewer.
const SIZES: Array[Vector2i] = [Vector2i(13, 6), Vector2i(13, 6), Vector2i(13, 6), Vector2i(11, 4)]
const BAR: int = 5 ## The row of buttons, but for the QWERTY.
const LAST_BUTTON: int = 5
const BUTTONS: Dictionary[Cap, Rect2i] = {Cap.DELETE: Rect2i(15, 20, 7, 3), Cap.OK: Rect2i(22, 20, 7, 3)}
const LETTERS: Array[Rect2i] = [Rect2i(5, 8, 10, 3), Rect2i(6, 12, 9, 3), Rect2i(7, 16, 8, 3)] ## A row's corner, its letters and how high they are.
const WIDE_BUTTONS: Dictionary[Cap, Rect2i] = {Cap.DELETE: Rect2i(25, 8, 4, 3), Cap.OK: Rect2i(24, 12, 5, 3), Cap.SPACE: Rect2i(15, 20, 12, 3)}
const SHIFTS: Array[Rect2i] = [Rect2i(3, 16, 4, 3), Rect2i(23, 16, 4, 3)]
const LAST: Array[int] = [10, 9, 9, 4] ## Of each row of the QWERTY.
const FROM_ABOVE: Array = [ ## Where the cursor lands from each place of these rows; [constant KEPT] and more, on what is in [member _kept].
	[0, 1, 2, 3, 4, 5, 6, 7, 8, 8, 9], [KEPT + 7, 2, 3, 4, 5, 6, 7, 8, 8, 9], [KEPT + 10, 1, 2, 3, 4, 4, 4, 4, 4, 4], [0, 0, 1, 2, KEPT + 12],
]
const FROM_BELOW: Array = [
	[KEPT + 6, 2, 3, 4, 4, 4, 4, 4, 4, 4, 4], [0, 1, 2, 3, 4, 5, 6, 7, KEPT + 8, 10], [0, 0, 1, 2, 3, 4, 5, 6, KEPT + 9, 9], [0, 1, 2, 3, KEPT + 11],
]
const KEPT: int = 100
const FIRST_KEPT: Array[int] = [0, 2, 3, 5, 6, 10, 0, 1, 9, 8, 0, 4, 4] ## `sDefaultKeyMemory`
const HALF_LINE: int = 7
const PICTURE := Rect2i(3, 5, 26, 15) ## What [method draw] covers, in tiles.

var board: Board = Board.UPPER
var shifted: bool = false
var at := Vector2i.ZERO
var _kept: Array[int] = FIRST_KEPT.duplicate() ## The columns gone back to.
var _files: Gen4Files
var _pages: Dictionary[int, PackedByteArray] = {}


func _init(files: Gen4Files) -> void:
	_files = files


func key(place: Vector2i) -> Cap:
	if board != Board.QWERTY:
		return Cap.CHARACTER if place.y < BAR else ((Cap.UPPER + place.x) as Cap) if place.x <= LAST_BUTTON else Cap.NONE
	match place.y:
		0:
			return Cap.DELETE if place.x == LAST[0] else Cap.CHARACTER
		1:
			return Cap.OK if place.x == LAST[1] else Cap.CHARACTER
		2:
			return Cap.SHIFT if place.x in [0, LAST[2]] else Cap.CHARACTER
	return Cap.SPACE if place.x == LAST[3] else (Cap.UPPER + place.x) as Cap


func character(place: Vector2i) -> String:
	var number: int = board + int(shifted and board == Board.QWERTY)
	if not _pages.has(number):
		_pages[number] = _files.unpacked(ARCHIVE, number)
	var page: PackedByteArray = _pages[number]
	var column: int = place.x - int(board == Board.QWERTY and place.y == 2)
	return " " if key(place) == Cap.SPACE else String.chr(page.decode_u16(4 + (place.y * page.decode_u16(0) + column) * 2))


func find(wanted: Cap) -> Vector2i:
	for y: int in SIZES[board].y:
		for x: int in SIZES[board].x:
			if _has(Vector2i(x, y)) and key(Vector2i(x, y)) == wanted:
				return Vector2i(x, y)
	return Vector2i.ZERO


func _has(place: Vector2i) -> bool:
	return place.x <= (LAST[place.y] if board == Board.QWERTY else LAST_BUTTON if place.y == BAR else SIZES[board].x - 1)


func area(place: Vector2i) -> Rect2i: ## In tiles.
	var kind: Cap = key(place)
	var wide: bool = board == Board.QWERTY
	match kind:
		Cap.CHARACTER:
			if not wide:
				return Rect2i(place.x * 2 + 3, place.y * 3 + 5, 2, 3)
			var row: Rect2i = LETTERS[place.y]
			return Rect2i(row.position.x + (place.x - int(place.y == 2)) * 2, row.position.y, 2, row.size.y)
		Cap.SHIFT:
			return SHIFTS[int(place.x > 0)]
		Cap.DELETE, Cap.OK, Cap.SPACE:
			return WIDE_BUTTONS[kind] if wide else BUTTONS[kind]
	return tab(place.x)


static func tab(number: int) -> Rect2i:
	return Rect2i(number * 3 + 3, 20, 3, 3)


func under(pen: Vector2i) -> Vector2i: ## -1, -1 for none. The far edges count, for the first of two.
	for y: int in SIZES[board].y:
		for x: int in SIZES[board].x:
			if _has(Vector2i(x, y)):
				var box: Rect2i = area(Vector2i(x, y))
				if Rect2i(box.position * Nds2d.TILE, box.size * Nds2d.TILE + Vector2i.ONE).has_point(pen):
					return Vector2i(x, y)
	return Vector2i(-1, -1)


func turn_to(next: Board) -> void:
	var kind: Cap = key(at)
	var other: bool = Board.QWERTY in [next, board]
	if next != board:
		_kept = FIRST_KEPT.duplicate()
	board = next
	if other:
		at = find(kind)


func move(way: Vector2i) -> void:
	if board == Board.QWERTY:
		_move_wide(way)
		return
	var before: int = at.y
	at = Vector2i(posmod(at.x + way.x, LAST_BUTTON + 1 if before == BAR else SIZES[board].x), posmod(at.y + way.y, SIZES[board].y))
	if before != BAR and at.y == BAR:
		var button: int = 5 if at.x >= 10 else 4 if at.x >= 6 else at.x * 2 / 3
		_kept[button] = at.x
		at.x = button
	elif before == BAR and at.y != BAR:
		at.x = _kept[at.x]


func _move_wide(way: Vector2i) -> void:
	at.x = posmod(at.x + way.x, LAST[at.y] + 1)
	if way.y == 0:
		return
	_keep(way.y < 0)
	var to: int = (FROM_BELOW if way.y < 0 else FROM_ABOVE)[at.y][at.x]
	at = Vector2i(to if to < KEPT else _kept[to - KEPT], posmod(at.y + way.y, SIZES[board].y))


func _keep(up: bool) -> void: ## What leaving a place of the QWERTY makes the way back lead to.
	var x: int = at.x
	match at.y:
		0:
			if x >= 4:
				_kept[12] = x
				_kept[11] = mini(x, 8 if up and x < 10 else 9)
			if x in [8, 9]:
				_kept[8] = x
		1:
			if x in [7, 8]:
				_kept[9] = x
		2:
			if x < 2:
				_kept[7] = x
			elif x >= 4:
				_kept[11] = x
				_kept[12] = 10 if x == 9 and not up else x
		3:
			if x < 2:
				_kept[10] = x
				_kept[6] = x


func draw(font: Gen4Font) -> Gen4Window: ## The characters alone, over [constant PICTURE]; the caller's to free.
	var window := Gen4Window.new(PICTURE.size)
	window.fill(0)
	window.colours(1, 2, 0)
	for y: int in SIZES[board].y:
		for x: int in SIZES[board].x:
			var place := Vector2i(x, y)
			if _has(place) and key(place) == Cap.CHARACTER:
				var box: Rect2i = area(place)
				var middle: Vector2i = box.position * Nds2d.TILE + box.size * Nds2d.TILE / 2 - PICTURE.position * Nds2d.TILE
				window.put_glyph(font, character(place), middle - Vector2i(font.width(character(place)) / 2 + 1, HALF_LINE))
	return window


func next_case(letter: String) -> String: ## Of an "a", "A"; empty for what has no other.
	var table: PackedByteArray = _files.unpacked(ARCHIVE, OTHER_CASES)
	var code: int = letter.unicode_at(0)
	for row: int in table.decode_u16(0):
		var cases: Array[int] = []
		for index: int in CASES:
			cases.append(table.decode_u16(2 + (row * CASES + index) * 2))
		cases = cases.filter(func(one: int) -> bool: return one != NO_CASE)
		if code in cases:
			return String.chr(cases[(cases.find(code) + 1) % cases.size()])
	return ""
