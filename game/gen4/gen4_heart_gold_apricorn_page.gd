class_name Gen4HeartGoldApricornPage
extends Gen4Page

## The Apricorn Box of HeartGold and SoulSilver (`overlay_59`, led by `overlay_58`): a look inside, the
## Apriblender, what Kurt is given, or no box but the juice of a stand to drink. Answers `{"given": [colour,
## number]}` for Kurt and `{"drunk": bool}` for a stand.

enum Mode { LOOK, BLEND, KURT, STAND }
enum Place { BLENDER = 7, CLOSE } ## After the seven colours.
enum Column { LEFT, RIGHT, BLENDER, CLOSE }
enum Focus { ALL, NONE, CHOSEN } ## What `ov59_02238FF4` leaves in full colour.
enum Entry {
	TITLE, CLOSE, USE, TASTE, CANCEL, NAMES = 7, JUICES = 19, INSIDE = 27, FILL, MORE = 33, FULL, DO_WHAT, TASTED, GIVE_WHICH, HOW_MANY, GIVE, DESCRIPTIONS, BLENDER = 47, CONTENTS, HOW_TO, MADE, CHANGED,
	NOT_DONE, TOO_MANY, BEING_MADE, IMPROVING, FIRST_TASTES, SECOND_TASTES = 86, THIRD_TASTES = 106, EVEN_THIRD = 121, NO_TASTE, HINTS, EVENLY = 128, TASTELESS = 131,
}
enum Hand { POINTS = 3, OPEN, HOLDS }
enum Lid { SHUT = 20, OFF, SHUTS }

const ARCHIVE: StringName = &"a/2/1/8"
const BANK: int = 21
const BLENDER_FLAG: int = 0x997 ## Of the Apriblender's gift.
const TALK_LAYER: int = 0
const TEXT_LAYER: int = 2
const PICTURE_LAYER: int = 3
const TEXT_ROW: int = 12
const CLOSE_ROW: int = 9
const MENU_ROW: int = 11
const BUTTON_FONT: int = 4
const DARK_INK := Vector2i(1, 2)
const LIGHT_INK := Vector2i(15, 2)
const FAINT := Vector2i(6, 16) ## Sixteenths of an apricorn and of what is behind it.

const LINE := Rect2i(3, 1, 28, 2)
const CLOSE_LABEL := Rect2i(25, 21, 6, 2)
const TITLE := Rect2i(2, 21, 10, 2)
const BOX := Rect2i(5, 9, 22, 6)
const DESCRIPTION := Rect2i(2, 17, 28, 6)
const MENU_AT := Vector2i(22, 14)
const MENU_WIDE: int = 8
const HOMES: Array[Vector2i] = [Vector2i(27, 49), Vector2i(75, 65), Vector2i(27, 81), Vector2i(75, 97), Vector2i(27, 113), Vector2i(75, 129), Vector2i(27, 145)]
const NEAR: int = 24 ## Pixels around the middle of an apricorn that are its own for the pen.
const BLENDER_BOX := Rect2i(152, 72, 80, 88)
const CLOSE_BOX := Rect2i(192, 160, 64, 32)
const CLOSE_AT := Vector2i(224, 176)
const JUICE_AT := Vector2i(192, 152)
const LID_AT := Vector2i(192, 96)
const HAND_ON: Dictionary[int, Vector2i] = {Place.BLENDER: Vector2i(200, 92), Place.CLOSE: Vector2i(240, 168)}
const HAND_OVER := Vector2i(4, -16)
const HAND_HOLDS := Vector2i(4, -10)
const PEN_HOLDS := Vector2i(0, -6)
const FLIGHT: int = 8 ## Pixels a step, along the longer side.

const SELECT: StringName = &"SEQ_SE_DP_SELECT"
const GRAB: int = 1515
const LID: int = 2278
const DROP: int = 1514
const BACK: int = 1666

signal stepped

var state: Gen4State
var _mode: Mode
var _stand: int
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _cells: Gen4Cells
var _column: Column = Column.LEFT
var _row: int = 0
var _rows_left := Vector2i.ZERO ## Where the cursor was in either column.
var _hand: Gen4Sprite
var _apricorns: Array[Gen4Sprite] = []
var _counts: Array[Gen4Window] = []
var _close: Gen4Sprite
var _close_label: Gen4Window
var _juice: Gen4Sprite
var _lid: Gen4Sprite
var _line: Gen4Window
var _description: Gen4Window
var _box: Gen4Window


