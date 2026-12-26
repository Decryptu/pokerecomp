class_name Gen4Mart
extends Gen4MartFlow

## Sinnoh's clerk once the welcome was said (`shop_menu.c`): BUY, SELL and SEE YA!, until the player leaves.
## It has a message box of its own, for the page's hears no button while the shop has the pad.

const MENU_LAYER: int = 3
const BANKS: Dictionary[StringName, int] = {&"diamond": 488, &"platinum": 543}
const MENU := Rect2i(1, 1, 13, 2) ## Two more rows for each choice.
const CORNER_MENU := Rect2i(23, 13, 7, 2)
const QUESTION := Vector2i(23, 13)
const QUESTION_WIDE: int = 7
const MENU_TEXT: int = 8
const PAN: float = 8.0 ## DS units a step.
const PANNED: int = 10 ## Steps.
const PANNED_WEST: int = 8
enum Choice { BUY, SELL }
enum Text {
	BYE = 1, ANYTHING_ELSE, TOO_POOR, HOW_MANY, CONFIRM, THANKS, NO_ROOM, PREMIER = 10, GOOD_SENT, NO_ROOM_FOR_GOODS, SEAL_PLACED, NO_ROOM_FOR_SEALS, BUY, SELL, SEE_YA,
	CONFIRM_MACHINE = 27, EXCHANGE = 29, NO_EXCHANGE, CORNER_BYE, HOW_MANY_FOR_POINTS = 33, CONFIRM_POINTS = 35, CONFIRM_MACHINE_POINTS, TOO_FEW_POINTS,
}

var _greeting: Gen4Talk ## The script's, whose box stays until something else is said.
var _talk: Gen4Talk
var _texts: PackedStringArray
var _menu: Gen4Menu
var _view: Gen4MartView
var _said: bool = false ## The text was all there a step ago: what finished it is no answer to it.
var _way: int = 0 ## Steps the camera is off its place, and where it goes.
var _goal: int = 0


## [param options] may have `pan`, called with how far the camera is to the right of where it was, in DS units, and
## `west`, whether the player looks that way.
func _init(over: Gen4Page, greeting: Gen4Talk, stock: Gen4MartGoods, options: Dictionary = {}) -> void:
	super(over, stock, options)
	_greeting = greeting
	_talk = Gen4Talk.new(page, goods.state.options)
	_texts = page.data.gen4_text(BANKS[Gen4Layout.family(page.data.id)])
	_welcome()


func step(pad: Gen4Pad) -> void:
	_talk.step(pad)
	super(pad)
	_said = not _talk.busy()


func _points() -> bool:
	return goods.kind == Gen4MartGoods.Kind.POINTS


# The choices at the counter.


func _welcome() -> void: ## `Shop_InitContextMenu`
	var rows: Array = [[_texts[Text.EXCHANGE if _points() else Text.BUY], Choice.BUY]]
	if goods.kind == Gen4MartGoods.Kind.ITEMS:
		rows.append([_texts[Text.SELL], Choice.SELL])
	rows.append([_texts[Text.NO_EXCHANGE if _points() else Text.SEE_YA], Gen4List.CANCEL])
	var area: Rect2i = CORNER_MENU if _points() else MENU
	var window: Gen4Window = page.text_window(page.top, MENU_LAYER, Rect2i(area.position, Vector2i(area.size.x, rows.size() * 2)))
	window.fill(Gen4Font.PAPER)
	window.frame(page.data, Gen4Window.Frame.SYSTEM)
	_menu = Gen4Menu.new(window, Gen4Font.of(page.data), rows)
	_menu.text_x = MENU_TEXT
	_menu.draw()
	_doing = _choose


