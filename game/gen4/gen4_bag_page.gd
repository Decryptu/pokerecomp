class_name Gen4BagPage
extends Gen4BagFlow

## Sinnoh's bag (`applications/bag/main.c`): the START menu's, and the one that asks for something to
## give, sell, plant or cook. [method for_game] makes HeartGold's in its place, which takes and answers the same.

const Mode = Gen4BagRules.Mode
const MENU_RIGHT: int = 31 ## The menu's edges, in tiles; it grows upwards.
const MENU_BOTTOM: int = 23
const LOOPS_FROM: int = 4
const YES_NO := Vector2i(23, 13)
const YES_NO_WIDE: int = 7
const THROW_HOW_MANY: int = 52 ## Of the bag's texts.
const ROW: int = 16
const CONFIRM: StringName = &"SEQ_SE_DP_SELECT"
const TURNED: StringName = &"SEQ_SE_DP_BAG_030"
const MOVED: Array[StringName] = [&"SEQ_SE_DP_GASA01", &"SEQ_SE_DP_GASA02", &"SEQ_SE_DP_GASA03"]
const ARROW_PACE: int = 4
const PRESS_AT: int = 3 ## Steps after which a touched button sinks, and rises again.
const RELEASE_AT: int = 7

var view: Gen4BagView
var dial: Gen4BagDial
var _list: Gen4List
var _menu: Gen4Menu
var _actions: Array[StringName] = [] ## Of the menu's rows.
var _message: Gen4Window
var _count_window: Gen4Window
var _money: Gen4Window
var _tick: int = 0
var _heard: int = 0
var _next: int = 0 ## The pocket on its way, the direction it comes from and how far it is.
var _left: bool = false
var _slide: int = 0
var _touch_step: int = -1 ## Of the button of the pocket that was touched; -1 when it was the pad.
var _released: bool = false
var _let_go: bool = false


## [param request] holds `mode`, and for a mode of the field: `use`, a Callable that is given an item and answers an
## [enum Gen4ItemUse.Refusal]; `place`, where the player stands (see [method Gen4ItemUse.refusal]), for what the menu
## calls things and in the place of `use`; `limited` (the Union Room and the Colosseum), and `party` (keys passed on to
## [Gen4PartyPage]). For a patch `pocket` ([constant Gen4Bag.Pocket.ITEMS] for mulch, else berries), and for the
## cooks `poffins`, how many there are. The boxes name the `pockets` they show, and nobody remembers where that bag was left.
static func for_game(game_data: GameData, game_state: Gen4State, request: Dictionary = {}) -> Gen4Page:
	return Gen4HeartGoldBagPage.new(game_data, game_state, request) if Gen4BagRules.is_heartgold(game_data) else Gen4BagPage.new(game_data, game_state, request)


func _init(game_data: GameData, game_state: Gen4State, request: Dictionary = {}) -> void:
	super(game_data, game_state, request)
	pockets = how.get("pockets", [how.get("pocket", Gen4Bag.Pocket.BERRIES)] if mode == Mode.GARDEN else Gen4BagRules.POCKETS.get(mode, Gen4BagRules.ALL_POCKETS))
	if how.has("pockets"):
		_memory = {}
	pocket = maxi(pockets.find(int(_memory.get("pocket", 0))), 0)
	view = Gen4BagView.new(data, state, top, pockets)
	dial = Gen4BagDial.new(self, pockets)
	view.show_pocket(pocket)
	view.frame_pocket(pocket)
	dial.draw()
	_open_list(true)
	view.pocket_frame.visible = mode != Mode.BERRY and mode != Mode.BERRY_LINK
	if how.has("poffins"):
		view.poffins(view.box(Gen4BagView.POFFINS, false), int(how["poffins"]))
	_doing = _choose
	_come_back()


func step(pad: Gen4Pad) -> void:
	if not fading():
		pad.repeat_every(REPEAT)
		_doing.call(pad)
	dial.step()
	top.step_sprites()


func _place() -> Vector2i: ## The scroll and the cursor's place in the open pocket.
	var kept: Array = (_memory.get("places", {}) as Dictionary).get(str(pockets[pocket]), [0, 1])
	return Vector2i(int(kept[0]), maxi(int(kept[1]), 1))


