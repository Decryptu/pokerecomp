class_name Gen3OptionScreen
extends Gen3Scene # option_menu.c: six settings and CANCEL, the rows off the cursor darkened.

const FRAME_ROW: int = 5
const CANCEL_ROW: int = 6
const COUNTS: Array = [3, 2, 2, 2, 3]
const KEYS: Array = ["text_speed", "scene", "style", "stereo", "button_mode", "frame"]
const ENGINES: Dictionary = { # `dim` is the `BLDY` off the cursor and `columns` where Ruby writes each choice.
	&"ruby": {
		"title": Rect2i(3, 1, 24, 2), "window": Rect2i(3, 5, 24, 14), "text": 8, "row": 16, "top": 0, "dim": 7,
		"bright": Rect2i(24, 40, 191, 16), "columns": [[120, 155, 184], [120, 190], [120, 190], [120, 172], [120, 166, 188]],
	},
	&"firered": {
		"title": Rect2i(2, 3, 26, 2), "window": Rect2i(2, 7, 26, 12), "text": 8, "row": 13, "top": 2, "dim": 2,
		"bright": Rect2i(16, 58, 208, 14),
	},
	&"emerald": {
		"title": Rect2i(2, 1, 26, 2), "window": Rect2i(2, 5, 26, 14), "text": 8, "row": 16, "top": 1, "dim": 4,
		"bright": Rect2i(16, 40, 208, 16),
	},
}
const VALUE_LEFT: int = 130 # FireRed writes only the choice taken.
const CHOICE_LEFT: int = 104 # Emerald spreads them from here to [constant CHOICE_END].
const CHOICE_END: int = 198

var cursor: int = 0
var values: Array[int] = []
var _assets: Gen3Assets
var _look: Dictionary
var _given: Dictionary
var _leaving: bool = false
var _palette: PackedInt32Array
var _paper: int
var _backdrop: int


func _init(game_data: GameData, options: Dictionary = {}) -> void: # [param options] is the settings edited; `backdrop` (BGR555) is the colour the last screen left behind Ruby's and FireRed's windows.
	super(game_data)
	help_for = Gen3HelpTopics.Context.OPTIONS
	_assets = data.gen3_assets(&"main_menu")
	_look = ENGINES[engine]
	_given = options
	values.assign([
		clampi(int(options.get("text_speed", 1)), 0, 2), 0 if bool(options.get("scene", true)) else 1,
		clampi(int(options.get("style", 0)), 0, 1), 1 if bool(options.get("stereo", false)) else 0,
		clampi(int(options.get("button_mode", 0)), 0, 2), clampi(int(options.get("frame", 0)), 0, _frames() - 1),
	])
	var kept: PackedByteArray = _assets.bytes("option_backdrop") if _assets.has("option_backdrop") else _assets.bytes("menu_palette")
	_backdrop = int(options.get("backdrop", BLACK if engine == &"firered" else kept.decode_u16(0)))
	_palette = colors_of("text_palette", ui) if engine == &"ruby" else colors_of("option_text", _assets)
	_paper = _palette[15 if engine == &"ruby" else 1]
	fade(0, 16, 0)


func _frames() -> int:
	return maxi(shared.bytes("frames").size() / Gen3SceneAssets.FRAME_BYTES, 1)


func _step() -> void:
	if fading():
		return
	if _leaving:
		_close()
		return
	var keys: Array[int] = repeated if engine == &"firered" else pressed
	if hit(PokeButton.B) or (hit(PokeButton.A) and (engine == &"firered" or cursor == CANCEL_ROW)):
		_leaving = true
		fade(0, 0, 16)
	elif PokeButton.RIGHT in keys or PokeButton.LEFT in keys:
		if cursor < CANCEL_ROW:
			var count: int = _frames() if cursor == FRAME_ROW else int(COUNTS[cursor])
			values[cursor] = posmod(values[cursor] + (1 if PokeButton.RIGHT in keys else -1), count)
	elif PokeButton.UP in keys:
		cursor = posmod(cursor - 1, CANCEL_ROW + 1)
	elif PokeButton.DOWN in keys:
		cursor = posmod(cursor + 1, CANCEL_ROW + 1)


func _close() -> void:
	var out: Dictionary = _given.duplicate()
	out.erase("backdrop")
	for index: int in KEYS.size():
		out[KEYS[index]] = values[index]
	out["scene"] = values[1] == 0
	out["stereo"] = values[3] == 1
	finish(out)


func _text(target: Image, at: Vector2i, name: String, ink: Array, color: int = -1) -> int: # Ruby's strings open with the palette they print in.
	var codes: PackedByteArray = _assets.bytes(name)
	if engine != &"ruby":
		if color >= 0 and codes.size() > 6 and codes[0] == Gen3Text.EXT_CTRL_CODE:
			codes = codes.duplicate()
			codes[2] = color
			codes[5] = color + 1
		return write(target, at, codes, _palette, ink)
	return write(target, at, codes.slice(3), _ruby_palette(color if color >= 0 else codes[2]), [1, 8])


