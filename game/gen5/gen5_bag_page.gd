class_name Gen5BagPage
extends Gen4BagFlow

## Unova's bag (`bag_item_menu.c`), for the field menu, for a Pokémon to hold something, for a shop's
## sale and for scripts. The sequels sort by four orders and set items aside in the Free Space.
##
## [param how] has the `mode`, `cycling`, `dowsing`, `limited`, `use` (an item to 0 when the place lets it be used, 1 not with
## company, 2 not here) and `party`, for the page of the party. It answers as [method Gen4BagFlow._leave_with] says, and
## `{"action": &"closed"}` for X, which leaves the menu of the field as well.

const BANK: Array[int] = [3, 6]
const POCKET_NAMES: Array[int] = [55, 65]
const LATER: Array[int] = [42, 58, 74]
enum Line {
	THROW_HOW_MANY = 53, NO_DISMOUNT = 57, NOT_NOW = 58, USED_REPEL = 63, LINGERS, MANY_TO_SELL = 78, NOT_WITH = 119, SORTED = 138, SORTED_BY = 140, ALL = 144,
	WHICH_KIND = 147, FOUND_FOR, SET_ASIDE, RETURNED, WHICH_ORDER, FOUND = 157, BY_NUMBER = 158, PUT_AWAY = 160,
}
const ACTION_LINES: Dictionary[StringName, int] = {
	&"use": 0, &"trash": 1, &"register": 2, &"give": 3, &"walk": 6, &"cancel": 8, &"check": 16, &"deselect": 18, &"set_aside": 145, &"return": 146,
}
const ORDER_LINES: Array[int] = [152, 156, 153, 154, 155] ## By [enum Gen5Bag.Order]: the choice, and what is said after it.
const DONE_LINES: Array[int] = [140, 158, 141, 142, 143]
const LINES: int = Gen5BagView.LINES
const FLASH: int = 5 ## Vertical blanks.
const FLASHES: int = 4
const LIST := Rect2i(144, 12, 80, 144)
const MARK_COLUMN := Rect2i(120, 12, 24, 144)
const RAIL := Rect2i(224, 16, 32, 136)
const SORTER := Rect2i(152, 168, 24, 24)
const TAB_AREAS: Array[Rect2i] = [
	Rect2i(0, 36, 51, 66), Rect2i(0, 102, 40, 42), Rect2i(36, 112, 36, 44), Rect2i(68, 109, 40, 35), Rect2i(59, 72, 51, 37), Rect2i(50, 8, 46, 68),
]
const CONFIRM := Rect2i(128, 96, 104, 48) ## The box of an amount.
const POCKET_SOUND: StringName = &"SEQ_SE_SYS_99"
const SORT_SOUND: StringName = &"SEQ_SE_SYS_36"
const MARK_SOUND: StringName = &"SEQ_SE_SYS_07"
const THROWN: StringName = &"SEQ_SE_SYS_08"
const MOVED: StringName = &"SEQ_SE_SELECT1"
const DECIDED: StringName = &"SEQ_SE_DECIDE1"
const LEFT: StringName = &"SEQ_SE_CANCEL1"

var view: Gen5BagView
var names: PackedStringArray ## Of the pockets.
var row: int = 0 ## Of the plate under the cursor.
var scroll: int = 0
var only: int = Gen5Bag.ALL ## What the Free Space shows.
var rows: Array = [] ## Of the open pocket.
var _pen_used: bool = false ## The cursor is out of sight then, and what lies under it.
var _box: Gen5Window
var _menu: Gen5Buttons
var _amount: Gen5Amount
var _flash: int = 0
var _carried: Array = [] ## The pocket as it was before an item was moved.
var _dragged: bool = false
var _railed: bool = false


func _init(game_data: GameData, game_state: Gen4State, request: Dictionary = {}) -> void:
	super(game_data, game_state, request)
	pockets = Gen5Bag.pockets(data.id)
	names = data.gen4_text(POCKET_NAMES[_pair()])
	if _pair() == 0:
		for always: Gen5Bag.Pocket in Gen5Bag.IN_ORDER:
			Gen5Bag.sort(data, state, always, Gen5Bag.Order.NUMBER)
	view = Gen5BagView.new(self)
	pocket = clampi(int(how.get("pocket", _memory.get("pocket", 0))), 0, pockets.size() - 1)
	_recall()
	if mode == Gen4BagRules.Mode.GIVE:
		view.bar.show(Gen5TouchBar.Round.CLOSE, false)
	view.bar.show(Gen5TouchBar.Round.CHECK, _can_register())
	_show_pocket()
	_doing = _slide_in
	wipe_in_turn(false, top, bottom, Vector2i(DOWNWARD, DOWNWARD))