func _keep_place() -> void: ## `SaveCursorPosition`
	_memory.get_or_add("places", {})[str(pockets[pocket])] = [_list.top, _list.at]
	_memory["pocket"] = int(pockets[pocket])


func _open_list(describing: bool) -> void:
	_list = view.list(pockets[pocket], _place(), mode != Mode.BERRY_LINK)
	_keep_place()
	view.highlight.visible = true
	_follow(describing)


func _follow(describing: bool = true) -> void: ## The bar, the text and the picture go with the cursor.
	view.highlight.position.y = 24 + ROW * (_list.at - 1)
	view.bar.position.y = 16 + ROW * (_list.at - 1)
	if describing:
		view.describe_item(_item_at(_list.value()))


func _item_at(index: int) -> int:
	return 0 if index < 0 else int(Gen4Bag.contents(state, pockets[pocket])[index][0])


func _move_list(by: int) -> bool: ## Whether it could.
	_list.move(by)
	if not _list.moved:
		return false
	sound(MOVED[_heard])
	_heard = (_heard + 1) % MOVED.size()
	if not dial.touching or not view.bag.playing:
		view.bag.play(8 + int(pockets[pocket]), true)
	_keep_place()
	_follow(view.moving < 0)
	return true


func _scroll_list(pad: Gen4Pad) -> bool: ## By the dial, which leaves nothing else to be heard.
	var way: int = dial.scrolled(pad, Gen4BagDial.LIST_TURN)
	if way != 0 and not _move_list(-way):
		dial.stop()
	return way != 0 or dial.touching


func _list_input(pad: Gen4Pad) -> int: ## `ProcessItemListMenuInput`
	var chosen: int = Gen4List.NOTHING
	var way: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		chosen = _list.step(pad)
	elif way != 0 and _move_list(way):
		dial.turn(-way * Gen4BagDial.LIST_TURN)
	if chosen == Gen4List.NOTHING and dial.button_hit(pad):
		chosen = _list.value()
	return chosen


func _choose(pad: Gen4Pad) -> void: ## `ProcessItemListInput_Normal`, and those of the other modes.
	_step_arrows()
	if _scroll_list(pad) or _turn_pocket(pad):
		return
	if pad.hit(PokeButton.SELECT) and _can_move():
		sound(CONFIRM)
		_start_moving()
		return
	var chosen: int = _list_input(pad)
	if chosen == Gen4List.NOTHING or chosen == Gen4List.CANCEL and mode == Mode.BERRY_LINK:
		return
	sound(CONFIRM)
	if chosen == Gen4List.CANCEL:
		_close_bag()
		return
	item = _item_at(chosen)
	_most = int(Gen4Bag.contents(state, pockets[pocket])[chosen][1])
	match mode:
		Mode.GIVE:
			_give()
		Mode.SELL:
			_ask_to_sell()
		Mode.GARDEN:
			_plant()
		_:
			view.light(true)
			_open_menu()


func _step_arrows() -> void: ## `StepPocketSelectorArrowsAnim`: out for two of its beats, back for the next two.
	if _tick % ARROW_PACE == 0:
		var out: int = 1 if _tick / ARROW_PACE < 2 else -1
		view.arrows[0].position.x -= out
		view.arrows[1].position.x += out
	_tick = (_tick + 1) % (ARROW_PACE * 4)


func _give() -> void: ## `ProcessItemListInput_GiveToMon`
	if Gen4BagRules.can_part_with(data, item):
		_leave_with(&"give")
		return
	view.light(true)
	_tell(line(Entry.CANNOT_HOLD, {0: _name()}), _back_to_list)


func _plant() -> void: ## `ProcessItemListInput_Gardening`: only mulch goes from the first pocket.
	if int(pockets[pocket]) == Gen4Bag.Pocket.ITEMS and Gen4ItemUse.kind(data, item) != &"mulch":
		view.light(true)
		_tell(Gen4ItemUse.refusal_text(data, state, Gen4ItemUse.Refusal.NOT_NOW), _back_to_list)
		return
	_leave_with(&"use")


