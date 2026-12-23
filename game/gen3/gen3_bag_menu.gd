class_name Gen3BagMenu
extends Gen3MenuScreen # Moving through the bag's pockets, the TM CASE and the BERRY POUCH, swapping rows and tossing items.

const PAGE_POCKETS: Dictionary = { # In the order LEFT and RIGHT go through.
	&"ruby": [&"items", &"balls", &"machines", &"berries", &"key"], &"emerald": [&"items", &"balls", &"machines", &"berries", &"key"],
	&"firered": [&"items", &"key", &"balls"], &"tm_case": [&"machines"], &"berry_pouch": [&"berries"],
}
const AREAS: Dictionary = { # The windows over the bag, in cells.
	&"ruby": {"message": Rect2i(2, 15, 26, 4), "yes_no": Rect2i(8, 7, 5, 4), "sell_yes_no": Rect2i(8, 7, 5, 4), "count": Rect2i(8, 10, 5, 2), "berry_count": Rect2i(7, 10, 6, 2),
		"price": Rect2i(1, 11, 12, 2)},
	&"emerald": {"message": Rect2i(2, 15, 27, 4), "yes_no": Rect2i(24, 15, 5, 4), "sell_yes_no": Rect2i(21, 9, 5, 4), "count": Rect2i(24, 17, 5, 2), "price": Rect2i(18, 11, 10, 2)},
	&"firered": {"message": Rect2i(2, 15, 26, 4), "yes_no": Rect2i(23, 15, 6, 4), "sell_yes_no": Rect2i(21, 9, 6, 4), "count": Rect2i(24, 15, 5, 4), "price": Rect2i(17, 9, 12, 4)},
}
const MENU_WIDTHS: Dictionary = {&"ruby": 48, &"emerald": 56} # A grid's columns.
const NOTE_WIDTHS: Dictionary = {"is_selected": 14, "toss_confirm": 15, "toss_how_many": 16, "deposit_how_many": 16} # FireRed's box for each prompt; its answers take 23 cells.
const COUNT_ARROWS := Vector2i(212, 120)
const PRICE_ARROWS := Vector2i(152, 72)
const RETURNS: Dictionary = {"battle": "return_battle", "give": "return_party", "sell": "return_shop", "deposit": "return_pc"}

var mode: String
var page: StringName
var bag: Gen3Bag
var view: Gen3BagView
var _places: Dictionary = {}
var _counter: Dictionary = {}
var _grid: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	bag = events.bag
	mode = String(options.get("mode", "field"))
	page = StringName(options.get("page", &"berry_pouch" if mode == "berry_tree" and engine == &"firered" else engine))
	view = Gen3BagView.new(self, page, int(options.get("gender", events.gender)) == 1, mode == "deposit")
	view.pockets.assign([&"berries"] if mode == "berry_tree" else PAGE_POCKETS[page])
	view.last_words = words("close_bag" if engine != &"firered" else ("cancel" if page == &"firered" else "close"))
	_places = bag.places.get_or_add(page, {})
	open_pocket(StringName(options.get("pocket", _places.get("pocket", view.pockets[0]))), true)
	view.turn(0, view.pocket)
	resume(func() -> void: task(browse))


func open_pocket(pocket: StringName, again: bool = false) -> void: # Lists a pocket where it was left.
	view.pocket = pocket if pocket in view.pockets else view.pockets[0]
	view.rows = bag.contents(view.pocket)
	view.list = Gen3ListMenu.new(view.rows.size() + 1, view.window_rows(), _places.get(view.pocket, Vector2i.ZERO), engine != &"ruby")
	if again:
		view.list.center()
	_remember()
	_describe()


func refresh() -> void: # Takes the bag as it now is, once the items a menu was about have gone.
	windows.clear()
	view.source = -1
	view.swapping = false
	view.rows = bag.contents(view.pocket)
	view.list.resize(view.rows.size() + 1, view.window_rows())
	view.registered = events.registered_item
	view.arrows = true
	_remember()
	_describe()


func back_to_list() -> void:
	refresh()
	task(browse)


func _remember() -> void:
	_places["pocket"] = view.pocket
	_places[view.pocket] = view.list.place()
	view.registered = events.registered_item


func item() -> int: # The item under the cursor, 0 on the last row.
	return view.rows[view.list.at()].x if view.list.at() < view.rows.size() else 0


func count() -> int:
	return view.rows[view.list.at()].y if view.list.at() < view.rows.size() else 0


func item_name(number: int = item()) -> String:
	return String(data.item(number).get("name", ""))


func fill(text: String, amount: int = 0) -> String: # A bag text about the item under the cursor; each engine fills its own `STR_VAR_n`.
	var name: String = item_name()
	match text:
		"can_pay", "sold": return words(text, {1: name, 3: amount} if engine == &"firered" else {1: amount, 2: name})
		"cant_buy", "sell_how_many": return words(text, {1: name, 2: name})
	return words(text, {1: name, 2: amount})