func _pair() -> int:
	return int(Gen5Layout.family(data.id) == Gen5Layout.SECOND)


func _read_texts() -> PackedStringArray:
	return data.gen4_text(BANK[_pair()])


func _first_later() -> Array[int]:
	return LATER


func _sold_sound() -> StringName:
	return &"SEQ_SE_SYS_22"


func contents() -> Array:
	return Gen5Bag.rows(data, state, pockets[pocket], only)


func _open_printer(text: String) -> Gen4Printer:
	var out := Gen5Printer.new(_message_box(), Gen5Font.of(data), text)
	out.ticks = 2
	out.speed = clampi(int(state.options.get("text_speed", 1)), 0, 2)
	return out


func step(pad: Gen4Pad) -> void:
	pad.repeat_every(REPEAT, REPEAT * 2)
	view.step()
	top.step_sprites()
	bottom.step_sprites()
	_doing.call(pad)


func _slide_in(_pad: Gen4Pad) -> void:
	if not view.slide_tabs():
		_doing = _list


# The place in each pocket.


func _remember() -> void:
	_memory["pocket"] = pocket
	(_memory.get_or_add("places", {}) as Dictionary)[str(pockets[pocket])] = [row, scroll]


func _recall() -> void:
	var place: Array = (_memory.get("places", {}) as Dictionary).get(str(pockets[pocket]), [0, 0])
	only = Gen5Bag.ALL
	rows = contents()
	scroll = clampi(int(place[1]), 0, maxi(rows.size() - LINES, 0))
	row = clampi(int(place[0]), 0, clampi(rows.size() - 1 - scroll, 0, LINES - 1))


func _refresh() -> void: ## After the pocket changed.
	rows = contents()
	scroll = clampi(scroll, 0, maxi(rows.size() - LINES, 0))
	row = clampi(row, 0, clampi(rows.size() - 1 - scroll, 0, LINES - 1))
	_show_rows()


func _show_pocket() -> void:
	view.show_pocket(pockets[pocket], names[pockets[pocket]])
	view.show_empty(texts[Gen5BagView.Text.EMPTY] if rows.is_empty() else "")
	view.bar.checked = Gen5Shortcuts.has(state, _pocket_shortcut())
	view.show_sorter(pockets[pocket], 0 if _can_sort() else 2)
	_show_rows()


func _show_rows() -> void:
	view.show_list(rows, scroll, self)
	_show_item()


func _show_item() -> void:
	var there: bool = not rows.is_empty() and not _pen_used
	view.point(row if there else -LINES * 2, Gen5BagView.Row.NAMES_LIT, not _carried.is_empty())
	view.show_pointer(there)
	var chosen: Array = rows[scroll + row] if there else []
	view.describe(chosen, pockets[pocket], names[Gen4Bag.pocket_of(data, int(chosen[0]))] if there else "")


func _with_pen(on: bool) -> void:
	if _pen_used != on:
		_pen_used = on
		_show_item()


# The list.


func _list(pad: Gen4Pad) -> void:
	var before: bool = view.bar.pushing()
	var button: Gen5TouchBar.Round = view.bar.step(pad)
	for way: Gen5TouchBar.Round in [Gen5TouchBar.Round.LEFT, Gen5TouchBar.Round.RIGHT]:
		if button == way or not before and view.bar.pushed == way:
			_pushed_arrow(way, not before)
			return
	if view.bar.heard != &"":
		sound(view.bar.heard)
	if view.bar.pushing():
		return
	if button != Gen5TouchBar.Round.NONE:
		_pushed(button)
	elif not _touch_list(pad) and not _wake(pad):
		_hear_keys(pad)


func _pushed(button: Gen5TouchBar.Round) -> void:
	match button:
		Gen5TouchBar.Round.CHECK:
			_check()
		Gen5TouchBar.Round.CLOSE:
			_remember()
			_disappear(finish.bind({"action": &"closed"}))
		Gen5TouchBar.Round.RETURN:
			_remember()
			_close_bag()