func _init(game_data: GameData, game_state: Gen4State, mode: Mode, stand: int = 0) -> void: ## [param stand]: the number of its juice for [method Gen4HeartGoldAprijuice.served].
	super(game_data)
	state = game_state
	_mode = mode if mode != Mode.BLEND or state.flag(BLENDER_FLAG) else Mode.LOOK
	_stand = stand
	_texts = data.gen4_text(BANK)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
	else:
		_begun = true
		_run()
	for surface: Gen4Surface in [top, bottom]:
		surface.step_sprites()


func _run() -> void:
	if _mode == Mode.STAND:
		finish({"drunk": await _serve(_stand)})
		return
	_open_screens()
	fade(DARK, 0)
	await _faded_in()
	var given: Array[int] = []
	match _mode:
		Mode.LOOK: await _look()
		Mode.KURT: given = await _choose_for_kurt()
		Mode.BLEND: await _blend()
	leave({"given": given})


func _faded_in() -> void:
	while fading():
		await stepped


func _until(done: Callable) -> void:
	while not done.call():
		await stepped


# --- The box ---------------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var first: int = 3 if surface == bottom else 0
		surface.colours.load(files, ARCHIVE, first)
		surface.colours.put(Gen4Font.battle_colours(data), TEXT_ROW * Gen4Palette.ROW)
		surface.layer(PICTURE_LAYER).load_tiles(files, ARCHIVE, first + 1)
		surface.layer(PICTURE_LAYER).load_map(files, ARCHIVE, first + 2)
	bottom.sprite_colours.load(files, ARCHIVE, 7)
	_cells = Gen4Cells.open(files, ARCHIVE, 8, 9, 10)
	_line = bottom.window(TEXT_LAYER, LINE, TEXT_ROW)
	_close_label = bottom.window(TEXT_LAYER, CLOSE_LABEL, CLOSE_ROW)
	_description = top.window(TEXT_LAYER, DESCRIPTION, TEXT_ROW)
	var title: Gen4Window = bottom.window(TEXT_LAYER, TITLE, TEXT_ROW)
	title.colours(LIGHT_INK.x, LIGHT_INK.y, 0)
	title.fill(0)
	title.write_centred(Gen4Font.of(data), _texts[Entry.TITLE])
	_close = bottom.sprite(_cells, 0, CLOSE_AT, 3, 4)
	_hand = bottom.sprite(_cells, Hand.POINTS, Vector2i.ZERO, 2, 0)
	for colour: int in Gen4HeartGoldAprijuice.COLOURS:
		_apricorns.append(bottom.sprite(_cells, 9 + colour, HOMES[colour], 2, 3))
		_counts.append(bottom.window(TEXT_LAYER, Rect2i(5 + 6 * (colour % 2), 6 + 2 * colour, 2, 2), TEXT_ROW))
		_show_count(colour)
	if _mode == Mode.BLEND:
		_juice = bottom.sprite(_cells, 16, JUICE_AT, 3, 6)
		_lid = bottom.sprite(_cells, Lid.SHUT, LID_AT, 3, 5)
		_lid.speed = Gen4Sprite.SPEED
		_show_juice()
	_hand.speed = Gen4Sprite.SPEED
	_press_close(0)
	_say(Entry.INSIDE if _mode == Mode.LOOK else Entry.GIVE_WHICH)
	if _mode == Mode.BLEND:
		_say_state()
	_point()


func _show_count(colour: int) -> void: ## `ov59_0223892C`
	var count: int = Gen4HeartGoldAprijuice.count(state, colour)
	_apricorns[colour].visible = count > 0
	_apricorns[colour].position = Vector2(HOMES[colour])
	_counts[colour].colours(DARK_INK.x, DARK_INK.y, 0)
	_counts[colour].fill(0)
	if count > 0:
		_counts[colour].write_centred(Gen4Font.of(data), str(count))


func _show_juice() -> void:
	var juice: Dictionary = _blender()
	_juice.play(16 + int(juice["servings"]))
	_juice.row = mini(Gen4HeartGoldAprijuice.tastes(juice["flavours"])[0].x, Gen4HeartGoldAprijuice.EVEN)


func _blender() -> Dictionary:
	return Gen4HeartGoldAprijuice.blender(state)


