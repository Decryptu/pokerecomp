class_name Gen3BattleBox
extends RefCounted # The battle's BG0: the message window, the action and move menus, the yes/no box and the level-up stats, on the cartridge's own tilemap.

const MESSAGE: int = 0 # `gBattle_BG0_Y` over 160.
const ACTION: int = 1
const MOVE: int = 2
const AREA := Rect2i(0, 112, 240, 48)
const FRAME_TILES: Array[int] = [0x12, 0x22]
const WINDOW_BANK: int = 5
const INK: Array[int] = [13, 15] # The menus' text and shadow; their paper is 14.
const PP_INK: Array[int] = [12, 11]
const ACTION_CELLS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
const DARK_ARROW_X: int = 64 # `DARK_DOWN_ARROW_OFFSET` in FireRed's strip.
const CURSOR_BOX: int = 16
const RED: int = 0x2D9F # `MenuCursor_Create814A5C0`'s colour.
const YES_NO: Array[String] = ["Yes", "No"]
const STAT_NAMES: Dictionary = {
	&"emerald": ["MAX. HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED"], &"firered": ["MAX. HP", "ATTACK", "DEFENSE", "SP. ATK", "SP. DEF", "SPEED"],
	&"ruby": ["HP", "SP. ATK", "ATTACK", "SP. DEF", "DEFENSE", "SPEED"],
}
const STAT_ORDER: Dictionary = {&"emerald": [0, 1, 2, 4, 5, 3], &"firered": [0, 1, 2, 4, 5, 3], &"ruby": [0, 4, 1, 5, 2, 3]} # Into [constant Gen3Mon.STAT_KEYS].
const LAYOUT: Dictionary = { # `gBattleWindowTemplates` and `sTextOnWindowsInfo_Normal`, or Ruby's `Text_InitWindow` arguments, in pixels from the box's own page.
	&"emerald": {"message": Rect2i(16, 120, 208, 32), "top": Vector2i(0, 1), "shadow": 6, "prompt": Vector2i(9, 121), "menu": Vector2i(136, 121), "column": 56,
		"action_cursor": Vector2i(128, 120), "action_step": Vector2i(56, 16), "moves": Vector2i(16, 121), "move_step": Vector2i(72, 16), "move_cursor": Vector2i(8, 120), "move_font": Gen3Font.NARROW,
		"pp": Vector2i(168, 121), "pp_font": Gen3Font.NARROW, "remaining": Vector2i(202, 121), "remaining_font": Gen3Font.NORMAL, "type": Vector2i(168, 137), "ask": Rect2i(24, 8, 6, 6), "answers": Vector2i(208, 73), "ask_cursor": Vector2i(200, 72),
		"stats": Rect2i(18, 7, 12, 13)},
	&"firered": {"message": Rect2i(8, 120, 224, 32), "top": Vector2i(2, 2), "shadow": 6, "prompt": Vector2i(10, 122), "menu": Vector2i(136, 122), "column": 56,
		"action_cursor": Vector2i(128, 120), "action_step": Vector2i(56, 16), "moves": Vector2i(16, 121), "move_step": Vector2i(72, 16), "move_cursor": Vector2i(8, 120), "move_font": Gen3Font.SMALL,
		"pp": Vector2i(168, 122), "pp_font": Gen3Font.SMALL, "remaining": Vector2i(202, 122), "remaining_font": Gen3Font.NARROW, "type": Vector2i(168, 138), "ask": Rect2i(23, 8, 7, 6), "answers": Vector2i(200, 74), "ask_cursor": Vector2i(192, 72),
		"stats": Rect2i(18, 7, 12, 13)},
	&"ruby": {"message": Rect2i(16, 120, 208, 32), "top": Vector2i(0, 0), "shadow": 8, "prompt": Vector2i(16, 120), "menu": Vector2i(144, 120), "column": 46,
		"action_cursor": Vector2i(144, 120), "action_step": Vector2i(46, 16), "moves": Vector2i(8, 120), "move_step": Vector2i(80, 16), "move_cursor": Vector2i(8, 120), "move_font": Gen3Font.NORMAL,
		"pp": Vector2i(184, 120), "pp_font": Gen3Font.NORMAL, "remaining": Vector2i(202, 120), "remaining_font": Gen3Font.NORMAL, "type": Vector2i(184, 136), "ask": Rect2i(24, 8, 6, 6), "answers": Vector2i(200, 72), "ask_cursor": Vector2i(200, 72),
		"stats": Rect2i(11, 0, 19, 8)},
}
const RUBY_CURSOR_WIDTHS: Dictionary = {&"action_cursor": 42, &"move_cursor": 72, &"ask_cursor": 32}

