class_name Gen4HeartGoldPokedexCursor
extends RefCounted

## `GridInputHandler`: what can be chosen on a page of Johto's search, by pen or by a cursor each item of
## which knows its four neighbours.

enum { UP, DOWN, LEFT, RIGHT }
const KEYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const NOTHING: int = -1
const CANCELLED: int = -2
const BACK: int = 128 ## Added to a neighbour: rather go where one came from.
const OK_BOX := Rect2i(4, 164, 72, 24)
const CANCEL_BOX := Rect2i(180, 164, 72, 24)

var at: int = 0
var by_pen: bool = false
var moved: bool = false
var holds: bool = true ## A direction held down goes on (`GridInputHandler_HandleInput_AllowHold`).
var boxes: Array[Rect2i] = []
var off: Array[int] = [] ## What cannot be chosen.
var _rows: Array[Array] = [] ## The four neighbours of each.
var _from: Dictionary[int, int] = {} ## By item, where it was entered from.
var _slots: Array[int] = [] ## Of a [method grid], which place each item has.
var _columns: int = 0


func _init(items: Array[Rect2i] = [], neighbours: Array[Array] = []) -> void:
	boxes = items
	_rows = neighbours


## Items in rows of [param columns], [param slots] of them filled, over OK and CANCEL.
static func grid(items: Array[Rect2i], slots: Array[int], columns: int) -> Gen4HeartGoldPokedexCursor:
	var out := Gen4HeartGoldPokedexCursor.new(items + ([OK_BOX, CANCEL_BOX] as Array[Rect2i]))
	out._slots = slots
	out._columns = columns
	return out


func step(pad: Gen4Pad) -> int: ## The item chosen, [constant NOTHING] or [constant CANCELLED].
	moved = false
	by_pen = pad.touched
	if pad.touched:
		for index: int in boxes.size():
			if index not in off and boxes[index].has_point(pad.touch):
				at = index
				_from.clear()
				return index
		return NOTHING
	for way: int in KEYS.size():
		if pad.again(KEYS[way]) if holds else pad.hit(KEYS[way]):
			_go(way)
			return NOTHING
	if pad.hit(PokeButton.A):
		return at
	return CANCELLED if pad.hit(PokeButton.B) else NOTHING


func _go(way: int) -> void:
	var to: int = at
	for count: int in boxes.size():
		to = _next(to, way)
		if to not in off:
			break
	if to == at or to in off:
		return
	if _columns > 0 or int(_rows[to][way ^ 1]) >= BACK: # The way back is the opposite one.
		_from[to] = at
	at = to
	moved = true


func _next(from: int, way: int) -> int:
	if _columns > 0:
		return _beside(from, way)
	var to: int = _rows[from][way]
	return to if to < BACK else _from.get(from, to - BACK)


func _beside(from: int, way: int) -> int: ## In a [method grid]: OK and CANCEL keep the column one came by.
	var count: int = _slots.size()
	if from >= count:
		if way in [LEFT, RIGHT]:
			return count + (1 - (from - count))
		var came: int = _from.get(from, count)
		var column: int = _slots[came] % _columns if came < count else (0 if from == count else _columns - 1)
		var items: Array = range(count).filter(func(each: int) -> bool: return _slots[each] % _columns == column)
		return items[0] if way == DOWN else items[-1]
	var slot: int = _slots[from]
	if way in [LEFT, RIGHT]:
		var line: Array = range(count).filter(func(each: int) -> bool: return _slots[each] / _columns == slot / _columns)
		return line[posmod(line.find(from) + (1 if way == RIGHT else -1), line.size())]
	var to: int = _slots.find(slot + (_columns if way == DOWN else -_columns))
	return to if to >= 0 else count + int(slot % _columns * 2 >= _columns)
