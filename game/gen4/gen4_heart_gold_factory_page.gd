class_name Gen4HeartGoldFactoryPage
extends Gen4FactoryPage
## Johto's (`overlay_81.s`): the belt is on the touch screen, where the pen takes a ball or a button at once, and the
## upper screen shows the three Pokémon side by side.

enum Roll { PLAIN, SHAKES, CURSOR, BUTTON, ROCKS, SHORT = 6 } ## The sequences of what lies on the belt,
enum Case { CURSOR, OPENS, SHUTS, PLACE } ## and those of the upper screen.
enum Word { CLOSE = 22, BACK, RECEIVE = 25, MALE }

const JOHTO_TEXTS: int = 194
const BACKDROP := Vector3i(129, 130, 193)
const BELT_COLOURS: int = 149
const BUTTON_FILES := Vector3i(134, 135, 194) ## Tiles, the first of four maps, and colours.
const TAG_MAP: int = 144
const TAG := Rect2i(7, 0, 18, 4)
const OBJECTS: StringName = &"frontier_obj"
const CASE_CELLS := Vector3i(40, 41, 42)
const NUMBER_CELLS := Vector3i(43, 44, 45)
const OBJECT_COLOURS := Vector3i(52, 62, 63) ## Of the belt, of the case and of the numbers.
const NUMBER_ROWS := Vector2i(4, 8) ## The numbers' colours on either screen.
const ICON_ROW: int = 9
const BUTTON_ROW: int = 9 ## The next one is lit.
const TEXT_LAYER: int = 0
const TAG_LAYER: int = 1
const JOHTO_WHEELS: int = 2
const RESTING: int = 8 ## Where the wheels stop.
const LANE_Y: int = 64
const CASE_AT := Vector2i(128, 124)
const PLACES: Array[int] = [48, 128, 208]
const PLACE_Y: int = 144
const NUMBER_AT := Vector2i(16, 176)
const ON_BALL := Vector2i(-4, 4)
const ICON_AT := Vector2i(80, 12)
const TAG_NAME := Rect2i(12, 1, 10, 2)
const OWNER := Rect2i(1, 8, 8, 2)
const NAME_AT := Vector2i(1, 11)
const NAME_SIZE := Vector2i(10, 2)
const JOHTO_SPEECH := Rect2i(2, 19, 27, 4)
const YES_NO := Vector2i(25, 10)
const YES_NO_FIRST := Vector2i(0x380, 14) ## Its first tile and colours.
const BALL_BOX := Rect2i(-20, -20, 40, 40)
const FAINT: float = 6.0 / 16.0 ## Of the balls, behind a question.
const WHITE_STEPS: int = 32
const PULSE: int = 24
const LIT_FOR: int = 8
const ROWS_END: int = 18 ## Below the last of the buttons.
const NAME_X: int = 4
const BLINK: int = 2
const SPOT_ROW: int = 3
const DONE_ROW: int = 2
const PLACE_ROW: int = 1 ## What a place's cell asks for itself.
const UP: int = Gen4HeartGoldPokedexCursor.BACK
## What lies under the balls: its map and the first row it fills, then by button the words' place, the pen's box and where the cursor stands.
const THREE: Dictionary = {"map": 0, "from": 11, "words": [Rect2i(2, 12, 12, 2), Rect2i(18, 12, 12, 2), Rect2i(10, 15, 12, 2)],
	"boxes": [Rect2i(12, 92, 104, 24), Rect2i(140, 92, 104, 24), Rect2i(76, 116, 104, 24)], "hands": [Vector2i(64, 104), Vector2i(192, 104), Vector2i(128, 128)]}
const TWO: Dictionary = {"map": 1, "from": 14, "words": [Rect2i(2, 15, 12, 2), Rect2i(18, 15, 12, 2)],
	"boxes": [Rect2i(12, 116, 104, 24), Rect2i(140, 116, 104, 25)], "hands": [Vector2i(64, 128), Vector2i(192, 128)]}
const TAKING: Dictionary = {"map": 2, "from": 14, "words": [Rect2i(2, 15, 7, 2), Rect2i(23, 15, 7, 2)],
	"boxes": [Rect2i(12, 116, 64, 24), Rect2i(180, 116, 64, 24)], "hands": [Vector2i(44, 128), Vector2i(212, 128)]}
