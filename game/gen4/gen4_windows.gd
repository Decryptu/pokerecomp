class_name Gen4Windows
extends RefCounted

## The hardware's two windows on a screen: which of its backgrounds are let into each of them, and which outside both.
## A mask has a bit for each background (`GX_WND_PLANEMASK_BG0`...); that of the sprites is always taken to be set.

const ALL: int = 0x1F
const EDGE: int = Gen4Surface.SIZE.x - 1 ## As far right as a window's end goes.

var on: int = 0 ## How many of them (`GX_SetVisibleWnd`): one is the first.
var inside: Array[int] = [ALL, ALL] ## The first window goes before the second where they meet.
var outside: int = ALL
var _areas: Array[Rect2i] = [Rect2i(), Rect2i()]
var _surface: Gen4Surface


func _init(surface: Gen4Surface) -> void:
	_surface = surface


func let(into: int, else_where: int) -> void: ## Both on, with the same let into them.
	on = 2
	inside = [into, into]
	outside = else_where


func place(number: int, corners: Vector4i) -> void: ## `G2_SetWnd0Position`: the last column and line are not in it, and one that ends before it begins goes round.
	var from := Vector2i(corners.x, corners.y)
	var to := Vector2i(corners.z if corners.z >= corners.x else Gen4Surface.SIZE.x, corners.w)
	_areas[number] = Rect2i(from, to - from)


func spread(corners: Vector4i) -> void: ## `IntroMovie_SetBgWindowsPosition`: it takes the two for the whole breadth of the screen.
	if corners.x == 0 and corners.z == EDGE:
		place(1, Vector4i(0, corners.y, 1, corners.w))
		place(0, Vector4i(1, corners.y, 0, corners.w))
	else:
		place(0, corners)


func cut() -> void: ## Tells the backgrounds.
	for number: int in Gen4Surface.LAYERS:
		_surface.layer(number).parts = _parts(1 << number)


func _parts(bit: int) -> Array[Rect2i]:
	var columns: Array[int] = [0, Gen4Surface.SIZE.x]
	var lines: Array[int] = [0, Gen4Surface.SIZE.y]
	for area: Rect2i in _areas.slice(0, on):
		columns.append_array([area.position.x, area.end.x])
		lines.append_array([area.position.y, area.end.y])
	columns.sort()
	lines.sort()
	var out: Array[Rect2i] = []
	for down: int in lines.size() - 1:
		var last := Rect2i()
		for across: int in columns.size() - 1:
			var cell := Rect2i(columns[across], lines[down], columns[across + 1] - columns[across], lines[down + 1] - lines[down])
			if not cell.has_area() or not _mask_at(cell.position) & bit:
				continue
			if last.has_area() and last.end.x == cell.position.x:
				last = out.pop_back().merge(cell)
			else:
				last = cell
			out.append(last)
	return out


func _mask_at(spot: Vector2i) -> int:
	for number: int in on:
		if _areas[number].has_point(spot):
			return inside[number]
	return outside if on > 0 else ALL
