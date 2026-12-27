class_name Gen5Mart
extends Gen4MartFlow

## Buying at a counter of Unova (`scrcmd_shop.c`), once the clerk has asked what is wanted: the camera goes
## aside, the goods are chosen from, and it comes back. A tutor of the sequels ends with who is to learn.

const Text = Gen5MartView.Text
const Kind = Gen4MartGoods.Kind
const Refusal = Gen4MartGoods.Refusal
const ASIDE: Array[Vector3] = [Vector3(64, 0, -16), Vector3(64, -32, 0), Vector3(64, 0, 0), Vector3(80, -16, 0)] ## By where the player looks.
const GOES: int = 10
const COMES_BACK: int = 8
const RESULT: int = 0x400C ## Of a tutor for its script, then the move, the slot and the price.
const PAID: StringName = &"SEQ_SE_SYS_22"
const POOR: Dictionary[Kind, Text] = {Kind.ITEMS: Text.TOO_POOR, Kind.POINTS: Text.TOO_FEW_POINTS, Kind.MOVES: Text.TOO_FEW_SHARDS}
const CONFIRMS: Dictionary[Kind, Array] = {Kind.ITEMS: [Text.CONFIRM, Text.CONFIRM_MACHINE], Kind.POINTS: [Text.CONFIRM_POINTS, Text.CONFIRM_MACHINE_POINTS]}

var _field: Gen5Field
var _goods: Gen5MartGoods
var _view: Gen5MartView
var _printer: Gen5Printer
var _answers: Gen5List


func _init(over: Gen4Page, stock: Gen5MartGoods, field: Gen5Field) -> void:
	super(over, stock, {})
	_goods = stock
	_field = field
	field.camera.take()
	field.camera.aside(ASIDE[field.player.body.facing], GOES)
	_doing = _once_still.bind(_show_goods)


func _once_still(_pad: Gen4Pad, then: Callable) -> void:
	if not _field.camera.moving():
		then.call()


func _show_goods() -> void:
	_view = Gen5MartView.new(page, _goods)
	_doing = _browse


func _browse(pad: Gen4Pad) -> void:
	var chosen: int = _view.list.step(pad)
	if _view.list.moved:
		page.sound(&"SEQ_SE_SELECT1")
		_view.point()
	if chosen == Gen4List.NOTHING:
		return
	page.sound(&"SEQ_SE_CANCEL1" if pad.hit(PokeButton.B) else &"SEQ_SE_DECIDE1")
	if chosen == Gen4List.CANCEL:
		_leave()
	else:
		_ask_for(chosen)


func _leave() -> void:
	_view.close()
	_view = null
	_field.camera.go_back(COMES_BACK)
	_doing = _once_still.bind(func() -> void:
		_field.camera.give_back()
		done = true)


func _say(entry: Text, slots: Dictionary, then: Callable) -> void:
	_printer = _view.say(entry, slots, goods.state.options)
	_doing = _print.bind(then)


func _print(pad: Gen4Pad, then: Callable) -> void:
	_printer.step(pad)
	if _printer.pressed:
		page.sound(&"SEQ_SE_MESSAGE")
	if _printer.done:
		then.call()


func _back_to_goods() -> void:
	_view.close_message()
	_view.close_amount()
	_view.refresh()
	_doing = _browse


func _ask_for(place: int) -> void: ## `ShopUI_TryBuyItem`
	_pick(place)
	var price: int = goods.price(_item)
	var tutor: bool = goods.kind == Kind.MOVES
	if not tutor and not goods.fits(_item):
		_say(Text.NO_ROOM, {}, _back_to_goods)
	elif goods.refusal(place) != Refusal.NONE:
		_say(POOR[goods.kind], {0: _shards(2)} if tutor else {}, _back_to_goods)
	elif tutor or goods.move_of(_item) != 0 or _most < 2:
		_confirm(price)
	else:
		while not goods.fits(_item, _most):
			_most -= 1
		_say(Text.HOW_MANY, {0: goods.name_of(_item)}, func() -> void:
			_view.show_held(_item)
			_view.show_amount(_amount, price)
			_doing = _count)