func _press_close(look: int) -> void: ## `ov59_022387D0`: 0 as it is, 1 pressed, 2 not to be had.
	_close.speed = Gen4Sprite.SPEED
	_close.play(look, true)
	_close_label.colours(DARK_INK.x, DARK_INK.y, 0)
	_close_label.fill(0)
	_close_label.write_centred(Gen4Font.of(data, BUTTON_FONT), _texts[Entry.CLOSE])


func _say(entry: int, values: Dictionary = {}) -> void: ## `ov59_02238C40`: the line above.
	_line.fill(0)
	_line.write(Gen4Font.of(data), Gen4Text.filled(_texts[entry], values))


func _say_state() -> void: ## `ov59_02238C24`
	_say(Entry.FILL + Gen4HeartGoldAprijuice.phase(_blender()))


func _describe() -> void: ## `ov59_02238C7C`
	_description.fill(Gen4Font.PAPER)
	var place: int = _place()
	if place == Place.CLOSE or place < Place.BLENDER and Gen4HeartGoldAprijuice.count(state, place) == 0:
		return
	var text: String = _texts[Entry.DESCRIPTIONS + place]
	var juice: Dictionary = _blender()
	if place == Place.BLENDER and int(juice["servings"]) > 0:
		var flavours: Array = juice["flavours"]
		text = Gen4Text.filled(_texts[Entry.CONTENTS], {
			0: _texts[Entry.JUICES + Gen4HeartGoldAprijuice.named(flavours)], 1: Gen4SummaryText.padded(Gen4HeartGoldAprijuice.strength(flavours), 3),
			2: Gen4SummaryText.padded(int(juice["mild"]), 3), 3: str(Gen4HeartGoldAprijuice.IN_BLENDER - juice["blend"].size()),
		})
	_description.write(Gen4Font.of(data), text)


func _focus(on: Focus) -> void: ## `ov59_02238FF4`
	var chosen: int = _place()
	for colour: int in _apricorns.size():
		var faint: bool = on == Focus.NONE or on == Focus.CHOSEN and colour != chosen
		if faint:
			Gen4CreditsMeteor.show_parts(Gen4CreditsMeteor.see_through(_apricorns[colour]), FAINT)
		else:
			_apricorns[colour].palette = bottom.sprite_colours
		_apricorns[colour].z_index = Gen4Surface.depth(2, 2 if on != Focus.ALL and colour == chosen else 3)
	_hand.playing = on == Focus.ALL
	_press_close(0 if on == Focus.ALL else 2)


func _tell(entry: int, slowly: bool = false) -> void: ## In the box in the middle, until a press.
	await _tell_text(_texts[entry], slowly)


