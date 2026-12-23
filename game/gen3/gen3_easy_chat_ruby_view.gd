class_name Gen3EasyChatRubyView
extends Gen3EasyChatView # Easy chat as Ruby and Sapphire draw it: black around the frames, and lists that open from the middle.

const TEXTS_AT: Dictionary = {&"four": Vector2i(6, 4), &"talk": Vector2i(17, 2), &"six": Vector2i(5, 3), &"nine": Vector2i(5, 0), &"one": Vector2i(17, 4), &"two": Vector2i(6, 3)}
const PHRASES: Dictionary = { # Where a phrase's frame goes, and its cells in the cartridge's map of them.
	&"four": [Vector2i(3, 3), Rect2i(0, 26, 24, 6)], &"talk": [Vector2i(14, 2), Rect2i(0, 18, 13, 8)], &"six": [Vector2i(2, 2), Rect2i(0, 10, 26, 8)],
	&"nine": [Vector2i(2, 0), Rect2i(0, 0, 26, 10)], &"one": [Vector2i(14, 3), Rect2i(13, 18, 13, 4)], &"two": [Vector2i(3, 2), Rect2i(0, 32, 24, 4)],
}
const COLUMN: int = 11 # The cells between two words, in the phrase and in the lists.
const STRIDE: int = 32
const FIRST_BANK: int = 4
const SPLIT := Vector2i(12, 15) # The cell where a list's left and upper halves end.
const LIST_CELLS := Vector2i(30, 10)
const KEYS_RECT := Rect2i(1, 10, 23, 10)
const LIST_X: Dictionary = {&"groups": 2, &"letters": 2, &"words": 6}
const LETTER_WIDTH: int = 8 # The keyboard's `{UNKNOWN_14 8}`, up to its "others".
const LETTERS_END: Array[int] = [0xFC, 0x14, 0]
const SIDE_CELLS := Rect2i(0, 10, 6, 8) # The buttons in the lists' map.
const SIDE_CORNER := Vector2i(24, 12)
const TINTS: int = 8
const WORDS_TINT: int = 5
const TINT_FIRST: int = 17 # The three colours that change while the words are up.
const SPLIT_WAIT: int = 8
const SWITCH_WAIT: int = 6
const RUBY_MODE_AT := Vector2i(192, 72)
const RUBY_TURN: int = 2
const BOXES: Dictionary = {BOX_GROUP: [[0, 0], [32, 32], [64, 48]], BOX_BUTTON: [[0, 8]], BOX_OTHERS: [[0, 0], [21, 48]], BOX_LETTER: [[0, 24]]} # Each piece's x and first tile.
const BOX_LETTERS: Array[int] = [1, 3, 5, 8, 10, 12, 14]
const PULSE: int = 5
const RUBY_ARROWS: Dictionary = {&"keys": 100, &"pick": 120}
const RUBY_ARROWS_Y: Array[int] = [84, 156]
const RUBY_BUTTONS: Array[Vector2i] = [Vector2i(142, 88), Vector2i(182, 88)]
const INTERVIEWS: Dictionary = {&"one": Vector2i(64, 40), &"talk": Vector2i(36, 48)}

var _pulse: int = 0


func pointed() -> void:
	super()
	_pulse = 0


func animate() -> void:
	_pulse = (_pulse + PULSE) & 0xFF
	super()


func play(name: StringName) -> void: # `sub_80E9EA8` and the ones after it.
	match name:
		&"open_keys": _steps = _widen(1, 6) + _grow(1, 4) + _side_in()
		&"close_keys": _steps = _side_out() + _grow(3, 0) + _widen(5, 0) + [{"list": &""}]
		&"switch_keys": _steps = _switch()
		&"open_words": _steps = _waits(SPLIT_WAIT) + _side_out() + _spread([[2, 26], [3, 27], [3, 27], [3, 27], [3, 27]], 1) + [{"list": &"words", "cursor": &"pick"}]
		&"close_words": _steps = _shut() + [{"list": &"", "tint": 0, "side": 0}]
		&"return_keys": _steps = _spread([[2, 25], [1, 24], [1, 24], [1, 24], [1, 24]], -1) + _side_in()
	if name == &"return_keys" or name == &"close_words":
		_steps[0].merge({"list": &"", "cursor": &""})
	if name == &"open_keys":
		_steps[0]["list"] = _keys_list()


func _waits(count: int) -> Array:
	var out: Array = []
	for at: int in count:
		out.append({"cursor": &""})
	return out


func _widen(from: int, to: int) -> Array:
	var out: Array = []
	for at: int in absi(to - from) + 1:
		var wide: int = from + at * signi(to - from)
		out.append({"pane": Rect2i(13 - wide * 2, 14, maxi(wide * 4 - 1, 0), 2)})
	return out


