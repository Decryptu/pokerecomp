class_name Gen5AvenueOrder
extends Gen5AvenueCounter

## Join Avenue's people change places, two at a time. The answer is where each row was before, or null when nobody moved.

var _order: Array = []
var _moved: bool = false


func _watch() -> Watch:
	return Watch.STILL


func _begin() -> void:
	_order = range(_row.people.size())
	_row = _row.merged({"people": _row.people.duplicate()}, true)
	_tell(_row.hint, _back_to_goods)


func _ask_for(place: int) -> void:
	var from: int = _view.marked
	if from == Gen5AvenueView.NOWHERE:
		_mark(place)
	elif place != from:
		for rows: Array in [_order, _row.people]:
			var held: Variant = rows[from]
			rows[from] = rows[place]
			rows[place] = held
		_moved = true
		_mark(Gen5AvenueView.NOWHERE)
		_view.lay(_entries())
		_tell(_row.done, _back_to_goods)


func _mark(place: int) -> void:
	_view.marked = place
	_view.show_mark()


func _leave() -> void:
	if _view.marked != Gen5AvenueView.NOWHERE:
		_mark(Gen5AvenueView.NOWHERE)
	else:
		_finish(_order if _moved else null)