func _tell_text(text: String, slowly: bool = false) -> void:
	_focus(Focus.NONE)
	if _box == null:
		_box = text_window(bottom, TALK_LAYER, BOX)
		_box.palette.put(Gen4Font.battle_colours(data))
		_box.frame(data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	_box.visible = true
	_box.fill(Gen4Font.PAPER)
	if slowly:
		var printer := Gen4Printer.new(_box, Gen4Font.of(data, Gen4Font.MESSAGE), text)
		printer.speed = Gen4Printer.SPEEDS[clampi(int(state.options.get("text_speed", 1)), 0, 2)]
		while not printer.done:
			await stepped
			printer.step(_pad)
			if printer.pressed:
				sound(SELECT)
	else:
		_box.write(Gen4Font.of(data, Gen4Font.MESSAGE), text)
	await stepped
	while not _pad.touched and not _pad.hit(PokeButton.A) and not _pad.hit(PokeButton.B):
		await stepped
	sound(SELECT)
	_box.visible = false
	_focus(Focus.ALL)


# --- The cursor ------------------------------------------------------------------------------------------------

func _place() -> int: ## `ov59_02239EA8`: a colour, or one of [enum Place].
	if _column <= Column.RIGHT:
		return _row * 2 + _column
	return Place.BLENDER if _column == Column.BLENDER and _mode == Mode.BLEND else Place.CLOSE


func _point() -> void: ## `ov59_022388C4`
	var place: int = _place()
	_hand.position = Vector2(HAND_ON[place] if HAND_ON.has(place) else HOMES[place] + HAND_OVER)
	if place == Place.BLENDER:
		_say_state()
	_describe()


func _choose() -> int: ## The place pressed, or [constant Gen4List.NOTHING].
	if _pad.touched:
		return _touched()
	if _pad.hit(PokeButton.B):
		return Place.CLOSE
	if _pad.hit(PokeButton.A):
		return _place()
	if _walk():
		sound(SELECT)
		_point()
	return Gen4List.NOTHING


func _touched() -> int:
	var place: int = Gen4List.NOTHING
	for colour: int in HOMES.size():
		if place < 0 and (HOMES[colour] - Vector2i.ONE).distance_squared_to(_pad.touch) < NEAR * NEAR:
			place = colour
	if place < 0 and _mode == Mode.BLEND and BLENDER_BOX.has_point(_pad.touch):
		place = Place.BLENDER
	elif place < 0 and CLOSE_BOX.has_point(_pad.touch):
		place = Place.CLOSE
	if place < 0:
		return Gen4List.NOTHING
	_rows_left = Vector2i.ZERO
	_row = place / 2 if place < Place.BLENDER else 0
	_column = (place % 2 if place < Place.BLENDER else Column.CLOSE if place == Place.CLOSE and _mode == Mode.BLEND else Column.BLENDER) as Column
	return place


func _walk() -> bool: ## `ov59_0223A678`
	if _column <= Column.RIGHT and _along():
		return true
	match _column:
		Column.LEFT:
			if _pad.hit(PokeButton.RIGHT):
				_rows_left.x = _row
				_column = Column.RIGHT
				_row = _rows_left.y if _rows_left.y in [_row, _row - 1] else mini(_row, 1) + int(_row == 3)
				return true
		Column.RIGHT:
			if _pad.hit(PokeButton.LEFT) or _pad.hit(PokeButton.RIGHT):
				_rows_left.y = _row
				_column = Column.LEFT if _pad.hit(PokeButton.LEFT) else Column.BLENDER
				_row = clampi(_rows_left.x, _row, _row + 1) if _column == Column.LEFT else 0
				return true
		Column.BLENDER:
			if _pad.hit(PokeButton.LEFT):
				_column = Column.RIGHT
				_row = _rows_left.y
				return true
			if _mode == Mode.BLEND and (_pad.hit(PokeButton.RIGHT) or _pad.hit(PokeButton.DOWN)):
				_column = Column.CLOSE
				return true
		Column.CLOSE:
			if _pad.hit(PokeButton.LEFT) or _pad.hit(PokeButton.UP):
				_column = Column.BLENDER
				return true
	return false


func _along() -> bool: ## Up and down one of the two columns.
	var by: int = int(_pad.hit(PokeButton.DOWN)) - int(_pad.hit(PokeButton.UP))
	if by == 0 or _row + by < 0 or _row + by > 3 - _column:
		return false
	_row += by
	_rows_left[1 - _column] = 0
	return true


# --- A look, and Kurt ------------------------------------------------------------------------------------------

func _look() -> void:
	while true:
		await stepped
		var place: int = _choose()
		if place == Gen4List.NOTHING:
			continue
		sound(SELECT)
		if place == Place.CLOSE:
			_press_close(1)
			return
		_point()


func _choose_for_kurt() -> Array[int]: ## A colour and how many, or nothing.
	while true:
		await stepped
		var place: int = _choose()
		if place == Gen4List.NOTHING:
			continue
		sound(SELECT)
		if place == Place.CLOSE:
			_press_close(1)
			return []
		_point()
		var held: int = Gen4HeartGoldAprijuice.count(state, place)
		if held == 0:
			continue
		_focus(Focus.CHOSEN)
		var panel := Gen4HeartGoldKurtPanel.new(self, place, held)
		_say(Entry.HOW_MANY)
		var number: int = Gen4List.NOTHING
		while number == Gen4List.NOTHING:
			await stepped
			number = panel.step(_pad)
			if panel.heard:
				sound(SELECT)
		if number != Gen4List.CANCEL and await _agrees(place, number):
			return [place, number]
		_focus(Focus.ALL)
		_say(Entry.GIVE_WHICH)
	return []


func _agrees(colour: int, number: int) -> bool:
	_say(Entry.GIVE, {0: Gen4BagRules.name_of(data, Gen4MartGoods.FIRST_APRICORN + colour, number), 1: str(number)})
	return await _asked()


func _asked() -> bool:
	var prompt := Gen4YesNoPrompt.new(bottom, data, TALK_LAYER, Vector2i(25, 5), 0x6A, 14, false, true)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	return answer == Gen4YesNoPrompt.YES


# --- The Apriblender -------------------------------------------------------------------------------------------

func _blend() -> void:
	var juice: Dictionary = _blender()
	var told: int = int(juice["told"])
	if told != Gen4HeartGoldAprijuice.Told.YES:
		juice["told"] = Gen4HeartGoldAprijuice.Told.YES
		await _tell({Gen4HeartGoldAprijuice.Told.READY: Entry.MADE, Gen4HeartGoldAprijuice.Told.CHANGED: Entry.CHANGED}.get(told, Entry.HOW_TO), told == Gen4HeartGoldAprijuice.Told.NOT_YET)
	while true:
		await stepped
		var place: int = _choose()
		var by_pen: bool = _pad.touched
		if place == Place.CLOSE:
			sound(SELECT)
			_press_close(1)
			return
		if place == Place.BLENDER:
			sound(SELECT)
			_point()
			await _open_blender()
		elif place >= 0:
			_point()
			if Gen4HeartGoldAprijuice.count(state, place) > 0:
				sound(GRAB)
				await _carry(place, by_pen)


func _open_blender() -> void: ## `ov59_0223A194`, and what is done with a juice.
	var juice: Dictionary = _blender()
	var filled: bool = not juice["blend"].is_empty()
	if filled or int(juice["servings"]) == 0:
		await _tell(Entry.IMPROVING if int(juice["servings"]) > 0 else Entry.BEING_MADE if filled else Entry.NOT_DONE)
		return
	_say(Entry.DO_WHAT)
	_focus(Focus.NONE)
	var list := Gen4HeartGoldTouchList.new(bottom, data, TALK_LAYER, MENU_AT, MENU_ROW, _texts.slice(Entry.USE, Entry.CANCEL + 1), MENU_WIDE)
	var chosen: int = Gen4List.NOTHING
	while chosen == Gen4List.NOTHING:
		await stepped
		chosen = list.step(_pad)
		if list.heard != &"":
			sound(list.heard)
	list.close()
	if chosen == 0:
		await _drink()
		return
	if chosen == 1:
		_say(Entry.TASTED)
		await _tell_text(_taste(juice["flavours"]))
	_say_state()
	_focus(Focus.ALL)


func _drink() -> void: ## The box is closed meanwhile, and opened again on the blender.
	fade(0, DARK)
	await _faded_in()
	await _serve(Gen4HeartGoldAprijuice.OWN)
	_show_juice()
	_say_state()
	_focus(Focus.ALL)
	_point()
	fade(DARK, 0)
	await _faded_in()


func _serve(number: int) -> bool: ## `ov58_02237BD4`: to whom it is given, until one has drunk or nobody shall. Whether one has.
	var slot: int = 0
	while true:
		var answer: Dictionary = await _show(Gen4PartyPage.for_game(data, state, {"mode": Gen4PartyPage.Mode.CHOOSE_NO_EGG, "at": slot}))
		slot = int(answer.get("slot", Gen4List.NOTHING))
		if slot < 0 or answer.get("action", &"") == &"none":
			return false
		answer = await _show(Gen4HeartGoldJuicePage.new(data, state, slot, number))
		slot = int(answer["slot"])
		if answer["drunk"]:
			return true
	return false


func _show(page: Gen4Page) -> Dictionary:
	var answers: Array[Dictionary] = []
	open(page, func(answer: Dictionary) -> void: answers.append(answer))
	while answers.is_empty():
		await stepped
	return answers[0]


func _taste(flavours: Array) -> String: ## `ov59_02239E0C`: a line for each of the three things it tastes of, as far as there are any.
	var tasted: Array[Vector3i] = Gen4HeartGoldAprijuice.tastes(flavours)
	if tasted[0].x == Gen4HeartGoldAprijuice.NOTHING:
		return _texts[Entry.TASTELESS]
	if tasted[0].x == Gen4HeartGoldAprijuice.EVEN:
		return _texts[Entry.EVENLY + tasted[0].y - 1]
	var lines: PackedStringArray = [_texts[Entry.FIRST_TASTES + 6 * tasted[0].x + tasted[0].y - 1]]
	if tasted[1].x == Gen4HeartGoldAprijuice.NOTHING:
		return "\n".join([lines[0], _texts[Entry.NO_TASTE]])
	lines.append(_texts[Entry.SECOND_TASTES + 4 * tasted[1].x + tasted[1].y - 1])
	match tasted[2].x:
		Gen4HeartGoldAprijuice.NOTHING: lines.append(_texts[Entry.NO_TASTE])
		Gen4HeartGoldAprijuice.EVEN: lines.append(_texts[Entry.EVEN_THIRD])
		_: lines.append(_texts[Entry.THIRD_TASTES + 3 * tasted[2].x + tasted[2].y - 1 if tasted[2].y > 0 else Entry.HINTS + tasted[2].x])
	return "\n".join(lines)


# --- Putting one in --------------------------------------------------------------------------------------------

func _carry(colour: int, by_pen: bool) -> void:
	var fruit: Gen4Sprite = _apricorns[colour]
	_focus(Focus.CHOSEN)
	_hand.play(Hand.OPEN)
	for lift: int in 2:
		await stepped
		_hand.position.y += 2.0
		fruit.position.y -= 1.0
	_hand.play(Hand.HOLDS)
	var dropped: bool = await _drag(fruit) if by_pen else await _bring(fruit)
	if dropped:
		sound(DROP)
		if _blender()["blend"].size() < Gen4HeartGoldAprijuice.IN_BLENDER:
			await _drop(colour)
			return
		_say(Entry.FULL)
		await _tell(Entry.TOO_MANY)
		_focus(Focus.CHOSEN)
	else:
		sound(BACK)
	_lid.play(Lid.SHUT)
	await _fly({fruit: HOMES[colour], _hand: HOMES[colour] + HAND_HOLDS})
	await _let_go()
	_focus(Focus.ALL)


func _bring(fruit: Gen4Sprite) -> bool: ## `ov59_02238218`: whether it is dropped there.
	await _fly({fruit: LID_AT, _hand: LID_AT + HAND_HOLDS})
	sound(LID)
	_lid.play(Lid.OFF)
	while true:
		await stepped
		if _pad.hit(PokeButton.A):
			return true
		if _pad.hit(PokeButton.B) or _pad.touched:
			return false
	return false


func _drag(fruit: Gen4Sprite) -> bool: ## `ov59_02239F38`
	var over: bool = false
	while _pad.touch != Gen4Pad.NO_TOUCH:
		fruit.position = Vector2(_pad.touch)
		_hand.position = Vector2(_pad.touch + PEN_HOLDS)
		if over != BLENDER_BOX.has_point(_pad.touch):
			over = not over
			sound(LID)
			_lid.play(Lid.OFF if over else Lid.SHUT)
		await stepped
	return over


func _drop(colour: int) -> void: ## `ov59_022383B4`
	_column = Column.BLENDER
	_row = 0
	await _let_go()
	_apricorns[colour].visible = false
	_lid.play(Lid.SHUTS, true)
	await _until(_lid.finished)
	sound(LID)
	_lid.play(Lid.SHUT)
	Gen4HeartGoldAprijuice.put(state, colour)
	await _fly({_hand: LID_AT + HAND_HOLDS})
	var left: int = Gen4HeartGoldAprijuice.IN_BLENDER - int(_blender()["blend"].size())
	_say(Entry.MORE if left > 0 else Entry.FULL, {0: str(left)})
	_show_count(colour)
	_describe()
	_focus(Focus.ALL)


func _let_go() -> void: ## `ov59_022390A8`
	_hand.play(Hand.OPEN)
	for rise: int in 3:
		await stepped
		_hand.position.y -= 2.0
	_hand.play(Hand.POINTS)


func _fly(ends: Dictionary) -> void: ## `ov59_0223919C`: sprites, each to its own place.
	var starts: Dictionary = {}
	var steps: Dictionary = {}
	var most: int = 0
	for sprite: Gen4Sprite in ends:
		var way: Vector2 = Vector2(ends[sprite]) - sprite.position
		starts[sprite] = sprite.position
		steps[sprite] = maxi(absi(int(way.x)), absi(int(way.y))) / FLIGHT
		most = maxi(most, steps[sprite])
	for at: int in most + 1:
		await stepped
		for sprite: Gen4Sprite in ends:
			var part: float = 1.0 if at >= steps[sprite] else float(at + 1) / steps[sprite]
			sprite.position = (starts[sprite] as Vector2).lerp(Vector2(ends[sprite]), part).floor()
