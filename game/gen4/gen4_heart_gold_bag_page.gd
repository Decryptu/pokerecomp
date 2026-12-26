class_name Gen4HeartGoldBagPage
extends Gen4BagFlow

## HeartGold's bag (`application/bag/bag_app_main.c`): six items a page on the touch screen, which the pen and
## the pad both work. Takes and answers the same as [Gen4BagPage], whose [method Gen4BagPage.for_game] opens it.

const Mode = Gen4BagRules.Mode
const Spot = Gen4HeartGoldBagButtons.Spot
const Layout = Gen4HeartGoldBagButtons.Layout
const PAGE: int = Gen4HeartGoldBagButtons.PAGE
const WAYS: Array[int] = [PokeButton.UP, PokeButton.DOWN, PokeButton.LEFT, PokeButton.RIGHT]
const HERE: int = 17 ## The tab of the open pocket.
const ROADS: Array = [ ## `sMainListDPadDestinations`: where each of [constant WAYS] leads from a place of the cursor.
	[12, 8, 7, 1], [12, 8, 0, 2], [12, 8, 1, 3], [12, 8, 2, 4], [16, 9, 3, 5], [16, 9, 4, 6], [16, 9, 5, 7], [16, 9, 6, 0],
	[HERE, 10, 14, 9], [HERE, 11, 8, 15], [8, 12, 14, 11], [9, 13, 10, 15], [10, HERE, 14, 13], [11, 16, 12, 15],
	[12, HERE, 16, 16], [12, HERE, 16, 16], [13, HERE, 16, 16],
]
const MOVE_ROADS: Array = [[4, 2, 6, 1], [8, 3, 0, 7], [0, 4, 6, 3], [1, 5, 2, 7], [2, 0, 6, 5], [3, 8, 4, 7], [4, 0, 8, 8], [4, 0, 8, 8], [5, 1, 8, 8]] ## From an item, a page button and the way out.
const MENU_ROADS: Array = [[2, 2, 1, 1], [3, 3, 0, 0], [0, 0, 4, 3], [1, 1, 2, 4], [4, 4, 3, 2]]
const TABS: Array[Rect2i] = [
	Rect2i(0, 0, 32, 32), Rect2i(32, 0, 32, 32), Rect2i(64, 0, 32, 32), Rect2i(96, 0, 32, 32), Rect2i(128, 0, 32, 32), Rect2i(160, 0, 32, 32), Rect2i(192, 0, 32, 32),
	Rect2i(224, 0, 32, 32),
]
const PLACES: Array[Rect2i] = [ ## The items, the page buttons and the way out.
	Rect2i(0, 32, 128, 42), Rect2i(128, 32, 128, 42), Rect2i(0, 74, 128, 44), Rect2i(128, 74, 128, 44), Rect2i(0, 118, 128, 36), Rect2i(128, 118, 128, 36),
	Rect2i(0, 168, 40, 24), Rect2i(40, 168, 40, 24), Rect2i(192, 168, 64, 24),
]
const OPTIONS: Array[Rect2i] = [Rect2i(0, 128, 94, 32), Rect2i(96, 128, 96, 32), Rect2i(0, 160, 94, 32), Rect2i(96, 160, 96, 32), Rect2i(192, 168, 64, 24)]
const ARROW := Vector2i(32, 24)
const ARROWS: Array[Vector2i] = [Vector2i(120, 88), Vector2i(120, 136)] ## The first one up and the first one down.
const ACCEPT := Rect2i(96, 168, 78, 24)
const REFUSE := Rect2i(178, 168, 78, 24)
const MOVE_PAGES: int = 6 ## Of the places while an item is moved: the two page buttons, and the way out.
const MOVE_EXIT: int = 8
const EXIT_OPTION: int = 4
const ONLY_TWO: int = 103 ## Of the bag's texts.
const NOT_IN_POTS: int = 106
const TRASH_PLACES: int = 3 ## Digits.
const SALE_PLACES: int = 2
const SHUTTER: int = 8 ## `FADE_TYPE_CAMERA_SHUTTER_CLOSE`
const UNLIT_AT: int = 4 ## Steps into a pressed button's flash.
const FLASHED_AT: int = 6
const CHOSEN: StringName = &"SEQ_SE_DP_SELECT"
const CANCELLED: StringName = &"SEQ_SE_GS_GEARCANCEL"
const EMPTY: StringName = &"SEQ_SE_DP_BOX03"

