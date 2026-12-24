class_name Gen3MoveRelearnerView
extends RefCounted # The move relearner's list and what it tells of the move under the cursor, for battles or for contests.

const LAYOUTS: Dictionary = { # Windows in cells, the hearts' corners for appeal and jam, and the arrows' centres.
	&"ruby": {"info": Rect2i(1, 1, 8, 12), "list": Rect2i(11, 1, 18, 6), "rows": 3, "message": Rect2i(3, 15, 24, 4), "yes_no": Rect2i(22, 8, 5, 4), "hearts": [Vector2i(24, 48), Vector2i(24, 88)],
		"arrows": {"left": Vector2i(8, 16), "right": Vector2i(72, 16), "up": Vector2i(160, 4), "down": Vector2i(160, 60)}},
	&"firered": {"list": Rect2i(19, 1, 10, 12), "rows": 7, "message": Rect2i(2, 15, 26, 4), "yes_no": Rect2i(21, 8, 6, 4), "arrows": {"down": Vector2i(200, 108)}},
	&"emerald": {"info": Rect2i(1, 1, 16, 12), "list": Rect2i(19, 1, 10, 12), "rows": 6, "message": Rect2i(4, 15, 22, 4), "yes_no": Rect2i(22, 8, 5, 4), "hearts": [Vector2i(100, 32), Vector2i(100, 48)],
		"arrows": {"left": Vector2i(27, 16), "right": Vector2i(117, 16), "up": Vector2i(192, 8), "down": Vector2i(192, 104)}},
}
const RUBY_TEXT := Rect2i(11, 9, 18, 4)
const LABELS: Array = [[0xA8, Vector2i(1, 4)], [0xE0, Vector2i(1, 19)], [0xE8, Vector2i(1, 34)], [0xC0, Vector2i(80, 4)], [0xC8, Vector2i(80, 19)]] # `LoadMoveInfoUI`: TYPE, PP, EFFECT, POWER and ACCURACY.
const SPRITES: Dictionary = {"right": Rect2i(0, 0, 1, 2), "left": Rect2i(2, 0, 1, 2), "down": Rect2i(4, 0, 2, 1), "up": Rect2i(6, 0, 2, 1)} # First tile, then cells, in the sheet Ruby and FireRed share.
const HEART: int = 8 # The sheet's empty heart of appeal, then the full one, then jam's two.
const HEARTS: int = 8
const FIRERED_ROW: int = 14
const DARK: Array[int] = [2, 3]

var moves: Array
var list: Gen3ListMenu
var contest: bool = false
var browsing: bool = false # Emerald takes its arrows away for a question.
var layout: Dictionary
var _page: WeakRef # The screen, which holds this view.
var _screen: Gen3MenuScreen:
	get: return _page.get_ref()
var _facts: Gen3SummaryFacts
var _assets: Gen3Assets
var _images: Dictionary = {}


func _init(screen: Gen3MenuScreen, offered: Array) -> void:
	_page = weakref(screen)
	moves = offered
	layout = LAYOUTS[screen.engine]
	list = Gen3ListMenu.new(moves.size() + 1, layout["rows"], Vector2i.ZERO, screen.engine != &"ruby")
	_facts = Gen3SummaryFacts.new(screen.data, screen.events)
	_assets = screen.data.gen3_assets(&"summary_ui")
	refresh()


func move() -> int: # 0 on the last row.
	return int(moves[list.at()]) if list.at() < moves.size() else 0


func refresh() -> void: # Prints the list and the move again.
	var window: Gen3MenuWindow = _window(&"list", layout["list"])
	for row: int in list.shown:
		var index: int = list.scroll + row
		var number: int = int(moves[index]) if index < moves.size() else 0
		match _screen.engine:
			&"ruby": _print_ruby_row(window, row * 16, number)
			&"firered": window.text(Vector2i(8, row * FIRERED_ROW), _name(number))
			_: window.text(Vector2i(8, row * 16 + 1), _name(number))
	_screen.draw_cursor(window, Vector2i(0, list.row * FIRERED_ROW if _screen.engine == &"firered" else list.row * 16 + int(_screen.metrics["top"])), window.area.size.x * 8)
	match _screen.engine:
		&"ruby": _print_ruby()
		&"emerald": _print_emerald()


