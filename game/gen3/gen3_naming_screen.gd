class_name Gen3NamingScreen
extends Gen3Scene # naming_screen.c's keyboard. Options: `kind`, `mon`, `gender`, `limit`, `initial`, and `message`, encoded or plain text shown before leaving (`DisplaySentToPCMessage`). [member result] is `{"name": String}`, empty when nothing but spaces was entered.

enum State { FADE_IN, WAIT_FADE_IN, INPUT, TO_OK, SWAP, WAIT_SWAP, ACCEPT, MESSAGE, FADE_OUT, EXIT }
enum Event { NONE, A, B, SELECT, START }

const PAGES: Array[String] = ["upper", "lower", "others"] # In the order SELECT runs through them.
const LIMITS: Dictionary = {"player": 7, "rival": 7, "pokemon": 10, "box": 8, "walda": Gen3Walda.LENGTH}
const ROWS: int = 4
const OK_ROW: int = 2
const BUTTONS: Array[String] = ["page_frame", "back_button", "ok_button"]
const NO_BUTTON: int = 3
const BUTTON_COLUMNS: int = 5
const BUTTON_LEFT: int = 184
const ROW_TO_BUTTON: Array[int] = [0, 1, 1, 2]
const BUTTON_TO_ROW: Array[int] = [0, 0, 3]
const REPEAT: int = 16 # `gKeyRepeatStartDelay` while this screen is up.
const SWAP_END: int = 128
const SWAP_HEIGHT: int = 40
const SQUISH_END: int = 18
const ARROW_SHIFT: Array[int] = [0, -4, -2, -1]
const UNDERSCORE_SHIFT: Array[int] = [2, 3, 2, 1]
const TEXT_PALETTE: int = 0xA0
const GO_SOUTH: int = 4
const WALDAS_FATHER: int = 19 # `OBJ_EVENT_GFX_MAN_1`, who stands still.
const WALDA_SHIFT: int = 11
const RIVAL_FRAMES: Array[int] = [0, 24, 0, 32]
const LATIN: Dictionary = { # `sPageColumnXPos` and the sprites' places on FireRed and Emerald.
	"columns": {"upper": [0, 12, 24, 56, 68, 80, 92, 123], "lower": [0, 12, 24, 56, 68, 80, 92, 123], "others": [0, 22, 44, 66, 88, 110]},
	"cursor": Vector2i(30, 80), "buttons": [72, 104, 128], "entry": 49, "arrow": 52, "underscore": 56, "icon": Vector2i(40, 24), "pc": Vector2i(48, 29), "walker": Vector2i(48, 21),
	"fill": {"upper": 13, "lower": 14, "others": 15}, "swatch": {"upper": 1, "lower": 2, "others": 3}, "table": {"lower": 0, "upper": 1, "others": 2}, "stride": 8,
	"flash": [4, 2], "flash_color": [14, 14, 14], "cursor_step": 2, "gender": 168, "gender_ink": [[9, 8], [5, 4]],
}
const RUBY: Dictionary = { # `sKeyboardSymbolPositions`, whose columns index the printed row.
	"columns": {"upper": [1, 3, 5, 8, 10, 12, 14, 17], "lower": [1, 3, 5, 8, 10, 12, 14, 17], "others": [1, 4, 7, 10, 13, 16]},
	"cursor": Vector2i(19, 72), "buttons": [64, 96, 120], "entry": 32, "arrow": 36, "underscore": 40, "icon": Vector2i(36, 8), "pc": Vector2i(44, 12), "walker": Vector2i(48, 8),
	"swatch": {"upper": 2, "lower": 1, "others": 3}, "table": {"upper": 0, "lower": 1, "others": 2}, "stride": 20,
	"flash": [15, 1], "flash_color": [14, 12, 14], "cursor_step": 1, "gender": 160, "gender_ink": [[1, 8], [1, 8]],
}
const ENGINES: Dictionary = {
	&"ruby": {"title": Vector2i(72, 16), "walkers": [100, 105]},
	&"firered": {"title": Vector2i(73, 33), "walkers": [0, 7], "controls_y": 0},
	&"emerald": {"title": Vector2i(72, 33), "walkers": [100, 105], "controls_y": 1},
}

