class_name Gen4HeartGoldSafariObjectsPage
extends Gen4Page
## What the player can set up in the Safari Zone (`SafariDecoration`, `overlay_108_021E8850.s`): six names a page below,
## the object and what is said of it above. Answers `{"object": int, "at": int}`, -1 for none and where the cursor was.

enum Press { NONE, CHOSEN, LEAVES }
enum Line { ASKED, LEFT = 2, NONE_LEFT, REFUSALS, RETURN = 8, PAGE = 12, NAMES = 14, TOLD = 38 }
enum Look { CHOSEN, RETURN, BUTTON, ARROWS = 5 } ## Sequences; the button has three and each arrow three: as it is, pressed, not to be had.

const ARCHIVE: StringName = &"a/2/2/3"
const BANK: int = 430
const A_PAGE: int = 6
const RETURN: int = 6 ## The place after the six names, as is the one beside it.
const RETURN_AT := Vector2i(224, 180)
const RETURN_BOX := Rect2i(192, 168, 64, 24)
const ARROW_AT: Array[Vector2i] = [Vector2i(32, 176), Vector2i(72, 176)]
const ARROW_BOXES: Array[Rect2i] = [Rect2i(9, 164, 46, 24), Rect2i(49, 164, 46, 24)]
const ROWS_APART: int = 40
const ROW_TALL: int = 32

const TALK_LAYER: int = 0
const TEXT_LAYER: int = 1
const BUTTON_LAYER: int = 2
const FLOOR_LAYER: int = 3
const TOLD := Rect2i(2, 18, 28, 6)
const TITLE := Rect2i(2, 1, 28, 2)
const MESSAGE := Rect2i(2, 21, 27, 2)
const COUNTER := Rect2i(13, 21, 6, 2)
const RETURN_LABEL := Rect2i(25, 21, 6, 3)
const ASKED_NAME := Rect2i(9, 8, 14, 2)
const BUTTON_FONT: int = 4
const INK := Vector2i(1, 2)
const TITLE_INK := Vector2i(3, 4)
const RETURN_INK: Array[Vector2i] = [Vector2i(7, 15), Vector2i(7, 15), Vector2i(1, 2)] ## `ov108_021EAAA4`
const RETURN_ROW: int = 13
const QUESTION := Vector2i(26, 4)
const QUESTION_TILE: int = 0x3A6
const QUESTION_ROW: int = 14
const REDRAWN: int = 3 ## Steps after an arrow is pressed.

const SELECT: int = 1500
const MOVE: int = 1509
const TURNS: int = 1505
const REFUSED: int = 1523

signal stepped

var _state: Gen4State
var _objects: PackedByteArray
var _refused: PackedInt32Array
var _left: int
var _texts: PackedStringArray
var _pad: Gen4Pad
var _begun: bool = false
var _page: int = 0
var _place: int = 0
var _buttons: PackedInt32Array
var _model: Gen4HeartGoldSafariModel
var _cursor: Gen4Sprite
var _return: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []
var _title: Gen4Window
var _told: Gen4Window
var _counter: Gen4Window
var _return_label: Gen4Window
var _asked_name: Gen4Window
var _names: Array[Gen4Window] = []


func _init(game_data: GameData, state: Gen4State, refused: PackedInt32Array, left: int, at: int = 0) -> void: ## [param refused] has a [enum Gen4FieldPuzzleJohtoSafari.Refusal] for each object there is.
	super(game_data)
	_state = state
	_objects = Gen4SafariAreas.new(files, state).choices()
	_refused = refused
	_left = left
	_page = at / A_PAGE if at < _objects.size() else 0
	_place = at % A_PAGE
	_texts = data.gen4_text(BANK)
	for surface: Gen4Surface in [top, bottom]:
		surface.brightness = DARK


func step(pad: Gen4Pad) -> void:
	_pad = pad
	if _begun:
		stepped.emit()
		_model.step()
		_model.flush()
	else:
		_begun = true
		_run()
	bottom.step_sprites()


func _run() -> void:
	_open_screens()
	fade(DARK, 0)
	while fading():
		await stepped
	var chosen: int = -1
	var done: bool = false
	while not done:
		await stepped
		var press: Press = await _heard()
		if press == Press.NONE:
			continue
		if press == Press.LEAVES:
			sound(SELECT)
			_press_return(1)
			done = true
		elif _refused[_chosen()] != Gen4FieldPuzzleJohtoSafari.Refusal.NONE:
			await _refuse(_refused[_chosen()])
		else:
			sound(SELECT)
			done = await _agreed()
			chosen = _chosen() if done else -1
	leave({"object": chosen, "at": _page * A_PAGE + mini(_place, A_PAGE - 1)})


