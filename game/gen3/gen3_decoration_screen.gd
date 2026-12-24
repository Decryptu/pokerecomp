class_name Gen3DecorationScreen
extends Gen3PcPage # decoration.c's pages over the field: placing, putting away and throwing away decorations. Option `decor` is the room's [Gen3Decor] and `look` gives the field's picture anew; option `trade` only picks one for the trader.

const ROWS: int = 8
const DOLL: int = 6
const CUSHION: int = 7
const LAYOUTS: Dictionary = {
	&"ruby": {"menu": Rect2i(1, 1, 9, 8), "list": Rect2i(1, 1, 13, 18), "text": 0, "kinds": 0, "rows": 8, "counts": [86, 104], "mark": Vector2i(96, 4), "summary": Rect2i(16, 1, 13, 2), "summary_counts": [86, 104],
		"words": Rect2i(16, 13, 13, 6), "up": Vector2i(60, 8), "down": Vector2i(60, 152)},
	&"emerald": {"list": Rect2i(1, 1, 13, 18), "text": 8, "kinds": 1, "rows": 9, "counts": [0, 104], "mark": Vector2i(92, 2), "summary": Rect2i(17, 1, 12, 2), "summary_counts": [0, 96],
		"words": Rect2i(16, 13, 13, 6), "up": Vector2i(60, 12), "down": Vector2i(60, 148)},
}
const FAINT: Array[int] = [0x739C, 0x6318] # What `sub_80FE2B4` makes of Ruby's text for what the room does not take.
const MARK_TILES: Array[int] = [0xAE, 0xAF]
const PLACED_AT: Array[Vector2i] = [Vector2i(120, 78), Vector2i(128, 78), Vector2i(144, 86), Vector2i(144, 70), Vector2i(128, 70), Vector2i(120, 70), Vector2i(128, 86), Vector2i(128, 54), Vector2i(144, 70), Vector2i(144, 70)] # `sDecorationMovementInfo`'s centres.
const CURSOR_AT := Vector2i(112, 72)
const PLAYER_AT := Vector2i(112, 56) # Beside whatever is being moved, on its bottom row.
const DECORATING: int = 193 # `OBJ_EVENT_GFX_BRENDAN_DECORATING`, then May's.
const STEPS: Dictionary = {PokeButton.UP: Vector2i.UP, PokeButton.DOWN: Vector2i.DOWN, PokeButton.LEFT: Vector2i.LEFT, PokeButton.RIGHT: Vector2i.RIGHT}
const STEP_FRAMES: int = 8
const BLINK: int = 16
const VAR_RECYCLE_GOODS: int = 0x4020 # Ruby notes what was last thrown away, and never reads it.

var decor: Gen3Decor
var kind: int = 0 # The category open.
var rows: Array[int] = []
var marks: Array[int] = [] # [method Gen3Decor.marks] of them.
var layout: Dictionary
var tossing: bool = false
var trading: bool = false
var _actions: Array[String]
var _kinds: Array[String]
var _placing: int = 0 # The decoration in the player's hands.
var _looking: bool = false # The view has left the player.
var _steady: bool = false # A question is up, and nothing blinks.
var _at: Vector2i
var _step := Vector2i.ZERO
var _left: int = 0
var _asked: int = PokeButton.NONE # What was pressed while the view was still moving.
var _picked: Array = [] # The placed rows about to go back to the PC.
var _sunk: int = 0


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	super(game_data, event_data, screen_options)
	decor = options.get("decor")
	trading = bool(options.get("trade", false))
	layout = LAYOUTS[engine]
	_actions = Gen3FieldAssets.texts(data, "decor_actions")
	_kinds = Gen3FieldAssets.texts(data, "decor_kinds")
	list = Gen3ListMenu.new(1, 1, Vector2i.ZERO, engine != &"ruby")
	if trading:
		_open_kinds()
	else:
		_open_menu(0)


func animate() -> void:
	if _looking:
		options["backdrop"] = (options["look"] as Callable).call()


func draw(canvas: Gen3Canvas) -> void:
	if options.get("backdrop") != null:
		canvas.draw(options["backdrop"], Vector2i.ZERO)
	if _looking:
		_draw_hands(canvas)
	if talking:
		box.dialogue(canvas, "")