var engine: StringName
var font: Gen3Font
var printer: Gen3Printer
var layout: Dictionary
var page: int = MESSAGE
var colors := PackedInt32Array() # Sixteen banks of background colours.
var popups: Array = [] # `[image, position]` rows over the page: the yes/no box, the stats.
var _assets: Gen3Assets
var _tiles := PackedByteArray()
var _pages: Array[Image] = []
var _shown: Image # The page's own window text, over which nothing prints.
var _composed: Image
var _dirty: bool = true


func _init(data: GameData, engine_name: StringName, frame: int = 0) -> void:
	engine = engine_name
	layout = LAYOUT[engine]
	_assets = data.gen3_assets(&"battle_ui")
	var ui: Gen3Assets = data.gen3_assets(&"ui")
	font = Gen3Font.new(ui, engine)
	font.adopt_voices(data.world_text_box().get("fonts", []))
	_tiles = _assets.bytes("box_tiles").duplicate()
	var tiles: PackedByteArray = ui.bytes("frame_%d" % frame)
	for first: int in FRAME_TILES:
		while _tiles.size() < (first + 9) * GbaTiles.TILE_BYTES:
			_tiles.append(0)
		for at: int in tiles.size():
			_tiles[first * GbaTiles.TILE_BYTES + at] = tiles[at]
	colors = _colors(ui.bytes("frame_palette_%d" % frame))
	for number: int in 3:
		_pages.append(Gen3Canvas.tilemap(_tiles, _assets.bytes("box_map"), colors, Vector2i(30, 6), {"stride": 32, "from": Vector2i(0, number * 20 + 14)}))
	printer = Gen3Printer.new(font, (layout["message"] as Rect2i).size, colors.slice(0, 16), [1, int(layout["shadow"]), 15], {"top": layout["top"], "arrow": _arrows(data)})
	show(MESSAGE)


func _colors(frame_palette: PackedByteArray) -> PackedInt32Array:
	var bytes: PackedByteArray = _assets.bytes("box_palette").slice(0, 32)
	bytes.append_array(frame_palette)
	bytes.resize(512)
	var window: PackedByteArray = _assets.bytes("window_palette")
	for at: int in window.size():
		bytes[WINDOW_BANK * 32 + at] = window[at]
	if window.is_empty():
		for row: Array in [[12, 0x7FE0 if engine == &"ruby" else 0x2529], [13, 0x2529], [14, 0x7FFF], [15, 0x675A]]:
			bytes.encode_u16((WINDOW_BANK * 16 + int(row[0])) * 2, row[1])
	return Gen3Canvas.colors(bytes)


func _arrows(data: GameData) -> Array[Image]: # `useAlternateDownArrow`'s darker strip where the cartridge has one.
	if engine == &"ruby":
		return Gen3Printer.arrow_frames(data, engine, colors)
	var bytes: PackedByteArray = _assets.bytes("dark_arrow") if engine == &"emerald" else data.world_text_box().get("arrow", PackedByteArray())
	var sheet: Image = Gen3Canvas.tiles(bytes, colors, 1 if engine == &"emerald" else 16)
	var out: Array[Image] = []
	for frame: int in 3:
		out.append(sheet.get_region(Rect2i(0, frame, 8, 16) if engine == &"emerald" else Rect2i(DARK_ARROW_X + frame * 16, 0, 10, 12)))
	return out


func ink(index: int) -> int:
	return colors[WINDOW_BANK * 16 + index]


func show(number: int) -> void:
	page = number
	_shown = _pages[number].duplicate()
	_dirty = true


func blank() -> void: # The message window with nothing in it.
	show(MESSAGE)
	printer.start("")


