class_name Gen3EasyChatView
extends RefCounted # Easy chat as FireRed and Emerald draw it, and the queue of frames that opens and closes its lists.

const SWAY: int = -6 # `SpriteCB_Cursor`: how far a pointer starts back, a pixel every three frames.
const SWAY_FRAMES: int = 3
const ROW: int = 16
const LIST_TOP: int = 96 # The first row's y with nothing scrolled.
const KEY_COLUMN: int = 84
const PICK_COLUMN: int = 104
const GAP: int = 17 # `{CLEAR 17}` around every word of the phrase.
const EMPTY_WIDTH: int = 72
const HYPHEN: int = 0xAE
const UNDERSCORE: Array[int] = [0xF9, 0x09]
const SPEEDS: Dictionary = {&"ruby": Vector2i(2, 4), &"firered": Vector2i(2, 4), &"emerald": Vector2i(4, 8)} # Pixels a frame, by row and by page.
const PANES: Array[Rect2i] = [ # `DrawLowerWindowFrame`.
	Rect2i(), Rect2i(11, 14, 3, 2), Rect2i(9, 14, 7, 2), Rect2i(7, 14, 11, 2), Rect2i(5, 14, 15, 2), Rect2i(3, 14, 19, 2), Rect2i(1, 14, 23, 2),
	Rect2i(1, 13, 23, 4), Rect2i(1, 12, 23, 6), Rect2i(1, 11, 23, 8), Rect2i(1, 10, 23, 10),
	Rect2i(1, 10, 24, 10), Rect2i(1, 10, 25, 10), Rect2i(1, 10, 26, 10), Rect2i(1, 10, 27, 10), Rect2i(1, 10, 28, 10), Rect2i(1, 10, 29, 10), Rect2i(0, 10, 30, 10),
	Rect2i(1, 10, 23, 10), Rect2i(1, 11, 23, 8), Rect2i(1, 12, 23, 6), Rect2i(1, 13, 23, 4), Rect2i(1, 14, 23, 2),
]
const KEYS_PANE: int = 10
const WORDS_PANE: int = 17
const SWITCH_PANES: Array[int] = [18, 22]
const SIDE_HIDDEN: int = -64
const SIDE_STEP: int = 8
const SIDE_AT := Vector2i(176, 96)
const MODE_AT := Vector2i(176, 64)
const MODE_FRAMES: int = 4
enum Mode { LETTERS, GROUPS, TURNING, HIDDEN }
const LOOKS: Dictionary = { # Each phrase's window, and where the title, footer and texts go.
	&"firered": {
		&"four": Rect2i(3, 4, 24, 4), &"talk": Rect2i(3, 4, 24, 4), &"six": Rect2i(1, 4, 27, 4), &"nine": Rect2i(3, 0, 24, 10), &"two": Rect2i(6, 6, 18, 4), &"one": Rect2i(16, 4, 9, 2),
		"title": Rect2i(56, 2, 128, 16), "footer": Rect2i(4, 11, 24, 2), "options": [28, 115, 191], "text": 2, "pointer": 1, "others": 157,
	},
	&"emerald": {
		&"four": Rect2i(3, 4, 24, 4), &"talk": Rect2i(3, 4, 24, 4), &"six": Rect2i(3, 3, 24, 6), &"nine": Rect2i(3, 0, 24, 10), &"two": Rect2i(3, 5, 24, 2), &"one": Rect2i(16, 5, 12, 2), &"quiz": Rect2i(5, 3, 20, 10), &"answer": Rect2i(9, 4, 12, 2),
		"title": Rect2i(48, 1, 144, 16), "footer": Rect2i(1, 11, 28, 2), "text": 1, "pointer": 0, "others": 158,
	},
}
const EMERALD_OPTIONS: Dictionary = {"": [16, 111, 196], "quiz": [16, 78, 130, 160], "answer": [16, 80, 134, 170]} # By what turns the quiz over; the pointer is 4 further on.
const FOOTER_ROWS: Dictionary = {"": [11, 11, 2], "quiz": [24, 11, 2], "answer": [21, 11, 2]} # `AdjustBgTilemapForFooter`: which rows of the background go where, and how many.
const NO_FOOTER: Array[int] = [0, 10, 4]
const QUESTION_GAPS: Array[int] = [6, 3]
const LETTER_COLUMNS: Array[int] = [0, 12, 24, 56, 68, 80, 92]
const LETTERS_AT: int = 32
const BUTTONS_AT := Vector2i(216, 112)
const BOX_GROUP: int = 0 # The frames of the box around what the keyboard's cursor is on.
const BOX_BUTTON: int = 1
const BOX_OTHERS: int = 2
const BOX_LETTER: int = 3
const ARROWS_X: Dictionary = {&"keys": 96, &"pick": 120}
const ARROWS_Y: Array[int] = [80, 156]
const PAGE_BUTTONS: Array[Vector2i] = [Vector2i(220, 84), Vector2i(220, 156)]
const CORNERS: Array[int] = [1, 2, 3, 5, 0, 7, 9, 10, 11] # The nine tiles of a frame.
const PEOPLE: Dictionary = {Gen3EasyChatScreen.Person.REPORTER_MALE: 67, Gen3EasyChatScreen.Person.REPORTER_FEMALE: 68, Gen3EasyChatScreen.Person.BOY: 7}
const PLAYERS: Array[int] = [100, 105] # `OBJ_EVENT_GFX_RIVAL_*_NORMAL`.
const FACE_WEST: int = 2
const FACE_EAST: int = 3
const PEOPLE_AT: Array[Vector2i] = [Vector2i(44, 24), Vector2i(68, 24)] # The player's corner, then the other's.