func _pushed_arrow(way: Gen5TouchBar.Round, just_now: bool) -> void: ## The pocket turns as soon as its arrow moves.
	if just_now:
		_pen_used = view.bar.by_pen
		_turn_to(posmod(pocket + (1 if way == Gen5TouchBar.Round.RIGHT else -1), pockets.size()))


func _turn_to(next: int) -> void:
	_remember()
	pocket = next
	_recall()
	sound(POCKET_SOUND)
	_show_pocket()


func _wake(pad: Gen4Pad) -> bool: ## The pad's first button after the pen only brings the cursor back.
	if not _pen_used or pad.pressed.is_empty():
		return false
	_with_pen(false)
	if rows.is_empty() or pad.hit(PokeButton.START):
		return false
	sound(MOVED)
	return true


func _hear_keys(pad: Gen4Pad) -> void:
	if pad.hit(PokeButton.START):
		_press_sorter()
	elif rows.is_empty():
		return
	elif pad.hit(PokeButton.A):
		_pick()
	elif pad.hit(PokeButton.SELECT):
		if pockets[pocket] != Gen5Bag.Pocket.FREE_SPACE and rows.size() > 1:
			_start_moving()
	elif _move_by_keys(pad):
		sound(MOVED)
		_show_rows()


func _move_by_keys(pad: Gen4Pad) -> bool:
	for way: Array in [[PokeButton.UP, -1], [PokeButton.DOWN, 1]]:
		if pad.again(way[0]):
			return _move(way[1], true)
	for way: Array in [[PokeButton.L, -1], [PokeButton.R, 1]]:
		if pad.again(way[0]):
			var moved: bool = false
			for _line: int in LINES:
				moved = _move(way[1], false) or moved
			return moved
	return false


func _move(way: int, wraps: bool) -> bool: ## One line. The list only goes by once the cursor is at its edge.
	var before := Vector2i(row, scroll)
	var last: int = maxi(rows.size() - LINES, 0)
	var at: int = scroll + row + way
	if at < 0 or at >= rows.size():
		if wraps:
			scroll = last if way < 0 else 0
			row = mini(rows.size(), LINES) - 1 if way < 0 else 0
	elif row + way in range(LINES):
		row += way
	else:
		scroll += way
	return before != Vector2i(row, scroll)


func _touch_list(pad: Gen4Pad) -> bool:
	if _slide_rail(pad):
		return true
	if not pad.touched:
		return false
	for tab: int in pockets.size():
		if TAB_AREAS[tab].has_point(pad.touch) and tab != pocket:
			_pen_used = true
			_turn_to(tab)
			return true
	if SORTER.has_point(pad.touch):
		_press_sorter()
		return true
	var line_at: int = (pad.touch.y - LIST.position.y) / Gen5BagView.LINE
	if pad.touch.y < LIST.position.y or scroll + line_at >= rows.size() or not (LIST.has_point(pad.touch) or MARK_COLUMN.has_point(pad.touch)):
		return false
	row = line_at
	if LIST.has_point(pad.touch):
		_with_pen(false)
		_show_rows()
		_pick()
	else:
		_toggle(int(rows[scroll + row][0]))
	return true


func _slide_rail(pad: Gen4Pad) -> bool:
	if pad.touch == Gen4Pad.NO_TOUCH or rows.size() <= LINES:
		_railed = false
		return false
	if pad.touched:
		_railed = RAIL.has_point(pad.touch)
	if not _railed:
		return false
	var before: int = scroll
	_with_pen(true)
	var most: int = rows.size() - LINES
	scroll = clampi((pad.touch.y - Gen5BagView.RAIL.x) * (most + 1) / (Gen5BagView.RAIL.y - Gen5BagView.RAIL.x), 0, most)
	if scroll != before:
		sound(MOVED)
		_show_rows()
	view.rail_to(pad.touch.y)
	return true


# The Y button's menu.


func _can_register() -> bool:
	return mode == Gen4BagRules.Mode.FIELD


func _pocket_shortcut() -> Gen5Shortcuts.Kind:
	return Gen5Shortcuts.Kind.ITEMS + int(pockets[pocket]) as Gen5Shortcuts.Kind