func _window(name: StringName, area: Rect2i) -> Gen3MenuWindow:
	if not _screen.windows.has(name):
		return _screen.open(name, area)
	var window: Gen3MenuWindow = _screen.windows[name]
	window.clear()
	return window


func _name(number: int) -> String:
	return String(_screen.data.move(number).get("name", "")) if number != 0 else _screen.words("exit" if _screen.engine == &"ruby" else "cancel")


func _print_ruby_row(window: Gen3MenuWindow, y: int, number: int) -> void: # `DrawMoveSelectionWindow`.
	if number == 0:
		window.text(Vector2i(0, y), _name(0))
		return
	window.text(Vector2i(0, y), _kind(number))
	window.text(Vector2i(39, y), _name(number))
	window.text(Vector2i(114, y), "PP/%d" % int(_screen.data.move(number)["pp"]))


func _kind(number: int) -> String:
	return _facts.text("categories", _facts.contest(number).y) if contest else _screen.data.type_name(int(_screen.data.move(number)["type"]))


func _strength(field: String, least: int) -> String: # Of the move, or dashes for one without.
	var value: int = int(_screen.data.move(move())[field])
	return str(value) if value >= least else _screen.words("three_dashes")


func _description() -> String:
	return _facts.text("contest_text", _facts.contest(move()).x) if contest else _facts.text("move_text", move() - 1)


func _print_ruby() -> void: # `DrawMoveInfoWindow`.
	var window: Gen3MenuWindow = _window(&"info", layout["info"])
	var text: Gen3MenuWindow = _window(&"text", RUBY_TEXT)
	var labels: Array = ["contest", "appeal", "jam"] if contest else ["battle", "power", "accuracy"]
	for row: int in labels.size():
		window.text_centered(Vector2i(0, [0, 24, 64][row]), 64, _screen.words("relearn_%s" % labels[row]))
	if move() == 0:
		return
	text.text(Vector2i.ZERO, _description())
	if not contest:
		window.text_centered(Vector2i(16, 40), 32, _strength("power", 2))
		window.text_centered(Vector2i(16, 80), 32, _strength("accuracy", 1))


func _print_emerald() -> void: # `MoveRelearnerLoadBattleMoveDescription` and `MoveRelearnerMenuLoadContestMoveDescription`.
	var window: Gen3MenuWindow = _window(&"info", layout["info"])
	var right: int = 92 if contest else 106
	window.text_centered(Vector2i(0, 1), 128, _screen.words("relearn_contest" if contest else "relearn_battle"))
	window.text_right(Vector2i(right, 25), _screen.words("relearn_appeal" if contest else "relearn_power"))
	window.text_right(Vector2i(right, 41), _screen.words("relearn_jam" if contest else "relearn_accuracy"))
	var after: int = 4 if contest else window.text(Vector2i(4, 41), _screen.words("relearn_pp"))
	if move() == 0:
		return
	window.text(Vector2i(4, 25), _kind(move()))
	window.text(Vector2i(0, 65), _description(), window.ink, Gen3Font.NARROW)
	if not contest:
		window.text(Vector2i(after, 41), str(int(_screen.data.move(move())["pp"])))
		window.text(Vector2i(right, 25), _strength("power", 2))
		window.text(Vector2i(right, 41), _strength("accuracy", 1))


func draw(canvas: Gen3Canvas) -> void: # FireRed's page, whose text lies on its picture.
	if _screen.engine != &"firered":
		return
	canvas.draw(_cached(&"base", _paint_base), Vector2i.ZERO)
	if move() != 0:
		canvas.draw(_cached([&"move", move()], _paint_move), Vector2i.ZERO)