# The pockets.


func _turn_pocket(pad: Gen4Pad) -> bool: ## `CheckPocketChange_DPad` and `CheckPocketChange_Touch`
	if pockets.size() == 1:
		return false
	var way: int = int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT))
	var touched: int = dial.pocket_at(pad.touch) if pad.touched else -1
	if way == 0 and touched < 0:
		return false
	_next = posmod(pocket + way, pockets.size()) if way != 0 else touched
	_left = way < 0 if way != 0 else touched < pocket
	_touch_step = -1 if way != 0 else 0
	_released = way != 0
	_let_go = false
	if way != 0:
		sound(TURNED)
	if _next == pocket:
		_slide = Gen4BagView.SLIDE + 1
	else:
		_close_pocket()
	view.slide_pocket(_next)
	_doing = _switch
	return true


func _close_pocket() -> void: ## `SetupPocketSwitch`
	_slide = 0
	view.list_window.fill(0)
	view.description.fill(0)
	view.highlight.visible = false
	view.icon.visible = false
	view.pocket_icon(pocket, false)
	dial.pocket_button(pocket, 0)


func _switch(pad: Gen4Pad) -> void: ## `DoPocketSwitch`: another button or another press changes where it goes to.
	var under: int = dial.pocket_at(pad.touch) if pad.down else -1
	_let_go = _let_go or not pad.down
	_released = _released or under != _next
	var way: int = int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT))
	if way != 0:
		sound(TURNED)
		_retarget(posmod(_next + way, pockets.size()), way < 0)
		_touch_step = -1
		_let_go = true
		_released = true
	elif _let_go and under >= 0:
		if under != _next:
			_retarget(under, under < _next)
		_touch_step = 0
		_released = false
		_let_go = false
	var slid: bool = _step_names()
	var pressed: bool = _step_touched()
	if view.step_slide() and slid and pressed and _released:
		if _touch_step >= 0:
			dial.pocket_button(_next, 1)
		view.icon.visible = true
		_doing = _choose


func _retarget(to: int, left: bool) -> void:
	view.bag.play(int(pockets[_next]), true)
	view.list_window.fill(0)
	view.description.fill(0)
	view.highlight.visible = false
	view.icon.visible = false
	view.pocket_icon(_next, false)
	dial.pocket_button(_next, 0)
	pocket = _next
	_next = to
	_left = left
	_slide = 0
	view.slide_pocket(to)


func _step_names() -> bool: ## `StepPocketSelectorAnim`
	if _slide > Gen4BagView.SLIDE:
		return true
	_slide += 1
	if _slide <= Gen4BagView.SLIDE:
		view.pocket_names(pocket, _next, _slide, _left)
		return false
	pocket = _next
	view.show_pocket(pocket)
	_open_list(true)
	return true


func _step_touched() -> bool: ## `StepPocketSwitchPressedButtonAnim`
	if _touch_step < 0 or _touch_step > RELEASE_AT:
		return true
	if _touch_step == PRESS_AT:
		dial.press_pocket(_next)
	_touch_step += 1
	return _touch_step > RELEASE_AT


# Moving an item to another place.


func _can_move() -> bool: ## `CanMoveSelectedEntry`
	return mode == Mode.FIELD and _list.value() != Gen4List.CANCEL and pockets[pocket] not in [Gen4Bag.Pocket.BERRIES, Gen4Bag.Pocket.MACHINES]


func _start_moving() -> void:
	view.moving = _list.value()
	view.describe(line(Entry.MOVE_WHERE, {0: data.item(_item_at(view.moving))["name"]}))
	_show_moving(true)
	_list.draw()
	_doing = _move


func _show_moving(on: bool) -> void: ## `SwitchSpritesForSorting`
	view.highlight.visible = not on
	view.bar.visible = on
	for arrow: Gen4Sprite in view.arrows:
		arrow.visible = not on and pockets.size() > 1