func _describe() -> void:
	view.machine = item() if page == &"tm_case" else -1
	if page == &"tm_case":
		view.show_disc(item())
	if item() != 0:
		view.words = String(data.item(item()).get("description", ""))
		return
	match page:
		&"ruby": view.words = "%s\n%s" % [words("return_to"), words(RETURNS.get(mode, "return_field"))]
		&"emerald": view.words = words("return_to", {1: words(RETURNS.get(mode, "return_field"))})
		&"firered": view.words = words("close_bag")
		_: view.words = words("case_put_away" if page == &"tm_case" else "pouch_put_away")


func animate() -> void:
	view.animate()


func draw(canvas: Gen3Canvas) -> void:
	view.draw(canvas)


func draw_over(canvas: Gen3Canvas) -> void:
	if engine != &"firered" or _counter.is_empty():
		return
	var at: Vector2i = PRICE_ARROWS if _counter["priced"] else COUNT_ARROWS
	for name: String in ["up", "down"]:
		var arrow: Image = Gen3BagView.arrow_image(data.gen3_assets(&"bag_ui"), name)
		canvas.draw(arrow, at + Vector2i(-8, -8 if name == "up" else 24))


func browse() -> void: # `Task_BagMenu_HandleInput`.
	var side: int = _side()
	if side != 0 and _turn(side) or view.turning():
		return
	if PokeButton.SELECT in pressed and _swappable():
		_begin_swap()
	elif PokeButton.A in pressed and item() != 0:
		sound("select")
		select_item()
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		leave({"action": "cancel"})
	else:
		_step_list()


func select_item() -> void: # What A does on an item, by [member mode].
	pass


func _side() -> int:
	return int(PokeButton.RIGHT in pressed) - int(PokeButton.LEFT in pressed)


func _turn(side: int) -> bool:
	var at: int = view.pockets.find(view.pocket) + side
	if view.pockets.size() < 2 or engine == &"firered" and (at < 0 or at >= view.pockets.size()):
		return false
	effect("pocket")
	var from: StringName = view.pocket
	open_pocket(view.pockets[posmod(at, view.pockets.size())])
	view.turn(side, from)
	return true


func _step_list() -> void:
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if step == 0 or not view.list.move(step):
		return
	effect("bag_cursor" if page != &"tm_case" else "select")
	view.shake()
	_remember()
	if not view.swapping:
		_describe()


func _swappable() -> bool: # Berries and machines keep their numbers' order.
	return view.pocket not in [&"machines", &"berries"] and item() != 0 and mode in ["field", "battle"]


func _begin_swap() -> void:
	sound("select")
	view.source = view.list.at()
	view.swapping = true
	view.words = fill("move_item_where")
	task(_swap)


func _swap() -> void:
	if PokeButton.A in pressed or PokeButton.SELECT in pressed:
		sound("select")
		_place_row()
	elif PokeButton.B in pressed:
		sound("select")
		_end_swap(view.source < view.list.at())
	else:
		_step_list()


func _place_row() -> void: # `DoItemSwap`.
	var from: int = view.source
	var to: int = view.list.at()
	if engine == &"ruby":
		if to < view.rows.size():
			bag.move_slot(view.pocket, from, to, true)
		_end_swap(false)
		return
	if to != from and to != from + 1:
		bag.move_slot(view.pocket, from, to)
	_end_swap(from < to)


func _end_swap(above: bool) -> void: # The cursor follows a row that went down the list.
	if above and engine != &"ruby":
		view.list.row = maxi(view.list.row - 1, 0)
	back_to_list()


func menu(entries: Array, chosen: Callable) -> void: # A context menu of `menu` text keys in reading order, "" for a hole; [param chosen] gets the key, "cancel" for B.
	view.source = view.list.at()
	view.arrows = false
	var areas: Dictionary = {1: Rect2i(22, 17, 7, 2), 2: Rect2i(22, 15, 7, 4), 4: Rect2i(15, 15, 14, 4), 6: Rect2i(15, 13, 14, 6)}
	if engine == &"ruby":
		areas = {1: Rect2i(7, 10, 6, 2), 2: Rect2i(7, 8, 6, 4), 4: Rect2i(1, 8, 12, 4), 6: Rect2i(1, 6, 12, 6)}
	var area: Rect2i = areas[entries.size()] if engine != &"firered" else Rect2i(22, 19 - entries.size() * 2, 7, entries.size() * 2)
	var columns: int = 2 if entries.size() > 2 and engine != &"firered" else 1
	_grid = {"entries": entries, "columns": columns, "at": entries.find(_first(entries)), "window": open(&"menu", area), "then": chosen}
	_draw_grid()
	task(_run_grid)


static func _first(entries: Array) -> String:
	return entries.filter(func(entry: String) -> bool: return not entry.is_empty())[0]