var kind: String
var limit: int
var page: int = 0
var cursor := Vector2i.ZERO
var text := PackedByteArray()
var state: State = State.FADE_IN
var _assets: Gen3Assets
var _layout: Dictionary
var _mon: Dictionary
var _gender: int
var _message: Variant
var _box: Gen3SceneBox
var _palettes := PackedInt32Array()
var _entry_x: int
var _event: Event = Event.NONE
var _enabled: bool = false
var _button_row: int = 0 # `tButtonId`: where the button column was entered from.
var _last_cursor := Vector2i.ZERO
var _cursor_hidden: bool = true
var _cursor_flashing: bool = false
var _cursor_level: int = 0
var _cursor_step: int = 0
var _cursor_delay: int = 2
var _squish: int = 0
var _swap: int = -1
var _page_text: int = 0 # The page the swap button names the successor of.
var _page_shift: int = 0
var _page_slide: int = 0
var _flash_button: int = NO_BUTTON
var _flash_keep: bool = false
var _flash_on: bool = false
var _flash_level: int = 0
var _flash_step: int = 0
var _flash_delay: int = 0
var _flash_total: int = 0
var _flash_shown: int = 0
var _walker: Gen3SpriteAnim
var _walker_palette := PackedInt32Array()


func _init(game_data: GameData, options: Dictionary = {}) -> void:
	super(game_data)
	_assets = data.gen3_assets(&"naming")
	_layout = (RUBY if engine == &"ruby" else LATIN).merged(ENGINES[engine])
	_repeat_start = REPEAT
	kind = String(options.get("kind", "player"))
	limit = int(options.get("limit", LIMITS.get(kind, 7)))
	_mon = options.get("mon", {})
	_gender = int(options.get("gender", 0))
	_message = options.get("message", "")
	text = Gen3Text.encode(String(options.get("initial", ""))).slice(0, -1).slice(0, limit)
	_palettes = Gen3Canvas.colors(_assets.bytes("palettes"))
	_entry_x = (14 - limit / 2) * 8 if engine == &"ruby" else (Gen3Canvas.SIZE.x - limit * 8) / 2 + 6 + (WALDA_SHIFT if kind == "walda" else 0)
	_cursor_step = int(_layout["cursor_step"])
	if kind == "walda":
		_make_walker(WALDAS_FATHER, 0)
	elif kind == "player" or kind == "rival" and not _assets.has("rival"):
		_make_walker(int(_layout["walkers"][_gender & 1]), GO_SOUTH)


func _step() -> void:
	_step_swap()
	_event = _read_event() if _enabled else Event.NONE
	match state:
		State.FADE_IN:
			fade(0, 16, 0)
			state = State.WAIT_FADE_IN
		State.WAIT_FADE_IN:
			if not fading():
				_enabled = true
				_cursor_hidden = false
				_cursor_flashing = true
				state = State.INPUT
		State.INPUT: _input()
		State.TO_OK: _move_to_ok()
		State.SWAP: _start_swap()
		State.WAIT_SWAP: _end_swap()
		State.ACCEPT: _accept()
		State.MESSAGE: _step_message()
		State.FADE_OUT:
			fade(0, 0, 16)
			state = State.EXIT
		State.EXIT:
			if not fading():
				finish({"name": _entered()})
	_step_flash()
	_step_cursor()
	_step_page_text()
	if _walker != null:
		_walker.animate()


func _read_event() -> Event: # `Input_Enabled`.
	for row: Array in [[PokeButton.A, Event.A], [PokeButton.B, Event.B], [PokeButton.SELECT, Event.SELECT], [PokeButton.START, Event.START]]:
		if hit(row[0]):
			return row[1]
	_move()
	return Event.NONE


func columns(at_page: int = page) -> int:
	return (_layout["columns"][PAGES[at_page]] as Array).size()


func _move() -> void: # `HandleDpadMovement`: the last held direction in this order wins.
	var step := Vector2i.ZERO
	for row: Array in [[PokeButton.UP, Vector2i.UP], [PokeButton.DOWN, Vector2i.DOWN], [PokeButton.LEFT, Vector2i.LEFT], [PokeButton.RIGHT, Vector2i.RIGHT]]:
		if row[0] in repeated:
			step = row[1]
	var last: int = columns()
	var from: int = cursor.x
	var to: Vector2i = cursor + step
	to.x = posmod(to.x, last + 1)
	if step.x != 0:
		if to.x == last:
			_button_row = to.y
			to.y = ROW_TO_BUTTON[to.y]
		elif from == last:
			to.y = _button_row if to.y == 1 else BUTTON_TO_ROW[to.y]
	if to.x == last:
		to.y = posmod(to.y, BUTTONS.size())
		if to.y != 1:
			_button_row = 1 if to.y == 0 else 2
	else:
		to.y = posmod(to.y, ROWS)
	_put_cursor(to)


