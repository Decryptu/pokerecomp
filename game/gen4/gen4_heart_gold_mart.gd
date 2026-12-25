class_name Gen4HeartGoldMart
extends Gen4MartFlow

## Johto's clerk showing what there is (`overlay_03/shop_menu.c`), which the script had asked about: the touch
## screen has the shop until the player leaves. The Pokéathlon Dome's two shops are the same.

const BANK: int = 435
const SWITCH: int = 2 ## Steps the touch screen takes to go dark, and to come back.
const LIT: int = 4 ## Steps a pressed button is lit for.
const BLINKED: int = 6 ## And has been for when it is done.
const HEARD: int = 1 ## The texts' own `{WAIT n}` call.
const CANCEL: StringName = &"SEQ_SE_GS_GEARCANCEL"
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const MOVES: Array[Array] = [ ## `sMartCursorMoveDests`, by spot and way.
	[4, 2, 6, 1], [8, 3, 0, 7], [0, 4, 6, 3], [1, 5, 2, 7], [2, 0, 6, 5], [3, 8, 4, 7], [4, 0, 8, 8], [4, 0, 8, 8], [5, 1, 8, 8],
]
const BY: Array[int] = [10, 1, -10, -1] ## What the pen's four arrows do.
enum Text {
	TOO_POOR = 11, HOW_MANY, CONFIRM = 14, THANKS, NO_ROOM, PREMIER = 20, SOLD_TODAY = 25, ALREADY_OWNED, CONFIRM_ONE = 46, TOO_FEW_POINTS = 48, HERE_YOU_GO,
}

var _texts: PackedStringArray
var _board: Gen4MartBoard
var _view: Gen4HeartGoldMartView
var _field_screen: Gen4Surface
var _printer: Gen4Printer
var _prompt: Gen4YesNoPrompt
var _first: int = 0
var _spot: int = 0


func _init(over: Gen4Page, stock: Gen4MartGoods, options: Dictionary = {}) -> void:
	super(over, stock, options)
	_texts = page.data.gen4_text(BANK)
	_fade(Gen4Page.DARK, func() -> void:
		_view = Gen4HeartGoldMartView.new(goods, _texts)
		_field_screen = page.bottom
		_swap(_view.surface)
		_view.show_list(_first)
		_fade(0, func() -> void:
			_board = Gen4MartBoard.new(page, goods, _texts)
			_board.describe(0)
			_doing = _browse))


func _fade(to: int, then: Callable) -> void:
	page.fade(Gen4Page.DARK - to, to, SWITCH, 1, then, [page.bottom] as Array[Gen4Surface])


func _swap(surface: Gen4Surface) -> void: ## The page's touch screen, wherever that is shown.
	var shown: Node = page.bottom.get_parent()
	if shown != null:
		shown.remove_child(page.bottom)
		shown.add_child(surface)
	page.bottom = surface


# The list.


func _touched(pad: Gen4Pad, buttons: Array[Rect2i]) -> int: ## Or -1.
	for index: int in buttons.size():
		if pad.touched_in(buttons[index]):
			return index
	return -1


func _browse(pad: Gen4Pad) -> void: ## `MartData_BuyMenu_HandleMoveCursor`
	var touched: int = _touched(pad, Gen4HeartGoldMartView.LIST_BUTTONS)
	if touched >= 0:
		_press(touched)
		return
	for way: int in WAYS.size():
		if pad.hit(WAYS[way]):
			if _move(MOVES[_spot][way], way < 2):
				return
			break
	if pad.hit(PokeButton.B):
		page.sound(CANCEL)
		_blink(_view.exit, _leave)
	elif pad.hit(PokeButton.A):
		_press(_spot)


func _move(to: int, upright: bool) -> bool: ## True when that pressed a page's button.
	if not upright and (to == Gen4HeartGoldMartView.Spot.PAGE_LEFT or to == Gen4HeartGoldMartView.Spot.PAGE_RIGHT):
		_press(to)
		return true
	if upright or _spot != Gen4HeartGoldMartView.Spot.EXIT:
		_spot = to
		page.sound(&"SEQ_SE_DP_SELECT")
		_view.point(_spot)
		_describe()
	return false


func _describe() -> void:
	_board.describe(_first + _spot if _spot != Gen4HeartGoldMartView.Spot.EXIT else Gen4List.CANCEL)


func _press(spot: int) -> void: ## `MartData_BuyMenu_PressButton`
	match spot:
		Gen4HeartGoldMartView.Spot.PAGE_LEFT:
			if _first > 0:
				page.sound(&"SEQ_SE_DP_SELECT")
				_blink(_view.pages[0], _turn.bind(-Gen4HeartGoldMartView.PAGE))
		Gen4HeartGoldMartView.Spot.PAGE_RIGHT:
			if _first + Gen4HeartGoldMartView.PAGE < goods.items.size():
				page.sound(&"SEQ_SE_DP_SELECT")
				_blink(_view.pages[1], _turn.bind(Gen4HeartGoldMartView.PAGE))
		Gen4HeartGoldMartView.Spot.EXIT:
			_spot = spot
			_view.point(spot)
			page.sound(CANCEL)
			_describe()
			_blink(_view.exit, _leave)
		_:
			if _first + spot < goods.items.size():
				_spot = spot
				_view.point(spot)
				_view.cursor.play(Gen4HeartGoldMartView.CHOSEN, true)
				page.sound(&"SEQ_SE_DP_SELECT")
				_describe()
				_doing = _once_chosen


func _once_chosen(_pad: Gen4Pad) -> void:
	if _view.cursor.finished():
		_ask_for(_first + _spot)


func _turn(by: int) -> void:
	_first += by
	_view.show_list(_first)
	_describe()
	_doing = _browse


