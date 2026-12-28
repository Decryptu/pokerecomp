class_name Gen5BoxBlock
extends RefCounted
## Everyone in a rectangle of the box or the party, by the sequels' third hand: the dots that run around it, and once it is lifted their pictures, or their number where there is no place for them.

const DOT: int = 25
const DOTS: int = 16
const DOT_ORDER: int = 19
const LAP: int = 192 ## Steps in which a dot goes all the way around.
const BUBBLE: int = 24
const BUBBLE_ORDER: int = 50
const COUNT_ORDER: int = 45
const COUNT_FROM_BUBBLE := Vector2i(-8, -8)
const BUBBLE_DOWN: int = 9 ## From the corner's picture.
const EDGE := Rect2i(-14, -6, 26, 22) ## Around the middle of a picture.

var anchor: Gen4Sprite ## Unseen: where the corner's picture is, for the hand or the pen to carry.
var cells: Array[Vector2i] = [] ## Of the rectangle, those with somebody in them.
var pictures: Array[Gen4Sprite] = [] ## Of [member cells], once they are lifted.
var _view: Gen5BoxView
var _area: Rect2i
var _dots: Array[Gen4Sprite] = []
var _bubble: Array[Gen4Sprite] = []
var _gathered: bool = false
var _open: bool = true
var _time: int = 0


func _init(view: Gen5BoxView) -> void:
	_view = view
	anchor = view.ui_sprite(BUBBLE, Vector2i.ZERO, 0, BUBBLE_ORDER)
	anchor.visible = false
	for dot: int in DOTS:
		_dots.append(view.ui_sprite(DOT, Vector2i.ZERO, 0, DOT_ORDER))


func span(first: int, last: int) -> void: ## From one slot to another, wherever each is.
	var one := Rect2i(_view.spot(first) + EDGE.position, EDGE.size)
	_area = one.merge(Rect2i(_view.spot(last) + EDGE.position, EDGE.size))
	_run()


func fill(slots: Array[int], filled: Array[Vector2i], corner: int) -> void: ## [param slots] are those of [param filled].
	cells = filled
	anchor.position = _view.spot(corner)
	for slot: int in slots:
		pictures.append(_view.lift(slot))
		_view.pictures[slot] = null
	_bubble = [_view.ui_sprite(BUBBLE, Vector2i.ZERO, 0, BUBBLE_ORDER), _view.letters(str(cells.size()).lpad(2), Vector2i(2, 2), Gen5BoxList.NORMAL, 0, Gen5Font.of(_view.data, Gen5Font.NUMBERS))]
	_bubble[1].z_index = Gen4Surface.depth(0, COUNT_ORDER)
	_show()


func gather() -> void: ## From now on all are around [member anchor], as close as they stand in a box.
	_gathered = true
	var size := Vector2i.ONE
	for cell: Vector2i in cells:
		size = size.max(cell + Vector2i.ONE)
	_area.size = EDGE.size + (size - Vector2i.ONE) * Gen5BoxView.CELL
	step()


func lifted() -> bool:
	return not pictures.is_empty()


func open(shown: bool) -> void: ## Whether there is a place under them; elsewhere only their number is seen.
	_open = shown
	_show()


func is_open() -> bool:
	return _open


func _show() -> void:
	for sprite: Gen4Sprite in _dots + pictures:
		sprite.visible = _open
	for sprite: Gen4Sprite in _bubble:
		sprite.visible = not _open


func step() -> void:
	_time = (_time + 1) % LAP
	if _gathered:
		var at := Vector2i(anchor.position)
		_area.position = at + EDGE.position
		for index: int in pictures.size():
			pictures[index].position = at + cells[index] * Gen5BoxView.CELL
		_bubble[0].position = at + Vector2i(0, BUBBLE_DOWN)
		_bubble[1].position = Vector2i(_bubble[0].position) + COUNT_FROM_BUBBLE
	_run()


func _run() -> void: ## The dots, evenly around the rectangle, clockwise.
	var around: int = 2 * (_area.size.x + _area.size.y)
	for dot: int in DOTS:
		_dots[dot].position = _on_edge((_time + dot * LAP / DOTS) * around / LAP % around)


func _on_edge(way: int) -> Vector2i:
	var half: int = _area.size.x + _area.size.y
	var along: int = way % half
	var from_corner := Vector2i(mini(along, _area.size.x), maxi(along - _area.size.x, 0))
	return _area.position + from_corner if way < half else _area.end - from_corner


func let_go() -> Array[Gen4Sprite]: ## Their pictures stay where they are, for whoever puts them down.
	var out: Array[Gen4Sprite] = pictures
	open(true)
	pictures = []
	return out


func close() -> void:
	for sprite: Gen4Sprite in _dots + _bubble + pictures + [anchor]:
		sprite.free()