func _ruby_palette(bank: int) -> PackedInt32Array:
	return _palette if bank == 15 else colors_of("option_text", _assets).slice((bank - 8) * 16, (bank - 7) * 16)


func _rows() -> Image: # The options' window on its own, which is what darkens; its border too on Ruby alone.
	return cached(["rows", values.duplicate()], func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var window: Rect2i = _look["window"]
		var origin: Vector2i = window.position * 8
		if engine == &"ruby":
			canvas.frame(window_frame(values[FRAME_ROW]), window, _paper)
		else:
			canvas.fill(Rect2i(origin, window.size * 8), _paper)
		for row: int in CANCEL_ROW + 1:
			var y: int = origin.y + int(_look["top"]) + row * int(_look["row"])
			_text(canvas.image, Vector2i(origin.x + int(_look["text"]), y), "option_%d" % row, [2, 3])
			if row < CANCEL_ROW:
				_choices(canvas.image, Vector2i(origin.x, y), row)
		return canvas.image)


func _choices(target: Image, at: Vector2i, row: int) -> void:
	if engine == &"firered":
		var x: int = _text(target, at + Vector2i(VALUE_LEFT, 0), "choice_%d_%d" % [row, 0 if row == FRAME_ROW else values[row]], [5, 4])
		if row == FRAME_ROW:
			write(target, Vector2i(x, at.y), "%2d" % (values[row] + 1), _palette, [5, 4])
	elif row == FRAME_ROW:
		_frame_choice(target, at)
	else:
		for index: int in int(COUNTS[row]):
			var taken: bool = values[row] == index
			var x: int = int(_look["columns"][row][index]) if engine == &"ruby" else at.x + _spread(row, index)
			_text(target, Vector2i(x, at.y), "choice_%d_%d" % [row, index], [2, 3], ((8 if taken else 15) if engine == &"ruby" else (4 if taken else 6)))


func _frame_choice(target: Image, at: Vector2i) -> void:
	var number: String = str(values[FRAME_ROW] + 1)
	if engine == &"ruby":
		_text(target, Vector2i(120, at.y), "choice_5_0", [1, 8])
		write(target, Vector2i(144, at.y), number, _ruby_palette(8), [1, 8])
	else:
		_text(target, at + Vector2i(CHOICE_LEFT, 0), "choice_5_0", [2, 3])
		write(target, at + Vector2i(CHOICE_LEFT + 24, 0), number, _palette, [4, 5])


func _spread(row: int, index: int) -> int: # `TextSpeed_DrawChoices` and its like: the first at the left, the last to the right, a middle one between.
	if index == 0:
		return CHOICE_LEFT
	var last: int = _choice_width(row, int(COUNTS[row]) - 1)
	if index == int(COUNTS[row]) - 1:
		return CHOICE_END - last
	return (_choice_width(row, 0) - (_choice_width(row, 1) - (CHOICE_END - CHOICE_LEFT)) - last) / 2 + CHOICE_LEFT


func _choice_width(row: int, index: int) -> int:
	return font.width(_assets.bytes("choice_%d_%d" % [row, index]).slice(6))


func _frame_layer() -> Image: # What never darkens: the heading and, but for Ruby, both borders.
	return cached(["border", values[FRAME_ROW]], func() -> Image:
		var canvas := Gen3Canvas.new(Gen3Canvas.CLEAR)
		var title: Rect2i = _look["title"]
		if engine != &"ruby":
			canvas.frame(window_frame(values[FRAME_ROW]), _look["window"], Gen3Canvas.CLEAR)
		canvas.frame(window_frame(-1 if engine == &"firered" else values[FRAME_ROW]), title, _paper)
		_text(canvas.image, title.position * 8 + Vector2i(8, 0 if engine == &"ruby" else 1), "option_title", [2, 3])
		if engine == &"firered":
			_draw_bar(canvas)
		return canvas.image)


func _draw_bar(canvas: Gen3Canvas) -> void: # `OptionMenu_PickSwitchCancel`.
	var colors: PackedInt32Array = Gen3Canvas.colors(shared.bytes("window_palettes").slice(0x40, 0x60))
	var codes: PackedByteArray = _assets.bytes("pick_switch")
	canvas.fill(Rect2i(0, 0, 240, 16), colors[15])
	var scratch := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(240, 16))
	var wide: int = write(scratch.image, Vector2i.ZERO, codes, colors, [1, 2], {"style": Gen3Font.SMALL})
	write(canvas.image, Vector2i(228 - wide, 0), codes, colors, [1, 2], {"style": Gen3Font.SMALL})


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_backdrop))
	var rows: Image = _rows()
	var dim: int = int(_look["dim"])
	if engine == &"ruby":
		canvas.fade(dim)
	canvas.draw(tinted(["rows", values.duplicate()], rows, dim, BLACK), Vector2i.ZERO)
	var lit: Rect2i = _look["bright"]
	lit.position.y += cursor * int(_look["row"])
	canvas.draw(rows, lit.position, lit)
	canvas.draw(_frame_layer(), Vector2i.ZERO)
	return shaded(canvas)