func _check() -> void: ## The pad's button is for the item under the cursor, if it can be registered.
	var number: int = int(rows[scroll + row][0]) if not rows.is_empty() and not _pen_used else 0
	if not view.bar.by_pen and Gen5Shortcuts.of_item(number) != Gen5Shortcuts.Kind.NONE:
		view.bar.checked = not view.bar.checked
		_toggle(number)
	else:
		Gen5Shortcuts.put(state, _pocket_shortcut(), view.bar.checked)


func _toggle(number: int) -> void:
	var shortcut: Gen5Shortcuts.Kind = Gen5Shortcuts.of_item(number)
	if shortcut == Gen5Shortcuts.Kind.NONE or not _can_register():
		return
	Gen5Shortcuts.put(state, shortcut, not Gen5Shortcuts.has(state, shortcut))
	sound(MARK_SOUND)
	view.show_list(rows, scroll, self)


# Moving an item.


func _start_moving() -> void:
	_carried = rows.duplicate()
	_show_moving(true)
	_doing = _moving


func _show_moving(on: bool) -> void: ## Only the button to return remains.
	view.bar.enable_all(not on)
	view.bar.enable(Gen5TouchBar.Round.RETURN, true)
	view.show_sorter(pockets[pocket], 2 if on or not _can_sort() else 0)
	_show_item()


func _moving(pad: Gen4Pad) -> void:
	var button: Gen5TouchBar.Round = view.bar.step(pad)
	if view.bar.heard != &"":
		sound(view.bar.heard)
	if button == Gen5TouchBar.Round.RETURN:
		rows = _carried
		_drop()
	if view.bar.pushing() or button != Gen5TouchBar.Round.NONE:
		return
	var from: int = scroll + row
	if pad.hit(PokeButton.A) or pad.hit(PokeButton.SELECT) or _dragged and pad.touch == Gen4Pad.NO_TOUCH:
		sound(DECIDED)
		Gen5Bag.arrange(state, pockets[pocket], rows)
		_drop()
	elif _drag(pad) or _move_by_keys(pad):
		sound(MOVED)
		rows.insert(scroll + row, rows.pop_at(from))
		_show_rows()


func _drag(pad: Gen4Pad) -> bool:
	if not LIST.has_point(pad.touch):
		return false
	var to: int = mini((pad.touch.y - LIST.position.y) / Gen5BagView.LINE, rows.size() - scroll - 1)
	var moved: bool = to != row
	row = to
	_dragged = _dragged or moved
	return moved


func _drop() -> void:
	_carried = []
	_dragged = false
	_show_moving(false)
	_refresh()
	_doing = _list


# An item's menu.


func _pick() -> void:
	item = int(rows[scroll + row][0])
	sound(DECIDED)
	_flash = 0
	_doing = _blink


func _blink(_pad: Gen4Pad) -> void: ## `ItemMenu_StateFlashCursor`
	_flash += 2
	var phase: int = _flash / FLASH
	view.point(row, Gen5BagView.Row.NAMES_LIT if phase >= FLASHES else Gen5BagView.Row.NAMES_PRESSED if phase % 2 == 1 else Gen5BagView.Row.NAMES)
	if phase >= FLASHES:
		_picked()


func _picked() -> void:
	match mode:
		Gen4BagRules.Mode.GIVE:
			if Gen4BagRules.can_hold(data, item):
				_leave_with(&"give")
			else:
				_tell_at_once(line(Entry.CANNOT_HOLD, {0: _name()}))
		Gen4BagRules.Mode.SELL:
			_begin_sale()
		Gen4BagRules.Mode.GARDEN:
			_leave_with(&"plant")
		_:
			_open_item_menu()


func _leave_with(action: StringName) -> void:
	_remember()
	_doing = _rest
	super(action)


func _quiet(on: bool) -> void: ## The buttons of the bar and what a menu covers.
	view.bar.enable_all(not on)
	view.show_sorter(pockets[pocket], 2 if on or not _can_sort() else 0)
	view.dim(on)
	view.still(on)