var view: Gen4HeartGoldBagView
var buttons: Gen4HeartGoldBagButtons
var _at: int = Spot.ITEMS
var _scroll: int = 0
var _option: int = 0
var _actions: Array[StringName] = []
var _moving: int = -1 ## Index of the item that is moved.
var _drop_at: int = 0
var _question: Gen4YesNoPrompt
var _box: Rect2i = Gen4HeartGoldBagButtons.MESSAGE
var _tick: int = 0
var _closing: bool = false


func _init(game_data: GameData, game_state: Gen4State, request: Dictionary = {}) -> void:
	super(game_data, game_state, request)
	pockets = how.get("pockets", [how.get("pocket", Gen4Bag.Pocket.BERRIES)] if mode == Mode.GARDEN else Gen4BagRules.ALL_POCKETS)
	if how.has("pockets"):
		_memory = {}
	pocket = maxi(pockets.find(int(_memory.get("pocket", 0))), 0)
	buttons = Gen4HeartGoldBagButtons.new(data, state, bottom, pockets)
	view = Gen4HeartGoldBagView.new(data, top, state.gender, pockets[pocket])
	_enter()


func _enter() -> void: ## `Bag_Init`, from the place that was kept.
	_scroll = clampi(_place().x, 0, _last_page())
	_at = Spot.ITEMS + _place().y
	_back_to_list()
	_appear(bottom, top)


func _come_back() -> void:
	view.model.enter(pockets[pocket])
	_enter()


func step(pad: Gen4Pad) -> void:
	if not fading():
		pad.repeat_every(REPEAT)
		_doing.call(pad)
	elif _closing:
		bottom.brightness = Gen4Wipe.brightness(0, DARK, mini(_fade_step + 1, _fade_steps), _fade_steps)
	bottom.step_sprites()
	view.model.step()


func _disappear(then: Callable) -> void: ## HeartGold's `App_StartScreenFade`: a shutter above while it gets dark below.
	_closing = true
	wipe(true, SHUTTER, 6, 1, false, func() -> void:
		_closing = false
		then.call(), [top] as Array[Gen4Surface])


# The open pocket.


func _place(type: int = pockets[pocket]) -> Vector2i: ## The scroll and the place on the page that were kept.
	var kept: Array = (_memory.get("places", {}) as Dictionary).get(str(type), [0, 0])
	return Vector2i(int(kept[0]), int(kept[1]))


func _keep_place() -> void:
	var at: int = _at - Spot.ITEMS if _on_item(_at) else _place().y
	_memory.get_or_add("places", {})[str(pockets[pocket])] = [_scroll, at]
	_memory["pocket"] = int(pockets[pocket])


static func _on_item(spot: int) -> bool:
	return spot >= Spot.ITEMS and spot < Spot.PAGE_LEFT


func _last_page() -> int: ## Where it starts.
	return maxi(contents().size() - 1, 0) / PAGE * PAGE


func _shown() -> int:
	return clampi(contents().size() - _scroll, 0, PAGE)


func _draw_page() -> void: ## `BagApp_DrawPocketPage_NormalMode`
	buttons.lay_out(Layout.ITEMS, _shown())
	buttons.names(contents(), _scroll, pockets[pocket])
	buttons.page_number(contents().size(), _scroll)
	buttons.icons(contents(), _scroll)