func _choose(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard:
		page.sound(&"SEQ_SE_DP_SELECT")
	match chosen:
		Choice.BUY:
			_close_menu()
			_close_box()
			_goal = PANNED_WEST if how.get("west", false) else PANNED
			_doing = _pan.bind(_show_goods)
		Choice.SELL: _sell(_say_else)
		Gen4List.CANCEL:
			_close_menu()
			_say_bye()


func _close_menu() -> void:
	_menu.close()
	_menu = null


func _darkened() -> void:
	_close_menu()
	_close_box()


func _say_else() -> void:
	_say(Text.ANYTHING_ELSE)
	_doing = _once_said.bind(_welcome)


func _say_bye() -> void:
	_say(Text.CORNER_BYE if _points() else Text.BYE)
	_doing = _once_pressed.bind(func() -> void:
		_close_box()
		done = true)


func _say(entry: Text, slots: Dictionary = {}) -> void:
	_greeting.close_box()
	_talk.open_box()
	_talk.say(Gen4Text.filled(_texts[entry], slots))
	_said = false


func _close_box() -> void:
	_greeting.close_box()
	_talk.close_box()


func _once_said(_pad: Gen4Pad, then: Callable) -> void:
	if _said:
		then.call()


func _once_pressed(pad: Gen4Pad, then: Callable) -> void:
	if _said and pressed(pad):
		then.call()


func _pan(_pad: Gen4Pad, then: Callable) -> void: ## `Shop_MoveCamera`: aside, for the list to have room.
	if _way == _goal:
		then.call()
		return
	_way += signi(_goal - _way)
	if how.has("pan"):
		(how["pan"] as Callable).call(_way * PAN)


# Buying.


func _show_goods() -> void:
	_view = Gen4MartView.new(page, goods, _texts)
	_doing = _browse


func _browse(pad: Gen4Pad) -> void: ## `Shop_SelectBuyMenu`
	var chosen: int = _view.list.step(pad)
	if _view.list.moved:
		page.sound(TICK)
		_view.point()
	if chosen == Gen4List.CANCEL:
		page.sound(&"SEQ_SE_DP_SELECT")
		_close_view()
		_goal = 0
		_doing = _pan.bind(_say_bye if _points() else _say_else)
	elif chosen != Gen4List.NOTHING:
		_ask_for(chosen)


func _close_view() -> void:
	_view.close()
	_view = null


func _ask_for(place: int) -> void:
	_view.choose(true)
	if goods.refusal(place) != Gen4MartGoods.Refusal.NONE:
		_say(Text.TOO_FEW_POINTS if _points() else Text.TOO_POOR)
		_doing = _once_pressed.bind(_back_to_goods)
		return
	page.sound(&"SEQ_SE_DP_SELECT")
	_pick(place)
	if goods.kind == Gen4MartGoods.Kind.DECORATIONS:
		_confirm()
		return
	_say(Text.HOW_MANY_FOR_POINTS if _points() else Text.HOW_MANY, {0: goods.name_of(_item)})
	_doing = _once_said.bind(func() -> void:
		_view.ask_amount(_item, _amount)
		_doing = _count)


func _back_to_goods() -> void:
	_close_box()
	_view.choose(false)
	_doing = _browse


func _count(pad: Gen4Pad) -> void: ## `Shop_SelectPurchaseMenu`
	var changed: int = Gen4BagRules.change(pad, _amount, _most)
	if changed != _amount:
		_amount = changed
		page.sound(TICK)
		_view.total(_item, _amount)
	elif pressed(pad):
		page.sound(&"SEQ_SE_DP_SELECT")
		_view.close_amount()
		if pad.hit(PokeButton.A):
			_confirm()
		else:
			_back_to_goods()


func _confirm() -> void: ## `Shop_ShowPurchaseMessage`
	if not goods.fits(_item, _amount):
		_amount = 0
		_say({Gen4MartGoods.Kind.DECORATIONS: Text.NO_ROOM_FOR_GOODS, Gen4MartGoods.Kind.SEALS: Text.NO_ROOM_FOR_SEALS}.get(goods.kind, Text.NO_ROOM))
		_doing = _once_pressed.bind(_finish_buying)
		return
	var move: int = goods.move_of(_item)
	var slots: Dictionary = {0: goods.name_of(_item), 1: str(_amount), 2: str(_amount * goods.price(_item)), 3: String(page.data.move(move)["name"]) if move != 0 else ""}
	if move != 0:
		_say(Text.CONFIRM_MACHINE_POINTS if _points() else Text.CONFIRM_MACHINE, slots)
	else:
		_say(Text.CONFIRM_POINTS if _points() else Text.CONFIRM, slots)
	_doing = _once_said.bind(func() -> void:
		_menu = Gen4Menu.yes_no(page.top, page.data, MENU_LAYER, QUESTION, QUESTION_WIDE)
		_doing = _decide)


func _decide(pad: Gen4Pad) -> void:
	var chosen: int = _menu.step(pad)
	if _menu.heard or chosen != Gen4List.NOTHING:
		page.sound(&"SEQ_SE_DP_SELECT")
	if chosen == Gen4List.NOTHING:
		return
	_close_menu()
	if chosen != 1:
		_back_to_goods()
		return
	var slots: Dictionary = {0: goods.name_of(_item, _amount)}
	match goods.kind:
		Gen4MartGoods.Kind.DECORATIONS: _say(Text.GOOD_SENT, slots)
		Gen4MartGoods.Kind.SEALS: _say(Text.SEAL_PLACED, slots)
		_:
			slots[1] = page.data.gen4_names(&"pocket_names_in_text")[Gen4Bag.pocket_of(page.data, _item)]
			_say(Text.THANKS, slots)
	page.sound(&"SEQ_SE_DP_REGI")
	_doing = _once_said.bind(func() -> void:
		goods.buy(_place, _amount)
		_view.money()
		_doing = _once_pressed.bind(_finish_buying))


func _finish_buying() -> void: ## `Shop_FinishPurchase`
	if goods.finish(_item, _amount):
		_say(Text.PREMIER)
		_doing = _once_pressed.bind(_back_to_goods)
	else:
		_back_to_goods()


func close() -> void:
	_talk.close()
	if _menu != null:
		_close_menu()
	if _view != null:
		_close_view()