func _open_item_menu() -> void:
	var actions: Array[StringName] = Gen5Bag.actions(data, state, item, pockets[pocket], how)
	var choices: Array = []
	for action: StringName in actions:
		var entry: int = Line.PUT_AWAY if action == &"use" and item == 471 and bool(how.get("dowsing", false)) else ACTION_LINES[action]
		choices.append([texts[entry], choices.size(), Gen5Buttons.INK, action == &"cancel"])
	_quiet(true)
	_show_at_once(line(Entry.SELECTED, {0: _name()}))
	_open_menu(choices, func(chosen: int) -> void: _act(actions[chosen]))


func _open_menu(choices: Array, then: Callable) -> void:
	_menu = Gen5Buttons.new(bottom, data, Gen5BagView.MESSAGES, choices, Vector2i(32, 24), Gen5Buttons.WIDE + _pair())
	_menu.by_pen = _pen_used
	_menu.point(0)
	_doing = _hear_menu.bind(then)


func _hear_menu(pad: Gen4Pad, then: Callable) -> void:
	var chosen: int = _step_menu(pad)
	if chosen != Gen5Buttons.NOTHING:
		_close_box()
		_doing = _rest
		then.call(chosen)


func _rest(_pad: Gen4Pad) -> void: ## While the page leaves.
	pass


func _step_menu(pad: Gen4Pad) -> int:
	var chosen: int = _menu.step(pad)
	if _menu.heard != &"":
		sound(_menu.heard)
	if chosen != Gen5Buttons.NOTHING:
		_pen_used = _menu.by_pen
		_menu.close()
		_menu = null
	return chosen


func _act(action: StringName) -> void:
	match action:
		&"use", &"walk":
			_use()
		&"check":
			_leave_with(&"check")
		&"give":
			_give_to_party()
		&"trash":
			_begin_trash()
		&"register", &"deselect":
			Gen5Shortcuts.put(state, Gen5Shortcuts.of_item(item), action == &"register")
			sound(MARK_SOUND)
			_back_to_list()
		&"set_aside", &"return":
			_set_aside(action == &"set_aside")
		_:
			_back_to_list()


func _set_aside(on: bool) -> void:
	var home: int = Gen5Bag.Pocket.FREE_SPACE if on else Gen4Bag.pocket_of(data, item)
	var several: int = Gen4Bag.count(data, state, item)
	Gen5Bag.put_aside(data, state, item, on)
	sound(SORT_SOUND)
	_tell(Gen4Text.filled(texts[Line.SET_ASIDE if on else Line.RETURNED], {0: names[home], 1: _name(several)}), _back_to_list)


# Using.


func _use() -> void:
	var refused: int = int((how["use"] as Callable).call(item)) if how.has("use") and item in Gen5Bag.IN_FIELD else 0
	var use: int = int(data.item(item)["field_use"])
	if item == Gen5Bag.BICYCLE and bool(how.get("cycling", false)) and refused != 0:
		_tell(texts[Line.NO_DISMOUNT], _back_to_list)
	elif item in Gen5Bag.ORES or refused != 0:
		_tell(Gen4Text.filled(texts[Line.NOT_WITH if refused == 1 else Line.NOT_NOW], {0: state.player_name}), _back_to_list)
	elif Gen5Bag.is_machine(data, item):
		var move: String = data.move(Gen5Bag.machine_move(data, item))["name"]
		sound(&"SEQ_SE_PC_LOGIN")
		_tell(line(Entry.BOOTED_HM if Gen5Bag.is_hidden(item) else Entry.BOOTED_TM), _ask.bind(line(Entry.CONTAINED, {0: move}), _use_on_party, _back_to_list))
	elif use == Gen5Bag.REPEL_USE:
		_repel()
	elif item in Gen5Bag.IN_FIELD:
		if item in Gen5Bag.SPENT:
			Gen4Bag.remove(data, state, item)
		_leave_with(&"use")
	else:
		_use_on_party()


func _repel() -> void: ## The field's walk counts `state.extra.field.repel` down, and offers another `repel_item`.
	var field: Dictionary = state.extra.get_or_add("field", {})
	if int(field.get("repel", 0)) > 0:
		_tell(texts[Line.LINGERS], _back_to_list)
		return
	field["repel"] = int(data.item(item)["hold_effect_parameter"])
	field["repel_item"] = item
	sound(&"SEQ_SE_SYS_92")
	_tell(Gen4Text.filled(texts[Line.USED_REPEL], {0: state.player_name, 1: _name()}), _used_here.bind(true))