var page: Gen3EasyChatScreen:
	get:
		return _page.get_ref()
var assets: Gen3Assets
var shown: Dictionary = {"list": &"", "pane": Rect2i(), "side": SIDE_HIDDEN, "mode": Mode.HIDDEN, "cursor": &""} # What the last frame of the queue left up.
var scroll: int = 0
var _page: WeakRef
var _steps: Array = []
var _goal: int = 0
var _speed: int = 0
var _arrows: Array[bool] = [false, false]
var _sway: int = SWAY
var _sway_clock: int = 0
var _images: Dictionary = {}


func _init(screen: Gen3EasyChatScreen) -> void:
	_page = weakref(screen)
	assets = screen.data.gen3_assets(&"easy_chat")


func busy() -> bool:
	return not _steps.is_empty() or scroll != _goal


func pointed() -> void: # A pointer moved: it starts its sway again.
	_sway = SWAY
	_sway_clock = 0


func animate() -> void:
	_sway_clock += 1
	if _sway_clock == SWAY_FRAMES:
		_sway_clock = 0
		_sway = SWAY if _sway == 0 else _sway + 1
	if not _steps.is_empty():
		_show(_steps.pop_front())
	elif scroll != _goal:
		scroll = move_toward(scroll, _goal, _speed)
	if not busy():
		_arrows = [scroll > 0, scroll / ROW < _most()]


func _show(step: Dictionary) -> void:
	shown.merge(step, true)
	if step.has("list"):
		scroll = page.key_scroll * ROW if shown["list"] == &"groups" else 0
		_goal = scroll


func _most() -> int:
	return {&"groups": page.key_rows() - Gen3EasyChatScreen.LIST_ROWS, &"words": page.pick_most()}.get(shown["list"], 0)


func scroll_to(row: int, paged: bool) -> void:
	_goal = row * ROW
	_speed = SPEEDS[page.engine].y if paged else SPEEDS[page.engine].x


