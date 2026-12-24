class_name Gen3MenuScreen
extends Gen3Screen # The windows, messages, choices, fades and nested pages the party, bag, summary and shop screens share.

const FADE_LAST: int = 16
const REPEAT_START: int = 40 # `gKeyRepeatStartDelay` and `gKeyRepeatContinueDelay`.
const REPEAT_NEXT: int = 5
const CANCELLED: int = -1 # What [method choose] answers for B.
const CURSOR: int = 0xEF # ▶.
const LEVEL_UP_FRAMES: int = 80 # MUS_LEVEL_UP's row of `sFanfares`.
const RUBY_CURSOR: int = 0x2D9F # `sub_8072D18`'s colour.
const METRICS: Dictionary = { # Where a window's rows start, its text's x beside the cursor, a message's own corner and line, and `TEXT_COLOR_*` indices.
	&"ruby": {"top": 0, "left": 0, "row": 16, "message_top": 0, "line": 16, "ink": [1, 8], "blue": [1, 8], "paper": 15, "yes_no": Rect2i(24, 9, 5, 4)},
	&"firered": {"top": 2, "left": 8, "row": 16, "message_top": 1, "line": 15, "ink": [2, 3], "blue": [8, 9], "paper": 1, "yes_no": Rect2i(21, 9, 6, 4)},
	&"emerald": {"top": 1, "left": 8, "row": 16, "message_top": 1, "line": 16, "ink": [2, 3], "blue": [8, 9], "paper": 1, "yes_no": Rect2i(21, 9, 5, 4)},
}
const SOUND_EFFECTS: Dictionary = { # `SE_*` and `MUS_*` by each engine's own numbers.
	&"ruby": {"failure": 0x20, "use_item": 1, "flute": 0x75, "shop": 0x5F, "level_up": 0x16F, "pocket": 5, "bag_cursor": 5, "repel": 0x2F, "select": 5},
	&"firered": {"failure": 0x1A, "use_item": 1, "flute": 0x6E, "shop": 0xF8, "level_up": 0x101, "pocket": 0xF6, "bag_cursor": 0xF5, "repel": 0x29, "select": 5},
	&"emerald": {"failure": 0x20, "use_item": 1, "flute": 0x75, "shop": 0x5F, "level_up": 0x16F, "pocket": 5, "bag_cursor": 5, "repel": 0x2F, "select": 5},
}

var data: GameData
var events: Gen3EventData
var engine: StringName
var options: Dictionary
var font: Gen3Font
var metrics: Dictionary
var held: Array[int] = []
var pressed: Array[int] = []
var repeated: Array[int] = [] # New keys, and the held ones once they repeat.
var windows: Dictionary = {} # [Gen3MenuWindow]s by name, drawn in the order they opened.
var fade: int = FADE_LAST
var clock: int = 0
var vocabulary: StringName = &"menu" # The section [method words] looks in before `menu`.
var _fade_step: int = 0
var _faded: Callable
var _task: Callable
var _child: Gen3Screen
var _child_done: Callable
var _last_held: Array[int] = []
var _repeat: int = REPEAT_START
var _palettes: Dictionary = {}
var _printer: Gen3Printer
var _speech: StringName = Gen3Font.NORMAL # The font [method say] prints with.
var _said: Callable
var _choice: Dictionary = {}


func _init(game_data: GameData, event_data: Gen3EventData, screen_options: Dictionary = {}) -> void:
	data = game_data
	events = event_data
	options = screen_options
	engine = Gen3FieldInput.ENGINES[data.id]
	metrics = METRICS[engine]
	font = Gen3Font.new(data.gen3_assets(&"ui"), engine)


func frame(held_keys: Array[int], pressed_keys: Array[int]) -> void:
	if finished:
		return
	if _child != null:
		_run_child(held_keys, pressed_keys)
		return
	clock += 1
	held = held_keys
	pressed = pressed_keys
	_repeat_keys()
	animate()
	if _fade_step != 0:
		fade = clampi(fade + _fade_step, 0, FADE_LAST)
		if fade == 0 or fade == FADE_LAST:
			_fade_step = 0
			_call(_faded)
	else:
		_call(_task)


func nested() -> Gen3Screen:
	return _child


func picture() -> Image:
	if _child != null:
		return _child.picture()
	var canvas := Gen3Canvas.new()
	draw(canvas)
	for name: StringName in windows:
		(windows[name] as Gen3MenuWindow).draw_on(canvas)
	draw_over(canvas)
	canvas.fade(fade)
	return canvas.image


func animate() -> void: # The page's sprites, which run through its fades and messages.
	pass


func draw(_canvas: Gen3Canvas) -> void: # Everything under the windows.
	pass