func _describe() -> void: ## `BagApp_UpdateDescriptionOnTopScreen`
	if _at < Spot.ITEMS:
		view.describe_pocket(_at)
	elif _on_item(_at) and _index() < contents().size():
		view.describe(data.item(contents()[_index()][0])["description"])
	else:
		view.describe("")


func _index() -> int: ## In the pocket, of what the cursor is on.
	return _scroll + _at - Spot.ITEMS


func _back_to_list() -> void: ## `BagApp_DrawDefaultLayout`
	buttons.close_message()
	buttons.close_choice()
	view.close_machine()
	_draw_page()
	buttons.colour(pockets[pocket])
	buttons.show_exit(true)
	buttons.point(_at)
	_describe()
	_keep_place()
	_box = Gen4HeartGoldBagButtons.MESSAGE
	item = 0
	_doing = _choose


func _choose(pad: Gen4Pad) -> void: ## `BagAppMainTask_HandleInput_Normal`, and those of giving and of selling.
	var way: int = WAYS.find_custom(pad.again)
	if way >= 0:
		var to: int = _beside(way)
		if to in [Spot.PAGE_LEFT, Spot.PAGE_RIGHT]:
			_act(to, false)
			return
		if to != _at:
			_stand(to)
	elif pad.hit(PokeButton.L) or pad.hit(PokeButton.R):
		var to: int = _neighbour(pockets[pocket], -1 if pad.hit(PokeButton.L) else 1)
		if _at < Spot.ITEMS and mode != Mode.GIVE:
			_at = to
			buttons.point(to)
		_act(to, false)
		return
	var touched: int = _touched(pad, TABS + PLACES)
	if touched >= 0:
		_follow_pen(touched)
		_act(touched, true)
	elif pad.hit(PokeButton.A):
		_act(_at, false)
	elif pad.hit(PokeButton.B):
		_act(Spot.CANCEL, false)


static func _touched(pad: Gen4Pad, areas: Array[Rect2i]) -> int:
	return areas.find_custom(pad.touched_in)


func _beside(way: int) -> int:
	if way >= 2 and _at < Spot.ITEMS:
		return _neighbour(_at, -1 if way == 2 else 1)
	if way >= 2 and _at == Spot.CANCEL:
		return _at
	var to: int = ROADS[_at][way]
	return pockets[pocket] if to == HERE else to


func _neighbour(tab: int, by: int) -> int: ## `BagApp_GetPocketNeighbor`: the next tab there is.
	for _each: int in TABS.size():
		tab = wrapi(tab + by, 0, TABS.size())
		if tab in pockets:
			break
	return tab


func _stand(spot: int) -> void:
	_at = spot
	sound(CHOSEN)
	buttons.point(spot)
	_keep_place()
	_describe()


func _follow_pen(spot: int) -> void: ## The cursor goes to what was touched, but for the page buttons, and from an item to a tab.
	if spot in [Spot.PAGE_LEFT, Spot.PAGE_RIGHT] or spot < Spot.ITEMS and (_on_item(_at) or spot not in pockets):
		return
	_at = spot
	buttons.point(spot)
	_keep_place()


func _act(spot: int, by_touch: bool) -> void: ## `BagApp_HandleCursorAction`
	if spot < Spot.ITEMS:
		_open_pocket(pockets.find(spot), by_touch)
	elif _on_item(spot):
		_pick()
	elif spot == Spot.CANCEL:
		sound(CANCELLED)
		_flash(buttons.exit, _close_bag)
	elif contents().size() > PAGE:
		_press_page(spot - Spot.PAGE_LEFT)


func _open_pocket(to: int, by_touch: bool) -> void:
	if to < 0 or to == pocket and not by_touch:
		return
	pocket = to
	_scroll = clampi(_place().x, 0, _last_page())
	_draw_page()
	buttons.colour(pockets[pocket])
	sound(CHOSEN)
	_describe()
	_keep_place()
	view.model.show_pocket(pockets[pocket])


func _press_page(side: int) -> void:
	sound(CHOSEN)
	_flash(buttons.pages[side], _turn_page.bind(side))