func _move(pad: Gen4Pad) -> void: ## `ProcessItemListInput_MovingItem`
	if _scroll_list(pad):
		return
	var drop: bool = pad.hit(PokeButton.SELECT) or dial.button_hit(pad)
	var chosen: int = Gen4List.NOTHING if drop else _list_input(pad)
	if not drop and chosen == Gen4List.NOTHING:
		return
	sound(CONFIRM)
	var from: int = view.moving
	var to: int = _list.index() - 1
	if (drop or pad.hit(PokeButton.A)) and to != from and to != from + 1:
		Gen4BagRules.move_item(Gen4Bag.contents(state, pockets[pocket]), from, to)
	if from < to:
		_list.at -= 1
	_keep_place()
	view.moving = -1
	_show_moving(false)
	_open_list(true)
	_doing = _choose


# The menu of an item.


func _open_menu() -> void: ## `MakeItemActionsMenu`
	_actions = Gen4BagRules.actions(data, state, item, mode, how)
	var rows: Array = []
	for action: StringName in _actions:
		rows.append([texts[verb(action)], rows.size()])
	var berries: bool = pockets[pocket] == Gen4Bag.Pocket.BERRIES
	var wide: int = 8 if berries else 7
	_menu = Gen4Menu.open(top, data, 0, rows, Vector2i(MENU_RIGHT - wide, MENU_BOTTOM - rows.size() * 2), wide)
	_menu.colour_from(top, Gen4BagView.TEXT_ROW)
	_menu.text_x = 8
	_menu.loop = rows.size() >= LOOPS_FROM
	_menu.draw()
	view.description.fill(0)
	if pockets[pocket] == Gen4Bag.Pocket.MACHINES:
		view.machine(item)
	else:
		_message = view.say(Gen4BagView.NARROW if berries else Gen4BagView.SHORT, line(Entry.SELECTED, {0: _name(), 8: _name()}))
	_doing = _pick


func _menu_input(pad: Gen4Pad) -> int: ## By the pad or the dial, whose button is A.
	var way: int = dial.scrolled(pad, Gen4BagDial.MENU_TURN)
	if way != 0:
		var before: int = _menu.at
		_menu._move(Vector2i(0, -way))
		if _menu.at == before:
			dial.stop()
		else:
			sound(CONFIRM)
	if way != 0 or dial.touching:
		return Gen4Menu.NOTHING
	var was: int = _menu.at
	var chosen: int = _menu.step(pad)
	if chosen == Gen4Menu.NOTHING and dial.button_hit(pad):
		_menu.heard = true
		chosen = _menu.value()
	if _menu.heard:
		sound(CONFIRM)
	if _menu.at != was:
		dial.turn(Gen4BagDial.MENU_TURN if pad.hit(PokeButton.UP) else -Gen4BagDial.MENU_TURN)
	return chosen


func _pick(pad: Gen4Pad) -> void: ## `ProcessMenuInput_SelectAction`
	var chosen: int = _menu_input(pad)
	if chosen == Gen4Menu.NOTHING:
		return
	_close_menu()
	var action: StringName = &"cancel" if chosen == Gen4Menu.CANCEL else _actions[chosen]
	match action:
		&"use", &"walk", &"open", &"plant", &"check":
			_use()
		&"give":
			_give_to_party()
		&"tag", &"confirm":
			_leave_with({&"tag": &"tag", &"confirm": &"use"}[action])
		&"trash":
			_ask_to_trash()
		_:
			if action == &"register":
				Gen4BagRules.register(data, state, item)
			elif action == &"deselect":
				Gen4BagRules.deselect(state, item)
			_back_to_list()


func _close_menu() -> void: ## `BagUI_CloseItemActionsMenu`
	_menu.close()
	_close_message()
	view.close_machine()
	view.describe_item(item)


func _close_message() -> void:
	view.close_box(_message)
	_message = null
	_printer = null


func _back_to_list() -> void:
	_close_message()
	view.close_box(_money)
	_money = null
	item = 0
	view.show_item(true)
	view.light(false)
	_open_list(true)
	_doing = _choose


# Messages.


func _message_box() -> Gen4Window:
	if _message == null or _message.tiles != Gen4BagView.WIDE.size:
		_close_message()
		_message = view.box(Gen4BagView.WIDE)
	_message.fill(_message.paper)
	return _message