func _put_cursor(to: Vector2i) -> void:
	_last_cursor = cursor
	cursor = to


func _input() -> void: # `HandleKeyboardEvent`.
	match _event:
		Event.SELECT: state = State.SWAP
		Event.B: _delete()
		Event.START: _put_cursor(Vector2i(columns(), OK_ROW))
		_:
			if cursor.x < columns():
				_flash(NO_BUTTON, false, false)
				if _event == Event.A:
					_type()
			else:
				_flash(cursor.y, true, false)
				if _event == Event.A:
					_press_button()


func _press_button() -> void:
	match cursor.y:
		0: state = State.SWAP
		1: _delete()
		2:
			sound("select")
			state = State.ACCEPT


func _type() -> void:
	var key: int = character(cursor)
	if text.size() < limit:
		text.append(key)
	else:
		text[limit - 1] = key
	sound("select")
	_squish = 1
	if text.size() == limit:
		_enabled = false
		state = State.TO_OK


func character(at: Vector2i) -> int: # `GetCharAtKeyboardPos`.
	var stride: int = _layout["stride"]
	var column: int = _layout["columns"][PAGES[page]][at.x] if stride == RUBY["stride"] else at.x
	var offset: int = (int(_layout["table"][PAGES[page]]) * ROWS + at.y) * stride + column
	var table: PackedByteArray = _assets.bytes("characters")
	return table[offset] if offset < table.size() else 0


func _delete() -> void: # `DeleteTextCharacter`, whose flash skips the page and OK buttons.
	if not text.is_empty():
		text.resize(text.size() - 1)
	if cursor.x < columns() or cursor.y == 1:
		_flash(1, false, true)
	play(SE_BALL)


func _move_to_ok() -> void:
	if _squish == SQUISH_END:
		_enabled = true
		_put_cursor(Vector2i(columns(), OK_ROW))
		state = State.INPUT
	_input()


func _start_swap() -> void:
	_enabled = false
	_swap = 0
	_page_slide = 1
	_cursor_hidden = true
	_squish = 0
	_flash(0, false, true)
	play(SE_WIN_OPEN)
	state = State.WAIT_SWAP


func _step_swap() -> void: # `Task_HandlePageSwapAnim`; the state after the last step still counts as running.
	if _swap >= 0:
		_swap = _swap + 4 if _swap < SWAP_END else -1


func _end_swap() -> void:
	if _swap >= 0:
		return
	var on_buttons: bool = cursor.x == columns()
	page = (page + 1) % PAGES.size()
	_put_cursor(Vector2i(columns() if on_buttons else mini(cursor.x, columns() - 1), cursor.y))
	_enabled = true
	_cursor_hidden = false
	state = State.INPUT


func _accept() -> void:
	_enabled = false
	_cursor_flashing = false
	_flash(NO_BUTTON, false, true)
	if _message is String and String(_message).is_empty():
		state = State.FADE_OUT
		return
	_box = Gen3SceneBox.dialogue(self)
	_box.start(_message, 0)
	state = State.MESSAGE


func _step_message() -> void:
	_box.frame(PokeButton.A in held or PokeButton.B in held, hit(PokeButton.A) or hit(PokeButton.B))
	if _box.done() and hit(PokeButton.A):
		state = State.FADE_OUT


func _entered() -> String: # `SaveInputText`: nothing but spaces keeps the caller's own name.
	for code: int in text:
		if code != 0:
			return Gen3Text.decode_fixed(data.id, text, 0, text.size())
	return ""


func _flash(button: int, keep: bool, interrupt: bool) -> void: # `TryStartButtonFlash`.
	if button == _flash_button and not interrupt:
		_flash_keep = keep
		_flash_on = true
		return
	if button == NO_BUTTON and not _flash_keep and not interrupt:
		return
	_flash_button = button
	_flash_keep = keep
	_flash_on = true
	_flash_level = _layout["flash"][0]
	_flash_step = _layout["flash"][1]
	_flash_delay = 0
	_flash_total = 4
	_flash_shown = 0