func _turn_page(side: int) -> void: ## `BagAppMainTask_TurnPocketPage`
	if side == 1:
		_scroll = _scroll + PAGE if _scroll + PAGE < contents().size() else 0
	else:
		_scroll = _scroll - PAGE if _scroll >= PAGE else _last_page()
	_keep_place()
	if _moving >= 0:
		_draw_moving()
		buttons.point_moving(Spot.ITEMS + _drop_at, _scroll + _drop_at, _moving, contents().size())
		_doing = _move
	else:
		_draw_page()
		_describe()
		_doing = _choose


func _pick() -> void:
	_describe()
	if _index() >= contents().size():
		return
	item = contents()[_index()][0]
	sound(CHOSEN)
	match mode:
		Mode.GIVE when not Gen4BagRules.can_hold(data, item):
			_tell(line(Entry.CANNOT_HOLD, {0: _name()}), _back_to_list)
		Mode.GIVE:
			_play_out(Gen4HeartGoldBagButtons.CHOOSE, _leave_with.bind(&"give"))
		Mode.SELL:
			_play_out(Gen4HeartGoldBagButtons.CHOOSE, _begin_sale)
		_:
			_play_out(Gen4HeartGoldBagButtons.CHOOSE, _open_menu)


# What a press shows before anything comes of it (`BagAppMainTask_RunSpriteAnimTransition`).


func _flash(sprite: Gen4Sprite, then: Callable) -> void:
	_tick = 0
	_doing = _step_flash.bind(sprite, then)


func _step_flash(_pad: Gen4Pad, sprite: Gen4Sprite, then: Callable) -> void:
	if _tick == 0:
		sprite.row = Gen4HeartGoldBagButtons.LIT
	elif _tick == UNLIT_AT:
		sprite.row = Gen4HeartGoldBagButtons.COMMON
	elif _tick == FLASHED_AT:
		_doing = _go_on.bind(then)
	_tick += 1


func _play_out(sequence: int, then: Callable) -> void: ## By the cursor.
	buttons.cursor.play(sequence, true)
	_doing = _step_cursor.bind(then)


func _step_cursor(_pad: Gen4Pad, then: Callable) -> void:
	if buttons.cursor.finished():
		_doing = _go_on.bind(then)


func _go_on(_pad: Gen4Pad, then: Callable) -> void:
	then.call()


# The menu of an item.


func _open_menu() -> void: ## `BagAppMainTask_OpenContextMenu`
	buttons.lay_out(Layout.MENU)
	buttons.choose(_at - Spot.ITEMS, contents()[_index()], pockets[pocket])
	if pockets[pocket] == Gen4Bag.Pocket.MACHINES:
		view.machine(item)
	var refused: bool = mode == Mode.GARDEN and not Gen4BagRules.for_pots(data, item)
	buttons.note(Gen4Text.filled(texts[NOT_IN_POTS], {0: _name()}) if refused else line(Entry.SELECTED, {0: _name()}))
	_actions = Gen4BagRules.buttons(data, state, item, mode, how)
	buttons.show_options(_actions.map(func(action: StringName) -> String: return "" if action == &"" else texts[verb(action)]))
	_point_option(0)
	_doing = _choose_option


func _point_option(to: int) -> void:
	_option = to
	buttons.point(Spot.CANCEL if to == EXIT_OPTION else Spot.MENU + to)


func _choose_option(pad: Gen4Pad) -> void: ## `BagApp_ContextMenu_HandleInput`
	var way: int = WAYS.find_custom(pad.hit)
	if way >= 0:
		_point_option(MENU_ROADS[_option][way])
		sound(CHOSEN)
		return
	var touched: int = _touched(pad, OPTIONS)
	if touched >= 0:
		_point_option(touched)
	elif pad.hit(PokeButton.B) or pad.hit(PokeButton.A) and _option == EXIT_OPTION:
		_leave_menu(CANCELLED if pad.hit(PokeButton.B) else CHOSEN)
		return
	elif not pad.hit(PokeButton.A):
		return
	if _option == EXIT_OPTION:
		_leave_menu(CANCELLED)
	elif _actions[_option] != &"":
		sound(CHOSEN)
		_flash(buttons.options[_option], _do.bind(_actions[_option]))


