class_name Gen4HeartGoldPalPadPage
extends Gen4PalPadPage

## HeartGold's and SoulSilver's Pal Pad (`overlay_43.s`): on the bottom screen, for the pen as well as for the pad.
## Its roster is [Gen4HeartGoldPalPadRoster]'s and a friend's details [Gen4HeartGoldPalPadCard]'s.

const BACK_ROWS: int = 11
const TOP_COLOURS: int = 4
const TOP_ROWS: int = 5
const TOP_TEXT_ROW: int = 14
const TOP_BACK: int = 2 ## The backgrounds of the top screen, the others being for a friend's details.
const TOP_PLATES: int = 1
const LETTERS_FONT: int = 4
const SHEET_FILE: int = 4 ## Of a class of trainers' five.
const PLATE_INK := Vector2i(1, 15)
const FRIEND_INKS: Array[Vector2i] = [Vector2i(6, 5), Vector2i(4, 3), Vector2i(15, 1)]
const ARROW_PLACES: Array[Vector2i] = [Vector2i(8, 98), Vector2i(248, 98)]
const ARROW_LOOKS: int = 5 ## The first of the arrows' sequences: left, right, up and down, each also pressed.
const CURSOR_X: int = 128
const CURSOR_FIRST: int = 48
const CURSOR_APART: int = 40
const TOUCHED := Rect2i(18, 34, 220, 28) ## An entry of the menu, forty dots apart.
const PRESSED_ROW: int = 9
const PLAIN_ROW: int = 2
const PRESS_STEPS: int = 2
const RETURN_TEXT: int = 51
const RETURN_WINDOW := Rect2i(21, 21, 9, 2)
const RETURN_PLATE := Rect2i(17, 20, 14, 4)
const RETURN_TOUCHED := Rect2i(136, 160, 112, 32)
const RETURN_STEPS: int = 4
const ANSWERS := Vector2i(25, 9)
const ANSWERS_TILE: int = 10
const ANSWERS_ROW: int = 13
const VEIL_STEPS: int = 4 ## `StartBrightnessTransition`: all but the messages' background half way to white.
const VEIL_LIGHT: int = 8

var cursor: Gen4Sprite
var _arrow_looks: int = ARROW_LOOKS
var _veil: ColorRect


func _sheet() -> Gen4Surface:
	return bottom


func set_up() -> void:
	bottom.colours.load(files, archive, shape["colours"], 0, BACK_ROWS)
	bottom.colours.load(files, &"font", Gen4Font.TEXT_COLOURS[&"heartgold"] + 1, shape["text_row"], 1)
	for number: int in [shape["back"], shape["plates"]]:
		bottom.layer(number).load_tiles(files, archive, shape["tiles"])
	bottom.layer(shape["back"]).load_map(files, archive, shape["back_map"])
	bottom.layer(shape["plates"]).resize(64, 32)
	for place: Array in [["back", 3], ["plates", 2], ["text", 1], ["front", 0]]:
		bottom.set_priority(shape[place[0]], place[1])
	top.colours.load(files, archive, TOP_COLOURS, 0, TOP_ROWS)
	top.colours.load(files, &"font", Gen4Font.TEXT_COLOURS[&"heartgold"] + 1, TOP_TEXT_ROW, 1)
	for number: int in [TOP_BACK, TOP_PLATES]:
		top.layer(number).load_tiles(files, archive, shape["low_tiles"])
	top.layer(TOP_BACK).load_map(files, archive, shape["low_map"])
	bottom.sprite_colours.load(files, archive, 0, 0, ROWS.y)
	cells = Gen4Cells.open(files, archive, shape["cells"][0], shape["cells"][1], shape["cells"][2])
	board = add_board()
	_title = bottom.window(shape["title"], Rect2i(1, 0, shape["title_wide"], 3), shape["text_row"])
	_arrows = []
	for side: int in ARROW_PLACES.size():
		var arrow: Gen4Sprite = bottom.sprite(cells, ARROW_LOOKS + side * 2, ARROW_PLACES[side], 0, 8)
		arrow.speed = Gen4Sprite.SPEED
		_arrows.append(arrow)
	cursor = bottom.sprite(cells, 0, Vector2i.ZERO, 1, 0)
	cursor.visible = false
	show_arrows(false)
	_veil = null


func letters() -> Gen4Font:
	return Gen4Font.of(data, LETTERS_FONT)


func inks_of(friend: int) -> Vector2i:
	return FRIEND_INKS[mini(friends.value(friend, "gender"), Gen4Friends.UNMET)]


func portrait(friend: int) -> Array: ## From the sheet of the whole picture, whose cells are drawn a little differently.
	var member: int = look_class(friend) * Gen4Pics.TRAINER_FILES
	return [Gen4Pics.frames(Gen4Pics.pixels(data, Gen4Pics.TRAINERS, member + SHEET_FILE)), Nds2d.palette(files.unpacked(Gen4Pics.TRAINERS, member + 1))]


func write(words: String, place: Vector3i, _inks: Vector2i = INK) -> void:
	super(words, place, PLATE_INK)


