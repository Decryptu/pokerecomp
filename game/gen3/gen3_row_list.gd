class_name Gen3RowList
extends RefCounted # `list_menu.c`'s cursor over a scrolled list whose headers it steps past.

var count: int
var shown: int # Rows its window has, or fewer.
var headers: Array[int] = []
var scroll: int = 0
var row: int = 0


func _init(rows: int, window_rows: int, place: Vector2i = Vector2i.ZERO, passed: Array[int] = []) -> void:
	count = rows
	shown = mini(window_rows, rows)
	headers = passed
	scroll = place.x
	row = place.y


func at() -> int:
	return scroll + row


func place() -> Vector2i:
	return Vector2i(scroll, row)


func above() -> bool:
	return scroll > 0


func below() -> bool:
	return scroll + shown < count


func move(step: int) -> bool: # `ListMenuUpdateSelectedRowIndexAndScrollOffset`: rows until the middle one, then the list scrolls under it.
	var moved: bool = false
	while true:
		var ends: bool = not below() if step > 0 else not above()
		var middle: int = (shown + 1) / 2 if step > 0 else shown - (shown + 1) / 2 - 1
		var last: int = shown - 1 if step > 0 else 0
		var limit: int = last if ends else maxi(middle, 0) if shown > 1 else 0
		for next: int in range(row + step, limit + step, step):
			if scroll + next not in headers:
				row = next
				return true
		if ends:
			return moved
		row = limit
		scroll += step
		moved = true
		if at() not in headers:
			return true
	return moved


func leap(step: int) -> bool: # A window's worth of moves.
	var moved: bool = false
	for index: int in shown:
		moved = move(step) or moved
	return moved


func seek(index: int) -> void: # `DexScreen_TryScrollMonsVertical`: [param index] in the middle, or as near as the ends allow.
	scroll = clampi(index - shown / 2, 0, maxi(count - shown, 0))
	row = index - scroll
