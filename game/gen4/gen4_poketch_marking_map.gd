class_name Gen4PoketchMarkingMap
extends Gen4PoketchMap
## `marking_map`: six marks to lay on the region's map with the pen, and the Pokémon that roam it.

const SMALL: int = 1 ## The sequence of the first mark, then of the first while it is held.
const BIG: int = 8
const ROAMER: int = 18
const ROAMER_ORDER: int = 8
const REACH: int = 8
const LOOK_AFTER: int = 5 ## Steps of the player until it is known where the roamers are.
const PLACE: int = 4 ## Bytes of `positions`: a map, x and y.

var _marks: Array[Gen4Sprite] = []
var _order: Array[int] = [] ## The mark held last first.
var _held: int = -1
var _walked: int = 0
var _roamers: Array[Gen4Sprite] = []


func open() -> void:
	put_map(115, 1, 9)
	for index: int in Gen4PoketchRecord.MARKERS.size():
		_order.append(index)
		_marks.append(add(_look, SMALL + index, record.marker(index) + SCREEN.position, 2 + index))
	for slot: int in watch.field().roamers.record.list.size():
		_roamers.append(add(_look, ROAMER, Vector2i.ZERO, ROAMER_ORDER))
		_roamers[slot].visible = false


func close() -> void:
	for index: int in _marks.size():
		record.set_marker(index, Vector2i(_marks[index].position) - SCREEN.position)


func step() -> void:
	follow()
	if watch.moved:
		_walked += 1
		if _walked >= LOOK_AFTER:
			_find_roamers()
	var pen: Vector2i = held()
	if _held < 0:
		_take(tapped())
	elif pen != Gen4Pad.NO_TOUCH:
		_marks[_held].position = Vector2(pen)
	else:
		_marks[_held].play(SMALL + _held)
		_marks[_held].z_index = Gen4Surface.depth(SPRITES, 2) # Behind those that were let go before, though it is found first: `Task_UpdateMap` draws no other again.
		surface.move_child(_marks[_held], 0)
		_held = -1


func _take(pen: Vector2i) -> void:
	if pen == Gen4Pad.NO_TOUCH:
		return
	for index: int in _order:
		var away: Vector2i = (Vector2i(_marks[index].position) - pen).abs()
		if away.x <= REACH and away.y <= REACH:
			_held = index
			break
	if _held < 0:
		return
	_order.erase(_held)
	_order.push_front(_held)
	_marks[_held].position = Vector2(pen)
	_marks[_held].play(BIG + _held)
	_marks[_held].z_index = Gen4Surface.depth(SPRITES, 0)


func _find_roamers() -> void:
	var places: PackedByteArray = Gen4Tables.of(files, &"poketch_map_places")
	for slot: int in _roamers.size():
		var map: int = watch.field().roamers.map_of(slot)
		_roamers[slot].visible = false
		for at: int in range(0, places.size(), PLACE):
			if places.decode_u16(at) == map:
				_roamers[slot].visible = true
				_roamers[slot].position = Vector2(places[at + 2], places[at + 3])