func _chosen() -> int: ## The object the cursor is on, or -1.
	return _objects[_page * A_PAGE + _place] if _place < RETURN and not _objects.is_empty() else -1


func _pages() -> int:
	return ceili(_objects.size() / float(A_PAGE))


# --- What is shown ---------------------------------------------------------------------------------------------

func _open_screens() -> void:
	for surface: Gen4Surface in [top, bottom]:
		var first: int = 0 if surface == top else 4
		surface.colours.load(files, ARCHIVE, first)
		surface.layer(FLOOR_LAYER).load_tiles(files, ARCHIVE, first + 1)
		surface.layer(BUTTON_LAYER).load_tiles(files, ARCHIVE, first + 1)
	top.layer(FLOOR_LAYER).load_map(files, ARCHIVE, 2)
	top.layer(BUTTON_LAYER).load_map(files, ARCHIVE, 3)
	_buttons = Nds2d.screen(files.unpacked(ARCHIVE, 8))["entries"]
	bottom.sprite_colours.load(files, ARCHIVE, 9)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 10, 11, 12)
	_cursor = bottom.sprite(cells, Look.CHOSEN, Vector2i.ZERO, TEXT_LAYER, 0)
	_return = bottom.sprite(cells, Look.BUTTON, RETURN_AT, FLOOR_LAYER, 1)
	for side: int in 2:
		_arrows.append(bottom.sprite(cells, Look.ARROWS + 3 * side, ARROW_AT[side], FLOOR_LAYER, 1))
	for sprite: Gen4Sprite in [_cursor, _return] + _arrows:
		sprite.speed = Gen4Sprite.SPEED
	_model = Gen4HeartGoldSafariModel.on(top, 1, files)
	_told = _window(top, TALK_LAYER, TOLD, 1, INK)
	_title = _window(bottom, TALK_LAYER, TITLE, 4, TITLE_INK)
	_counter = _window(bottom, TEXT_LAYER, COUNTER, 4, TITLE_INK)
	bottom.colours.put(Gen4Font.battle_colours(data), RETURN_ROW * Gen4Palette.ROW)
	_return_label = _window(bottom, TEXT_LAYER, RETURN_LABEL, RETURN_ROW, RETURN_INK[0])
	_asked_name = _window(bottom, TEXT_LAYER, ASKED_NAME, 4, INK)
	for place: int in A_PAGE:
		_names.append(_window(bottom, TEXT_LAYER, Rect2i(1 + 16 * (place % 2), 6 + 5 * (place / 2), 14, 2), 4, INK))
	_show_list()
	_point()


static func _window(surface: Gen4Surface, layer: int, area: Rect2i, row: int, ink: Vector2i) -> Gen4Window:
	var out: Gen4Window = surface.window(layer, area, row)
	out.colours(ink.x, ink.y, 0)
	out.fill(0)
	return out


func _show_list() -> void: ## `ov108_021E940C` with 0
	bottom.layer(FLOOR_LAYER).load_map(files, ARCHIVE, 6)
	_asked_name.fill(0)
	_press_return(0)
	_show_page()
	_title.fill(0)
	var line: Line = Line.LEFT if _left > 0 else Line.NONE_LEFT
	_title.write(Gen4Font.of(data), Gen4Text.filled(_texts[line], {0: Gen4SummaryText.padded(_left, 2)}))
	for sprite: Gen4Sprite in [_cursor] + _arrows:
		sprite.visible = true


func _show_page() -> void: ## `ov108_021EA040`
	var layer: Gen4Layer = bottom.layer(BUTTON_LAYER)
	layer.clear()
	for place: int in A_PAGE:
		_names[place].fill(0)
		var index: int = _page * A_PAGE + place
		if index >= _objects.size():
			continue
		var refused: bool = _refused[_objects[index]] != Gen4FieldPuzzleJohtoSafari.Refusal.NONE
		layer.copy_map(_buttons, 32, Rect2i(16 * int(refused), 0, 16, 4), Vector2i(16 * (place % 2), 5 * (place / 2 + 1)))
		_names[place].write_centred(Gen4Font.of(data, BUTTON_FONT), _texts[Line.NAMES + _objects[index]])
	_counter.fill(0)
	_counter.write(Gen4Font.of(data), Gen4Text.filled(_texts[Line.PAGE], {0: str(_page + 1), 1: str(_pages())}))
	for side: int in 2:
		_arrows[side].play(Look.ARROWS + 3 * side + (2 if _page == side * (_pages() - 1) else 0))


