class_name Gen5MartView
extends Gen5CounterView

## What a counter of Unova shows on the upper screen beside its clerk: the purse, the goods with their
## prices, what the one under the cursor is, and the windows of a purchase.

const MOVES_MAP: int = 4 ## The sequels' alone.
const PURSES: Dictionary[Gen4MartGoods.Kind, Rect2i] = {
	Gen4MartGoods.Kind.ITEMS: PURSE, Gen4MartGoods.Kind.POINTS: Rect2i(2, 2, 8, 2), Gen4MartGoods.Kind.MOVES: Rect2i(5, 2, 5, 2),
}
const ABOUT_MOVE := Rect2i(1, 18, 30, 6)
const AMOUNT := Rect2i(18, 15, 13, 2)
const COST_X: Array[int] = [35, 29] ## For money and for points.
const SHARD_AT := Vector2i(22, 28)
const DIGITS: Dictionary[Gen4MartGoods.Kind, int] = {
	Gen4MartGoods.Kind.ITEMS: PURSE_DIGITS, Gen4MartGoods.Kind.POINTS: 4, Gen4MartGoods.Kind.MOVES: 3,
}
const COST_DIGITS: int = 7

enum Text {
	TOO_POOR = 3, HOW_MANY, CONFIRM, CONFIRM_POINTS, CONFIRM_MACHINE, CONFIRM_MACHINE_POINTS, THANKS, NO_ROOM, CANCEL, PRICE, PRICE_POINTS, OWNED, PREMIER, TOO_FEW_POINTS,
	MONEY = 20, PURSE, PURSE_POINTS, HELD, TIMES, COST, COST_POINTS, MOVE = 29, CONFIRM_MOVE, PRICE_SHARDS, TOO_FEW_SHARDS, WHO_LEARNS, PURSE_SHARDS,
}
const BANKS: Dictionary[StringName, int] = {Gen5Layout.FIRST: 423, Gen5Layout.SECOND: 613}

var goods: Gen5MartGoods
var _arrows: Gen4Sprite
var _amount: Gen5Window


func _init(page: Gen4Page, stock: Gen5MartGoods) -> void:
	super(page, BANKS[Gen5Layout.family(page.data.id)], MOVES_MAP if stock.kind == Gen4MartGoods.Kind.MOVES else MAP)
	goods = stock
	_arrows = _sprite(ARROW_CELLS, ARROWS_AT, ARROWS, 0)
	_arrows.visible = false
	if goods.kind == Gen4MartGoods.Kind.ITEMS:
		_window(TITLE).write(_font, _texts[Text.MONEY])
	_purse = _window(PURSES[goods.kind])
	_about = _window(ABOUT if goods.pictured() else ABOUT_MOVE)
	show_purse()
	if not goods.pictured():
		_icon.position = SHARD_AT
		_picture(goods.shard)
	_lay_rows()


func show_purse() -> void:
	var entry: Text = {Gen4MartGoods.Kind.POINTS: Text.PURSE_POINTS, Gen4MartGoods.Kind.MOVES: Text.PURSE_SHARDS}.get(goods.kind, Text.PURSE)
	_purse.fill(0)
	_purse.write(_font, text(entry, {0: str(goods.balance()).lpad(DIGITS[goods.kind])}))


func _rows() -> Array: ## The prices, and which machines are there already.
	var out: Array = []
	for place: int in goods.items.size():
		out.append([_name(place), place, _price(goods.items[place])])
	return out + [[_texts[Text.CANCEL], Gen4List.CANCEL, ""]]


func _name(place: int) -> String:
	var item: int = goods.items[place]
	var move: int = item if goods.kind == Gen4MartGoods.Kind.MOVES else goods.move_of(item)
	return goods.name_of(item) if move == 0 else text(Text.MOVE, {1: String(_data.move(move)["name"])})


func _price(item: int) -> String:
	if goods.move_of(item) != 0 and goods.held(item) > 0:
		return _texts[Text.OWNED]
	var entry: Text = {Gen4MartGoods.Kind.POINTS: Text.PRICE_POINTS, Gen4MartGoods.Kind.MOVES: Text.PRICE_SHARDS}.get(goods.kind, Text.PRICE)
	return text(entry, {1: str(goods.price(item))})


func _description(place: int) -> String:
	return goods.description(goods.items[place])


func _depict(place: int) -> void:
	if goods.pictured():
		_picture(goods.items[place] if place != Gen4List.CANCEL else 0)


func show_held(item: int) -> void:
	_tell_held(text(Text.HELD, {0: str(goods.held(item))}))


func show_amount(amount: int, price: int) -> void:
	var points: bool = goods.kind == Gen4MartGoods.Kind.POINTS
	if _amount == null:
		_amount = _window(AMOUNT, true)
		_arrows.play(ARROWS)
	_arrows.visible = true
	_amount.fill(_amount.paper)
	_amount.write(_font, text(Text.TIMES, {0: str(amount)}))
	_amount.write(_font, text(Text.COST_POINTS if points else Text.COST, {0: str(amount * price).lpad(COST_DIGITS)}), COST_X[int(points)])


func close_amount() -> void:
	super()
	Gen4MartFlow.drop(_amount)
	_amount = null
	_arrows.visible = false


func close() -> void:
	Gen4MartFlow.drop(_arrows)
	super()