func _cached(key: Variant, made: Callable) -> Image:
	if not _images.has(key):
		_images[key] = made.call()
	return _images[key]


func _paint_base() -> Image:
	var canvas := Gen3Canvas.new()
	canvas.draw(Gen3Canvas.tilemap(_assets.bytes("relearner_tiles"), _assets.bytes("relearner_map"), Gen3Canvas.colors(_assets.bytes("relearner_palette")), Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
	for label: Array in LABELS:
		canvas.draw(Gen3BagView.info_icon(_screen.data.gen3_assets(&"bag_ui"), label[0], 40), label[1])
	return canvas.image


func _paint_move() -> Image: # `PrintMoveInfo`.
	var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var font: Gen3Font = _screen.font
	var ink: PackedInt32Array = _screen.pair(_screen.colors(&"text"), DARK)
	var row: Dictionary = _screen.data.move(move())
	canvas.draw(Gen3BagView.info_icon(_screen.data.gen3_assets(&"bag_ui"), Gen3BagView.TYPE_ICONS[int(row["type"])], 32), Vector2i(41, 4))
	font.draw(canvas.image, Vector2i(121, 4), _padded("power", 2), ink)
	font.draw(canvas.image, Vector2i(121, 18), _padded("accuracy", 1), ink)
	font.draw(canvas.image, Vector2i(42, 18), str(int(row["pp"])), ink)
	font.draw(canvas.image, Vector2i(17, 48), _description(), ink, Gen3Font.NORMAL, {"line": FIRERED_ROW})
	return canvas.image


func _padded(field: String, least: int) -> String:
	var value: int = int(_screen.data.move(move())[field])
	return Gen3BagView.padded(value, 3) if value >= least else _screen.words("three_dashes")


func draw_sprites(canvas: Gen3Canvas) -> void:
	if contest and move() != 0:
		for jam: int in 2:
			var full: int = _facts.hearts(move(), jam == 1)
			for heart: int in HEARTS:
				canvas.draw(_sheet(), (layout["hearts"][jam] as Vector2i) + Vector2i(heart % 4, heart / 4) * 8, Rect2i((HEART + jam * 2 + int(heart < full)) * 8, 0, 8, 8))
	for name: String in layout["arrows"]:
		if _pointing(name):
			var arrow: Image = _cached([&"arrow", name], _arrow.bind(name))
			canvas.draw(arrow, (layout["arrows"][name] as Vector2i) - arrow.get_size() / 2 + _sway(name))


func _pointing(name: String) -> bool:
	if _screen.engine == &"firered":
		return moves.size() + 1 > 6 # It never hears of the list's scrolling, so its down arrow stays.
	if _screen.engine == &"emerald" and not browsing:
		return false
	return list.above() if name == "up" else (list.below() if name == "down" else true)


func _sway(name: String) -> Vector2i: # `UpdateMoveTutorMenuCursorPosition`, or the lists' own arrows.
	var forward: bool = name in ["down", "right"]
	var along: Vector2i = Vector2i.RIGHT if name in ["left", "right"] else Vector2i.DOWN
	if _screen.engine == &"emerald":
		return along * Gen3BagView.arrow_sway(_screen.clock, _screen.engine) * (-1 if forward else 1)
	return along * floori(sin(TAU * (_screen.clock * 10 % 256) / 256.0) * (3 if along == Vector2i.RIGHT else 1)) * (1 if forward else -1)


func _sheet() -> Image:
	return _cached(&"sheet", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("relearner_sprites"), Gen3Canvas.colors(_assets.bytes("relearner_sprites_palette")), 12))


func _arrow(name: String) -> Image:
	if _screen.engine == &"emerald":
		return Gen3BagView.arrow_image(_screen.data.gen3_assets(&"bag_ui"), name)
	var from: Rect2i = SPRITES[name]
	return Gen3Canvas.tiles(_assets.bytes("relearner_sprites"), Gen3Canvas.colors(_assets.bytes("relearner_sprites_palette")), from.size.x, from.position.x, 2)