func _blink(button: Gen4Sprite, then: Callable) -> void:
	button.row = Gen4HeartGoldMartView.LIT
	_doing = _blinking.bind(button, then, [0])


func _blinking(_pad: Gen4Pad, button: Gen4Sprite, then: Callable, waited: Array) -> void:
	waited[0] += 1
	if waited[0] == LIT:
		button.row = Gen4HeartGoldMartView.PLAIN
	elif waited[0] == BLINKED:
		then.call()


func _back_to_list() -> void:
	_view.show_list(_first)
	_doing = _browse


func _leave() -> void:
	_board.close()
	_board = null
	_doing = Callable()
	_fade(Gen4Page.DARK, func() -> void:
		_restore()
		_fade(0, func() -> void: done = true))


func _restore() -> void:
	var shop: Gen4Surface = page.bottom
	_field_screen.brightness = Gen4Page.DARK
	_swap(_field_screen)
	shop.free()
	_view = null


func close() -> void:
	if _board != null:
		_board.close()
		_board = null
	if _view != null:
		_restore()
		page.bottom.brightness = 0


# Buying.


func _say(entry: Text, slots: Dictionary, then: Callable, area: Rect2i = Gen4HeartGoldMartView.MESSAGE) -> void: ## [param then] once it is all there.
	_printer = Gen4Printer.new(_view.message(area), Gen4Font.of(page.data, Gen4Font.MESSAGE), Gen4Text.filled(_texts[entry], slots))
	_printer.speed = Gen4Printer.SPEEDS[clampi(int(goods.state.options.get("text_speed", 1)), 0, 2)]
	_doing = _print.bind(then)


func _print(pad: Gen4Pad, then: Callable) -> void:
	_printer.step(pad)
	if _printer.pressed:
		page.sound(&"SEQ_SE_DP_SELECT")
	if _printer.call == HEARD:
		page.sound(&"SEQ_SE_DP_REGI")
	if _printer.done:
		then.call()


func _wait_for_press(then: Callable) -> void:
	_doing = func(pad: Gen4Pad) -> void:
		if pressed(pad) or pad.touched:
			then.call()


func _tell(entry: Text, then: Callable) -> void:
	_say(entry, {}, _wait_for_press.bind(then))


func _ask_for(place: int) -> void:
	match goods.refusal(place):
		Gen4MartGoods.Refusal.TOO_POOR: _tell(Text.TOO_FEW_POINTS if goods.for_athletes() else Text.TOO_POOR, _back_to_list)
		Gen4MartGoods.Refusal.SOLD_TODAY: _tell(Text.SOLD_TODAY, _back_to_list)
		Gen4MartGoods.Refusal.ALREADY_OWNED: _tell(Text.ALREADY_OWNED, _back_to_list)
		_:
			_pick(place)
			if not goods.for_athletes():
				_view.ask(place, _most)
				_say(Text.HOW_MANY, {0: goods.name_of(_item)}, func() -> void: _doing = _count, Gen4HeartGoldMartView.QUESTION)
			elif goods.fits(_item):
				_view.ask(place, 0)
				_confirm(Text.CONFIRM_ONE, {0: Gen4Records.item_text(page.data, _item, &"item_names_with_articles")})
			else:
				_tell(Text.NO_ROOM, _back_to_list)


func _count(pad: Gen4Pad) -> void:
	var button: int = _touched(pad, Gen4HeartGoldMartView.AMOUNT_BUTTONS)
	var changed: int = Gen4BagRules.change(pad, _amount, _most)
	if button >= 0 and button < BY.size():
		if _most > 1 if button % 2 == 1 else _most >= 10:
			_view.press_amount(button)
			_change(Gen4BagRules.add(_amount, _most, BY[button]))
	elif button < 0 and changed != _amount:
		_change(changed)
	elif button == BY.size() or pad.hit(PokeButton.A):
		page.sound(&"SEQ_SE_DP_SELECT")
		_blink(_view.accept, _accept)
	elif button > BY.size() or pad.hit(PokeButton.B):
		page.sound(CANCEL)
		_blink(_view.exit, _back_to_list)


func _change(amount: int) -> void:
	_amount = amount
	page.sound(TICK)
	_view.amount(_amount, _amount * goods.price(_item))


func _accept() -> void:
	_view.settle_amount()
	if goods.fits(_item, _amount):
		_confirm(Text.CONFIRM, {0: str(_amount), 1: str(_amount * goods.price(_item))})
	else:
		_amount = 0
		_tell(Text.NO_ROOM, _finish_buying)


func _confirm(entry: Text, slots: Dictionary) -> void:
	_say(entry, slots, func() -> void:
		_prompt = _view.prompt()
		_doing = _decide, Gen4HeartGoldMartView.QUESTION)


func _decide(pad: Gen4Pad) -> void:
	var chosen: int = _prompt.step(pad)
	if _prompt.heard != &"":
		page.sound(_prompt.heard)
	if chosen == Gen4List.NOTHING:
		return
	_prompt.close()
	if chosen == Gen4YesNoPrompt.NO:
		_back_to_list()
		return
	var plainly: bool = goods.kind == Gen4MartGoods.Kind.DATA_CARDS or goods.is_apricorn(_item)
	var pocket: String = page.data.gen4_names(&"pocket_names")[Gen4Bag.pocket_of(page.data, _item)]
	_say(Text.HERE_YOU_GO if plainly else Text.THANKS, {0: goods.name_of(_item, _amount), 1: pocket}, func() -> void:
		goods.buy(_place, _amount)
		_wait_for_press(_finish_buying))


func _finish_buying() -> void:
	if goods.finish(_item, _amount):
		_tell(Text.PREMIER, _back_to_list)
	else:
		_back_to_list()