func _leave_menu(heard: StringName) -> void:
	sound(heard)
	_flash(buttons.exit, _back_to_list)


func _do(action: StringName) -> void: ## `BagAppMainTask_RunContextMenuAction`
	buttons.hide_options()
	match action:
		&"move":
			_begin_move()
		&"trash":
			_begin_trash()
		&"deselect":
			Gen4BagRules.deselect(state, item)
			_back_to_list()
		&"register":
			_register()
		&"give":
			_put_away()
			_give_to_party()
		_:
			_put_away()
			if mode == Mode.GARDEN:
				_leave_with(&"use")
			else:
				_use()


func _register() -> void: ## `BagApp_ItemContextMenu_Register`
	if Gen4BagRules.register(data, state, item):
		_back_to_list()
		return
	_put_away()
	_tell(texts[ONLY_TWO], _back_to_list)


func _put_away() -> void:
	buttons.show_exit(false)
	buttons.cursor.visible = false


# Messages.


func _message_box() -> Gen4Window:
	return buttons.message(_box)


func _open_question() -> void: ## `BagApp_CreateYesNoPrompt`
	_question = buttons.question()


func _hear_question(pad: Gen4Pad) -> int:
	var chosen: int = _question.step(pad)
	if _question.heard != &"":
		sound(_question.heard)
	if chosen != Gen4List.NOTHING:
		_question.close()
	return chosen


func _used_here(spent: bool) -> void: ## `BagApp_DepleteItemAfterUse`
	if spent:
		Gen4Bag.remove(data, state, item)
	if _index() > contents().size():
		_scroll = _last_page()
	_back_to_list()


# Moving an item to another place.


func _begin_move() -> void: ## `BagApp_TransitionDrawStateToMoveItemMode`
	_moving = _index()
	_drop_at = _at - Spot.ITEMS
	buttons.note(line(Entry.MOVE_WHERE, {0: _name()}))
	buttons.close_choice()
	_draw_moving()
	buttons.point(_at)
	_doing = _move


func _draw_moving() -> void: ## `BagApp_DrawPocketPage_MoveItemMode`
	var place: int = _moving - _scroll
	buttons.lay_out(Layout.MOVE, _shown(), place if place >= 0 and place < PAGE else -1)
	buttons.names(contents(), _scroll, pockets[pocket], _moving)
	buttons.page_number(contents().size(), _scroll)
	buttons.icons(contents(), _scroll, _moving)


func _move(pad: Gen4Pad) -> void: ## `BagAppMainTask_MoveItem`
	var way: int = WAYS.find_custom(pad.hit)
	var to: int = _drop_at if way < 0 else int(MOVE_ROADS[_drop_at][way])
	var pressed: int = _touched(pad, PLACES)
	if pressed >= 0 or to >= MOVE_PAGES and to < MOVE_EXIT:
		to = pressed if pressed >= 0 else to
		pressed = to
	if to != _drop_at and (to < MOVE_PAGES or to == MOVE_EXIT):
		_drop_at = to
		buttons.point_moving(Spot.CANCEL if to == MOVE_EXIT else Spot.ITEMS + to, _scroll + to, _moving, contents().size())
		if pressed < 0:
			sound(CHOSEN)
	if pressed < 0 and pad.hit(PokeButton.A):
		pressed = _drop_at
	if pad.hit(PokeButton.B) or pressed == MOVE_EXIT:
		sound(CANCELLED)
		_scroll = _moving / PAGE * PAGE
		_flash(buttons.exit, _end_move)
	elif pressed >= MOVE_PAGES:
		if contents().size() > PAGE:
			_press_page(pressed - MOVE_PAGES)
	elif pressed >= 0:
		_drop(pressed)


