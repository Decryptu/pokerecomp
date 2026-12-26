class_name Gen3ModScreen
extends Gen3MenuScreen # What the start menu's mod rows open, as one scrolled list: `mode` is mods, page (a mod's own `page`) or moves.

const AREA := Rect2i(1, 1, 28, 18)
const HEADING: int = 16
const TALL: int = 32 # A page's row: an icon, a label and its detail.
const LOCKED: String = "?"
const VALUE_GAP: int = 8
const ARROWS: Dictionary = {"up": Vector2i(216, 16), "down": Vector2i(216, 151)}

var list: Gen3ListMenu
var rows: Array = [] # As `label`, `value`, `detail`, `icon` and what choosing one needs.
var menu: PokeModMenu # Null for the moves.
var _mode: StringName
var _title: String = ""
var _clock: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	_mode = StringName(options.get("mode", &"mods"))
	menu = null if _mode == &"moves" else PokeModMenu.new(StringName(options.get("page", &"")) if _mode == &"page" else &"")
	open(&"list", AREA)
	_show_level(Vector2i.ZERO)
	fade_in(_run)


func animate() -> void:
	_clock += 1


func draw_over(canvas: Gen3Canvas) -> void:
	var sway: int = Gen3BagView.arrow_sway(_clock, engine)
	for name: String in ARROWS:
		if list.above() if name == "up" else list.below():
			var arrow: Image = Gen3BagView.arrow_image(data.gen3_assets(&"bag_ui"), name)
			canvas.draw(arrow, (ARROWS[name] as Vector2i) - arrow.get_size() / 2 + Vector2i(0, sway if name == "up" else -sway))


func _tall() -> bool:
	return _mode == &"page"


func _show_level(place: Vector2i) -> void:
	_read()
	list = Gen3ListMenu.new(rows.size(), (AREA.size.y * 8 - HEADING) / (TALL if _tall() else 16), place, false)
	_draw_list()


func _read() -> void:
	if menu != null:
		_title = menu.title
		rows = menu.rows
		return
	_title = "MOVES"
	rows = Gen3FieldMoves.offers(data, events).map(func(offer: Dictionary) -> Dictionary: return offer.merged({"label": String(data.move(int(offer["move"]))["name"]), "value": data.item_name(int(offer["item"]))}))


func _draw_list() -> void:
	var window: Gen3MenuWindow = windows[&"list"]
	var step: int = TALL if _tall() else 16
	window.clear()
	window.text(Vector2i(0, metrics["top"]), _title, pair(window.palette, metrics["blue"]))
	if rows.is_empty():
		return
	for shown: int in list.shown:
		_draw_row(window, HEADING + int(metrics["top"]) + shown * step, rows[list.scroll + shown])
	var lower: int = 0 if engine == &"ruby" else (step - 16) / 2 # Ruby's cursor is a box around one line.
	draw_cursor(window, Vector2i(0, HEADING + int(metrics["top"]) + list.row * step + lower), AREA.size.x * 8)


func _draw_row(window: Gen3MenuWindow, y: int, row: Dictionary) -> void:
	var width: int = AREA.size.x * 8
	if _tall():
		var hidden: bool = bool(row["locked"])
		var icon: Image = null if hidden else Gen3ModNotice.icon_image(data, row["icon"])
		if icon != null:
			window.picture(icon, Vector2i(int(metrics["left"]), y - int(metrics["top"])) + (Vector2i(TALL, TALL) - icon.get_size()) / 2)
		window.text(Vector2i(int(metrics["left"]) + TALL + 4, y), LOCKED if hidden else row["label"])
		window.text(Vector2i(int(metrics["left"]) + TALL + 4, y + 15), row["detail"], window.ink, Gen3Font.NARROW)
		return
	var value: String = String(row.get("value", ""))
	var room: int = width - int(metrics["left"]) - font.width(value, Gen3Font.NARROW) - VALUE_GAP
	var style: StringName = Gen3Font.NORMAL if font.width(row["label"]) <= room else Gen3Font.NARROW
	window.text(Vector2i(int(metrics["left"]), y), row["label"], window.ink, style)
	window.text_right(Vector2i(width, y), value, pair(window.palette, metrics["blue"]), Gen3Font.NARROW)


func _run() -> void:
	if PokeButton.B in pressed or rows.is_empty() and PokeButton.A in pressed:
		sound("select")
		_go_back()
	elif not rows.is_empty():
		_steer()


func _steer() -> void:
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	var turn: int = int(PokeButton.RIGHT in repeated) - int(PokeButton.LEFT in repeated)
	if step != 0 and list.move(step) or turn != 0 and _turned(turn):
		sound("select")
		_draw_list()
	elif PokeButton.A in pressed:
		sound("select")
		_pick(rows[list.at()])


func _turned(by: int) -> bool: # A page has no values, so it turns by a windowful.
	if _tall():
		return range(list.shown).any(func(_row: int) -> bool: return list.move(by))
	if menu == null or not menu.turn(rows[list.at()], by):
		return false
	_read()
	return true


func _pick(row: Dictionary) -> void:
	if menu == null:
		leave({"action": "item_move", "move": int(row["move"])})
	elif menu.pick(row, list.place()):
		_show_level(Vector2i.ZERO)
	else:
		_read()
		_draw_list()


func _go_back() -> void:
	var place: Variant = menu.back() if menu != null else null
	if place == null:
		leave({})
	else:
		_show_level(place)