func play(name: StringName) -> void: # The frames an `ECFUNC_*` takes.
	match name:
		&"open_keys": _steps = _panes(0, KEYS_PANE) + _side_in()
		&"close_keys": _steps = _side_out() + _panes(KEYS_PANE - 1, 0) + [{"list": &""}]
		&"switch_keys": _steps = _switch()
		&"open_words": _steps = _side_out() + [{"list": &""}] + _panes(KEYS_PANE + 1, WORDS_PANE) + [{"list": &"words", "cursor": &"pick"}]
		&"close_words": _steps = [{"list": &"", "cursor": &""}] + _panes(WORDS_PANE, 0)
		&"return_keys": _steps = [{"list": &"", "cursor": &""}] + _panes(WORDS_PANE, KEYS_PANE) + _side_in()
	if name == &"open_keys":
		_steps[0]["list"] = _keys_list()


func _keys_list() -> StringName:
	return &"letters" if page.alphabet else &"groups"


func _panes(from: int, to: int) -> Array:
	var out: Array = []
	for at: int in absi(to - from) + 1:
		out.append({"pane": PANES[from + at * signi(to - from)]})
	return out


func _side_in() -> Array: # The buttons slide out of the list, then the mode turns up over them.
	var out: Array = [{"list": _keys_list()}]
	for at: int in range(SIDE_HIDDEN + SIDE_STEP, 1, SIDE_STEP):
		out.append({"side": at})
	return out + _turn(_mode()) + [{"cursor": &"keys"}]


func _side_out() -> Array:
	var out: Array = _turn(Mode.HIDDEN)
	out[0]["cursor"] = &""
	for at: int in range(-SIDE_STEP, SIDE_HIDDEN - 1, -SIDE_STEP):
		out.append({"side": at})
	return out


func _mode() -> Mode:
	return Mode.LETTERS if page.alphabet else Mode.GROUPS


func _turn(to: Mode) -> Array:
	var out: Array = []
	for at: int in MODE_FRAMES:
		out.append({"mode": Mode.TURNING})
	out.append({"mode": to})
	return out


func _switch() -> Array:
	var out: Array = _panes(SWITCH_PANES[0], SWITCH_PANES[1])
	out[0].merge({"cursor": &"", "mode": Mode.TURNING})
	out.append({"list": _keys_list()})
	out.append_array(_panes(SWITCH_PANES[1], SWITCH_PANES[0]))
	return out + [{"mode": _mode()}, {"cursor": &"keys"}]


func draw(canvas: Gen3Canvas) -> void: # From BG3 up, with the sprites between.
	canvas.draw(_cached("room", _room), Vector2i.ZERO)
	canvas.draw(_cached(["phrase", page.phrase.duplicate()], _phrase), _window().position * 8)
	if page.kind != Gen3EasyChatScreen.Kind.QUIZ_QUESTION:
		_draw_pointer(canvas, _pointer_at() + Vector2i(_sway if page.pointing else 0, 0))
	if int(shown["side"]) > SIDE_HIDDEN:
		canvas.draw(_cached("side", _sprite.bind("side_tiles", "side_palette", 8, 0, 64)), SIDE_AT + Vector2i(shown["side"], 0))
	var pane: Rect2i = shown["pane"]
	if pane.has_area():
		_draw_list(canvas, Rect2i(pane.position + Vector2i.ONE, pane.size - Vector2i(2, 2)))
	canvas.draw(_cached("frames", _frames), Vector2i.ZERO)
	if pane.has_area():
		_nine(canvas, _cached("list_frame", _tiles.bind("frame_tiles", "list_palette")), pane)
	_draw_people(canvas)


func draw_over(canvas: Gen3Canvas) -> void:
	if shown["mode"] != Mode.HIDDEN:
		canvas.draw(_cached(["mode", shown["mode"]], _sprite.bind("mode_tiles", "side_palette", 8, int(shown["mode"]) * 32, 32)), MODE_AT)
	if shown["cursor"] == &"keys":
		_draw_box(canvas)
	elif shown["cursor"] == &"pick":
		_draw_pointer(canvas, Vector2i(28 + page.pick.x * PICK_COLUMN + _sway, LIST_TOP + int(_look()["pointer"]) + page.pick.y * ROW))
	if shown["cursor"] != &"":
		_draw_arrows(canvas)