func _step_flash() -> void: # `Task_UpdateButtonFlash`.
	if _flash_button == NO_BUTTON or not _flash_on:
		return
	_flash_shown = _flash_level
	_flash_delay -= 1
	if _flash_delay > 0:
		return
	_flash_delay = 2
	if engine == &"ruby":
		_flash_level += _flash_step
		if _flash_level == 16 or _flash_level == 0:
			_flash_step = -_flash_step
			_flash_on = _flash_level != 0 or _flash_keep
		return
	if _flash_step < 0 or _flash_level < 14:
		_flash_level += _flash_step
		_flash_total += _flash_step
	else:
		_flash_level = 16
		_flash_total += 1
	if _flash_level == 16 and _flash_total == 22:
		_flash_step = -4
	elif _flash_level == 0:
		_flash_on = _flash_keep
		_flash_step = 2
		_flash_total = 0


func _step_cursor() -> void: # `SpriteCB_Cursor`.
	if _squish == SQUISH_END:
		_squish = 0
	elif _squish > 0:
		_squish += 1
	if _cursor_hidden or cursor.x == columns() or not _cursor_flashing or cursor != _last_cursor:
		_cursor_level = 0
		_cursor_step = _layout["cursor_step"]
		_cursor_delay = 2
	_cursor_delay -= 1
	if _cursor_delay == 0:
		_cursor_level += _cursor_step
		if _cursor_level == 16 or _cursor_level == 0:
			_cursor_step = -_cursor_step
		_cursor_delay = 2


func _step_page_text() -> void: # `PageSwapSprite_SlideOff` and `PageSwapSprite_SlideOn`.
	if _page_slide == 0:
		return
	_page_shift += 1
	if _page_slide == 1 and _page_shift > 7:
		_page_slide = 2
		_page_shift = -4
		_page_text = (page + 1) % PAGES.size()
	elif _page_slide == 2 and _page_shift >= 0:
		_page_shift = 0
		_page_slide = 0


func picture() -> Image:
	var canvas := Gen3Canvas.new(Gen3FieldVram.rgba(_assets.bytes("palettes").decode_u16(0)))
	canvas.draw(_map_layer("background"), Vector2i.ZERO)
	canvas.draw(cached(["entry", text], _entry_layer), Vector2i.ZERO)
	_draw_entry_sprites(canvas)
	_draw_pages(canvas)
	_draw_buttons(canvas)
	_draw_cursor(canvas)
	if _assets.has("controls"):
		canvas.draw(cached("controls", _controls_layer), Vector2i.ZERO)
	if _box != null:
		_box.draw(canvas)
	return shaded(canvas)


func _map_layer(name: String) -> Image:
	var stride: int = 30 if engine == &"ruby" and name != "background" else 32
	return map_image(name, "menu", _palettes, Vector2i(30, 20), {"assets": _assets, "stride": stride})


func _text_palette() -> PackedInt32Array:
	return colors_of("keyboard_palette", _assets)


func _entry_layer() -> Image: # `DrawTextEntry` and `DrawTextEntryBox`.
	var out: Image = Image.create_empty(Gen3Canvas.SIZE.x, Gen3Canvas.SIZE.y, false, Image.FORMAT_RGBA8)
	var ruby: bool = engine == &"ruby"
	var colors: PackedInt32Array = _palettes.slice(0, 16) if ruby else _text_palette()
	var ink: Array = [1, 8] if ruby else [2, 3]
	if not ruby:
		var width: Array = [14, 9, 16] if engine == &"firered" else [17, 8, 17]
		var paper: Image = Gen3Canvas.solid(Vector2i(int(width[0]) * 8, 16), colors[1])
		out.blit_rect(paper, Rect2i(Vector2i.ZERO, paper.get_size()), Vector2i(64, 48))
		paper = Gen3Canvas.solid(Vector2i(int(width[2]) * 8, 16), colors[1])
		out.blit_rect(paper, Rect2i(Vector2i.ZERO, paper.get_size()), Vector2i(int(width[1]) * 8, 32))
	write(out, _layout["title"], _title(), colors, ink)
	for index: int in text.size():
		write(out, Vector2i(_entry_x + index * 8 + int(ruby), _layout["entry"]), text.slice(index, index + 1), colors, ink)
	var gender: int = Gen3Mon.gender(data, _mon) if kind == "pokemon" and not _mon.is_empty() else Gen3Mon.GENDERLESS
	if gender != Gen3Mon.GENDERLESS:
		write(out, Vector2i(_layout["gender"], _layout["entry"]), "♀" if gender == Gen3Mon.GENDER_FEMALE else "♂", colors, _layout["gender_ink"][gender])
	return out