func _draw_hands(canvas: Gen3Canvas) -> void: # The decoration or the cursor, and the player beside it.
	var shown: bool = _steady or clock % (BLINK * 2) < BLINK
	var player := PLAYER_AT + Vector2i(16, 0)
	if _placing != 0:
		var row: Dictionary = Gen3FieldAssets.decoration(data, _placing)
		if shown:
			var held_up: Image = image("placed_%d" % _placing, Gen3MartAssets.placed_picture.bind(data, _placing))
			canvas.draw(held_up, PLACED_AT[row["shape"]] - held_up.get_size() / 2 + Vector2i(0, _sunk))
		player.x += (Gen3Decor.size_of(row).x - 1) * 16
	elif not _picked.is_empty():
		player += (decor.corner(_picked[0]) - _at) * 16
	elif shown:
		canvas.draw(image("cursor", _cursor), CURSOR_AT)
	canvas.draw(image("player", Gen3MartAssets.object_picture.bind(data, DECORATING + events.gender)), player)


func _cursor() -> Image:
	var assets: Gen3Assets = data.gen3_assets(&"mart_ui")
	return Gen3Canvas.tiles(assets.bytes("decor_cursor"), Gen3Canvas.colors(assets.bytes("decor_cursor_girl" if events.gender == 1 else "decor_cursor_boy")), 2)


func _open_menu(at: int) -> void: # `InitDecorationActionsWindow`.
	windows.clear()
	arrows = {}
	var area: Rect2i = layout.get("menu", Rect2i(Gen3PlayerPcScreen.MENU_AT, Vector2i(Gen3PlayerPcScreen.menu_width(_actions.map(func(label: String) -> int: return font.width(label)).max()), 8)))
	var notes: Array[String] = Gen3FieldAssets.texts(data, "decor_action_notes")
	choose(&"menu", area, _actions, _run_menu, {"cursor": at, "wrap": true, "moved": func(row: int) -> void: show_line(notes[row])})


func _run_menu(row: int) -> void:
	tossing = row == 2
	match row:
		0, 2:
			if events.decorations.is_empty():
				tell(words("pc_no_decorations"), _open_menu.bind(row))
			else:
				_open_kinds()
		1:
			if decor.rows.is_empty():
				tell(words("decor_none_out"), _open_menu.bind(row))
			else:
				windows.clear()
				hush()
				_look_around(0)
		_: finish({"action": "close"})


func _refused(category: int) -> bool: # A room takes only dolls and cushions.
	return not trading and not decor.in_base and category not in [DOLL, CUSHION]


func _open_kinds() -> void: # `InitDecorationCategoriesWindow`.
	windows.clear()
	hush()
	arrows = {}
	list.resize(_kinds.size() + 1, _kinds.size() + 1)
	list.scroll = 0
	list.row = kind
	_open_list()
	_draw_kinds()
	task(_browse_kinds)


func _open_list() -> Gen3MenuWindow:
	var window: Gen3MenuWindow = open(&"list", layout["list"])
	if engine == &"emerald":
		window.palette = Gen3Canvas.colors(data.gen3_assets(&"mart_ui").bytes("decor_menu_palette"), true)
		window.ink = pair(window.palette, metrics["ink"])
	return window


func _faint(window: Gen3MenuWindow) -> PackedInt32Array:
	return pair(window.palette, [4, 5]) if engine == &"emerald" else PackedInt32Array(FAINT.map(Gen3FieldVram.rgba))


func _draw_kinds() -> void:
	var window: Gen3MenuWindow = windows[&"list"]
	window.clear()
	for row: int in _kinds.size():
		_draw_kind(window, row, Vector2i(layout["text"], int(layout["kinds"]) + row * ROW), layout["counts"], _faint(window) if not tossing and _refused(row) else window.ink)
	window.text(Vector2i(layout["text"], int(layout["kinds"]) + _kinds.size() * ROW), _way_out())
	draw_cursor(window, Vector2i(0, int(layout["kinds"]) + list.row * ROW), 104)


func _way_out() -> String:
	if trading and engine == &"emerald":
		return Gen3FieldAssets.texts(data, "list_end")[0]
	return words("exit" if engine == &"ruby" else "cancel")


