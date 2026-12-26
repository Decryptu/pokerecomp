class_name Gen4HeartGoldPhoneList
extends RefCounted

## The Pokégear's list of contacts (`overlay_101_021F0F48.c`): six rows in sight and one more at either end for
## those that scroll in, the corners around one of them, and the arrows it is moved elsewhere by.

const NONE: int = -1
const CANCEL: int = -2
const SEEN: int = 6
const LAYER: int = 3
const COLOURS: int = 2
const ROW := Vector2i(27, 3) ## In tiles.
const TALL: int = 24
const LEFT: int = 8
const TOP: int = -16
const NAME := Vector2i(16, 2)
const TITLE := Vector2i(94, 2)
const NAME_FONT: int = 4
const CORNERS: int = 2 ## The first of four looks, as of the others below.
const MORE: int = 0
const PLACES: int = 6
const CORNER_ROW: int = 6
const ARROW_ROW: int = 7
const CORNERS_AT: Array[Vector2i] = [Vector2i(16, 8), Vector2i(16, 30), Vector2i(224, 8), Vector2i(224, 30)]
const MORE_AT: Array[Vector2i] = [Vector2i(124, 8), Vector2i(124, 156)]
const PLACES_AT := Vector2i(12, 16)
const PAGES: Array[Rect2i] = [Rect2i(224, 8, 24, 72), Rect2i(224, 80, 24, 72)]
const SCROLL: int = 8 ## Pixels a step.
const REST: int = 2 ## Steps after a move in which the pad is not heard.
const EDGE: Array[int] = [11, 14] ## By the two looks rows have in turn: around a row, then behind its name and its class.
const PAPERS: Array[Vector2i] = [Vector2i(9, 10), Vector2i(12, 13)]
const PLAIN_INKS := Vector4i(1, 2, 5, 6) ## Of the name, then of the class.
const LIT_INKS := Vector4i(3, 4, 7, 8)

var heard: Array[StringName] = []
var numbers: Array[int] = []
var first: int = 0
var at: int = 0 ## The row in sight the corners are around.
var chosen: int = NONE ## The one that is lit.
var _book: Gen4HeartGoldPhoneBook
var _fonts: Array[Gen4Font] = []
var _rows: Array[Gen4Window] = []
var _odd: int = 0 ## Which of the two looks the first row has.
var _way: int = 0 ## Down 1 or up -1 while it scrolls.
var _left: int = 0 ## Rows still to go by.
var _gone: int = 0 ## Pixels of the one going by.
var _rest: int = 0
var _moving: bool = false ## It is asked where the chosen one goes.
var _corners: Array[Gen4Sprite] = []
var _more: Array[Gen4Sprite] = []
var _places: Array[Gen4Sprite] = []


func _init(surface: Gen4Surface, book: Gen4HeartGoldPhoneBook, cells: Gen4Cells) -> void:
	_book = book
	_fonts = [Gen4Font.of(book.data, NAME_FONT), Gen4Font.of(book.data, 0)]
	for row: int in SEEN + 2:
		_rows.append(surface.window(LAYER, Rect2i(Vector2i.ZERO, ROW), COLOURS))
	for corner: int in CORNERS_AT.size():
		_corners.append(_sprite(surface, cells, CORNERS + corner, CORNERS_AT[corner], CORNER_ROW))
	for way: int in MORE_AT.size():
		_more.append(_sprite(surface, cells, MORE + way, MORE_AT[way], ARROW_ROW))
	for row: int in SEEN:
		_places.append(_sprite(surface, cells, PLACES, PLACES_AT + Vector2i(0, row * TALL), ARROW_ROW, 0))
		_places[row].speed = 0.0


func _sprite(surface: Gen4Surface, cells: Gen4Cells, look: int, spot: Vector2i, colours: int, priority: int = 1) -> Gen4Sprite:
	var out: Gen4Sprite = surface.sprite(cells, look, spot, priority, 1)
	out.row = colours
	out.speed = Gen4Sprite.SPEED
	out.visible = false
	return out


func show(who: Array[int], from: int = 0, row: int = 0) -> void: ## `PokegearPhone_SetContactListUIAndDraw`
	numbers = who
	first = from if from < numbers.size() else 0
	at = row if row < in_sight() else 0
	chosen = NONE
	for index: int in _rows.size():
		_draw(index)
	_settle()


func in_sight() -> int:
	return mini(numbers.size() - first, SEEN)


func _settle() -> void:
	for index: int in _rows.size():
		_rows[index].position = Vector2(LEFT, TOP + index * TALL - _gone * _way)
	_more[0].visible = first != 0
	_more[1].visible = first + SEEN < numbers.size()
	for corner: int in _corners.size():
		_corners[corner].position = CORNERS_AT[corner] + Vector2i(0, at * TALL)
	for row: int in _places.size():
		_places[row].visible = _moving and row < in_sight()
		_places[row].play(PLACES + int(row == at))