func print_message(text: Variant, speed: int, keep: bool = false, style: StringName = Gen3Font.NORMAL) -> void: # FireRed has a font each for men and women, in which its trainers speak.
	printer.style = style
	printer.start(text, speed, keep)
	if page != MESSAGE:
		show(MESSAGE)


func frame(held: bool, pressed: bool) -> bool: # True on a frame a prompt was answered.
	return printer.frame(held, pressed)


func action_menu(prompt: String, labels: Array, cursor: int) -> void:
	show(ACTION)
	var base := PackedInt32Array([colors[1], colors[int(layout["shadow"])]])
	_text(layout["prompt"], prompt, base)
	for cell: int in labels.size():
		var at: Vector2i = layout["menu"] + ACTION_CELLS[cell] * Vector2i(int(layout["column"]), 16)
		_text(at, String(labels[cell]), _ink(INK))
	_cursor(&"action_cursor", layout["action_cursor"] + ACTION_CELLS[cursor] * (layout["action_step"] as Vector2i))


func move_menu(names: Array, cursor: int, pp: Vector2i, type_name: String, asking: String = "", swap: int = -1) -> void: # [param pp] is what is left and the maximum; [param asking] replaces both with a question.
	show(MOVE)
	for slot: int in names.size():
		_text(layout["moves"] + ACTION_CELLS[slot] * (layout["move_step"] as Vector2i), String(names[slot]), _ink(INK), layout["move_font"])
	_cursor(&"move_cursor", layout["move_cursor"] + ACTION_CELLS[cursor] * (layout["move_step"] as Vector2i))
	if swap >= 0:
		_cursor(&"move_cursor", layout["move_cursor"] + ACTION_CELLS[swap] * (layout["move_step"] as Vector2i))
	if not asking.is_empty():
		_text(layout["pp"], asking, _ink(INK), layout["pp_font"])
		return
	var ruby: bool = engine == &"ruby"
	var tint: PackedInt32Array = _ink(INK) if ruby else _pp_ink(pp)
	var remaining: String = "%2d/%2d" % [pp.x, pp.y]
	_text(layout["pp"], "PP", tint, layout["pp_font"])
	_text(layout["remaining"], remaining, tint, layout["remaining_font"])
	_text(layout["type"], type_name if ruby else "TYPE/" + type_name, _ink(INK), layout["pp_font"])


func _pp_ink(pp: Vector2i) -> PackedInt32Array:
	var row: int = _pp_state(pp.x, pp.y)
	var bytes: PackedByteArray = _assets.bytes("pp_palette")
	return PackedInt32Array([Gen3FieldVram.rgba(bytes.decode_u16(row * 4)), Gen3FieldVram.rgba(bytes.decode_u16(row * 4 + 2))])


static func _pp_state(left: int, most: int) -> int: # `GetCurrentPpToMaxPpState`: a row of `gPPTextPalette`.
	if left == most:
		return 3
	if most <= 7:
		return 3 if left > (1 if most <= 2 else 2) else 2 - left
	if left == 0:
		return 2
	if left <= most / 4:
		return 1
	return 3 if left > most / 2 else 0


func ask(cursor: int) -> void:
	var picture: Image = window(layout["ask"])
	var origin: Vector2i = (layout["ask"] as Rect2i).position * 8
	for answer: int in 2:
		font.draw(picture, (layout["answers"] as Vector2i) - origin + Vector2i(0, answer * 16), YES_NO[answer], _ink(INK))
	_stamp_cursor(picture, &"ask_cursor", (layout["ask_cursor"] as Vector2i) - origin + Vector2i(0, cursor * 16))
	popups = [[picture, origin]]