func _draw_kind(window: Gen3MenuWindow, category: int, at: Vector2i, counts: Array, ink: PackedInt32Array) -> void: # Its name, how many the player has and how many they may have.
	var number: int = _owned(category).size()
	window.text(at, _kinds[category], ink)
	if engine == &"ruby":
		window.text_right(Vector2i(counts[0], at.y), str(number), ink)
		window.text(Vector2i(counts[0], at.y), "/", ink)
		window.text_right(Vector2i(counts[1], at.y), str(Gen3FieldAssets.DECOR_LIMITS[category]), ink)
	else:
		window.text_right(Vector2i(counts[1], at.y), "%s/%s" % [Gen3BagView.padded(number, 2), Gen3BagView.padded(Gen3FieldAssets.DECOR_LIMITS[category], 2)], ink)


func _owned(category: int) -> Array[int]:
	return Gen3Decor.owned(data, events, category)


func _browse_kinds() -> void: # `HandleDecorationCategoriesMenuInput`.
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	if PokeButton.B in pressed or PokeButton.A in pressed and list.row == _kinds.size():
		sound("select")
		kind = 0
		if trading:
			finish({"decoration": 0})
		else:
			_open_menu(2 if tossing else 0)
	elif PokeButton.A in pressed:
		sound("select")
		kind = list.row
		if _owned(kind).is_empty():
			windows.clear()
			tell(words("pc_no_decorations"), _open_kinds)
		else:
			list.scroll = 0
			list.row = 0
			_open_rows()
	elif step != 0:
		sound("select")
		list.row = posmod(list.row + step, list.count)
		_draw_kinds()


func _open_rows() -> void: # `ShowDecorationItemsWindow`.
	windows.clear()
	hush()
	rows = _owned(kind)
	if rows.is_empty():
		_open_kinds()
		return
	marks = Gen3Decor.marks(events, rows)
	list.resize(rows.size() + 1, ROWS)
	_open_list()
	var summary: Gen3MenuWindow = open(&"summary", layout["summary"])
	_draw_kind(summary, kind, Vector2i(0, metrics["top"]), layout["summary_counts"], summary.ink)
	arrows = layout
	_draw_rows()
	task(_browse_rows)


func _draw_rows() -> void:
	var window: Gen3MenuWindow = windows[&"list"]
	var style: StringName = Gen3Font.NARROW if engine == &"emerald" else Gen3Font.NORMAL
	window.clear()
	for line: int in list.shown:
		var row: int = list.scroll + line
		var at := Vector2i(layout["text"], int(layout["rows"]) + line * ROW)
		if row == rows.size():
			window.text(at, _way_out(), window.ink, style)
			continue
		window.text(at, _name(rows[row]), _faint(window) if not tossing and _refused(kind) else window.ink, style)
		if marks[row] != 0:
			window.picture(image("mark_%d" % marks[row], _mark.bind(marks[row] - 1)), Vector2i(0, at.y) + (layout["mark"] as Vector2i))
	draw_cursor(window, Vector2i(0, int(layout["rows"]) + list.row * ROW), 104)
	_describe()


func _mark(room: int) -> Image: # What says a decoration is out, in the base or the room.
	if engine == &"emerald":
		return Gen3Canvas.tiles(data.gen3_assets(&"bag_ui").bytes("info_icons"), Gen3Canvas.colors(data.gen3_assets(&"mart_ui").bytes("decor_menu_palette")), 1, MARK_TILES[room], 1)
	return Gen3Canvas.tiles(data.gen3_assets(&"mart_ui").bytes("decor_marks"), Gen3Canvas.colors(data.gen3_assets(&"bag_ui").bytes("arrows_palette")), 1, room, 1)


func _name(id: int) -> String:
	return String(Gen3FieldAssets.decoration(data, id)["name"])


func _describe() -> void: # Ruby takes the frame away on EXIT.
	var leaving: bool = list.at() == rows.size()
	if leaving and engine == &"ruby":
		close(&"words")
		return
	var window: Gen3MenuWindow = open(&"words", layout["words"])
	window.text(Vector2i(0, metrics["message_top"]), words("pc_go_back") if leaving else Gen3MartAssets.text(data, rows[list.at()]))


func _browse_rows() -> void: # `HandleDecorationItemsMenuInput`.
	if PokeButton.B in pressed or PokeButton.A in pressed and list.at() == rows.size():
		sound("select")
		_open_kinds()
	elif PokeButton.A in pressed:
		sound("select")
		_choose_row()
	elif step_list():
		_draw_rows()