func _draw(row: int) -> void: ## `PhoneContactListUI_DrawNameSlotBG`, `PhoneContactListUI_PrintNameAndClass`
	var look: int = (row + _odd) % 2
	var window: Gen4Window = _rows[row]
	var papers: Vector2i = PAPERS[look]
	window.fill(EDGE[look])
	window.fill_rect(Rect2i(8, 0, 82, 20), papers.x)
	window.fill_rect(Rect2i(90, 0, 126, 20), papers.y)
	window.fill_rect(Rect2i(1, 1, 2, 2), papers.y)
	window.fill_rect(Rect2i(8, 0, 2, 7), EDGE[look])
	for hole: int in 3:
		window.fill_rect(Rect2i(9, 9 + 4 * hole, 2, 2), EDGE[look])
	var index: int = first + row - 1
	if index < 0 or index >= numbers.size() or row == 0 and _way >= 0 or row > SEEN and _way <= 0:
		return
	var inks: Vector4i = LIT_INKS if index == chosen else PLAIN_INKS
	window.colours(inks.x, inks.y, papers.x)
	window.write(_fonts[0], _book.name_of(numbers[index]), NAME.x, NAME.y)
	window.colours(inks.z, inks.w, papers.y)
	window.write(_fonts[1], _book.title_of(numbers[index]), TITLE.x, TITLE.y)


func scrolling() -> bool:
	return _way != 0


func wake(awake: bool, turns: bool = true) -> void: ## Shows the corners, which stand still while a menu is open.
	for corner: Gen4Sprite in _corners:
		corner.visible = awake
		corner.speed = Gen4Sprite.SPEED if turns else 0.0


func light(index: int) -> void: ## [constant NONE] lights nobody.
	var before: int = chosen
	chosen = index
	for one: int in [before, index]:
		if one >= first and one < first + SEEN:
			_draw(one - first + 1)


func ask_place(asks: bool) -> void: ## `PhoneContactListUI_SetMovingContactsState`
	_moving = asks
	wake(not asks)
	_settle()


func step() -> bool: ## Whether it scrolls, so nothing else is heard.
	if not scrolling():
		return false
	_gone += SCROLL
	if _gone >= TALL:
		_gone = 0
		var done: int = _way
		_way = 0
		first += done
		_odd = 1 - _odd
		if done > 0:
			_rows.push_back(_rows.pop_front())
		else:
			_rows.push_front(_rows.pop_back())
		_left -= 1
		if _left > 0:
			_start(done, _left)
	_settle()
	return true


func _start(way: int, many: int) -> bool:
	if way < 0 and first == 0 or way > 0 and first + SEEN >= numbers.size():
		return false
	_way = way
	_left = many
	_draw(SEEN + 1 if way > 0 else 0)
	return true


func hear_pad(pad: Gen4Pad) -> int: ## The contact chosen, or the place; [constant CANCEL] of a place; or [constant NONE].
	if _rest > 0:
		_rest -= 1
		return NONE
	var index: int = first + at
	if pad.hit(PokeButton.A):
		return index
	if pad.hit(PokeButton.B):
		return CANCEL
	for way: int in [-1, 1]:
		if pad.again(PokeButton.UP if way < 0 else PokeButton.DOWN):
			if index + way >= 0 and index + way < numbers.size():
				_go(way)
			return NONE
	for way: int in [-1, 1]:
		if pad.hit(PokeButton.LEFT if way < 0 else PokeButton.RIGHT) and _start(way, SEEN):
			heard.append(Gen4HeartGoldPokegearCard.CURSOR)
			return NONE
	return NONE


func _go(way: int) -> void:
	heard.append(Gen4HeartGoldPokegearCard.CURSOR)
	if at + way < 0 or at + way >= SEEN:
		_start(way, 1)
		return
	at += way
	_rest = REST
	_settle()


func hear_pen(pad: Gen4Pad) -> int: ## The contact touched, or the place; or [constant NONE].
	if not pad.touched:
		return NONE
	for row: int in in_sight():
		var spot := Rect2i(4, 8 + row * TALL, 32, 16) if _moving else Rect2i(8, 8 + row * TALL, 216, TALL)
		if spot.has_point(pad.touch):
			at = row
			heard.append(Gen4HeartGoldPokegearCard.DECIDE)
			_settle()
			return first + row
	for way: int in 2:
		if PAGES[way].has_point(pad.touch) and _start(way * 2 - 1, SEEN):
			heard.append(Gen4HeartGoldPokegearCard.CURSOR)
	return NONE


func close() -> void:
	for sprite: Gen4Sprite in _corners + _more + _places:
		sprite.queue_free()