func press_arrow(side: int) -> void:
	_arrows[side].play(_arrow_looks + side * 2 + 1, true)


func place_arrows(looks: int, at: Array[Vector2i]) -> void:
	_arrow_looks = looks
	for side: int in at.size():
		_arrows[side].position = at[side]
		_arrows[side].play(looks + side * 2, true)


func point(look: int, at: Vector2i, priority: int = 1, order: int = 0) -> void: ## The red frame round what a press would choose.
	cursor.visible = true
	cursor.z_index = Gen4Surface.depth(priority, order)
	cursor.play(look)
	cursor.position = at


func wipe_page() -> void:
	super()
	cursor.visible = false


func agree(on_no: bool = false) -> bool:
	veil()
	var prompt := Gen4YesNoPrompt.new(bottom, data, shape["front"], ANSWERS, ANSWERS_TILE, ANSWERS_ROW, false, on_no)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await clock.stepped
		answer = prompt.step(pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	unveil()
	return answer == Gen4YesNoPrompt.YES


func veil() -> void: ## It whitens by itself while the choice is already there.
	_veil = ColorRect.new()
	_veil.size = Vector2(Gen4Surface.SIZE)
	_veil.color = Color(Color.WHITE, 0)
	_veil.z_index = Gen4Surface.plane(0, 0)
	bottom.add_child(_veil)
	var shade: ColorRect = _veil
	for step: int in range(1, VEIL_STEPS + 1):
		await clock.stepped
		if shade != _veil:
			return
		shade.color.a = step * VEIL_LIGHT / VEIL_STEPS / 16.0


func unveil() -> void:
	bottom.remove_child(_veil)
	_veil.queue_free()
	_veil = null


# --- The menu -------------------------------------------------------------------------------------------------------

func _mark(at: Choice) -> void: ## Nothing is pressed yet.
	_press(-1)
	point(0, Vector2i(CURSOR_X, CURSOR_FIRST + at * CURSOR_APART))


func _press(which: int) -> void:
	for choice: int in Choice.size():
		sheet.layer(shape["plates"]).repaint(Rect2i(PLATE.position + Vector2i(0, choice * PLATES_APART), PLATE.size), PRESSED_ROW if choice == which else PLAIN_ROW)


func _choose(at: Choice) -> Choice:
	var chosen: int = -1
	while chosen < 0:
		await clock.stepped
		for choice: int in Choice.size():
			if pad.touched_in(Rect2i(TOUCHED.position + Vector2i(0, choice * CURSOR_APART), TOUCHED.size)):
				chosen = choice
				_mark(choice as Choice)
				_press(choice)
		if chosen >= 0:
			break
		if pad.hit(PokeButton.A):
			chosen = at
			_press(at)
		elif pad.hit(PokeButton.B):
			chosen = Choice.LEAVE
		elif pad.again(PokeButton.UP) or pad.again(PokeButton.DOWN):
			at = posmod(at + (-1 if pad.again(PokeButton.UP) else 1), Choice.size()) as Choice
			sound(shape["move"])
			_mark(at)
	sound(shape["decide"])
	await clock.steps(PRESS_STEPS)
	return chosen as Choice


func _passes() -> bool:
	return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched


func _roster() -> void:
	await Gen4HeartGoldPalPadRoster.new(self).run()


# --- The player's own code --------------------------------------------------------------------------------------------

func _own_code() -> void:
	_tell_own_code()
	var back: Gen4Window = add_return(shape["text"])
	await clock.until(func() -> bool: return pad.hit(PokeButton.A) or pad.hit(PokeButton.B) or pad.touched_in(RETURN_TOUCHED))
	sound(shape["decide"])
	sheet.layer(shape["plates"]).repaint(RETURN_PLATE, PRESSED_ROW)
	await clock.steps(RETURN_STEPS)
	wipe_page()
	drop(back)


func _tell_own_code() -> void:
	var number: int = friends.own_code()
	title(shape["own_title"], {0: state.player_name})
	show_map(shape["own_map"])
	var told: String = text(int(shape["own_told"]) + int(number == 0))
	var font: Gen4Font = Gen4Font.of(data)
	var place: Vector3i = shape["own"][0]
	board.colours(INK.x, INK.y, 0)
	board.write(font, told, place.x + (place.z - font.text_width(told)) / 2, place.y)
	if number != 0:
		var words: String = Gen4Text.plain(text(shape["own_code"], in_code(number)))
		var plate: Vector3i = shape["own"][1]
		var inks: Vector2i = shape["title_ink"]
		board.colours(inks.x, inks.y, 0)
		board.write(font, words, plate.x + (plate.z - font.text_width(words)) / 2, plate.y)


func add_return(layer: int) -> Gen4Window: ## The word on the button that goes back.
	var out: Gen4Window = sheet.window(layer, RETURN_WINDOW, shape["text_row"])
	out.fill(0)
	out.colours(PLATE_INK.x, PLATE_INK.y, 0)
	out.write(letters(), text(RETURN_TEXT))
	return out


func drop(window: Gen4Window) -> void:
	window.get_parent().remove_child(window)
	window.queue_free()
