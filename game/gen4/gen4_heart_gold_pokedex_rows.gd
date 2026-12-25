class_name Gen4HeartGoldPokedexRows
extends RefCounted

## The list on the pages of areas and forms, which turns under a mark in the middle of the touch screen, with
## its arrows and its bar (`ov18_021F0428`, `ov18_021F619C`, `ov18_021F63DC`).

const ROW: int = 24
const MIDDLE: int = 88
const NEAR: int = 3 ## Rows away from the middle that can be seen.
const TURN: int = 8 ## Pixels a step.
const SEQUENCES := Vector3i(14, 5, 8) ## Of the shortest list's bar and of the arrows.
const GROOVE: int = 63
const X: int = 242
const ARROWS := Vector2i(44, 148)
const BAR := Vector2i(96, 86) ## The middle and the length of what the bar moves in.
const BAR_STEP: int = 8 ## Each longer list's bar is shorter by that.
const BAR_COUNTS: Array[int] = [1, 4, 7, 10, 13, 16, 20, 24]
const PICKS: Dictionary[int, Rect2i] = {-2: Rect2i(0, 40, 0, 16), -1: Rect2i(0, 64, 0, 16), 1: Rect2i(0, 112, 0, 16), 2: Rect2i(0, 136, 0, 16)}
const ARROW_AREAS: Array[Rect2i] = [Rect2i(231, 37, 22, 16), Rect2i(231, 139, 22, 16)]
const BAR_AREA := Rect2i(231, 53, 22, 86)
const THUMB: int = 11 ## Half its width.

var at: int = 0
var moved: bool = false ## Another row is in the middle since the last step.
var began: bool = false ## A turn or a pull began on this step.
var by_pen: bool = false
var _count: int
var _parts: Array = [] ## Of each row its nodes, placed about its middle.
var _places: Array = []
var _up: int ## Lines everything stands higher than on the page of areas.
var _across: Vector2i ## Where the pen takes a row.
var _arrows: Array[Gen4Sprite] = []
var _thumb: Gen4Sprite
var _groove: Gen4Sprite
var _way: int = 0
var _left: int = 0 ## Pixels the list has still to go.
var _held: bool = false ## The pen has the bar.


## [param parts] are the nodes of every row, each as it stands in the middle.
func _init(art: Gen4HeartGoldPokedexArt, parts: Array, across: Vector2i, up: int = 0) -> void:
	_parts = parts
	_count = parts.size()
	_across = across
	_up = up
	for row: Array in parts:
		_places.append(row.map(func(node: Node2D) -> Vector2: return node.position))
	var size: int = BAR_COUNTS.filter(func(count: int) -> bool: return count < _count).size()
	_thumb = art.button(SEQUENCES.x + size, Vector2i(X, BAR.x - up), 10, 0)
	_arrows = [art.button(SEQUENCES.y, Vector2i(X, ARROWS.x - up), 20, 0), art.button(SEQUENCES.z, Vector2i(X, ARROWS.y - up), 20, 0)]
	_groove = art.button(GROOVE, Vector2i(X, BAR.x - up), 20, 0)
	_place()


static func thumb_ends(count: int) -> Vector2i: ## Where the middle of the bar goes to at both ends of the list.
	var size: int = BAR.y - BAR_STEP * BAR_COUNTS.filter(func(each: int) -> bool: return each < count).size()
	return Vector2i(BAR.x - BAR.y / 2 + size / 2, BAR.x + BAR.y / 2 - size / 2)


func _place() -> void:
	for index: int in _count:
		var away: int = (index - at) * ROW + _left * _way
		for part: int in (_parts[index] as Array).size():
			var node: Node2D = _parts[index][part]
			node.visible = absi(away) <= NEAR * ROW
			node.position = _places[index][part] + Vector2(0, away)
	_arrows[0].play(7 if at == 0 else 5)
	_arrows[1].play(10 if at == _count - 1 else 8)
	var ends: Vector2i = thumb_ends(_count)
	_thumb.position.y = (ends.y if at == _count - 1 else ends.x + (ends.y - ends.x) * at / maxi(_count - 1, 1)) - _up


func nodes() -> Array: ## All it is drawn with, to be taken away.
	var out: Array = [_thumb, _groove]
	out.append_array(_arrows)
	for row: Array in _parts:
		out.append_array(row)
	return out


func turning() -> bool:
	return _left > 0


func step(pad: Gen4Pad) -> void:
	moved = false
	began = false
	if _left > 0:
		_left -= TURN
		_place()
		if _left == 0:
			moved = true
	elif _held:
		_held = pad.touch != Gen4Pad.NO_TOUCH
		if _held:
			_pull(pad.touch.y)
	elif pad.touched:
		by_pen = true
		_touch(pad.touch + Vector2i(0, _up))
	else:
		by_pen = false
		_turn(int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP)))


func _turn(by: int) -> void: ## `PokedexApp_MainSeq_71` and `_72`: nothing when it would leave the list.
	if by == 0 or at + by < 0 or at + by >= _count:
		return
	at += by
	began = true
	_way = signi(by)
	_left = absi(by) * ROW
	_place()
	_arrows[int(by > 0)].play(9 if by > 0 else 6)


func _touch(spot: Vector2i) -> void:
	for by: int in PICKS:
		var pick: Rect2i = PICKS[by]
		if spot.x >= _across.x and spot.x <= _across.y and spot.y >= pick.position.y and spot.y < pick.end.y:
			_turn(by)
			return
	for index: int in 2:
		if ARROW_AREAS[index].has_point(spot):
			_turn(index * 2 - 1)
			return
	if BAR_AREA.has_point(spot) and _count > 1:
		var ends: Vector2i = thumb_ends(_count)
		_held = absi(spot.y - _up - int(_thumb.position.y)) <= ends.x - (BAR.x - BAR.y / 2)
		_pull(spot.y - _up)


func _pull(y: int) -> void: ## `ov18_021F63DC`
	var ends: Vector2i = thumb_ends(_count)
	var line: int = clampi(y + _up, ends.x, ends.y)
	var to: int = (line - ends.x) * (_count - 1) / maxi(ends.y - ends.x, 1)
	if to != at:
		at = to
		began = true
		moved = true
		_place()
	_thumb.position.y = line - _up