func _title() -> PackedByteArray: # Ruby's nickname line holds the species as a buffer, the others' follow it.
	if kind == "rival" and _assets.has("rival_title"):
		return _assets.bytes("rival_title")
	if kind != "pokemon":
		return _assets.bytes(kind if _assets.has(kind) and kind != "rival" else "player")
	return Gen3Text.encode(String(data.species(int(_mon.get("species", 0))).get("name", ""))).slice(0, -1) + filled(_assets.bytes("pokemon"), {})


func _draw_entry_sprites(canvas: Gen3Canvas) -> void:
	var colors: PackedInt32Array = _palettes.slice(48, 64)
	var arrow_x: int = _entry_x - 8 if engine == &"ruby" else _entry_x - 9
	canvas.draw(cached("arrow", Gen3Canvas.tiles.bind(_assets.bytes("arrow"), colors, 1)), Vector2i(arrow_x + ARROW_SHIFT[(clock / 8 + 1) & 3], _layout["arrow"]))
	var underscore: Image = cached("underscore", Gen3Canvas.tiles.bind(_assets.bytes("underscore"), colors, 1))
	var at: int = mini(text.size(), limit - 1)
	for index: int in limit:
		var shift: int = UNDERSCORE_SHIFT[clock / 9 & 3] if index == at else 0
		canvas.draw(underscore, Vector2i(_entry_x + index * 8 - (0 if engine == &"ruby" else 1), int(_layout["underscore"]) + shift))
	_draw_icon(canvas)


func _draw_icon(canvas: Gen3Canvas) -> void:
	if kind == "pokemon" and not _mon.is_empty():
		canvas.draw(Gen3Pictures.icon(data, _mon), _layout["icon"])
	elif kind == "box":
		canvas.draw(cached("pc", Gen3Canvas.tiles.bind(_assets.bytes("pc_icon"), _palettes.slice(0, 16), 2)), _layout["pc"], Rect2i(0, clock / 2 % 2 * 24, 16, 24))
	elif kind == "rival" and _assets.has("rival"):
		var sheet: Image = cached("rival", func() -> Image: return Gen3Canvas.tiles(_assets.bytes("rival"), Gen3Canvas.colors(_assets.bytes("rival_palette")), 2))
		canvas.draw(sheet, _layout["walker"], Rect2i(0, RIVAL_FRAMES[clock / 10 & 3] * 4, 16, 32))
	elif _walker != null and not _walker.tiles.is_empty():
		var tiles: PackedByteArray = data.world_sprite_image(int(_walker.tiles[0]), int(_walker.tiles[1]))
		var walker: Image = cached(["walker", _walker.image], Gen3Canvas.tiles.bind(tiles, _walker_palette, 2))
		canvas.draw(cached(["walker_flipped", _walker.image], Gen3Canvas.flipped.bind(walker)) if _walker.h_flip else walker, _layout["walker"])


func _make_walker(graphics_id: int, anim: int) -> void: # Whoever is asked, seen from the front.
	var graphics: Dictionary = data.world_object_graphics(graphics_id)
	if graphics.is_empty():
		return
	_walker = Gen3SpriteAnim.new()
	_walker.anims = graphics["anims"]
	_walker.images = graphics["images"]
	_walker.start(anim)
	_walker_palette = Gen3Canvas.colors(data.world_object_palette(int(graphics["palette_tag"])))


func _draw_pages(canvas: Gen3Canvas) -> void: # The next page waits behind and the two trade places halfway through a swap.
	var shift: int = sine(_swap, SWAP_HEIGHT) if _swap > 0 else 0
	var next: int = (page + 1) % PAGES.size()
	var layers: Array = [[next, -shift], [page, shift]]
	if _swap >= SWAP_END / 2:
		layers.reverse()
	for row: Array in layers:
		canvas.draw(cached(["page", row[0]], _page_layer.bind(PAGES[row[0]])), Vector2i(0, row[1]))