func level_up(old: Array, new: Array, gains: bool) -> void: # `DrawLevelUpWindowPg1` and `Pg2`, or Ruby's two columns.
	var picture: Image = window(layout["stats"])
	var ruby: bool = engine == &"ruby"
	for row: int in 6:
		var stat: int = int(STAT_ORDER[engine][row])
		var value: int = int(new[stat]) - int(old[stat]) if gains else int(new[stat])
		var at: Vector2i = Vector2i(8 + (row & 1) * 72, 8 + (row >> 1) * 16) if ruby else Vector2i(8, 8 + row * 15)
		font.draw(picture, at, STAT_NAMES[engine][row], _ink(INK))
		var sign_text: String = ("-" if value < 0 else "+") if gains else ""
		if ruby:
			font.draw(picture, at + Vector2i(46, 0), sign_text + str(absi(value)).lpad(2 if gains else 3), _ink(INK), Gen3Font.NORMAL)
		else:
			font.draw(picture, at + Vector2i(56, 0), sign_text, _ink(INK))
			font.draw(picture, at + Vector2i(80 - 6 * str(absi(value)).length(), 0), str(absi(value)), _ink(INK))
	popups = [[picture, (layout["stats"] as Rect2i).position * 8]]


func clear_popups() -> void:
	popups = []


func window(cells: Rect2i) -> Image: # `HandleBattleWindow`: the player's frame in bank 1.
	var map := PackedByteArray()
	for y: int in cells.size.y:
		for x: int in cells.size.x:
			var column: int = 0 if x == 0 else (2 if x == cells.size.x - 1 else 1)
			var row: int = 0 if y == 0 else (2 if y == cells.size.y - 1 else 1)
			var word: int = 0x1000 | FRAME_TILES[1] + row * 3 + column
			map.append_array([word & 0xFF, word >> 8])
	var out: Image = Gen3Canvas.tilemap(_tiles, map, colors, cells.size)
	out.fill_rect(Rect2i(8, 8, cells.size.x * 8 - 16, cells.size.y * 8 - 16), Color8(ink(14) & 0xFF, ink(14) >> 8 & 0xFF, ink(14) >> 16 & 0xFF))
	return out


func _ink(pair: Array[int]) -> PackedInt32Array:
	return PackedInt32Array([ink(pair[0]), ink(pair[1])])


func _text(at: Vector2i, text: String, tint: PackedInt32Array, style: StringName = Gen3Font.NORMAL) -> void:
	font.draw(_shown, at - AREA.position, text, tint, style)


func _cursor(kind: StringName, at: Vector2i) -> void:
	_stamp_cursor(_shown, kind, at - AREA.position)


func _stamp_cursor(target: Image, kind: StringName, at: Vector2i) -> void:
	if engine != &"ruby":
		for row: int in 2:
			var tile: Image = Gen3Canvas.tiles(_tiles, colors, 1, 1 + row, 1)
			target.blend_rect(tile, Rect2i(0, 0, 8, 8), at + Vector2i(0, row * 8))
		return
	var box: Image = cursor(_assets.bytes("menu_cursor"), RUBY_CURSOR_WIDTHS[kind])
	target.blend_rect(box, Rect2i(Vector2i.ZERO, box.get_size()), at - Vector2i(1, 0))


static func cursor(tiles: PackedByteArray, width: int) -> Image: # `MenuCursor_Create814A5C0`'s box around [param width] pixels, from the one before them.
	var tint := PackedInt32Array()
	tint.resize(16)
	tint.fill(Gen3FieldVram.rgba(RED))
	tint[0] = 0
	var out := Image.create_empty(width + 2, CURSOR_BOX, false, Image.FORMAT_RGBA8)
	out.blend_rect(Gen3Canvas.tiles(tiles, tint, 1, 0, 2), Rect2i(0, 0, 8, CURSOR_BOX), Vector2i.ZERO)
	var middle: Image = Gen3Canvas.tiles(tiles, tint, 4, 6, 8)
	for x: int in range(8, width - 6, 32):
		out.blend_rect(middle, Rect2i(0, 0, mini(32, width - 6 - x), CURSOR_BOX), Vector2i(x, 0))
	out.blend_rect(Gen3Canvas.tiles(tiles, tint, 1, 4, 2), Rect2i(0, 0, 8, CURSOR_BOX), Vector2i(width - 6, 0))
	return out


func rows() -> Array: # What [member Gen3BattleStage.foreground] draws.
	var out: Array = [[_shown, AREA.position]]
	if page == MESSAGE:
		out.append([printer.image, (layout["message"] as Rect2i).position])
	out.append_array(popups)
	return out