const GIVING: Dictionary = {"map": 3, "from": 14, "words": [Rect2i(23, 15, 7, 2)], "boxes": [Rect2i(180, 116, 64, 24)], "hands": [Vector2i(212, 128)]}
## Where each way leads: from a ball or what is under them, by how many there are, and from a button of a menu.
const WAYS: Dictionary[int, Array] = {
	6: [[0, 0, 5, 1], [1, 1, 0, 2], [2, 2, 1, 3], [3, 3, 2, 4], [4, 4, 3, 5], [5, 5, 4, 0]],
	4: [[3, 3, 3, 1], [3, 3, 0, 2], [3, 3, 1, 3], [UP, UP, 2, 0]],
	5: [[3, 3, 4, 1], [3, 3, 0, 2], [3, 3, 1, 3], [0, 0, 2, 4], [0, 0, 3, 0]],
}
const MENU_WAYS: Dictionary[int, Array] = {3: [[0, 2, 0, 1], [1, 2, 0, 1], [UP, 2, 2, 2]], 2: [[0, 0, 0, 1], [1, 1, 0, 1]]}

var _case: Gen4Sprite
var _case_cells: Gen4Cells
var _spot: Gen4Sprite ## Around the picture of the one pointed at.
var _hand: Gen4Sprite ## Around a button.
var _places: Array[Gen4Sprite] = []
var _tags: Array[Gen4Sprite] = [] ## The case's own numbers, then those on the balls chosen.
var _pictures: Dictionary[int, Gen4Sprite] = {} ## By place in the case,
var _pictured: Dictionary[int, Dictionary] = {} ## and who they are.
var _icon: Gen4Sprite
var _tag: Gen4Window
var _labels: Array[Gen4Window] = []
var _listed: Dictionary = {}
var _white: int = 0 ## Steps until the pictures have their own colours.
var _pulse: int = 0
var _spot_colours: PackedByteArray


func _furnish() -> void:
	board = bottom
	_wheel = RESTING
	_texts = data.gen4_text(JOHTO_TEXTS)
	top.colours.load(files, PICTURES, BACKDROP.z, 0, 11)
	top.layer(BACK_LAYER).load_tiles(files, PICTURES, BACKDROP.x)
	top.layer(BACK_LAYER).load_map(files, PICTURES, BACKDROP.y)
	top.sprite_colours.load(files, OBJECTS, OBJECT_COLOURS.y, 0, 4)
	top.sprite_colours.load(files, OBJECTS, OBJECT_COLOURS.z, NUMBER_ROWS.x, 1)
	_spot_colours = top.sprite_colours.bytes.duplicate()
	bottom.colours.load(files, PICTURES, BELT_COLOURS, 0, 11)
	bottom.colours.load(files, PICTURES, BUTTON_FILES.z, BUTTON_ROW, 2)
	bottom.sprite_colours.load(files, OBJECTS, OBJECT_COLOURS.x, 0, 8)
	bottom.sprite_colours.load(files, OBJECTS, OBJECT_COLOURS.z, NUMBER_ROWS.y, 1)
	bottom.sprite_colours.put(Gen4Pics.icon_colours(data), ICON_ROW * Gen4Palette.ROW)
	for number: int in [TAG_LAYER, BELT_LAYER, BACK_LAYER]:
		bottom.layer(number).load_tiles(files, PICTURES, TILES)
	bottom.layer(BELT_LAYER).load_map(files, PICTURES, Map.BELT)
	bottom.layer(BELT_LAYER).scroll.x = FIRST_BELT
	bottom.layer(BACK_LAYER).load_map(files, PICTURES, Map.NONE)
	bottom.layer(TEXT_LAYER).load_tiles(files, PICTURES, BUTTON_FILES.x)
	_case_cells = Gen4Cells.open(files, OBJECTS, CASE_CELLS.x, CASE_CELLS.y, CASE_CELLS.z)


func step(pad: Gen4Pad) -> void:
	bottom.step_sprites()
	_pulse = (_pulse + 1) % (PULSE * 2)
	top.sprite_colours.blend(SPOT_ROW * Gen4Palette.ROW, Gen4Palette.ROW, Color.WHITE, mini(_pulse, PULSE * 2 - _pulse) / 3 * 2, _spot_colours)
	if _white > 0:
		_white -= 1
		_whiten()
	super(pad)


func _whiten() -> void:
	for place: int in _pictures:
		var picture: Gen4Sprite = _pictures[place]
		picture.palette.blend(0, Gen4Palette.ROW, Color.WHITE, (_white + 1) / 2, Gen4Pics.picture(data, _pictured[place])[1])


# --- The belt and the case -------------------------------------------------------------------------------------