func _point() -> void: ## `ov108_021EA2EC`, `ov108_021EA47C`
	_cursor.position = Vector2(RETURN_AT) if _place >= RETURN else Vector2(128 * (_place % 2), ROWS_APART * (_place / 2 + 1))
	_cursor.play(Look.RETURN if _place >= RETURN else Look.CHOSEN)
	var object: int = _chosen()
	_model.show_object(object, _state.gender)
	_told.fill(0)
	if object >= 0:
		_told.write(Gen4Font.of(data), _texts[Line.TOLD + object])


func _press_return(look: int) -> void: ## `ov108_021E9F20`: 0 as it is, 1 pressed, 2 not to be had.
	_return.play(Look.BUTTON + look, true)
	_return_label.colours(RETURN_INK[look].x, RETURN_INK[look].y, 0)
	_return_label.fill(0)
	_return_label.write_centred(Gen4Font.of(data, BUTTON_FONT), _texts[Line.RETURN], 4)


# --- What the player does --------------------------------------------------------------------------------------

func _heard() -> Press: ## `ov108_021E95AC`, `ov108_021E96FC`
	for place: int in A_PAGE + 1:
		if _pad.touched_in(RETURN_BOX if place == RETURN else Rect2i(128 * (place % 2), ROWS_APART * (place / 2 + 1), 128, ROW_TALL)):
			_move_to(place)
			return Press.LEAVES if place == RETURN else Press.CHOSEN
	for side: int in 2:
		if _pad.touched_in(ARROW_BOXES[side]):
			await _turn_page(side)
			return Press.NONE
	if _pad.hit(PokeButton.B):
		return Press.LEAVES
	if _pad.hit(PokeButton.A):
		return Press.LEAVES if _place >= RETURN else Press.CHOSEN
	await _steer()
	return Press.NONE


func _move_to(place: int) -> void:
	if _place != place:
		_place = place
		_point()


func _steer() -> void:
	var at := Vector2i(_place % 2, _place / 2)
	var way: int = int(_pad.hit(PokeButton.RIGHT)) - int(_pad.hit(PokeButton.LEFT))
	if way != 0:
		if _place >= RETURN:
			return
		if at.x == int(way > 0):
			await _turn_page(at.x)
			return
		at.x += way
	elif _pad.hit(PokeButton.UP) or _pad.hit(PokeButton.DOWN):
		at.y = posmod(at.y + (1 if _pad.hit(PokeButton.DOWN) else -1), A_PAGE / 2 + 1)
	else:
		return
	sound(MOVE)
	_move_to(at.y * 2 + at.x)


func _turn_page(side: int) -> void: ## `ov108_021EA584`: the arrow is pressed first.
	if _page == side * (_pages() - 1):
		return
	_page += side * 2 - 1
	sound(TURNS)
	_arrows[side].play(Look.ARROWS + 3 * side + 1)
	for count: int in REDRAWN:
		await stepped
	_show_page()
	_point()


func _refuse(why: Gen4FieldPuzzleJohtoSafari.Refusal) -> void: ## `ov108_021EA418`
	sound(REFUSED)
	var box: Gen4Window = text_window(bottom, TALK_LAYER, MESSAGE)
	box.frame(data, Gen4Window.Frame.MESSAGE, int(_state.options.get("frame", 0)))
	box.fill(Gen4Font.PAPER)
	box.write(Gen4Font.of(data), _texts[Line.REFUSALS + why - 1])
	await stepped
	while not (_pad.touched or _pad.hit(PokeButton.A) or _pad.hit(PokeButton.B)):
		await stepped
	sound(MOVE)
	box.unframe()
	box.queue_free()


func _agreed() -> bool: ## `ov108_021E8B68`
	bottom.layer(FLOOR_LAYER).load_map(files, ARCHIVE, 7)
	bottom.layer(BUTTON_LAYER).clear()
	for name: Gen4Window in _names + [_counter]:
		name.fill(0)
	for sprite: Gen4Sprite in [_cursor] + _arrows:
		sprite.visible = false
	_press_return(2)
	var chosen: String = _texts[Line.NAMES + _chosen()]
	_asked_name.write_centred(Gen4Font.of(data, BUTTON_FONT), chosen)
	_title.fill(0)
	_title.write(Gen4Font.of(data), Gen4Text.filled(_texts[Line.ASKED], {0: chosen}))
	var prompt := Gen4YesNoPrompt.new(bottom, data, TALK_LAYER, QUESTION, QUESTION_TILE, QUESTION_ROW)
	var answer: int = Gen4List.NOTHING
	while answer == Gen4List.NOTHING:
		await stepped
		answer = prompt.step(_pad)
		if prompt.heard != &"":
			sound(prompt.heard)
	prompt.close()
	if answer == Gen4YesNoPrompt.YES:
		return true
	_show_list()
	return false