func _drop(place: int) -> void:
	if place >= _shown():
		sound(EMPTY)
		return
	sound(CHOSEN)
	_play_out(Gen4HeartGoldBagButtons.CHOOSE if _scroll + place == _moving else Gen4HeartGoldBagButtons.DROP, _apply_move)


func _apply_move() -> void: ## `MoveItemSlotInList`
	var to: int = _scroll + _drop_at
	if to != _moving:
		contents().insert(to, contents().pop_at(_moving))
		_at = Spot.ITEMS + _drop_at
	_end_move()


func _end_move() -> void:
	_moving = -1
	_back_to_list()


# Amounts.


func _begin_trash() -> void: ## `BagApp_ItemContextMenu_Trash`
	_count = 1
	_most = contents()[_index()][1]
	buttons.cursor.visible = false
	if _most == 1:
		buttons.show_exit(false)
		_confirm_trash()
		return
	buttons.lay_out(Layout.TRASH)
	buttons.show_amounts(TRASH_PLACES, _most, texts[verb(&"trash")])
	buttons.amount(_count, TRASH_PLACES)
	_doing = _choose_amount.bind(TRASH_PLACES, _confirm_trash)


func _begin_sale() -> void: ## `BagAppMainTask_HandleSelectedItemForSale`
	_count = 1
	buttons.lay_out(Layout.SELL)
	buttons.show_tabs(false)
	buttons.choose(_at - Spot.ITEMS, contents()[_index()], pockets[pocket])
	_put_away()
	if Gen4BagRules.price(data, item) == 0:
		_tell(line(Entry.CANNOT_BUY, {0: _name()}), _back_to_list)
		return
	buttons.money()
	_show_amount(SALE_PLACES)
	_box = Gen4HeartGoldBagButtons.SALE_MESSAGE
	_most = mini(contents()[_index()][1], Gen4BagRules.MOST_SOLD)
	if _most == 1:
		_offer()
	else:
		_say(line(Entry.SELL_HOW_MANY, {0: _name()}), _open_sale_amount)


func _open_sale_amount(_pad: Gen4Pad) -> void:
	buttons.show_amounts(SALE_PLACES, _most, texts[verb(&"sell")])
	_doing = _choose_amount.bind(SALE_PLACES, _offer)


func _show_amount(places: int) -> void:
	buttons.amount(_count, places)
	if places == SALE_PLACES:
		buttons.total(_count * Gen4BagRules.price(data, item))


func _choose_amount(pad: Gen4Pad, places: int, then: Callable) -> void: ## `BagAppMainTask_Toss_SelectQuantity`
	var was: int = _count
	if pad.touched:
		_touch_arrows(pad, places)
	else:
		_count = Gen4BagRules.change(pad, _count, _most)
	if _count != was:
		_show_amount(places)
		sound(AMOUNT)
	elif pad.touched_in(ACCEPT) or pad.hit(PokeButton.A):
		sound(CHOSEN)
		_flash(buttons.accept, _accept_amount.bind(then))
	elif pad.touched_in(REFUSE) or pad.hit(PokeButton.B):
		sound(CANCELLED)
		_flash(buttons.exit, _back_to_list)


func _touch_arrows(pad: Gen4Pad, places: int) -> void:
	for arrow: int in 2 * places:
		var place: int = arrow % places
		var down: int = arrow / places
		if place >= places - str(_most).length() and pad.touched_in(Rect2i(ARROWS[down] + Vector2i(ARROW.x * place, 0), ARROW)):
			_count = Gen4BagRules.add(_count, _most, int(pow(10, places - 1 - place)) * (-1 if down == 1 else 1))
			buttons.press_amount(place + 3 * down)


func _accept_amount(then: Callable) -> void:
	buttons.hide_amounts()
	buttons.show_exit(false)
	then.call()


func _sell() -> void:
	_box = Gen4HeartGoldBagButtons.MESSAGE
	super()
