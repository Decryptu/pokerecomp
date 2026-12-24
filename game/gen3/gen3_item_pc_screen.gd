class_name Gen3ItemPcScreen
extends Gen3PcPage # player_pc.c's `ItemStorage_*`: the PC's items over the field in Ruby, Sapphire and Emerald, to withdraw or, with option `toss`, to throw away.

const ROWS: int = 8
const LAYOUTS: Dictionary = {
	&"ruby": {"list": Rect2i(16, 1, 13, 18), "first": 8, "text": 0, "words": Rect2i(1, 13, 13, 6), "title": Rect2i(1, 1, 10, 2), "count": Rect2i(7, 9, 6, 2), "yes_no": Rect2i(8, 7, 5, 4),
		"up": Vector2i(184, 8), "down": Vector2i(184, 152)},
	&"emerald": {"list": Rect2i(16, 1, 13, 18), "first": 9, "text": 8, "words": Rect2i(1, 13, 13, 6), "title": Rect2i(1, 1, 13, 2), "count": Rect2i(8, 9, 6, 2), "yes_no": Rect2i(9, 7, 5, 4),
		"icon": Vector2i(8, 64), "up": Vector2i(176, 12), "down": Vector2i(176, 148), "swap": Vector2i(120, 9)},
	&"firered": {"list": Rect2i(7, 1, 19, 12), "first": 2, "text": 9, "words": Rect2i(5, 14, 25, 6), "title": Rect2i(1, 1, 5, 4), "count": Rect2i(24, 15, 5, 4),
		"icon": Vector2i(8, 124), "up": Vector2i(128, 8), "down": Vector2i(128, 104), "swap": Vector2i(56, 1)},
}
const SWAP_PIECES: Dictionary = {&"firered": 9, &"emerald": 7}
const COUNT_LEFT: int = 80 # Ruby's column for "×" and the digits after it.
const COUNT_RIGHT: int = 104
const RED: Array[int] = [2, 8]
const GREY: Array[int] = [3, 2]

var toss: bool = false
var rows: Array[Vector2i] = []
var source: int = -1 # The row being moved, or in FireRed the one its menu is about.
var swapping: bool = false
var layout: Dictionary
var _number: int = 0
var _counted: Callable


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	help_for = Gen3HelpTopics.Context.PC_ITEMS
	toss = bool(options.get("toss", false))
	layout = LAYOUTS[engine]
	list = Gen3ListMenu.new(1, 1, Vector2i.ZERO, engine != &"ruby")
	open_windows()
	refresh()


func open_windows() -> void:
	open(&"list", layout["list"])
	open(&"words", layout["words"])
	if layout.has("icon"):
		open(&"icon", Rect2i((layout["icon"] as Vector2i) / 8, Vector2i(3, 3)))
	var title: Gen3MenuWindow = open(&"title", layout["title"])
	var text: String = words("pc_toss_item" if toss else "pc_withdraw_item")
	if engine == &"ruby":
		title.text(Vector2i.ZERO, text)
	else:
		title.text_centered(Vector2i(0, 1), 104, text)


func refresh() -> void: # Takes the PC as it now is.
	source = -1
	swapping = false
	rows = events.bag.pc_contents()
	list.resize(rows.size() + 1, window_rows())
	resume_list()


func resume_list() -> void:
	arrows = layout
	draw_rows()
	describe()
	task(browse)


func window_rows() -> int:
	return ROWS


func item() -> int: # The item under the cursor, 0 on CANCEL.
	return rows[list.at()].x if list.at() < rows.size() else 0


func item_name() -> String:
	return String(data.item(item()).get("name", ""))


func describe() -> void:
	print_words(String(data.item(item()).get("description", "")) if item() != 0 else words("pc_go_back"))


func print_words(text: String) -> void:
	var window: Gen3MenuWindow = windows[&"words"]
	window.clear()
	window.text(Vector2i(0, metrics["message_top"]), text)


func draw_rows() -> void:
	var window: Gen3MenuWindow = windows[&"list"]
	window.clear()
	for line: int in list.shown:
		var row: int = list.scroll + line
		var y: int = int(layout["first"]) + line * ROW
		if row == rows.size():
			window.text(Vector2i(layout["text"], y), words("cancel"), window.ink, name_style())
		else:
			draw_item(window, rows[row], y, row == source)
		if row == source and engine != &"ruby":
			window.text(Vector2i(0, y), PackedByteArray([CURSOR]), pair(window.palette, GREY))
	if engine == &"ruby" or source < 0:
		draw_cursor(window, Vector2i(cursor_x(), int(layout["first"]) + list.row * ROW), COUNT_RIGHT)


func cursor_x() -> int:
	return 0


func name_style() -> StringName:
	return Gen3Font.NARROW if engine == &"emerald" else Gen3Font.NORMAL