func _open_question() -> void:
	_menu = Gen4Menu.yes_no(top, data, 0, YES_NO, YES_NO_WIDE)
	_menu.colour_from(top, Gen4BagView.TEXT_ROW)


func _hear_question(pad: Gen4Pad) -> int:
	var chosen: int = _menu_input(pad)
	if chosen != Gen4Menu.NOTHING:
		_menu.close()
	return chosen if chosen in [1, Gen4Menu.NOTHING] else 0


func _come_back() -> void:
	_appear(top, bottom)


# Amounts.


func _step_count(pad: Gen4Pad) -> bool: ## True when it changed.
	var before: int = _count
	var way: int = dial.scrolled(pad, Gen4BagDial.MENU_TURN)
	if way != 0:
		_count = posmod(_count - 1 + way, _most) + 1
	elif not dial.touching:
		_count = Gen4BagRules.change(pad, _count, _most)
		if _count != before:
			dial.turn(Gen4BagDial.MENU_TURN if pad.again(PokeButton.UP) or pad.again(PokeButton.RIGHT) else -Gen4BagDial.MENU_TURN)
	if _count == before:
		return false
	sound(AMOUNT)
	return true


func _count_settled(pad: Gen4Pad) -> int: ## 1 when the amount was taken, 0 when it was given up, -1 before that.
	if dial.touching:
		return -1
	if dial.button_hit(pad):
		return 1
	if pad.hit(PokeButton.A):
		sound(CONFIRM)
		return 1
	if pad.hit(PokeButton.B):
		sound(CONFIRM)
		return 0
	return -1


func _close_count() -> void:
	view.close_box(_count_window)
	_count_window = null
	view.count_arrows([])


func _ask_to_trash() -> void: ## `ItemActionFunc_Trash`
	_count = 1
	if _most == 1:
		_confirm_trash()
		return
	_message = view.say(Gen4BagView.SHORT, Gen4Text.filled(texts[THROW_HOW_MANY], {0: _name()}))
	_count_window = view.box(Gen4BagView.TRASH_COUNT, false)
	view.trash_count(_count_window, _count)
	view.count_arrows(Gen4BagView.TRASH_ARROWS)
	_doing = _count_trash


func _count_trash(pad: Gen4Pad) -> void: ## `ProcessItemCountInput_TrashCount`
	if _step_count(pad):
		view.trash_count(_count_window, _count)
		return
	var settled: int = _count_settled(pad)
	if settled < 0:
		return
	_close_count()
	if settled == 1:
		_confirm_trash()
	else:
		_back_to_list()


func _trashed(pad: Gen4Pad) -> void:
	super(pad)
	_open_list(false)
	view.description.fill(0)


# Selling.


func _ask_to_sell() -> void: ## `ProcessItemListInput_SellItems`
	view.light(true)
	_money = view.box(Gen4BagView.MONEY, false)
	view.money(_money)
	_count = 1
	if Gen4BagRules.price(data, item) == 0:
		_tell(line(Entry.CANNOT_BUY, {0: _name()}), _back_to_list)
		return
	if _most == 1:
		_offer()
		return
	_most = mini(_most, Gen4BagRules.MOST_SOLD)
	_say(line(Entry.SELL_HOW_MANY, {0: _name()}), _open_sale)


func _open_sale(_pad: Gen4Pad) -> void:
	_count_window = view.box(Gen4BagView.SELL_COUNT, false)
	view.sell_count(_count_window, _count, Gen4BagRules.price(data, item))
	view.count_arrows(Gen4BagView.SELL_ARROWS)
	_doing = _count_sale


func _count_sale(pad: Gen4Pad) -> void: ## `ProcessItemCountInput_SellCount`
	if _step_count(pad):
		view.sell_count(_count_window, _count, Gen4BagRules.price(data, item))
		return
	var settled: int = _count_settled(pad)
	if settled < 0:
		return
	_close_count()
	if settled == 1:
		_offer()
	else:
		_back_to_list()


func _handed_over(pad: Gen4Pad) -> void:
	super(pad)
	view.money(_money)
	_open_list(false)
	view.description.fill(0)
