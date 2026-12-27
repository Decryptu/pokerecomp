class_name Gen5PokedexSlider
extends RefCounted

## The slider that picks the look to compare with, on the page of a Pokémon's forms: a place for each of them
## but the one in front.

const BAR := Vector3i(21, 144, 48) ## Sequence and place.
const KNOB := Vector3i(22, 156, 48)
const WIDE: int = 65
const AREA := Rect2i(144, 40, 88, 24)

var held: bool = false
var _bar: Gen4Sprite
var _knob: Gen4Sprite


func _init(part: Gen5PokedexPart, cells: Gen4Cells) -> void:
	_bar = part.sprite(part.page.bottom, cells, BAR.x, Vector2i(BAR.y, BAR.z), 1, 3)
	_knob = part.sprite(part.page.bottom, cells, KNOB.x, Vector2i(KNOB.y, KNOB.z), 0, 3)


func show(count: int, index: int) -> void: ## [param count] of 0 hides it.
	_bar.visible = count > 0
	_knob.visible = count > 0
	if count > 0:
		_knob.position.x = _middle(count, index)


func _edge(count: int, index: int) -> int:
	return index * WIDE / count + KNOB.y


func _middle(count: int, index: int) -> int:
	var from: int = _edge(count, index)
	var to: int = _edge(count, index + 1)
	if index == 0 or from >= to and index != count - 1:
		return from
	return to - 1 if index == count - 1 else (from + to - 1) / 2


func drag(pad: Gen4Pad, count: int) -> int: ## The place it is held at, or -1.
	if held and pad.touch == Gen4Pad.NO_TOUCH:
		held = false
	elif not held and _bar.visible and pad.touched_in(AREA):
		held = true
	if not held:
		return -1
	var x: int = clampi(pad.touch.x, KNOB.y, KNOB.y + WIDE - 1)
	_knob.position.x = x
	for index: int in count - 1:
		if x < _edge(count, index + 1):
			return index
	return count - 1