func draw_item(window: Gen3MenuWindow, slot: Vector2i, y: int, marked: bool) -> void: # Ruby reddens the row being moved and counts neither key items nor HMs.
	var name: String = String(data.item(slot.x).get("name", ""))
	if engine != &"ruby":
		window.text(Vector2i(layout["text"], y), name, window.ink, name_style())
		window.text_right(Vector2i(COUNT_RIGHT, y), words("times", {1: "<UNK_SPACER>".repeat(3 - str(slot.y).length()) + str(slot.y)}), window.ink, name_style())
		return
	var ink: PackedInt32Array = pair(window.palette, RED) if marked else window.ink
	window.text(Vector2i(0, y), name, ink)
	if Gen3Bag.kind_of_pocket(data.id, events.bag.pocket_of(slot.x)) != &"key" and (slot.x < Gen3Bag.TM01 + 50 or slot.x > Gen3Bag.HM08):
		ruby_count(window, Vector2i(COUNT_LEFT, y), slot.y, ink)


func ruby_count(window: Gen3MenuWindow, at: Vector2i, number: int, ink: PackedInt32Array) -> void: # `sub_80A4164`: every digit and blank six pixels wide.
	var x: int = window.text(at, "×", ink)
	font.draw(window.canvas.image, window.inset + Vector2i(x, at.y), str(number).lpad(3), ink, Gen3Font.NORMAL, {"least": 6})


func draw_over(canvas: Gen3Canvas) -> void:
	if layout.has("icon"):
		canvas.draw(Gen3ItemIconAssets.icon(data, icon_item()), layout["icon"])
	if swapping and layout.has("swap"):
		var kanto: bool = engine == &"firered"
		canvas.draw(image("swap", Gen3BagView.swap_line.bind(data.gen3_assets(&"bag_ui"), SWAP_PIECES[engine], kanto)), (layout["swap"] as Vector2i) + Vector2i(0, list.row * ROW))
	super(canvas)


func icon_item() -> int: # The item whose picture shows, which a row on the move keeps; -1 is the list's own arrow.
	var row: int = source if source >= 0 else list.at()
	return rows[row].x if row < rows.size() else -1


func browse() -> void: # `ItemStorage_ProcessInput`.
	if PokeButton.SELECT in pressed and item() != 0:
		sound("select")
		_begin_swap()
	elif PokeButton.A in pressed and item() != 0:
		sound("select")
		choose_item()
	elif PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		leave_list()
	elif step_list():
		draw_rows()
		describe()


func leave_list() -> void:
	finish({"action": "close"})


func _begin_swap() -> void:
	source = list.at()
	swapping = true
	print_words(words("move_item_where", {1: item_name()}))
	draw_rows()
	task(_swap)


func _swap() -> void: # `ItemStorage_ProcessItemSwapInput`; the cursor follows a row that left from above it.
	var from: int = source
	var to: int = list.at()
	if PokeButton.A in pressed or PokeButton.SELECT in pressed:
		sound("select")
		if engine == &"ruby" and to < rows.size():
			events.bag.pc_move(from, to, true)
		elif engine != &"ruby" and to != from and to != from + 1:
			events.bag.pc_move(from, to)
	elif PokeButton.B in pressed:
		sound("select")
	else:
		if step_list():
			draw_rows()
		return
	if engine != &"ruby" and from < to:
		list.row = maxi(list.row - 1, 0)
	refresh()


func choose_item() -> void: # `ItemStorage_DoItemAction`.
	arrows = {}
	if rows[list.at()].y == 1:
		take(1)
		return
	print_words(words("toss_how_many" if toss else "pc_withdraw_how_many", {1: item_name()}))
	pick_count(take)


func pick_count(then: Callable) -> void: # `AdjustQuantityAccordingToDPadInput`; [param then] gets the number, and B goes back to the list.
	_number = 1
	_counted = then
	open(&"count", layout["count"])
	draw_count()
	task(_run_count)


func _run_count() -> void:
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		close(&"count")
		if PokeButton.A in pressed:
			_counted.call(_number)
		else:
			resume_list()
		return
	var number: int = Gen3QuantityBox.stepped(_number, rows[list.at()].y, repeated)
	if number != _number:
		_number = number
		draw_count()
		if engine != &"ruby":
			sound("select")


func draw_count() -> void:
	var window: Gen3MenuWindow = windows[&"count"]
	window.clear()
	if engine == &"ruby":
		ruby_count(window, Vector2i(8, 0), _number, window.ink)
	else:
		window.text_centered(Vector2i(0, 1), 48, words("times", {1: "%03d" % _number}))


func take(number: int) -> void: # `ItemStorage_DoItemWithdraw` and `ItemStorage_DoItemToss`.
	var values: Dictionary = {1: item_name(), 2: number}
	if not toss:
		if events.bag.add(item(), number):
			report(words("pc_withdrew", values), _remove.bind(number))
		else:
			report(words("pc_no_room"), resume_list)
	elif int(data.item(item()).get("importance", 0)) != 0:
		report(words("pc_too_important"), resume_list)
	else:
		print_words(words("toss_confirm", values))
		yes_no(func() -> void: report(words("tossed", values), _remove.bind(number)), resume_list, layout["yes_no"])


func _remove(number: int) -> void:
	events.bag.pc_take(list.at(), number)
	refresh()


func report(message: String, then: Callable) -> void: # A text that waits for A or B, silently.
	print_words(message)
	task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			then.call())


func finish(answer: Dictionary = {}) -> void:
	super(answer)
	_counted = Callable()
