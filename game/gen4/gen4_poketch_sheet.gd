class_name Gen4PoketchSheet
extends Gen4PoketchApp
## What the memo pad and the roulette share: a sheet of dots of two by two pixels behind the application's own
## background, kept in the watch's memory.

const AREA := Rect2i(2, 2, 20, 19) ## Tiles.
const CORNER := Vector2i(16, 16)
const KEPT: String = "sheet"

var _sheet: Gen4Window
var _drawing: bool = false
var _at := Vector2i.ZERO


func _open_sheet() -> void:
	_sheet = text_box(AREA, BEHIND)
	if watch.memory.has(KEPT):
		_sheet.put_image(watch.memory[KEPT], Vector2i.ZERO)


func close() -> void:
	watch.memory[KEPT] = _sheet.pixels.duplicate()


func _under_pen(dots: Vector2i) -> bool: ## Whether the pen is on a sheet of that many; [member _at] is the dot.
	var pen: Vector2i = held()
	if pen == Gen4Pad.NO_TOUCH or not Rect2i(CORNER, dots).has_point(pen):
		return false
	_at = (pen - CORNER) / 2
	return true


static func between(from: Vector2i, to: Vector2i) -> Array[Vector2i]: ## `UpdatePixelsOnPath`: the dots after [param from] up to [param to].
	var out: Array[Vector2i] = []
	if from == to:
		return out
	var by: Vector2i = to - from
	var axis: int = Vector2i.AXIS_X if absi(by.x) > absi(by.y) else Vector2i.AXIS_Y
	var count: int = absi(by[axis])
	var slope: int = by[1 - axis] * 4096 / count
	for index: int in range(1, count):
		var dot := Vector2i.ZERO
		dot[axis] = from[axis] + signi(by[axis]) * index
		dot[1 - axis] = (from[1 - axis] << 12) + slope * index >> 12
		out.append(dot)
	out.append(to)
	return out


func _blacken(dot: Vector2i) -> void:
	_sheet.fill_rect(Rect2i(dot * 2, Vector2i(2, 2)), INK)