func _shards(count: int) -> String:
	return Gen4BagRules.name_of(page.data, _goods.shard, count)


func _count(pad: Gen4Pad) -> void:
	var changed: int = Gen4BagRules.change(pad, _amount, _most)
	if changed != _amount:
		_amount = changed
		page.sound(&"SEQ_SE_SELECT1")
		_view.show_amount(_amount, goods.price(_item))
	if pad.hit(PokeButton.A):
		page.sound(&"SEQ_SE_DECIDE1")
		_confirm(goods.price(_item))
	elif pad.hit(PokeButton.B):
		page.sound(&"SEQ_SE_CANCEL1")
		_back_to_goods()


func _confirm(price: int) -> void:
	var move: int = goods.move_of(_item)
	if goods.kind == Kind.MOVES:
		_say(Text.CONFIRM_MOVE, {0: goods.name_of(_item), 1: _shards(price), 2: str(price)}, _ask)
	elif move != 0:
		_say(CONFIRMS[goods.kind][1], {0: "%02d" % Gen5Bag.machine_label(_item), 1: String(page.data.move(move)["name"]), 2: str(price)}, _ask)
	else:
		_say(CONFIRMS[goods.kind][0], {0: goods.name_of(_item), 1: str(_amount), 2: str(_amount * price)}, _ask)


func _ask() -> void:
	_view.close_amount()
	if _most < 2 and goods.kind != Kind.MOVES and goods.move_of(_item) == 0:
		_view.show_held(_item)
	_answers = _view.answers()
	_doing = _decide


func _decide(pad: Gen4Pad) -> void:
	var chosen: int = _answers.step(pad)
	if _answers.moved:
		page.sound(&"SEQ_SE_SELECT1")
	if chosen == Gen4List.NOTHING:
		return
	page.sound(&"SEQ_SE_CANCEL1" if pad.hit(PokeButton.B) else &"SEQ_SE_DECIDE1")
	drop(_answers.window)
	_answers = null
	if chosen != 0:
		_back_to_goods()
	elif goods.kind == Kind.MOVES:
		_view.close_amount()
		_say(Text.WHO_LEARNS, {}, _choose_pupil)
	else:
		_view.close_amount()
		_buy()


func _buy() -> void:
	page.sound(PAID)
	goods.buy(_place, _amount)
	_view.show_purse()
	_say(Text.THANKS, {0: goods.name_of(_item, _amount), 1: page.data.gen4_names(&"pocket_names")[Gen4Bag.pocket_of(page.data, _item)]}, func() -> void:
		if goods.finish(_item, _amount):
			_say(Text.PREMIER, {}, _back_to_goods)
		else:
			_back_to_goods())


# A tutor's pupil.


func _choose_pupil() -> void:
	_doing = Callable()
	var able: Array[int] = _goods.pupils(_item)
	var lessons: Array = range(goods.state.party.size()).map(func(slot: int) -> int: return _item if slot in able else 0)
	page.fade(0, Gen4Page.DARK, FADE, 1, func() -> void:
		_view.close()
		_view = null
		_field.camera.go_back(1)
		page.open(Gen5PartyPage.new(page.data, goods.state, {"mode": Gen4PartyPage.Mode.CHOOSE, "lessons": lessons}), func(result: Dictionary) -> void:
			_teach(int(result.get("slot", -1)) if result.get("action", &"") == &"chosen" else -1, able)))


func _teach(slot: int, able: Array[int]) -> void:
	var outcome: Gen5MartGoods.Result = Gen5MartGoods.Result.CAN_LEARN if slot in able else Gen5MartGoods.Result.CANNOT_LEARN
	var told: Array[int] = [outcome if slot >= 0 else Gen5MartGoods.Result.NOBODY, _item, maxi(slot, 0), goods.price(_item)]
	for index: int in told.size():
		goods.state.set_variable(RESULT + index, told[index])
	_field.camera.give_back()
	page.fade(Gen4Page.DARK, 0, FADE, 1, func() -> void: done = true)


func close() -> void:
	if _view != null:
		_view.close()
	_view = null
	_field = null
