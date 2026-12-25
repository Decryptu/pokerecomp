class_name Gen4MartFlow
extends RefCounted

## What Sinnoh's clerks and Johto's share, over the page whose field they stand on. That page calls [method step]
## until [member done]; a purchase and a sale are in [member goods]' `bought` and in [member sold], each 0 for
## nothing, 1 for one thing and 2 for more, which is what the Journal writes of.

const FADE: int = 6
const TICK: StringName = &"SEQ_SE_DP_BAG_004"

var page: Gen4Page
var goods: Gen4MartGoods
var how: Dictionary
var done: bool = false
var sold: int = 0
var _doing := Callable() ## Given the pad on every step.
var _place: int = 0 ## Of what is being bought, in the goods' list.
var _item: int = 0
var _amount: int = 1
var _most: int = 1


func _init(over: Gen4Page, stock: Gen4MartGoods, options: Dictionary) -> void:
	page = over
	goods = stock
	how = options


## What a script asked for: `what` and `stock` as in [method Gen4MartGoods._init], or `sell` for the bag alone. The
## message box of [param talk] still has the clerk's welcome. For [param options] see [method Gen4Mart._init].
static func open(over: Gen4Page, talk: Gen4Talk, state: Gen4State, what: String, stock: Array[int], options: Dictionary = {}) -> Gen4MartFlow:
	if what == "sell":
		var out := Gen4MartFlow.new(over, Gen4MartGoods.new(over.data, state, "items", []), options)
		out._sell(func() -> void: out.done = true)
		return out
	var clerk := Gen4MartGoods.new(over.data, state, what, stock)
	if Gen4Layout.family(over.data.id) != &"heartgold":
		return Gen4Mart.new(over, talk, clerk, options)
	talk.close_box()
	return Gen4HeartGoldMart.new(over, clerk, options)


func step(pad: Gen4Pad) -> void:
	if not done and not page.fading() and _doing.is_valid():
		_doing.call(pad)


func close() -> void: ## Takes away whatever is still shown.
	pass


func _pick(place: int) -> void:
	_place = place
	_item = goods.items[place]
	_amount = 1
	_most = goods.most(_item)


func _sell(then: Callable) -> void: ## The bag, and [param then] once the field is lit again.
	_doing = Callable()
	page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void:
		_darkened()
		page.open(Gen4BagPage.for_game(goods.data, goods.state, {"mode": Gen4BagRules.Mode.SELL}), func(answer: Dictionary) -> void:
			sold = maxi(sold, int(answer.get("sold", 0)))
			page.fade(Gen4Page.DARK, 0, FADE, 1, then)))


func _darkened() -> void: ## The field is out of sight, and what was asked over it goes.
	pass


static func pressed(pad: Gen4Pad) -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B)


static func drop(node: Variant) -> void: ## A window or a sprite, if it is there.
	if is_instance_valid(node):
		(node as Node).get_parent().remove_child(node)
		(node as Node).free()
