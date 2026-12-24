class_name Gen3ListMenu
extends RefCounted # `list_menu.c`'s cursor over a scrolled list, which keeps to the middle rows until an end shows.

var count: int = 0 # Its rows, any CANCEL included.
var shown: int = 1 # The rows its window has.
var scroll: int = 0
var row: int = 0
var centered: bool = true # Ruby's lists scroll only at their window's edge.


func _init(rows: int, window_rows: int, place: Vector2i = Vector2i.ZERO, middle: bool = true) -> void: # [param place] is a scroll and row kept from before.
	centered = middle
	scroll = place.x
	row = place.y
	resize(rows, window_rows)


func resize(rows: int, window_rows: int) -> void: # `SetCursorWithinListBounds`, for a list that lost or won rows.
	count = rows
	shown = mini(window_rows, rows)
	if scroll != 0 and scroll + shown > count:
		scroll = maxi(count - shown, 0)
	if scroll + row >= count:
		row = maxi(count - 1 - scroll, 0)


func center() -> void: # `SetCursorScrollWithinListBounds`, when a list is opened again.
	var middle: int = shown / 2 + (1 - shown % 2)
	var step: int = 0
	while centered and row >= middle and step < row - shown / 2 + (1 - shown % 2) and below():
		row -= 1
		scroll += 1
		step += 1


func at() -> int:
	return scroll + row


func place() -> Vector2i:
	return Vector2i(scroll, row)


func above() -> bool:
	return scroll > 0


func below() -> bool:
	return scroll + shown < count


func move(step: int) -> bool: # `ListMenuUpdateSelectedRowIndexAndScrollOffset`; false at an end.
	if at() + step < 0 or at() + step >= count:
		return false
	var edge: int = shown / 2 + shown % 2 if centered and shown > 1 else shown - 1
	var last: int = shown - edge - 1 if centered and shown > 1 else 0
	if step > 0 and below() and row >= edge or step < 0 and above() and row <= last:
		scroll += step
	else:
		row += step
	return true
