class_name Gen4HeartGoldLowerMenuChoice
extends RefCounted

## The lower screen while HeartGold's scripts ask something (`overlay_27`, from `ov27_0225C250`): a Poké
## Ball, and YES and NO or two to eight answers over it. [member answer] is what the chosen one stands for.

const ARCHIVE: StringName = &"a/2/3/7"
const COLOURS: int = 0
const TILES: int = 1
const BACK: int = 9
const YES_NO: int = 10 ## The map of its two buttons; a list's is the one numbered as it has rows.
const CURSOR := Vector4i(12, 13, 14, 11) ## Picture, cells, animations and colours.
const TEXTS: int = 191
const YES_NO_TEXTS: Array[int] = [46, 47]
const YES_NO_AREAS: Array[Rect2i] = [Rect2i(12, 8, 8, 2), Rect2i(12, 14, 8, 2)] ## In tiles.
const FEWEST: int = 2
const MOST: int = 8
const ONE_COLUMN: int = 4 ## The most rows of wide buttons.
const WIDE := Rect2i(3, -22, 249, 42) ## About a button's place, where the pen is felt.
const NARROW: Array[Rect2i] = [Rect2i(3, -22, 121, 42), Rect2i(131, -22, 122, 42)]
const MIDDLES: Dictionary = {2: 72, 3: 48, 4: 24, 5: 48, 6: 48, 7: 24, 8: 24} ## Of the first row, by how many answers there are.
const PITCH: int = 48
const CURSOR_LEFT: Array[int] = [64, 192]
const TEXT_SIZE: Array[Vector2i] = [Vector2i(28, 2), Vector2i(13, 4)] ## Of a wide button and of a narrow one.
const TEXT_LEFT: Array[int] = [2, 18]
const FONT: int = 4
const TEXT_ROW: int = 4
const LETTERS: int = 2 ## White, and dark around them.
const OUTLINE: int = 1
const PRESSED: int = 2 ## A chosen button's sequence comes after the waiting one's.
const HEARD: StringName = &"SEQ_SE_DP_SELECT"

var answer: Variant = null
var _page_ref: WeakRef
var _values: Array = []
var _can_cancel: bool = true
var _at: int = 0
var _cursor: Gen4Sprite
var _texts: Array[Gen4Window] = []
var _pressed: bool = false
var _pointed := Callable() ## Told the number of each answer the cursor comes to.


func _init(page: Gen4Page) -> void:
	_page_ref = weakref(page)
	var screen: Gen4Surface = page.bottom
	paint_ball(page)
	screen.sprite_colours.load(page.files, ARCHIVE, CURSOR.w)
	screen.layer(1).load_tiles(page.files, ARCHIVE, TILES)
	screen.set_priority(0, 1)
	screen.set_priority(1, 2)
	screen.set_priority(2, 3)
	_cursor = screen.sprite(Gen4Cells.open(page.files, ARCHIVE, CURSOR.x, CURSOR.y, CURSOR.z), 0, Vector2i.ZERO)
	_cursor.speed = Gen4Sprite.SPEED
	_cursor.visible = false


static func paint_ball(page: Gen4Page) -> void: ## The screen while nothing is asked.
	page.bottom.colours.load(page.files, ARCHIVE, COLOURS, 0, TEXT_ROW + 1)
	page.bottom.layer(2).load_tiles(page.files, ARCHIVE, TILES)
	page.bottom.layer(2).load_map(page.files, ARCHIVE, BACK)


static func fits(count: int) -> bool:
	return count >= FEWEST and count <= MOST


func asking() -> bool:
	return not _values.is_empty()


func yes_no() -> void: ## 1 for YES and 0 for NO.
	var bank: PackedStringArray = (_page_ref.get_ref() as Gen4Page).data.gen4_text(TEXTS)
	_open(YES_NO, [[bank[YES_NO_TEXTS[0]], 1], [bank[YES_NO_TEXTS[1]], 0]], YES_NO_AREAS, true)