func _grow(from: int, to: int) -> Array:
	var out: Array = []
	for at: int in absi(to - from) + 1:
		var high: int = from + at * signi(to - from)
		out.append({"pane": Rect2i(KEYS_RECT.position.x, 14 - high, KEYS_RECT.size.x, high * 2 + 2)})
	return out


func _shut() -> Array: # The words close from the whole width.
	var out: Array = []
	for at: int in range(1, 6):
		out.append({"pane": Rect2i(0, 10 + at, LIST_CELLS.x, LIST_CELLS.y - at * 2)})
	return out


func _spread(edges: Array, tint: int) -> Array:
	var out: Array = []
	for at: int in edges.size():
		out.append({"pane": Rect2i(edges[at][0], KEYS_RECT.position.y, edges[at][1] - edges[at][0], KEYS_RECT.size.y), "tint": at + 1 if tint > 0 else WORDS_TINT - 1 - at})
	return out


func _side_in() -> Array:
	var out: Array = [{"list": _keys_list()}]
	for cells: int in range(2, SIDE_CELLS.size.x + 1):
		out.append({"side": cells})
	out.append({"cursor": &"keys", "mode": Mode.TURNING})
	return out + _waits_as(RUBY_TURN - 1) + [{"mode": _mode()}]


func _waits_as(count: int) -> Array:
	var out: Array = []
	for at: int in count:
		out.append({})
	return out


func _side_out() -> Array:
	var out: Array = [{"cursor": &"", "mode": Mode.TURNING}]
	out.append_array(_waits_as(RUBY_TURN - 1))
	out.append({"mode": Mode.HIDDEN})
	for cells: int in range(SIDE_CELLS.size.x - 1, -1, -1):
		out.append({"side": cells})
	return out


func _switch() -> Array:
	var out: Array = _grow(3, 0) + [{"list": _keys_list()}] + _waits_as(SWITCH_WAIT) + _grow(1, 4) + [{"mode": _mode()}, {"cursor": &"keys"}]
	out[0]["cursor"] = &""
	for at: int in MODE_FRAMES * 3:
		(out[at] as Dictionary)["mode"] = Mode.HIDDEN if at / MODE_FRAMES == 1 else Mode.TURNING
	return out


func draw(canvas: Gen3Canvas) -> void:
	canvas.draw(_cached(["phrase", page.phrase.duplicate(), page.joined], _paper), Vector2i.ZERO)
	canvas.draw(_cached("frames", _frames), Vector2i.ZERO)
	var pane: Rect2i = shown["pane"]
	if pane.has_area():
		_draw_list(canvas, pane)
		_draw_pane(canvas, pane)
	var cells: int = shown["side"]
	if cells > 0:
		canvas.draw(_lists(), SIDE_CORNER * 8, Rect2i((SIDE_CELLS.position + Vector2i(SIDE_CELLS.size.x - cells, 0)) * 8, Vector2i(cells, SIDE_CELLS.size.y) * 8))
	_draw_people(canvas)
	if not page.asking:
		_draw_pointer(canvas, _pointer_at() + Vector2i(_sway if page.pointing else 0, 0))


func draw_over(canvas: Gen3Canvas) -> void:
	if shown["mode"] != Mode.HIDDEN:
		canvas.draw(_cached(["mode", shown["mode"]], _sprite.bind("mode_tiles", "side_palette", 8, int(shown["mode"]) * 32, 32)), RUBY_MODE_AT)
	if shown["cursor"] == &"keys":
		_draw_box(canvas)
	elif shown["cursor"] == &"pick":
		_draw_pointer(canvas, Vector2i(44 + page.pick.x * COLUMN * 8 + _sway, LIST_TOP + page.pick.y * ROW))
	if shown["cursor"] != &"":
		_draw_arrows(canvas)


func _shades(palette: String) -> PackedInt32Array:
	var colors: PackedInt32Array = _palette(palette, true)
	return PackedInt32Array([colors[1], colors[8]])


func _paper() -> Image: # The phrase on its white band, with the title over it.
	var out := Gen3Canvas.new()
	var palette: PackedInt32Array = _palette("paper_palette")
	out.fill(Rect2i(0, 0, 240, 80), palette[15])
	var corner: Vector2i = TEXTS_AT[page.layout]
	for row: int in page.rows:
		if page.joined:
			page.font.draw(out.image, (corner + Vector2i(0, row * 2)) * 8, _line(row), _shades("paper_palette"))
			continue
		for column: int in page.columns:
			var at: int = row * page.columns + column
			if at < page.phrase.size():
				_write_word(out, (corner + Vector2i(column * COLUMN, row * 2)) * 8, page.phrase[at])
	var title: String = Gen3EasyChatScreen.KINDS[page.kind][1]
	var black: int = Gen3FieldVram.rgba(0)
	if title.is_empty():
		out.fill(Rect2i(0, 0, 16, 16), black)
		out.fill(Rect2i(224, 0, 16, 16), black)
	else:
		out.fill(Rect2i(0, 0, 240, 16), black)
		page.font.draw_centered(out.image, Rect2i(0, 0, 240, 16), page.words("chat_title_" + title), _shades("text_palette"))
	return out.image