func draw_over(_canvas: Gen3Canvas) -> void: # What the page has over them.
	pass


func setting(name: String) -> int: # What the opener asks for, or the player's own option.
	return int(options.get(name, events.options.get(name, 0)))


func finish(answer: Dictionary = {}) -> void: # Drops every callback, whose lambdas would otherwise keep this page alive.
	super(answer)
	for name: StringName in [&"_task", &"_faded", &"_said", &"_child_done"]:
		set(name, Callable())
	_choice = {}


static func _call(body: Callable) -> void:
	if body.is_valid():
		body.call()


func _repeat_keys() -> void: # `ReadKeys`.
	repeated = pressed
	if not held.is_empty() and held == _last_held:
		_repeat -= 1
		if _repeat == 0:
			repeated = held
			_repeat = REPEAT_NEXT
	else:
		_repeat = REPEAT_START
	_last_held = held.duplicate()


func task(body: Callable) -> void: # What [method frame] runs once no fade or nested page is up.
	_task = body


func fade_in(then: Callable) -> void:
	fade = FADE_LAST
	_fade_step = -1
	_faded = then
	_task = then


func resume(body: Callable) -> void: # Lets [param body] put its windows up, then fades in on what it left to run.
	body.call()
	fade_in(_task)


func fade_out(then: Callable) -> void:
	_fade_step = 1
	_faded = then


func leave(answer: Dictionary) -> void: # Fades to black and finishes with [param answer].
	fade_out(finish.bind(answer))


func nest(page: Gen3Screen, then: Callable) -> void: # Fades out, runs [param page] and gives its result to [param then], which fades this one back in.
	var start := func() -> void:
		_child = page
		_child_done = then
	if fade == FADE_LAST and _fade_step == 0:
		start.call()
	else:
		fade_out(start)


func _run_child(held_keys: Array[int], pressed_keys: Array[int]) -> void:
	_child.frame(held_keys, pressed_keys)
	sounds.append_array(_child.take_sounds())
	if not _child.finished:
		return
	var answer: Dictionary = _child.result
	_child = null
	_child_done.call(answer)


func effect(name: String) -> void: # A sound by the engine's own number.
	if name == "select":
		sound(name)
	else:
		sounds.append({"kind": "sound", "id": int(SOUND_EFFECTS[engine][name])})


func fanfare(name: String) -> void:
	sounds.append({"kind": "fanfare", "id": int(SOUND_EFFECTS[engine][name])})


func words(name: String, values: Dictionary = {}) -> String: # A text of the cartridge's own; [param values] fill `STR_VAR_n` by number.
	var bytes: PackedByteArray = data.gen3_assets(_vocabulary(name)).bytes("text_%s" % name)
	var expanded: Dictionary = {"PLAYER": events.player_name, "RIVAL": events.rival_name}
	for number: Variant in values:
		expanded["STR_VAR_%d" % number if number is int else String(number)] = str(values[number])
	return Gen3Text.expand_placeholders(Gen3Text.decode_fixed(data.id, bytes, 0, bytes.size()), expanded)


func has_words(name: String) -> bool:
	return data.gen3_assets(_vocabulary(name)).has("text_%s" % name)


func _vocabulary(name: String) -> StringName:
	return vocabulary if data.gen3_assets(vocabulary).has("text_%s" % name) else &"menu"


func colors(kind: StringName) -> PackedInt32Array: # The palettes windows print with: `text` under selections and messages, `menu` under one-line prompts, `help` under FireRed's bar.
	if not _palettes.has(kind):
		var ui: Gen3Assets = data.gen3_assets(&"ui")
		var bank: int = {&"text": 0, &"help": 2, &"menu": 3}[kind] * 0x20
		var bytes: PackedByteArray = ui.bytes("text_palette")
		if engine == &"emerald":
			bytes = ui.bytes("menu_palette") if kind == &"menu" else data.gen3_assets(&"menu").bytes("message_palette")
		elif engine == &"firered":
			bytes = bytes.slice(bank, bank + 0x20)
		_palettes[kind] = Gen3Canvas.colors(bytes, true)
	return _palettes[kind]


func pair(palette: PackedInt32Array, indices: Array) -> PackedInt32Array:
	return PackedInt32Array([palette[indices[0]], palette[indices[1]]])


func open(name: StringName, area: Rect2i, kind: StringName = &"user", palette: StringName = &"text") -> Gen3MenuWindow: # Kinds are the player's `user` frame, FireRed's `std` one, the `message` box, its `help` bar, the field's `dialogue` box and `none`.
	var window := Gen3MenuWindow.new(area, {&"none": Vector2i.ZERO, &"help": Vector2i.ZERO, &"message": Vector2i(2, 1), &"dialogue": Vector2i(2, 1)}.get(_kind(kind), Vector2i.ONE), font)
	window.palette = colors(palette)
	window.ink = pair(window.palette, metrics["ink"])
	if kind != &"none":
		window.paper = window.palette[metrics["paper"]]
		_frame(window, _kind(kind))
	windows.erase(name)
	windows[name] = window
	return window