func _use_on_party() -> void:
	_open_party({"at": _slot}.merged(Gen5Bag.party_how(data, item)))


func _party_page(request: Dictionary) -> Gen4Page:
	_remember()
	return Gen5PartyPage.new(data, state, request)


func _come_back() -> void:
	_quiet(false)
	_appear(top, bottom)


# What is said, and the answers.


func _message_box() -> Gen4Window:
	if _box == null:
		_box = Gen5Window.open(bottom, data, Gen5BagView.MESSAGES, Rect2i(1, 1, 30, 4), Gen5Font.Colours.SYSTEM)
		_box.dress_up(data, Gen5Window.Edge.SYSTEM)
	_box.fill(15)
	return _box


func _show_at_once(text: String) -> void:
	var box: Gen4Window = _message_box()
	box.colours(1, 2, 15)
	box.write(Gen5Font.of(data), text, 0, 0)


func _tell(text: String, then: Callable) -> void:
	_quiet(true)
	super(text, func() -> void:
		_close_box()
		then.call())


func _tell_at_once(text: String) -> void:
	_quiet(true)
	_show_at_once(text)
	_doing = _await_press.bind(_back_to_list)


func _await_press(pad: Gen4Pad, then: Callable) -> void:
	if pad.touched:
		_pen_used = true
	elif pad.hit(PokeButton.A) or pad.hit(PokeButton.B):
		_pen_used = false
	super(pad, then)


func _ask_at_once(text: String, yes: Callable) -> void:
	_quiet(true)
	_show_at_once(text)
	_open_question()
	_doing = _answer.bind(yes, _back_to_list)


func _open_question() -> void:
	_menu = Gen5Buttons.new(bottom, data, Gen5BagView.MESSAGES, [[texts[132], 1], [texts[133], 0]], Vector2i(32, 12), 8)


func _hear_question(pad: Gen4Pad) -> int:
	var chosen: int = _step_menu(pad)
	if chosen != Gen5Buttons.NOTHING:
		_close_box()
	return chosen


func _close_box() -> void:
	Gen4Talk.drop(_box)
	_box = null


func _back_to_list() -> void:
	_close_box()
	_hide_amount()
	view.show_pocket(pockets[pocket], names[pockets[pocket]])
	_refresh()
	view.show_empty(texts[Gen5BagView.Text.EMPTY] if rows.is_empty() else "")
	_quiet(false)
	_doing = _list


# Sorting, and what the Free Space shows.


func _can_sort() -> bool:
	if pockets[pocket] == Gen5Bag.Pocket.FREE_SPACE:
		return Gen5Bag.aside_from(data, state).size() > 1 or only != Gen5Bag.ALL
	return rows.size() > 1 and (_pair() == 1 or pockets[pocket] not in Gen5Bag.IN_ORDER)


func _press_sorter() -> void:
	if not _can_sort():
		return
	sound(DECIDED)
	view.show_sorter(pockets[pocket], 1)
	_doing = func(_pad: Gen4Pad) -> void:
		if not view.sorter_settled(pockets[pocket]):
			return
		if pockets.size() <= Gen5Bag.Pocket.FREE_SPACE:
			_sort(Gen5Bag.Order.KIND, texts[Line.SORTED])
		elif pockets[pocket] == Gen5Bag.Pocket.FREE_SPACE:
			_choose_kind()
		else:
			_choose_order()


func _choose_order() -> void:
	var orders: Array[Gen5Bag.Order] = Gen5Bag.orders(pockets[pocket])
	var choices: Array = orders.map(func(order: Gen5Bag.Order) -> Array: return [texts[ORDER_LINES[order]], order])
	choices.append([texts[ACTION_LINES[&"cancel"]], -2, Gen5Buttons.INK, true])
	_quiet(true)
	_show_at_once(texts[Line.WHICH_ORDER])
	_open_menu(choices, func(chosen: int) -> void:
		if chosen < 0:
			_back_to_list()
		else:
			_sort(chosen as Gen5Bag.Order, texts[DONE_LINES[chosen]]))


func _sort(order: Gen5Bag.Order, said: String) -> void:
	Gen5Bag.sort(data, state, pockets[pocket], order)
	sound(SORT_SOUND)
	_begin_again()
	_tell(said, _back_to_list)