func _look() -> Dictionary:
	return LOOKS[page.engine]


func _window() -> Rect2i:
	return _look()[page.layout]


func _cached(key: Variant, make: Callable) -> Image:
	if not _images.has(key):
		if _images.size() > 64:
			_images.clear()
		_images[key] = make.call()
	return _images[key]


func _palette(name: String, opaque: bool = false) -> PackedInt32Array:
	return Gen3Canvas.colors(assets.bytes(name), opaque)


func _tiles(tiles: String, palette: String) -> Image:
	var bytes: PackedByteArray = assets.bytes(tiles)
	return Gen3Canvas.tiles(bytes, _palette(palette), bytes.size() / GbaTiles.TILE_BYTES)


func _sprite(tiles: String, palette: String, columns: int, first: int, count: int) -> Image:
	return Gen3Canvas.tiles(assets.bytes(tiles), _palette(palette), columns, first, count)


func _ink(entry: int = 2) -> PackedInt32Array:
	var palette: PackedInt32Array = _palette("text_palette", true)
	return PackedInt32Array([palette[entry], palette[3]])


func _sheet(cells: Vector2i) -> Gen3Canvas: # A window's own pixels, which cut its text off.
	return Gen3Canvas.new(_palette("text_palette", true)[1], cells * 8)


func _room() -> Image: # The background, with the footer's window in it.
	var out := Gen3Canvas.new()
	var map: PackedByteArray = assets.bytes("window_map")
	var moved: Array = NO_FOOTER if page.kind == Gen3EasyChatScreen.Kind.QUIZ_QUESTION else FOOTER_ROWS[_turner()]
	for at: int in int(moved[2]) * 64:
		map[int(moved[1]) * 64 + at] = assets.bytes("window_map")[int(moved[0]) * 64 + at]
	out.draw(Gen3Canvas.tilemap(assets.bytes("window_tiles"), map, _palette("window_palette", true), Vector2i(30, 20), {"stride": 32}), Vector2i.ZERO)
	if moved == NO_FOOTER:
		return out.image
	var area: Rect2i = _look()["footer"]
	var footer: Gen3Canvas = _sheet(area.size)
	var top: int = _look()["text"]
	if page.engine == &"firered":
		page.font.draw(footer.image, Vector2i(0, top), _bytes("chat_footer"), _ink())
	else:
		var places: Array = EMERALD_OPTIONS[_turner()]
		for option: int in places.size():
			page.font.draw(footer.image, Vector2i(places[option], top), page.words("chat_footer_%s" % (_turner() if option == Gen3EasyChatScreen.FOOTER else str(option + 1))), _ink())
	out.draw(footer.image, area.position * 8)
	return out.image


func _turner() -> String:
	return "" if page.footer() == Gen3EasyChatScreen.FOOTER else "answer" if page.kind == Gen3EasyChatScreen.Kind.QUIZ_SET_QUESTION else "quiz"


func _bytes(name: String) -> PackedByteArray: # A text whose control codes place its words.
	return page.data.gen3_assets(&"menu").bytes("text_" + name)


func _phrase() -> Image: # `PrintCurrentPhrase`.
	var out: Gen3Canvas = _sheet(_window().size)
	var asked: bool = page.kind == Gen3EasyChatScreen.Kind.QUIZ_QUESTION # Whose gaps are small and whose missing words leave none.
	for row: int in page.rows:
		var x: int = QUESTION_GAPS[0] if asked else GAP
		for column: int in page.columns:
			var at: int = row * page.columns + column
			if at >= page.phrase.size():
				break
			var empty: bool = page.phrase[at] == Gen3EasyChat.NO_WORD
			x = page.font.draw(out.image, Vector2i(x, int(_look()["text"]) + row * ROW), (PackedByteArray([Gen3Text.EOS]) if asked else _dashes()) if empty else page.chat.text(page.phrase[at]), _ink(4 if empty else 2)) + (QUESTION_GAPS[1] if asked else GAP)
	return out.image