func _new_ball(x: int) -> Gen4Sprite:
	return _slow(bottom.sprite(_cells, Roll.PLAIN, Vector2i(x, LANE_Y), 0, 10))


func _slow(sprite: Gen4Sprite) -> Gen4Sprite: ## This screen moves its sprites by a frame a step.
	sprite.speed = 1.0
	return sprite


func _colour(slot: int, on: bool, _sequence: int = -1) -> void:
	_balls[slot].row = 0 if on else 1
	_balls[slot].play(Roll.SHAKES if on and not trading else Roll.PLAIN, true)


func _turn_wheels() -> void:
	bottom.layer(BELT_LAYER).scroll.x += PACE
	if _wheel % 4 == 0:
		bottom.layer(BACK_LAYER).repaint(Rect2i(0, 0, 32, 32), JOHTO_WHEELS + _wheel / 4 % 4)
	_wheel += 1
	await stepped


func _roll_in() -> void:
	await _bring_balls()
	_wheel = RESTING
	for ball: Gen4Sprite in _balls:
		ball.play(Roll.ROCKS, true)
	if _case == null:
		_case = _slow(top.sprite(_case_cells, Case.OPENS, CASE_AT, 2, 10))
	_case.visible = true
	_case.play(Case.OPENS, true)
	while not _case.finished():
		await stepped
	_white = WHITE_STEPS
	_show_mons()
	_whiten()
	for _index: int in 21 if trading else 2:
		await stepped
	_make_windows()


func _roll_over() -> void:
	_free_windows()
	for _index: int in 2:
		await stepped
	_clear_case()
	_case.play(Case.SHUTS, true)
	while not _case.finished():
		await stepped
	_case.visible = false
	await _send_balls()
	_put_balls()
	await _roll_in()


func _clear_case() -> void:
	for place: int in _pictures:
		_pictures[place].queue_free()
	_pictures.clear()
	_pictured.clear()


func _row(place: int) -> int: ## Who of those offered, or of one's own in a trade, a place of the case is for; -1 for nobody.
	if trading:
		if chosen.is_empty() or place != chosen[0]:
			return place
	elif place < chosen.size():
		return chosen[place]
	elif place > chosen.size() or at in chosen:
		return -1
	return at if at < _balls.size() else -1


func _who(place: int) -> Dictionary:
	var row: int = _row(place)
	if row < 0:
		return {}
	return factory.run["party"][row]["mon"] if trading and (chosen.is_empty() or place != chosen[0]) else _mon(row)


func _show_mons() -> void:
	for place: int in FULL:
		var mon: Dictionary = _who(place)
		if is_same(mon, _pictured.get(place)):
			continue
		if _pictures.has(place):
			_pictures[place].queue_free()
			_pictures.erase(place)
			_pictured.erase(place)
		if not mon.is_empty():
			_pictures[place] = _picture(mon, Vector2i(PLACES[place], PLACE_Y), trading and (chosen.is_empty() or place != chosen[0]), 1)
			_pictured[place] = mon


# --- Words and choices -----------------------------------------------------------------------------------------

func _make_windows() -> void:
	_name = text_window(top, WHEEL_LAYER, OWNER)
	_tint(_name, state.gender)
	_name.write(Gen4Font.of(data), state.player_name)
	_tag = text_window(bottom, TEXT_LAYER, TAG_NAME)
	_speech = text_window(bottom, TEXT_LAYER, JOHTO_SPEECH)
	_speech.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	var numbers: Gen4Cells = Gen4Cells.open(files, OBJECTS, NUMBER_CELLS.x, NUMBER_CELLS.y, NUMBER_CELLS.z)
	for place: int in FULL:
		_names.append(text_window(top, WHEEL_LAYER, Rect2i(NAME_AT + Vector2i(place * NAME_SIZE.x, 0), NAME_SIZE)))
		_places.append(top.sprite(_case_cells, Case.PLACE, Vector2i(PLACES[place], PLACE_Y), 1, 2))
		_tags.append(top.sprite(numbers, place, NUMBER_AT + Vector2i(place * (PLACES[1] - PLACES[0]), 0), 0, 1))
		_tags[-1].row = NUMBER_ROWS.x
	for place: int in FULL:
		_tags.append(bottom.sprite(numbers, place, Vector2i.ZERO))
		_tags[-1].row = NUMBER_ROWS.y
	_spot = _slow(top.sprite(_case_cells, Case.CURSOR, Vector2i.ZERO, 0, 0))
	_cursor = _slow(bottom.sprite(_cells, Roll.CURSOR, Vector2i.ZERO))
	_hand = _slow(bottom.sprite(_cells, Roll.BUTTON, Vector2i.ZERO))
	_icon = _slow(bottom.sprite(Gen4Pics.icon(data, 0), Gen4PartyPanels.Icon.FULL, ICON_AT))
	_hand.visible = false