func _write_word(out: Gen3Canvas, at: Vector2i, word: int) -> void:
	if word != Gen3EasyChat.NO_WORD:
		page.font.draw(out.image, at, page.chat.text(word), _shades("paper_palette"))
		return
	var dash: Image = _sprite("paper_tiles", "paper_palette", 1, 1, 1)
	for cell: int in 5:
		out.draw(dash, at + Vector2i(cell * 8, 8))


func _line(row: int) -> String:
	var out: String = ""
	for word: int in page.phrase.slice(row * page.columns, (row + 1) * page.columns):
		if word != Gen3EasyChat.NO_WORD:
			out += page.chat.text(word) + " "
	return out


func _banks(tint: int = 0) -> PackedInt32Array: # Both frames' colours at the banks their maps name, those of the lists [param tint] eighths of the way to the words'.
	var bytes: PackedByteArray = assets.bytes("frame_palette").duplicate()
	for entry: int in 3:
		var from: int = bytes.decode_u16((TINT_FIRST + entry) * 2)
		var to: int = bytes.decode_u16((TINT_FIRST + 3 + entry) * 2)
		var mixed: int = 0
		for shift: int in [0, 5, 10]:
			var step: int = (((to >> shift & 31) - (from >> shift & 31)) << 8) / TINTS
			mixed |= ((from >> shift & 31) * 256 + step * tint) >> 8 << shift
		bytes.encode_u16((TINT_FIRST + entry) * 2, mixed)
	var out := PackedInt32Array()
	out.resize(FIRST_BANK * 16)
	out.append_array(Gen3Canvas.colors(bytes))
	return out


func _frames() -> Image: # The footer's map, with the phrase's frame copied into it.
	var out := Gen3Canvas.new(Gen3Canvas.CLEAR)
	var map: PackedByteArray = assets.bytes("frame_map").duplicate()
	var cells: Rect2i = PHRASES[page.layout][1]
	var corner: Vector2i = PHRASES[page.layout][0]
	var phrases: PackedByteArray = assets.bytes("phrase_map")
	for y: int in cells.size.y:
		for x: int in cells.size.x:
			map.encode_u16(((corner.y + y) * STRIDE + corner.x + x) * 2, phrases.decode_u16(((cells.position.y + y) * STRIDE + cells.position.x + x) * 2))
	out.draw(Gen3Canvas.tilemap(assets.bytes("frame_tiles"), map, _banks(), Vector2i(30, 20), {"stride": STRIDE}), Vector2i.ZERO)
	return out.image


func _lists() -> Image:
	var tint: int = shown.get("tint", 0)
	return _cached(["lists", tint], func() -> Image: return Gen3Canvas.tilemap(assets.bytes("frame_tiles"), assets.bytes("list_map"), _banks(tint), Vector2i(30, 18), {"stride": STRIDE}))


func _draw_pane(canvas: Gen3Canvas, pane: Rect2i) -> void: # The corners of the one list in the map, whatever the width.
	var from: Image = _lists()
	var end: Vector2i = pane.end
	for part: int in 4:
		var low: Vector2i = Vector2i(pane.position.x if part & 1 == 0 else SPLIT.x, pane.position.y if part & 2 == 0 else SPLIT.y)
		var high: Vector2i = Vector2i(mini(SPLIT.x, end.x) if part & 1 == 0 else end.x, mini(SPLIT.y, end.y) if part & 2 == 0 else end.y)
		var source := Vector2i(0 if part & 1 == 0 else LIST_CELLS.x - (end.x - low.x), 0 if part & 2 == 0 else LIST_CELLS.y - (end.y - low.y))
		if high.x > low.x and high.y > low.y:
			canvas.draw(from, low * 8, Rect2i(source * 8, (high - low) * 8))


func _draw_list(canvas: Gen3Canvas, pane: Rect2i) -> void:
	canvas.fill(Rect2i(pane.position * 8, pane.size * 8), _palette("list_text_palette", true)[15])
	if shown["list"] == &"":
		return
	var top: int = LIST_TOP - 8
	var sheet := Gen3Canvas.new(Gen3Canvas.CLEAR, Vector2i(240, Gen3EasyChatScreen.LIST_ROWS * ROW))
	for row: int in range(scroll / ROW, scroll / ROW + Gen3EasyChatScreen.LIST_ROWS + 1):
		_draw_row(sheet.image, row, Vector2i(int(LIST_X[shown["list"]]) * 8, row * ROW - scroll))
	var cut: Rect2i = Rect2i(pane.position * 8, pane.size * 8).intersection(Rect2i(0, top, 240, sheet.image.get_height()))
	if cut.has_area():
		canvas.draw(sheet.image, cut.position, Rect2i(cut.position - Vector2i(0, top), cut.size))


