class_name Gen3StorageGroup
extends RefCounted # `MultiMove_*`: a rectangle of Pokémon picked with A held under the yellow hand, carried and put down together.

const STRIDE: int = 24
const SPEED: int = 4
const LIFT: int = 8

var selecting: bool = false
var taken: Array[Dictionary] = [] # The carried cells, row by row; empty when none is.
var _from := Vector2i.ZERO
var _to := Vector2i.ZERO
var _area := Rect2i()
var _offset := Vector2i.ZERO # The carried icons' way still to go, and how far they hang below their cells.
var _hang: int = 0


func holding() -> bool:
	return not taken.is_empty()


func selects(slot: int) -> bool:
	return selecting and _picked().has_point(_cell(slot))


func place(index: int) -> Vector2i:
	var cell: Vector2i = _area.position + Vector2i(index % _area.size.x, index / _area.size.x)
	return cell * STRIDE + Vector2i(100, 44) + _offset - Vector2i(0, _hang)


static func _cell(slot: int) -> Vector2i:
	return Vector2i(slot % Gen3Storage.COLUMNS, slot / Gen3Storage.COLUMNS)


func _picked() -> Rect2i:
	return Rect2i(_from.min(_to), (_from - _to).abs() + Vector2i.ONE)


func start(page: Gen3StorageScreen) -> void:
	selecting = true
	_from = _cell(page.cursor.slot)
	_to = _from
	page.cursor.set_hand(Gen3StorageCursor.Hand.OPEN)
	page.cursor.holding = true


func select_input(page: Gen3StorageScreen, held: Array[int], repeated: Array[int]) -> void: # `InBoxInput_SelectingMultiple`.
	if PokeButton.A in held:
		var step: Vector2i = _direction(repeated)
		if step == Vector2i.ZERO:
			return
		if not _inside(Rect2i(_to + step, Vector2i.ONE)):
			page.play("failure")
			return
		page.play("select")
		_glide(page, _to + step)
		page.run([page.glide, page.call_once(func() -> void: _to = _cell(page.cursor.slot))])
		return
	selecting = false
	page.cursor.holding = false
	if _from == _to:
		page.cursor.set_hand(Gen3StorageCursor.Hand.BOUNCE)
		page.act(&"move")
	else:
		page.play("select")
		_grab(page)


func hold_input(page: Gen3StorageScreen, repeated: Array[int], pressed: Array[int]) -> void: # `InBoxInput_MovingMultiple`: sideways past the edge turns to the next box.
	var step: Vector2i = _direction(repeated)
	if step != Vector2i.ZERO:
		if _inside(Rect2i(_area.position + step, _area.size)):
			page.play("select")
			_area.position += step
			_offset = -step * STRIDE
			_glide(page, _cell(page.cursor.slot) + step)
			page.run([_follow.bind(page)])
		elif step.x != 0:
			page.play("select")
			page.scroll(posmod(page.storage.current + step.x, Gen3Storage.BOXES))
		else:
			page.play("failure")
	elif PokeButton.A in pressed and _fits(page.storage):
		page.play("select")
		_put_down(page)
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		page.play("failure")


static func _direction(repeated: Array[int]) -> Vector2i:
	for button: int in Gen3StorageItems.DIRECTIONS:
		if button in repeated:
			return Gen3StorageItems.DIRECTIONS[button]
	return Vector2i.ZERO


static func _inside(area: Rect2i) -> bool:
	return Rect2i(0, 0, Gen3Storage.COLUMNS, Gen3Storage.SLOTS / Gen3Storage.COLUMNS).encloses(area)


static func _glide(page: Gen3StorageScreen, cell: Vector2i) -> void:
	page.cursor.go(Gen3StorageCursor.Area.BOX, cell.y * Gen3Storage.COLUMNS + cell.x)


func _follow(page: Gen3StorageScreen) -> bool:
	_offset -= _offset.sign() * SPEED
	return not page.cursor.step() and _offset == Vector2i.ZERO


func _slots() -> Array[int]:
	var out: Array[int] = []
	for index: int in _area.get_area():
		out.append((_area.position.y + index / _area.size.x) * Gen3Storage.COLUMNS + _area.position.x + index % _area.size.x)
	return out


func _grab(page: Gen3StorageScreen) -> void: # `MultiMove_GrabSelection`: the hand dips, then they rise with it.
	_area = _picked()
	_offset = Vector2i.ZERO
	_hang = 0
	for slot: int in _slots():
		taken.append(page.storage.take(page.storage.current, slot))
	page.cursor.holding = true
	page.run([page.dip_down, page.call_once(page.cursor.set_hand.bind(Gen3StorageCursor.Hand.FIST)), _rise.bind(page)])


func _rise(page: Gen3StorageScreen) -> bool:
	_hang += 1
	page.dip_up()
	return _hang == LIFT


func _fits(storage: Gen3Storage) -> bool: # `MultiMove_CanPlaceSelection`.
	var slots: Array[int] = _slots()
	return range(slots.size()).all(func(index: int) -> bool: return taken[index].is_empty() or storage.at(storage.current, slots[index]).is_empty())


func _put_down(page: Gen3StorageScreen) -> void:
	page.run([_sink.bind(page), page.call_once(_leave.bind(page)), page.dip_up, page.call_once(page.cursor.set_hand.bind(Gen3StorageCursor.Hand.BOUNCE)),
		page.call_once(page.refresh)])


func _sink(page: Gen3StorageScreen) -> bool:
	_hang -= 1
	page.dip_down()
	return _hang == 0


func _leave(page: Gen3StorageScreen) -> void:
	var slots: Array[int] = _slots()
	for index: int in slots.size():
		if not taken[index].is_empty():
			page.storage.put(page.storage.current, slots[index], taken[index])
	taken.clear()
	page.cursor.holding = false
	page.cursor.set_hand(Gen3StorageCursor.Hand.OPEN)
