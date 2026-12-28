class_name Gen5AvenueTill
extends Gen5AvenueCounter

## The counter of a [Gen5AvenueShop]: it sells items by itself, and a service that is chosen is its answer.

var _shop: Gen5AvenueShop


func _init(over: Gen4Page, field: Gen5Field, row: Dictionary) -> void:
	super(over, field, row)
	_shop = row.shop


func _watch() -> Watch:
	return int(_row.side) as Watch


func _make_view() -> Gen5AvenueView:
	return Gen5AvenueView.new(page, _field.state.money)


func _entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for place: int in _shop.goods.size():
		var one: Dictionary = _shop.goods[place]
		var right: String = _view.text(Text.SOLD) if _shop.sold_out(place) else _view.text(Text.PRICE, {1: str(one.price)})
		out.append({"name": one.name, "right": right, "about": one.help, "item": one.item if one.kind == Gen5AvenueShop.Kind.ITEM else 0})
	return out


func _ask_for(place: int) -> void:
	var refused: String = _shop.refusal(place)
	if refused != "":
		_tell(refused, _back_to_goods)
		return
	_tell(_shop.question(place), func() -> void:
		var one: Dictionary = _shop.goods[place]
		if one.kind == Gen5AvenueShop.Kind.ITEM:
			_view.show_held(Gen4Bag.count(page.data, _field.state, one.item))
		_await_answer(_buy.bind(place)))


func _buy(place: int) -> void:
	if not _shop.ends(place):
		page.sound(&"SEQ_SE_SYS_22")
	var lines: Array[String] = _shop.buy(place)
	_view.show_purse(_field.state.money)
	_tell_all(lines, _finish.bind(place) if _shop.ends(place) else _back_to_goods)


func _tell_all(lines: Array[String], then: Callable) -> void:
	if lines.is_empty():
		then.call()
	else:
		_tell(lines[0], _tell_all.bind(lines.slice(1), then))