func _choose_row() -> void:
	var id: int = rows[list.at()]
	var out: bool = marks[list.at()] != 0
	windows.clear()
	arrows = {}
	if trading:
		finish({"decoration": 0xFFFF if out else id})
	elif tossing:
		_toss(id, out)
	elif _refused(kind):
		_report(words("decor_not_here"), _open_rows)
	elif out:
		_report(words("decor_in_use"), _open_rows)
	elif decor.full():
		_report(words("decor_base_full" if decor.in_base else "decor_room_full", {1: decor.limit}), _open_rows)
	else:
		_look_around(id)


func _toss(id: int, out: bool) -> void: # `DecorationItemsMenuAction_AttemptToss`.
	if out:
		_report(words("decor_keep"), _open_rows)
		return
	tell(words("decor_discard", {1: _name(id)}), yes_no.bind(func() -> void:
		if engine == &"ruby":
			events.var_set(VAR_RECYCLE_GOODS, id)
		events.decorations.erase(id)
		_report(words("decor_thrown"), _open_rows), _open_rows))


func _report(message: String, then: Callable) -> void: # A text that waits for A or B, silently.
	tell(message, func() -> void: task(func() -> void:
		if PokeButton.A in pressed or PokeButton.B in pressed:
			then.call()))


func _look_around(id: int) -> void: # The view goes along with the decoration [param id], or with the cursor that puts them away.
	fade_out(func() -> void:
		_placing = id
		_at = decor.avatar.object().current
		_sunk = 0
		_looking = true
		decor.look_around()
		_go_on()
		fade_in(_task))


func _go_on() -> void: # `ContinueDecorating` and `ContinuePuttingAwayDecorations`.
	hush()
	_steady = false
	_picked = []
	_asked = PokeButton.NONE
	_left = 0
	task(_move)


func _move() -> void:
	if _left > 0:
		decor.glide(_step * 2)
		_left -= 1
	for button: int in [PokeButton.A, PokeButton.B]:
		if _asked == PokeButton.NONE and button in pressed:
			_asked = button
	if _left > 0:
		return
	if _asked != PokeButton.NONE:
		_steady = true
		task(_ask)
		return
	var ways: Array = held.filter(func(button: int) -> bool: return STEPS.has(button))
	var size: Vector2i = Gen3Decor.size_of(Gen3FieldAssets.decoration(data, _placing)) if _placing != 0 else Vector2i.ONE
	if ways.size() == 1 and decor.inside(_at + (STEPS[ways[0]] as Vector2i), size, STEPS[ways[0]]):
		_step = STEPS[ways[0]]
		_at += _step
		_left = STEP_FRAMES


func _ask() -> void:
	if _placing == 0:
		_ask_away()
	elif _asked == PokeButton.B:
		tell(words("decor_cancel"), yes_no.bind(_return_to_rows, _go_on))
	elif decor.can_place(_placing, _at):
		tell(words("decor_place"), yes_no.bind(_place, _go_on))
	else:
		effect("failure")
		_report(words("decor_refused"), _go_on)


func _place() -> void: # `PlaceDecoration`.
	hush()
	decor.place(_placing, _at)
	_sunk = 2
	_return_to_rows()


func _return_to_rows() -> void:
	hush()
	fade_out(func() -> void:
		_stop_looking()
		_open_rows()
		fade_in(_task))


func _stop_looking() -> void:
	decor.look_back()
	animate()
	_looking = false
	_placing = 0
	_picked = []


func _ask_away() -> void: # `AttemptPutAwayDecoration_`.
	_picked = decor.under(_at) if _asked == PokeButton.A else []
	if not _picked.is_empty():
		tell(words("decor_return"), yes_no.bind(_put_away, _go_on))
	elif _asked == PokeButton.B or decor.is_computer(_at):
		tell(words("decor_stop"), yes_no.bind(_stop, _go_on))
	else:
		_report(words("decor_nothing"), _go_on)


func _put_away() -> void: # `Task_PutAwayDecoration`.
	hush()
	fade_out(func() -> void:
		decor.put_away(_picked)
		fade_in(func() -> void: _report(words("decor_returned"), _go_on)))


func _stop() -> void: # `StopPuttingAwayDecorations`.
	hush()
	fade_out(func() -> void:
		_stop_looking()
		_open_menu(0)
		fade_in(_task))