func _free_windows() -> void:
	_close_menu()
	for window: Gen4Window in [_name, _tag, _speech] + _names:
		window.queue_free()
	for one: Gen4Sprite in [_spot, _cursor, _hand, _icon] + _places + _tags:
		one.queue_free()
	bottom.layer(TAG_LAYER).clear()
	_names = []
	_places = []
	_tags = []


func _turn_to() -> void:
	_place_cursor()
	_show_names()


func _show_names() -> void:
	_show_mons()
	for place: int in FULL:
		_write(_names[place], _pictured.get(place, {}))
		_places[place].visible = trading or place <= chosen.size()
		_places[place].row = SPOT_ROW - PLACE_ROW if place == (chosen.size() if not trading else -1 if chosen.is_empty() else chosen[0]) else DONE_ROW - PLACE_ROW
		var ball: Gen4Sprite = _tags[FULL + place]
		ball.visible = not trading and place < chosen.size()
		if ball.visible:
			ball.position = _balls[chosen[place]].position + Vector2(ON_BALL)
	var on_ball: bool = at < _balls.size()
	_write(_tag, _mon(at) if on_ball else {})
	_icon.visible = on_ball
	if on_ball:
		var mon: Dictionary = _mon(at)
		_icon.change_cells(Gen4Pics.icon(data, int(mon["species"]), int(mon.get("form", 0))))
		_icon.row = ICON_ROW + Gen4Pics.icon_row(data, int(mon["species"]), int(mon.get("form", 0)))
		var map: Dictionary = Nds2d.screen(files.unpacked(PICTURES, TAG_MAP))
		bottom.layer(TAG_LAYER).copy_map(map["entries"], int(map["width"]), Rect2i(Vector2i.ZERO, TAG.size), TAG.position)
	else:
		bottom.layer(TAG_LAYER).fill(TAG, 0)
	_spot.visible = on_ball
	var place: int = at if chosen.is_empty() and trading else chosen[0] if trading else chosen.find(at) if at in chosen else chosen.size()
	if on_ball:
		_spot.position = Vector2(PLACES[mini(place, FULL - 1)], PLACE_Y)


func _write(window: Gen4Window, mon: Dictionary) -> void:
	window.fill(0)
	if mon.is_empty():
		return
	window.colours(15, 2, 0)
	window.write(Gen4Font.of(data), data.gen4_names(&"species_names")[int(mon["species"])], NAME_X)
	var gender: int = Gen4Mon.gender(data, mon)
	if gender < 2:
		_tint(window, gender)
		window.write(Gen4Font.of(data), _texts[Word.MALE + gender], (NAME_SIZE.x - 1) * Nds2d.TILE - NAME_X)


func _place_cursor() -> void:
	var on_ball: bool = at < _balls.size()
	_cursor.visible = on_ball
	_hand.visible = not on_ball
	if on_ball:
		_cursor.row = 0
		_cursor.position = _balls[at].position
	else:
		_hand.play(Roll.SHORT)
		_hand.position = Vector2(_listed["hands"][at - _balls.size()])


func _list(rows: Array[int]) -> void:
	_show_buttons(rows, TAKING if rows.size() == 2 else GIVING)


func _show_buttons(rows: Array[int], places: Dictionary) -> void:
	_close_menu()
	_listed = places
	var map: Dictionary = Nds2d.screen(files.unpacked(PICTURES, BUTTON_FILES.y + int(places["map"])))
	var from: int = places["from"]
	var layer: Gen4Layer = bottom.layer(TEXT_LAYER)
	layer.copy_map(map["entries"], int(map["width"]), Rect2i(0, 0, 32, ROWS_END - from), Vector2i(0, from))
	layer.repaint(Rect2i(0, from, 32, ROWS_END - from), BUTTON_ROW)
	for index: int in rows.size():
		var label: Gen4Window = bottom.window(TEXT_LAYER, places["words"][index], BUTTON_ROW)
		label.fill(2)
		label.colours(15, 14, 2)
		var words: String = _texts[_word(rows[index])]
		var font: Gen4Font = Gen4Font.of(data, Gen4Font.BUTTONS)
		label.write(font, words, label.tiles.x * Nds2d.TILE / 2 - font.text_width(words) / 2)
		_labels.append(label)