func _begin_again() -> void:
	row = 0
	scroll = 0
	_refresh()


func _choose_kind() -> void:
	var choices: Array = [[texts[Line.ALL], Gen5Bag.ALL]]
	for home: int in Gen5Bag.aside_from(data, state):
		choices.append([names[home], home])
	choices.append([texts[ACTION_LINES[&"cancel"]], -2, Gen5Buttons.INK, true])
	_quiet(true)
	_show_at_once(texts[Line.WHICH_KIND])
	_open_menu(choices, _show_kind)


func _show_kind(chosen: int) -> void:
	if chosen == -2:
		_back_to_list()
		return
	only = chosen
	Gen5Bag.tidy(data, state, only)
	sound(SORT_SOUND)
	_begin_again()
	var name_of_kind: String = names[chosen] if chosen != Gen5Bag.ALL else ""
	_tell(Gen4Text.filled(texts[Line.FOUND if chosen == Gen5Bag.ALL else Line.FOUND_FOR], {0: name_of_kind, 1: str(rows.size())}), _back_to_list)


# How many.


func _begin_trash() -> void:
	_count = 1
	_most = Gen4Bag.count(data, state, item)
	if _most == 1:
		_confirm_trash()
	else:
		_ask_amount(Gen4Text.filled(texts[Line.THROW_HOW_MANY], {0: _name(_most)}), _confirm_trash)


func _confirm_trash() -> void:
	_ask_at_once(line(Entry.THROW_AWAY, {0: _name(_count), 1: str(_count)}), _trash)


func _trash() -> void:
	sound(THROWN)
	_show_at_once(line(Entry.THREW_AWAY, {0: _name(_count), 1: str(_count)}))
	_doing = _trashed


func _offer() -> void:
	_ask_at_once(line(Entry.CAN_PAY, {0: str(Gen4BagRules.price(data, item) * _count)}), _sell)


func _sell() -> void:
	_show_at_once(line(Entry.TURNED_OVER, {0: _name(_count), 1: str(Gen4BagRules.price(data, item) * _count)}))
	_doing = _handed_over


func _begin_sale() -> void:
	if Gen4BagRules.price(data, item) == 0:
		_tell_at_once(line(Entry.CANNOT_BUY, {0: _name()}))
		return
	_count = 1
	_most = Gen4Bag.count(data, state, item)
	_quiet(true)
	view.show_money(state.money)
	if _most == 1:
		_offer()
	else:
		_ask_amount(Gen4Text.filled(texts[Line.MANY_TO_SELL], {0: _name()}), _offer)


func _handed_over(pad: Gen4Pad) -> void:
	super(pad)
	view.show_money(state.money)


func _ask_amount(text: String, then: Callable) -> void:
	_quiet(true)
	view.bar.enable(Gen5TouchBar.Round.RETURN, true)
	_show_at_once(text)
	_amount = Gen5Amount.new(bottom, data, Gen5BagView.MESSAGES, Vector2i(Gen5BagView.FRAME_ROW, Gen5BagView.Row.TOUCH), _most, _amount_lines)
	_doing = _count_up.bind(then)


func _amount_lines(count: int) -> Array:
	var out: Array = [Gen4Text.filled(texts[Gen5BagView.Text.COUNT], {0: str(count)})]
	if mode == Gen4BagRules.Mode.SELL:
		out.append(Gen4Text.filled(texts[Gen5BagView.Text.GAIN], {0: str(Gen4BagRules.price(data, item) * count)}))
	return out


func _hide_amount() -> void:
	if _amount != null:
		_amount.close()
	_amount = null


func _count_up(pad: Gen4Pad, then: Callable) -> void:
	var button: Gen5TouchBar.Round = view.bar.step(pad)
	if view.bar.heard != &"":
		sound(view.bar.heard)
	if button == Gen5TouchBar.Round.RETURN:
		_back_to_list()
	if view.bar.pushing() or button != Gen5TouchBar.Round.NONE:
		return
	if _amount.step(pad):
		sound(MOVED)
	elif pad.hit(PokeButton.A) or pad.touched_in(CONFIRM):
		sound(DECIDED)
		_count = _amount.amount
		_hide_amount()
		then.call()