func _dashes() -> PackedByteArray:
	var out := PackedByteArray()
	if page.engine == &"firered":
		for at: int in 7:
			out.append_array(UNDERSCORE)
	else:
		out.resize(12)
		out.fill(HYPHEN)
	out.append(Gen3Text.EOS)
	return out


func _frames() -> Image: # The title and the frame around the phrase, over the lists' text.
	var out := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var title: String = Gen3EasyChatScreen.KINDS[page.kind][1]
	if not title.is_empty():
		var palette: PackedInt32Array = _palette("title_palette", true)
		page.font.draw_centered(out.image, _look()["title"], page.words("chat_title_" + title, {"DYNAMIC 0": page.options.get("author", "")}), PackedInt32Array([palette[2], palette[3]]))
	var area: Rect2i = _window().grow(1)
	_nine(out, _tiles("frame_tiles", "frame_palette"), area)
	if page.layout == &"nine":
		out.image.fill_rect(Rect2i(0, area.end.y * 8 - 8, 240, 8), Color.TRANSPARENT)
	return out.image


func _nine(canvas: Gen3Canvas, sheet: Image, area: Rect2i) -> void: # A frame whose edge is part of [param area].
	for y: int in area.size.y:
		for x: int in area.size.x:
			var tile: int = CORNERS[_part(y, area.size.y) * 3 + _part(x, area.size.x)]
			if tile != 0:
				canvas.draw(sheet, (area.position + Vector2i(x, y)) * 8, Rect2i(tile * 8, 0, 8, 8))


static func _part(at: int, size: int) -> int:
	return 0 if at == 0 else (2 if at == size - 1 else 1)


func _pointer_at() -> Vector2i: # The middle of the 8x8 triangle.
	var at: Vector2i = page.cursor
	if at.y == page.rows:
		return Vector2i(_look()["options"][at.x] if page.engine == &"firered" else EMERALD_OPTIONS[_turner()][at.x] + 4, LIST_TOP + int(_look()["pointer"]))
	var x: int = _window().position.x * 8 + 13
	for column: int in at.x:
		var word: int = page.phrase[at.y * page.columns + column]
		x += GAP + (EMPTY_WIDTH if word == Gen3EasyChat.NO_WORD else page.font.width(page.chat.text(word)))
	return Vector2i(x, (_window().position.y + at.y * 2) * 8 + 8 + int(_look()["pointer"]))


func _draw_pointer(canvas: Gen3Canvas, middle: Vector2i) -> void:
	canvas.draw(_cached("pointer", _sprite.bind("cursor_tiles", "cursor_palette", 1, 0, 1)), middle - Vector2i(4, 4))


func _draw_list(canvas: Gen3Canvas, inside: Rect2i) -> void:
	if not inside.has_area():
		return
	var sheet: Gen3Canvas = _sheet(inside.size)
	var top: int = LIST_TOP - 8 + int(_look()["text"]) - scroll - inside.position.y * 8
	for row: int in range(scroll / ROW, scroll / ROW + Gen3EasyChatScreen.LIST_ROWS + 1):
		_draw_row(sheet.image, row, Vector2i(8 - inside.position.x * 8, top + row * ROW))
	canvas.draw(sheet.image, inside.position * 8)