func _page_layer(name: String) -> Image: # `PrintKeyboardKeys` over the page's own map.
	var out: Image = _map_layer("map_" + name).duplicate()
	if engine == &"ruby":
		var bank: int = int(_layout["swatch"][name]) * 16
		var table: PackedByteArray = _assets.bytes("characters")
		for row: int in ROWS:
			var from: int = (int(_layout["table"][name]) * ROWS + row) * int(_layout["stride"])
			write(out, Vector2i(24, 72 + row * 16), table.slice(from, from + int(_layout["stride"])), _palettes.slice(bank, bank + 16), [1, 8], {"cell": 8})
		return out
	var colors: PackedInt32Array = _text_palette()
	var paper: Image = Gen3Canvas.solid(Vector2i(152, 64), colors[_layout["fill"][name]])
	out.blit_rect(paper, Rect2i(Vector2i.ZERO, paper.get_size()), Vector2i(24, 80))
	for row: int in ROWS:
		write(out, Vector2i(24, 81 + row * 16), _assets.bytes("%s_%d" % [name, row]), colors, [1, 2])
	return out


func _draw_buttons(canvas: Gen3Canvas) -> void:
	var shown: int = (_page_text + 1) % PAGES.size()
	var top: int = _layout["buttons"][0]
	var swatch: int = int(_layout["swatch"][PAGES[shown]]) * 16 
	canvas.draw(cached(["button", shown], Gen3Canvas.tiles.bind(_assets.bytes("page_button"), _palettes.slice(swatch, swatch + 16), 4)), Vector2i(188, top + 3))
	if _page_slide != 2:
		var label: Image = cached(["label", shown], Gen3Canvas.tiles.bind(_assets.bytes("page_" + PAGES[shown]), _palettes.slice(64, 80), 3))
		canvas.draw(label, Vector2i(192, top + 8 + _page_shift))
	for button: int in BUTTONS.size():
		var level: int = _flash_shown if button == _flash_button else 0
		var image: Image = cached([BUTTONS[button], level], _button_image.bind(button, level))
		canvas.draw(image, Vector2i(BUTTON_LEFT, _layout["buttons"][button]))


func _button_image(button: int, level: int) -> Image:
	var colors: PackedByteArray = brightened(_assets.bytes("palettes").slice(128, 160), _layout["flash_color"][button], Vector3i(level, level, level))
	return Gen3Canvas.tiles(_assets.bytes(BUTTONS[button]), Gen3Canvas.colors(colors), BUTTON_COLUMNS)


func _draw_cursor(canvas: Gen3Canvas) -> void:
	if _cursor_hidden or cursor.x >= columns():
		return
	var shape: String = "cursor"
	if _squish >= 2:
		shape = "cursor_squished" if _squish < 10 else "cursor_filled"
	var level: int = _cursor_level if _cursor_flashing else 0
	var sprite: Image = cached([shape, level], func() -> Image:
		var colors: PackedByteArray = brightened(_assets.bytes("palettes").slice(160, 192), 1, Vector3i(level >> 1, level, level))
		return Gen3Canvas.tiles(_assets.bytes(shape), Gen3Canvas.colors(colors), 2))
	var column: int = _layout["columns"][PAGES[page]][cursor.x]
	var x: int = column * 8 if engine == &"ruby" else column
	Gen3Light.mix(canvas.image, sprite, _layout["cursor"] + Vector2i(x, cursor.y * 16), 12, 8)


func _controls_layer() -> Image: # `PrintControls`.
	var out: Image = Image.create_empty(Gen3Canvas.SIZE.x, 16, false, Image.FORMAT_RGBA8)
	var colors: PackedInt32Array = Gen3Canvas.colors(ui.bytes("text_palette").slice(0x40, 0x60))
	out.blit_rect(Gen3Canvas.solid(out.get_size(), colors[15]), Rect2i(Vector2i.ZERO, out.get_size()), Vector2i.ZERO)
	var x: int = 2
	if engine == &"firered":
		x = Gen3Canvas.SIZE.x - 4 - write(Image.create_empty(256, 16, false, Image.FORMAT_RGBA8), Vector2i.ZERO, _assets.bytes("controls"), colors, [1, 2], {"style": Gen3Font.SMALL})
	write(out, Vector2i(x, _layout["controls_y"]), _assets.bytes("controls"), colors, [1, 2], {"style": Gen3Font.SMALL})
	return out