func _word(entry: int) -> int:
	return Word.BACK if entry == Entry.BACK else Word.CLOSE if entry == Entry.CANCEL and trading and _listed in [THREE, TWO] else entry


func _close_menu() -> void:
	for label: Gen4Window in _labels:
		label.queue_free()
	_labels = []
	if not _listed.is_empty():
		bottom.layer(TEXT_LAYER).fill(Rect2i(0, int(_listed["from"]), 32, ROWS_END - int(_listed["from"])), 0)
	_listed = {}


func _boxes() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for ball: Gen4Sprite in _balls:
		out.append(Rect2i(BALL_BOX.position + Vector2i(ball.position), BALL_BOX.size))
	return out


func _grid(boxes: Array[Rect2i], ways: Array) -> Gen4HeartGoldPokedexCursor:
	var typed: Array[Array] = []
	typed.assign(ways)
	return Gen4HeartGoldPokedexCursor.new(boxes, typed)


func _point(count: int, _beside: bool) -> int:
	at = mini(at, count - 1)
	var boxes: Array[Rect2i] = _boxes()
	if not _listed.is_empty():
		boxes.append_array(_listed["boxes"])
	var cursor: Gen4HeartGoldPokedexCursor = _grid(boxes, WAYS[count])
	cursor.at = at
	_turn_to()
	await stepped
	while true:
		var picked: int = cursor.step(_pad)
		if picked == Gen4HeartGoldPokedexCursor.CANCELLED:
			return Gen4List.CANCEL
		if cursor.moved or picked >= 0:
			at = cursor.at
			sound(&"SEQ_SE_DP_SELECT")
			_turn_to()
		if picked >= 0:
			if picked >= _balls.size():
				await _light(picked - _balls.size())
			return picked
		await stepped
	return at


func _pick(rows: Array[int]) -> int:
	var places: Dictionary = THREE if rows.size() == 3 else TWO
	_listed = places
	_show_buttons(rows, places)
	_cursor.row = 1
	_hand.visible = true
	_hand.play(Roll.BUTTON)
	var boxes: Array[Rect2i] = []
	boxes.append_array(places["boxes"])
	var cursor: Gen4HeartGoldPokedexCursor = _grid(boxes + _boxes(), MENU_WAYS[rows.size()])
	var picked: int = Gen4HeartGoldPokedexCursor.NOTHING
	_hand.position = Vector2(places["hands"][0])
	while picked == Gen4HeartGoldPokedexCursor.NOTHING:
		await stepped
		picked = cursor.step(_pad)
		if cursor.moved or picked != Gen4HeartGoldPokedexCursor.NOTHING:
			sound(&"SEQ_SE_DP_SELECT")
		if cursor.moved:
			_hand.position = Vector2(places["hands"][cursor.at])
	if picked >= rows.size():
		at = picked - rows.size()
		_turn_to()
		return SWITCHED
	if picked >= 0:
		await _light(picked)
	else:
		picked = rows.size() - 1
	if rows[picked] != Entry.SUMMARY:
		_close_menu()
		_hand.visible = false
		_cursor.row = 0
	return picked


func _light(index: int) -> void: ## `ov81_022425EC`: a button blinks as it is pressed.
	for count: int in LIT_FOR:
		var row: int = BUTTON_ROW + int(count / BLINK % 2 == 0)
		bottom.layer(TEXT_LAYER).repaint(_listed["words"][index], row)
		_labels[index].row = row
		await stepped


func _sure(entry: int) -> bool:
	_speak(entry, chosen.size())
	for ball: Gen4Sprite in _balls:
		ball.modulate.a = FAINT
	var prompt := Gen4YesNoPrompt.new(bottom, data, TAG_LAYER, YES_NO, YES_NO_FIRST.x, YES_NO_FIRST.y)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	for ball: Gen4Sprite in _balls:
		ball.modulate.a = 1.0
	return answer == Gen4YesNoPrompt.YES


func _agree() -> bool:
	_show_names()
	_cursor.visible = false
	_spot.visible = false
	if await _sure(Entry.SURE):
		return true
	_let_go(chosen.back())
	return false


func _ask_theirs() -> bool:
	while true:
		match await _pick([Word.RECEIVE, Entry.CANCEL]):
			SWITCHED: continue
			0: return await _sure(Entry.ACCEPT)
			_: return false
	return false


func _give_up() -> bool:
	_close_menu()
	_hand.visible = false
	_cursor.row = 1
	return await _sure(Entry.NO_TRADE)