func _draw_row(target: Image, row: int, at: Vector2i) -> void:
	if shown["list"] == &"letters":
		if row < Gen3EasyChatScreen.LETTERS.size():
			page.font.draw(target, at + Vector2i(10, 0), _bytes("chat_keys_%d" % (row + 1)), _ink())
		return
	for column: int in Gen3EasyChatScreen.LIST_COLUMNS:
		var index: int = row * Gen3EasyChatScreen.LIST_COLUMNS + column
		if shown["list"] == &"groups" and index < page.groups.size():
			page.font.draw(target, at + Vector2i(10 + column * KEY_COLUMN, 0), page.chat.group_name(page.groups[index]), _ink())
		elif shown["list"] == &"words" and index < page.list.size():
			page.font.draw(target, at + Vector2i(24 + column * PICK_COLUMN, 0), page.chat.text(page.list[index]), _ink())


func _draw_box(canvas: Gen3Canvas) -> void: # `UpdateRectangleCursorPos`: a half and its mirror.
	var at := Vector2i(58 + page.key.x * KEY_COLUMN, LIST_TOP + page.key.y * ROW)
	var frame: int = BOX_GROUP
	if page.key.x == Gen3EasyChatScreen.SIDE:
		at = BUTTONS_AT + Vector2i(0, page.key.y * ROW)
		frame = BOX_BUTTON
	elif page.alphabet:
		var others: bool = page.key == Vector2i(LETTER_COLUMNS.size() - 1, 0)
		at.x = _look()["others"] if others else LETTERS_AT + LETTER_COLUMNS[page.key.x]
		frame = BOX_OTHERS if others else BOX_LETTER
	var half: Image = _cached(["box", frame], _sprite.bind("box_tiles", "box_palette", 8, frame * 32, 32))
	canvas.draw(half, at - Vector2i(64, 16))
	canvas.draw(_cached(["box_mirror", frame], Gen3Canvas.flipped.bind(half)), at - Vector2i(0, 16))


func _draw_arrows(canvas: Gen3Canvas) -> void:
	var up: Image = _cached("arrow", _sprite.bind("arrow_tiles", "side_palette", 2, 0, 4))
	for side: int in 2:
		if _arrows[side]:
			var arrow: Image = up if side == 0 else _cached("arrow_down", _upside_down.bind(up))
			canvas.draw(arrow, Vector2i(ARROWS_X[shown["cursor"]], ARROWS_Y[side]) - Vector2i(8, 8))
			if shown["cursor"] == &"pick":
				canvas.draw(_cached(["page", side], _sprite.bind("button_tiles", "side_palette", 4, side * 4, 4)), PAGE_BUTTONS[side] - Vector2i(16, 4))


static func _upside_down(source: Image) -> Image:
	var out: Image = source.duplicate()
	out.flip_y()
	return out


func _draw_people(canvas: Gen3Canvas) -> void: # `TryAddInterviewObjectEvents`.
	var person: int = int(page.options.get("person", Gen3EasyChatScreen.Person.NONE))
	if page.layout == &"one" and PEOPLE.has(person) and page.engine == &"emerald":
		canvas.draw(_cached("player", _person.bind(PLAYERS[page.setting("gender") & 1], FACE_EAST)), PEOPLE_AT[0])
		canvas.draw(_cached("person", _person.bind(PEOPLE[person], FACE_WEST)), PEOPLE_AT[1])


func _person(number: int, facing: int) -> Image:
	var graphics: Dictionary = page.data.world_object_graphics(number)
	if graphics.is_empty():
		return Gen3Canvas.solid(Vector2i(16, 32), Gen3Canvas.CLEAR)
	var anim := Gen3SpriteAnim.new()
	anim.anims = graphics["anims"]
	anim.images = graphics["images"]
	anim.start(facing)
	anim.animate()
	var bytes: PackedByteArray = page.data.world_sprite_image(int(anim.tiles[0]), int(anim.tiles[1]))
	var out: Image = Gen3Canvas.tiles(bytes, Gen3Canvas.colors(page.data.world_object_palette(int(graphics["palette_tag"]))), 2)
	return Gen3Canvas.flipped(out) if anim.h_flip else out