func _draw_grid() -> void:
	var window: Gen3MenuWindow = _grid["window"]
	window.clear()
	var entries: Array = _grid["entries"]
	var width: int = MENU_WIDTHS.get(engine, 0)
	for index: int in entries.size():
		var at := Vector2i(index % int(_grid["columns"]) * width, int(metrics["top"]) + index / int(_grid["columns"]) * 16)
		if not entries[index].is_empty():
			window.text(at + Vector2i(metrics["left"], 0), words(entries[index]), window.ink, Gen3Font.NARROW if engine == &"emerald" else Gen3Font.NORMAL)
		if index == int(_grid["at"]):
			draw_cursor(window, at, 47 if int(_grid["columns"]) == 2 else window.area.size.x * 8)


func _run_grid() -> void: # `Task_ItemContext_MultipleRows`: no wrapping, and holes are walls.
	var entries: Array = _grid["entries"]
	var at: int = _grid["at"]
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		close(&"menu")
		task(Callable())
		(_grid["then"] as Callable).call(entries[at] if PokeButton.A in pressed else "cancel")
		return
	var columns: int = _grid["columns"]
	var next: int = at
	if PokeButton.UP in repeated:
		next = at - columns
	elif PokeButton.DOWN in repeated:
		next = at + columns
	elif columns > 1 and PokeButton.LEFT in repeated and at % columns > 0:
		next = at - 1
	elif columns > 1 and PokeButton.RIGHT in repeated and at % columns < columns - 1:
		next = at + 1
	if next != at and next >= 0 and next < entries.size() and not entries[next].is_empty():
		sound("select")
		_grid["at"] = next
		_draw_grid()


func note(text: String, message: String) -> void: # A prompt where the description is, or in FireRed's box over it.
	if engine != &"firered":
		view.words = message
		return
	var case: bool = page == &"tm_case"
	var window: Gen3MenuWindow = open(&"note", Rect2i(5, 15, 15, 4) if case else Rect2i(6, 15, NOTE_WIDTHS.get(text, 23), 4), &"std", &"menu")
	window.text(Vector2i(0, 2), message, window.ink, Gen3Font.NORMAL, 14)


func tell(message: String, then: Callable) -> void: # A message in the page's own box, whose text waits for its own press.
	view.arrows = false
	say(message, then, AREAS[engine]["message"])


func refuse(text: String) -> void:
	tell(fill(text), back_to_list)


func hold(then: Callable) -> void: # Waits for A or B.
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			sound("select")
			then.call())


func pick_count(most: int, priced: bool, chosen: Callable) -> void: # `AdjustQuantityAccordingToDPadInput` in a window; [param chosen] gets the number, 0 for B.
	var area: Rect2i = AREAS[engine]["price" if priced else "count"]
	if engine == &"ruby" and view.pocket == &"berries" and not priced:
		area = AREAS[engine]["berry_count"]
	_counter = {"number": 1, "most": most, "priced": priced, "window": open(&"count", area), "then": chosen}
	_draw_count()
	task(_run_count)


func _run_count() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		var number: int = int(_counter["number"]) if PokeButton.A in pressed else 0
		var chosen: Callable = _counter["then"]
		_counter = {}
		close(&"count")
		task(Callable())
		chosen.call(number)
		return
	var most: int = _counter["most"]
	var number: int = stepped(int(_counter["number"]), most, repeated)
	if number != int(_counter["number"]):
		sound("select")
		_counter["number"] = number
		_draw_count()


static func stepped(number: int, most: int, keys: Array[int]) -> int: # One up or down with a wrap, ten right or left without.
	if PokeButton.UP in keys:
		return number + 1 if number < most else 1
	if PokeButton.DOWN in keys:
		return number - 1 if number > 1 else most
	if PokeButton.RIGHT in keys:
		return mini(number + 10, most)
	return maxi(number - 10, 1) if PokeButton.LEFT in keys else number


func _draw_count() -> void:
	var window: Gen3MenuWindow = _counter["window"]
	var number: int = _counter["number"]
	var priced: bool = _counter["priced"]
	window.clear()
	var money: String = Gen3MoneyBox.amount(self, unit_price() * number)
	match engine:
		&"ruby":
			window.text(Vector2i.ZERO, "×")
			window.text_right(Vector2i(24 if view.pocket == &"berries" else 18, 0), str(number))
			if priced:
				window.text_right(Vector2i(window.area.size.x * 8, 0), money)
		&"emerald":
			var digits: String = "%03d" if view.pocket == &"berries" else "%02d"
			if priced:
				window.text(Vector2i(0, 1), words("times", {1: digits % number}))
				window.text(Vector2i(38, 1), money)
			else:
				window.text_centered(Vector2i(0, 2), 40, words("times", {1: digits % number}))
		&"firered":
			window.text(Vector2i(4, 10), words("times", {1: ("%02d" if priced else "%03d") % number}), window.ink, Gen3Font.SMALL)
			if priced:
				window.text(Vector2i(56, 10), money, window.ink, Gen3Font.SMALL)


func unit_price() -> int: # What a mart pays for one.
	return int(data.item(item()).get("price", 0)) / 2


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_counter = {}
	_grid = {}