func close(name: StringName) -> void:
	windows.erase(name)


func _kind(kind: StringName) -> StringName: # Only FireRed has a second plain frame, and Ruby's menus print messages in the player's.
	if kind == &"std" and engine != &"firered" or kind == &"message" and engine == &"ruby":
		return &"user"
	return &"message" if kind == &"dialogue" and engine != &"ruby" else kind


func _frame(window: Gen3MenuWindow, kind: StringName) -> void:
	var menu: Gen3Assets = data.gen3_assets(&"menu")
	match kind:
		&"message": _message_frame(window, menu.bytes("message_frame"))
		&"dialogue": _dialogue_frame(window)
		&"help": _help_frame(window, menu.bytes("help_frame"))
		&"std": window.canvas.frame(Gen3Canvas.tiles(menu.bytes("std_frame"), colors(&"menu"), 9), Rect2i(Vector2i.ONE, window.area.size), window.paper)
		_:
			var ui: Gen3Assets = data.gen3_assets(&"ui")
			var number: int = setting("frame")
			var palette: PackedInt32Array = Gen3Canvas.colors(ui.bytes("frame_palette_%d" % number))
			window.canvas.frame(Gen3Canvas.tiles(ui.bytes("frame_%d" % number), palette, 9), Rect2i(Vector2i.ONE, window.area.size), window.paper)


func _help_frame(window: Gen3MenuWindow, tiles: PackedByteArray) -> void: # DrawHelpMessageWindowTilesById.
	var sheet: Image = Gen3Canvas.tiles(tiles, window.palette, 20)
	for y: int in window.area.size.y:
		var tile: int = 0 if y == 0 else (14 if y == window.area.size.y - 1 else 5)
		for x: int in window.area.size.x:
			window.canvas.draw(sheet, Vector2i(x, y) * 8, Rect2i(tile * 8, 0, 8, 8))


func _message_frame(window: Gen3MenuWindow, tiles: PackedByteArray) -> void: # WindowFunc_DrawDialogFrameWithCustomTileAndPalette, whose lower rows are the upper ones upside down.
	var sheet: Image = Gen3Canvas.tiles(tiles, window.palette, tiles.size() / GbaTiles.TILE_BYTES)
	var turned: Image = sheet.duplicate()
	turned.flip_y()
	window.canvas.fill(Rect2i(window.inset, window.area.size * 8), window.paper)
	var width: int = window.area.size.x + 4
	var last: int = window.area.size.y + 1
	for y: int in last + 1:
		for x: int in width:
			var tile: int = _message_tile(x, y, width, last)
			if tile >= 0:
				var lower: bool = y == last or engine == &"firered" and y > last / 2
				window.canvas.draw(turned if lower else sheet, Vector2i(x, y) * 8, Rect2i(tile * 8, 0, 8, 8))


func _dialogue_frame(window: Gen3MenuWindow) -> void: # Ruby's `Menu_DisplayDialogueFrame`.
	var size: Vector2i = window.area.size + Vector2i(4, 2)
	var map := PackedByteArray()
	map.resize(size.x * size.y * 2)
	for cell: int in size.x * size.y:
		map.encode_u16(cell * 2, Gen3FieldMessage.ruby_frame(cell % size.x, cell / size.x, window.area.size.x))
	window.canvas.fill(Rect2i(window.inset, window.area.size * 8), window.paper)
	window.canvas.draw(Gen3Canvas.tilemap(data.world_text_box().get("frame", PackedByteArray()), map, window.palette, size), Vector2i.ZERO)


func _message_tile(x: int, y: int, width: int, last: int) -> int: # -1 where the window's own tiles show.
	var side: int = {0: 0, 1: 1, width - 2: 3, width - 1: 4}.get(x, 2)
	if engine == &"firered":
		var row: int = mini(y, last - y)
		if side == 2:
			return 2 if row == 0 else -1
		return row * 5 + side - (1 if row == 2 and side > 2 else 0)
	if y == 0 or y == last:
		return [1, 3, 4, 6, -1][side] if x != width - 3 else 5
	return [7, 9, -1, 10, -1][side]