func _draw_row(target: Image, row: int, at: Vector2i) -> void:
	var ink: PackedInt32Array = _shades("list_text_palette")
	if shown["list"] == &"letters":
		if row < Gen3EasyChatScreen.LETTERS.size():
			_draw_letters(target, _bytes("chat_keys_%d" % (row + 1)), at, ink)
		return
	for column: int in Gen3EasyChatScreen.LIST_COLUMNS:
		var index: int = row * Gen3EasyChatScreen.LIST_COLUMNS + column
		var place: Vector2i = at + Vector2i(column * COLUMN * 8, 0)
		if shown["list"] == &"groups" and index < page.groups.size():
			page.font.draw(target, place, page.chat.group_name(page.groups[index]), ink)
		elif shown["list"] == &"words" and index < page.list.size():
			page.font.draw(target, place, page.chat.text(page.list[index]), ink)


func _draw_letters(target: Image, text: PackedByteArray, at: Vector2i, ink: PackedInt32Array) -> void: # Eight pixels a letter, but for the word after them.
	var end: int = 0
	while end < text.size() and Array(text.slice(end, end + LETTERS_END.size())) != Array(LETTERS_END):
		end += 1
	var x: int = page.font.draw(target, at, text.slice(0, end), ink, Gen3Font.NORMAL, {"least": LETTER_WIDTH})
	page.font.draw(target, Vector2i(x, at.y), text.slice(end + LETTERS_END.size()), ink)


func _pointer_at() -> Vector2i:
	if page.cursor.y == page.rows:
		return Vector2i((page.cursor.x * 7 + 3) * 8 + 4, LIST_TOP)
	return (TEXTS_AT[page.layout] + Vector2i(page.cursor.x * COLUMN - 1, page.cursor.y * 2)) * 8 + Vector2i(4, 8)


func _draw_box(canvas: Gen3Canvas) -> void: # `sub_80E85F8`: pieces that fade in and out over the list.
	var at := Vector2i(32 + page.key.x * COLUMN * 8, LIST_TOP + page.key.y * ROW)
	var kind: int = BOX_GROUP
	if page.key.x == Gen3EasyChatScreen.SIDE:
		at = BUTTONS_AT + Vector2i(0, page.key.y * ROW)
		kind = BOX_BUTTON
	elif page.alphabet:
		var others: bool = page.key == Vector2i(LETTER_COLUMNS.size() - 1, 0)
		at.x = 151 if others else BOX_LETTERS[page.key.x] * 8 + 31
		kind = BOX_OTHERS if others else BOX_LETTER
	var swing: int = roundi(sin(_pulse * TAU / 256.0) * 256.0) >> 5
	for piece: Array in BOXES[kind]:
		var image: Image = _cached(["box", piece[1]], _sprite.bind("box_tiles_plain", "box_palette", 4, piece[1], 8))
		Gen3Light.mix(canvas.image, image, at + Vector2i(int(piece[0]) - 16, -8), 8 + swing, 8 - swing)


func _draw_arrows(canvas: Gen3Canvas) -> void:
	var words: bool = shown["cursor"] == &"pick"
	var up: Image = _cached(["arrow", words], _sprite.bind("arrow_tiles", "cursor_palette", 2, 4 if words else 0, 4))
	for side: int in 2:
		if _arrows[side]:
			canvas.draw(up if side == 0 else _cached(["arrow_down", words], _upside_down.bind(up)), Vector2i(RUBY_ARROWS[shown["cursor"]], RUBY_ARROWS_Y[side]) - Vector2i(8, 8))
			if words:
				canvas.draw(_cached(["page", side], _sprite.bind("button_tiles", "cursor_palette", 4, side * 4, 4)), RUBY_BUTTONS[side] - Vector2i(16, 4))


func _draw_people(canvas: Gen3Canvas) -> void: # `sub_80E8BF4`.
	var person: int = int(page.options.get("person", Gen3EasyChatScreen.Person.NONE))
	if INTERVIEWS.has(page.layout) and PEOPLE.has(person):
		var middle: Vector2i = INTERVIEWS[page.layout]
		canvas.draw(_cached("interview", _sprite.bind("interview_tiles", "interview_palette", 8, 0, 64)), middle - Vector2i(32, 32))
		canvas.draw(_cached("player", _person.bind(PLAYERS[page.setting("gender") & 1], FACE_EAST)), middle - Vector2i(20, 16))
		canvas.draw(_cached("person", _person.bind(PEOPLE[person], FACE_WEST)), middle - Vector2i(-4, 16))