func choose(rows: Array, can_cancel: bool, pointed: Callable = Callable()) -> void: ## `[text, value]` rows; B takes the last.
	_pointed = pointed
	var areas: Array[Rect2i] = []
	for at: int in rows.size():
		areas.append(text_area(rows.size(), at))
	_open(rows.size(), rows, areas, can_cancel)


func _open(map: int, rows: Array, areas: Array[Rect2i], can_cancel: bool) -> void:
	var page: Gen4Page = _page_ref.get_ref()
	page.bottom.layer(1).load_map(page.files, ARCHIVE, map)
	page.bottom.layer(1).visible = true
	for at: int in rows.size():
		var window: Gen4Window = page.bottom.window(0, areas[at], TEXT_ROW)
		window.colours(LETTERS, OUTLINE, 0)
		window.write(Gen4Font.of(page.data, FONT), String(rows[at][0]))
		_texts.append(window)
	_values = rows.map(func(row: Array) -> Variant: return row[1])
	_can_cancel = can_cancel
	_pressed = false
	answer = null
	_cursor.visible = true
	_point(0)


## Where the pen is felt for answer [param at] of [param count].
static func area(count: int, at: int) -> Rect2i:
	var spot: Vector2i = _spot(count, at)
	var base: Rect2i = WIDE if count <= ONE_COLUMN else NARROW[spot.x]
	return Rect2i(base.position + Vector2i(0, _middle(count, at)), base.size)


static func text_area(count: int, at: int) -> Rect2i: ## In tiles.
	var extent: Vector2i = TEXT_SIZE[int(count > ONE_COLUMN)]
	return Rect2i(Vector2i(TEXT_LEFT[_spot(count, at).x], _middle(count, at) / Nds2d.TILE - extent.y / 2), extent)


static func _middle(count: int, at: int) -> int: ## Of its row, in pixels.
	return int(MIDDLES[count]) + _spot(count, at).y * PITCH


static func _spot(count: int, at: int) -> Vector2i: ## Column and row: an odd last one of two columns stands on the right.
	if count <= ONE_COLUMN:
		return Vector2i(0, at)
	return Vector2i(1 if count % 2 == 1 and at == count - 1 else at % 2, at / 2)


static func moved(count: int, at: int, way: Vector2i) -> int: ## `ov27_0225CA68`: nothing goes round.
	var from: Vector2i = _spot(count, at)
	for to: int in count:
		if to != at and _spot(count, to) == from + way:
			return to
	if way == Vector2i.DOWN and count > ONE_COLUMN and count % 2 == 1 and at == count - 3:
		return count - 1
	return at


func step(pad: Gen4Pad) -> void:
	if not asking():
		return
	if _pressed:
		if _cursor.finished():
			_done()
		return
	for at: int in _values.size():
		if pad.touched_in(area(_values.size(), at)):
			_point(at)
			_press()
			return
	var way := Vector2i(int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)), int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP)))
	var to: int = moved(_values.size(), _at, Vector2i(0, way.y) if way.y != 0 else way)
	if to != _at:
		_point(to)
		(_page_ref.get_ref() as Gen4Page).sound(HEARD)
	elif pad.hit(PokeButton.A):
		_press()
	elif pad.hit(PokeButton.B) and _can_cancel:
		_point(_values.size() - 1)
		_press()


func _point(at: int) -> void:
	_at = at
	var spot: Vector2i = _spot(_values.size(), at)
	var wide: bool = _values.size() <= ONE_COLUMN
	_cursor.position = Vector2i(Gen4Surface.SIZE.x / 2 if wide else CURSOR_LEFT[spot.x], _middle(_values.size(), at))
	_cursor.play(int(wide), true)
	if _pointed.is_valid():
		_pointed.call(at)


func _press() -> void:
	_pressed = true
	_cursor.play(_cursor.sequence + PRESSED, true)
	(_page_ref.get_ref() as Gen4Page).sound(HEARD)


func _done() -> void:
	_pointed = Callable()
	answer = _values[_at]
	_values = []
	_cursor.visible = false
	(_page_ref.get_ref() as Gen4Page).bottom.layer(1).visible = false
	Gen4HeartGoldLowerMenuPanel.drop(_texts)
	_texts.clear()