func say(message: String, then: Callable, area: Rect2i = Rect2i(2, 15, 27, 4), kind: StringName = &"message", speed: int = -1) -> void: # Prints in the page's message window, waits out its prompts and calls [param then]; the window stays.
	var window: Gen3MenuWindow = open(&"message", area, kind)
	var text_speed: int = setting("text_speed") if speed < 0 else speed
	_printer = Gen3Printer.new(font, area.size * 8, window.palette, metrics["ink"] + [metrics["paper"]], {"style": _speech, "line": metrics["line"], "top": Vector2i(0, metrics["message_top"]),
		"arrow": Gen3Printer.arrow_frames(data, engine, window.palette)})
	_printer.start(message, Gen3Printer.SPEEDS[engine][text_speed])
	_said = then
	_task = _run_message


func _run_message() -> void:
	var press: bool = PokeButton.A in pressed or PokeButton.B in pressed
	if _printer.frame(PokeButton.A in held or PokeButton.B in held, press):
		sound("select")
	(windows[&"message"] as Gen3MenuWindow).picture(_printer.image, Vector2i.ZERO)
	if _printer.done():
		_task = Callable()
		_said.call()


func ask(message: String, yes: Callable, no: Callable, area: Rect2i = Rect2i(2, 15, 27, 4), kind: StringName = &"message") -> void: # A message, then its YES/NO box.
	say(message, func() -> void: yes_no(yes, no), area, kind)


func yes_no(yes: Callable, no: Callable, area: Rect2i = metrics["yes_no"]) -> void:
	choose(&"yes_no", area, [words("yes"), words("no")], func(index: int) -> void:
		close(&"yes_no")
		(yes if index == 0 else no).call(), {"wrap": false, "line": 14 if engine == &"firered" else 16})


func choose(name: StringName, area: Rect2i, labels: Array, then: Callable, settings: Dictionary = {}) -> void: # A cursor over [param labels]; [param then] gets the row, or [constant CANCELLED]. Settings: `wrap`, `cursor`, `blue` (rows), `line`, `moved` (Callable), `width` (Ruby's box), `sheet` (an open window).
	var window: Gen3MenuWindow = settings["sheet"] if settings.has("sheet") else open(name, area)
	_choice = {"window": window, "labels": labels, "then": then, "at": int(settings.get("cursor", 0)), "wrap": settings.get("wrap", labels.size() > 3), "line": int(settings.get("line", metrics["row"])),
		"moved": settings.get("moved", Callable()), "width": int(settings.get("width", area.size.x)) * 8, "blue": settings.get("blue", []), "shown": int(settings.get("shown", labels.size())), "scroll": 0}
	_draw_choice()
	_task = _run_choice


func choice_row(row: int) -> int:
	return int(metrics["top"]) + (row - int(_choice["scroll"])) * int(_choice["line"])


func _draw_choice() -> void:
	var window: Gen3MenuWindow = _choice["window"]
	window.clear()
	var labels: Array = _choice["labels"]
	var shown: int = _choice["shown"]
	_choice["scroll"] = clampi(_choice["scroll"], maxi(int(_choice["at"]) - shown + 1, 0), _choice["at"])
	for row: int in range(_choice["scroll"], int(_choice["scroll"]) + shown):
		var blue: bool = row in _choice["blue"]
		window.text(Vector2i(metrics["left"], choice_row(row)), labels[row], pair(window.palette, metrics["blue" if blue else "ink"]))
	draw_cursor(window, Vector2i(0, choice_row(_choice["at"])), _choice["width"])
	_call(_choice["moved"].bind(_choice["at"]) if (_choice["moved"] as Callable).is_valid() else Callable())


func draw_cursor(window: Gen3MenuWindow, at: Vector2i, width: int) -> void: # ▶, or Ruby's rounded box around [param width] pixels.
	if engine != &"ruby":
		window.text(at, PackedByteArray([CURSOR, Gen3Text.EOS]))
		return
	window.box = Rect2i(at - Vector2i(1, 0), Vector2i(width + 2, 16))
	window.box_color = Gen3FieldVram.rgba(RUBY_CURSOR)


func _run_choice() -> void: # `Menu_ProcessInput`, with `Menu_ProcessInputNoWrap` for short lists.
	if PokeButton.A in pressed or PokeButton.B in pressed:
		sound("select")
		_task = Callable()
		(_choice["then"] as Callable).call(int(_choice["at"]) if PokeButton.A in pressed else CANCELLED)
		return
	var step: int = int(PokeButton.DOWN in repeated) - int(PokeButton.UP in repeated)
	var count: int = (_choice["labels"] as Array).size()
	var next: int = posmod(int(_choice["at"]) + step, count) if _choice["wrap"] else clampi(int(_choice["at"]) + step, 0, count - 1)
	if next != int(_choice["at"]):
		sound("select")
		_choice["at"] = next
		_draw_choice()
