class_name Gen4CodePage
extends Gen4Page

## Where twelve figures are entered, four at a time (`unk_020890F4.c`, `unk_02089604.c`, `unk_0208A3F4.c`): a friend's
## code, in Platinum and HeartGold. The four in hand are shown large; answers `code`, blanks counting as zeros.

enum Pending { NOTHING, GROUP, FIGURE }
enum { BACK = 10, OK = 11 }
const ARCHIVE: StringName = &"codein_gra"
const BANKS: Dictionary = {&"platinum": 212, &"heartgold": 38}
const ASKED: int = 0
const LABELS: int = 2 ## The text of the first of the two buttons.
const COUNT: int = 12
const GROUP: int = 4
const GROUPS: int = COUNT / GROUP
const KEYS: Array = [[0, 1, 2, 3, 4], [5, 6, 7, 8, 9], [BACK, BACK, BACK, OK, OK]]
const OK_AT := Vector2i(3, 2)
const KEY_FIRST := Vector2i(32, 80)
const KEY_APART := Vector2i(48, 48)
const KEY_HALF := Vector2i(20, 20)
const BUTTONS: Array[Vector2i] = [Vector2i(64, 176), Vector2i(192, 176)]
const BUTTON_HALF := Vector2i(60, 12)
const FIGURES_Y: int = 24
const MIDDLE: int = 112
const LARGE: int = 32
const SMALL: int = 8
const FIRST_GROUP_ASIDE: int = 12
const LARGE_HALF := Vector2i(16, 16)
const SMALL_HALF := Vector2i(4, 8)
const SMALL_SEQUENCES: int = 11 ## A blank and the ten figures, once more.
const DASH: int = 22
const MARK_DOWN: int = 16 ## The red line under the figure to enter.
const GROWS: Array[float] = [0.5, 0.2, 0.5, 1.0, 1.2, 1.0]
const SHRINKS: Array[float] = [0.8, 0.6, 0.4, 0.2, 0.8, 1.0]
const MOVES: int = 2 ## Of those steps, the ones the figures move on.
const FLASH: int = 3 ## The sequence of a key that was pressed; 1 and 2 are round a key and round a button.
const PUSHED: Dictionary = {1: 1, 2: 2, 10: 0} ## A button's pictures by step.
const LABEL_LIFT: Dictionary = {1: 0, 2: 1, 10: 0}
const GLASS := Vector2i(15, 7) ## `G2_SetBlendAlpha`
const PROMPT := Rect2i(2, 21, 27, 2)
const PROMPT_ROW: int = 12
const LABEL := Rect2i(0, 0, 10, 2)
const LABEL_AT := Vector2i(-40, -7) ## From a button's middle.
const LABEL_ROW: int = 6
const PRESS: StringName = &"SEQ_SE_DP_BUTTON3"
const MOVE: StringName = &"SEQ_SE_DP_SELECT78"
const DONE: StringName = &"SEQ_SE_DP_PIRORIRO"

var _state: Gen4State
var _values: Array[int] = [] ## -1 for a blank.
var _figures: Array[Gen4Sprite] = []
var _dashes: Array[Gen4Sprite] = []
var _buttons: Array[Gen4Sprite] = []
var _labels: Array[Gen4Window] = []
var _pushes: Array[int] = [0, 0] ## Steps since either was pressed.
var _mark: Gen4Sprite
var _cursor: Gen4Sprite
var _flash: Gen4Sprite
var _group: int = 0 ## The one in hand; none once all is entered.
var _group_before: int = -1
var _at: int = 0
var _key := Vector2i.ZERO
var _by_pen: bool = true
var _pending: Pending = Pending.NOTHING
var _wanted: int = 0
var _from_end: bool = false
var _turned: int = -1 ## Steps since another group was taken up.
var _strides: Array[int] = []
var _waits: bool = true ## The step after the screen is there, before it listens.


func _init(game_data: GameData, game_state: Gen4State) -> void:
	super(game_data)
	_state = game_state
	_values.resize(COUNT)
	_values.fill(-1)
	bottom.colours.load(files, ARCHIVE, 13, 0, 1)
	bottom.layer(1).load_tiles(files, ARCHIVE, 12)
	bottom.layer(1).load_map(files, ARCHIVE, 14)
	top.colours.load(files, ARCHIVE, 16, 0, 1)
	top.layer(1).load_tiles(files, ARCHIVE, 15)
	top.layer(1).load_map(files, ARCHIVE, 17)
	_open_prompt()
	_open_figures()
	_open_keys()
	fade(DARK, 0)


func _open_prompt() -> void:
	var texts: PackedStringArray = data.gen4_text(BANKS[Gen4Layout.family(data.id)])
	top.colours.load(files, &"font", _text_colours() + 1, PROMPT_ROW, 1)
	var prompt: Gen4Window = top.window(0, PROMPT, PROMPT_ROW)
	prompt.frame(data, Gen4Window.Frame.MESSAGE, _state.options["frame"])
	prompt.fill(Gen4Font.PAPER)
	prompt.write(Gen4Font.of(data, Gen4Font.MESSAGE), texts[ASKED])
	bottom.colours.load(files, &"font", _text_colours() + 1, LABEL_ROW, 1)
	for button: int in BUTTONS.size():
		var label: Gen4Window = bottom.window(0, LABEL, LABEL_ROW)
		label.colours(15, 13, 2)
		label.fill(0)
		label.write_centred(Gen4Font.of(data, Gen4Font.SUBSCREEN), texts[LABELS + button])
		label.position = BUTTONS[button] + LABEL_AT
		_labels.append(label)


func _text_colours() -> int:
	return Gen4Font.TEXT_COLOURS.get(Gen4Layout.family(data.id), Gen4Font.TEXT_COLOURS_ELSEWHERE)


func _open_figures() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, 1, 0, 1)
	bottom.sprite_colours.load(files, ARCHIVE, 5, 1, 1)
	bottom.sprite_colours.load(files, ARCHIVE, 9, 2, 2)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 0, 2, 3)
	for index: int in COUNT + GROUPS - 1:
		var is_dash: bool = index % (GROUP + 1) == GROUP
		var sprite: Gen4Sprite = bottom.sprite(cells, DASH if is_dash else 0, Vector2i(0, FIGURES_Y), 1, 10 + index)
		(_dashes if is_dash else _figures).append(sprite)
	var places: Array[int] = _places()
	for index: int in _figures.size():
		_figures[index].position.x = places[index]
	for index: int in _dashes.size():
		_dashes[index].position.x = places[COUNT + index]
	for index: int in COUNT:
		_show_figure(index)


func _open_keys() -> void:
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 4, 6, 7)
	_mark = _open_mark(cells, 0)
	_cursor = _open_mark(cells, 1)
	_flash = _open_mark(cells, 1)
	for sprite: Gen4Sprite in [_cursor, _flash]:
		sprite.visible = false
		Gen4CreditsMeteor.show_parts(Gen4CreditsMeteor.see_through(sprite), GLASS)
	_place_mark(0)
	var pushed: Gen4Cells = Gen4Cells.open(files, ARCHIVE, 8, 10, 11)
	for button: int in BUTTONS.size():
		var sprite: Gen4Sprite = bottom.sprite(pushed, 0, BUTTONS[button], 1, 10)
		sprite.row = 2 + button
		_buttons.append(sprite)


func _open_mark(cells: Gen4Cells, sequence: int) -> Gen4Sprite:
	var out: Gen4Sprite = bottom.sprite(cells, sequence, Vector2i.ZERO)
	out.row = 1
	out.speed = 1
	return out


func step(pad: Gen4Pad) -> void:
	if not fading():
		if _turned >= 0:
			_step_turn()
		elif _waits:
			_waits = false
		else:
			_go_on()
			if _turned < 0:
				_touch(pad)
				_hear(pad)
	bottom.step_sprites()
	_step_flash()
	_step_buttons()


# --- The figures ----------------------------------------------------------------------------------------------------

func _places() -> Array[int]: ## `sub_0208ADE4`: across, of each figure and then of the dashes.
	var out: Array[int] = []
	var large: int = GROUP if _group >= 0 else 0
	var x: int = MIDDLE - (SMALL * (COUNT + GROUPS - 1 - large) + LARGE * large) / 2 + (FIRST_GROUP_ASIDE if _group == 0 else 0)
	var dashes: Array[int] = []
	for index: int in COUNT:
		var in_hand: bool = index / GROUP == _group
		if in_hand and index % GROUP > 0:
			x += LARGE
		elif in_hand or index == 0:
			x += (LARGE + SMALL) / 2
		else:
			x += SMALL
		out.append(x)
		if index % GROUP == GROUP - 1 and dashes.size() < GROUPS - 1:
			x += (LARGE + SMALL) / 2 if in_hand else SMALL
			dashes.append(x)
	out.append_array(dashes)
	return out


func _show_figure(index: int) -> void:
	_figures[index].play(_values[index] + 1 + (0 if index / GROUP == _group else SMALL_SEQUENCES))


func _place_mark(index: int) -> void:
	_at = index
	_mark.position = _figures[index].position + Vector2(0, MARK_DOWN)


func _want(what: Pending, which: int, from_end: bool = false) -> void:
	_pending = what
	_wanted = which
	_from_end = from_end


func _want_figure(index: int, from_end: bool = false) -> void: ## With the group it is in, unless that is in hand.
	if index / GROUP == _group:
		_want(Pending.FIGURE, index)
	else:
		_want(Pending.GROUP, index / GROUP, from_end)


func _go_on() -> void: ## `sub_0208A328`
	if _pending == Pending.FIGURE:
		_place_mark(_wanted)
		_pending = Pending.NOTHING
	elif _pending == Pending.GROUP:
		_group_before = _group
		_group = _wanted
		_turned = 0
		var places: Array[int] = _places()
		_strides.clear()
		for index: int in places.size():
			var sprite: Gen4Sprite = _figures[index] if index < COUNT else _dashes[index - COUNT]
			_strides.append((places[index] - int(sprite.position.x)) / MOVES)


func _step_turn() -> void: ## `sub_02089974`: those in hand become small, and others large.
	_mark.visible = false
	if _turned >= GROWS.size():
		_turned = -1
		_waits = true
		_mark.visible = _group >= 0
		_place_mark(0 if _group < 0 else _group * GROUP + (GROUP - 1 if _from_end else 0))
		_want(Pending.NOTHING, 0)
		return
	if _turned < MOVES:
		for index: int in _strides.size():
			var sprite: Gen4Sprite = _figures[index] if index < COUNT else _dashes[index - COUNT]
			sprite.position.x += _strides[index]
	for index: int in COUNT:
		if index / GROUP == _group:
			_figures[index].enlarged = Vector2.ONE * GROWS[_turned]
		elif index / GROUP == _group_before:
			_figures[index].enlarged = Vector2.ONE * SHRINKS[_turned]
	_turned += 1
	if _turned == MOVES:
		for index: int in COUNT:
			_show_figure(index)


# --- The keys -------------------------------------------------------------------------------------------------------

func _middle(key: int) -> Vector2i:
	return BUTTONS[key - BACK] if key >= BACK else KEY_FIRST + Vector2i(key % 5, key / 5) * KEY_APART


func _move_cursor() -> void:
	var key: int = KEYS[_key.y][_key.x]
	_cursor.position = _middle(key)
	_cursor.play(2 if key >= BACK else 1)


func _hear(pad: Gen4Pad) -> void: ## `sub_02089C20`
	if _pending == Pending.GROUP:
		return
	if _by_pen:
		if not pad.pressed.is_empty() and pad.touch == Gen4Pad.NO_TOUCH:
			_by_pen = false
			_move_cursor()
		return
	var way := Vector2i(int(pad.again(PokeButton.RIGHT)) - int(pad.again(PokeButton.LEFT)), int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP)))
	if way != Vector2i.ZERO:
		_move(Vector2i(0, way.y) if way.y != 0 else way)
	elif pad.hit(PokeButton.A):
		_press(KEYS[_key.y][_key.x])
	elif pad.hit(PokeButton.B):
		_back()
		sound(PRESS)
	elif pad.again(PokeButton.L) or pad.again(PokeButton.R):
		var left: bool = pad.again(PokeButton.L)
		_at = posmod(_at + (-1 if left else 1), COUNT)
		_want_figure(_at, left)
		sound(MOVE)


func _move(way: Vector2i) -> void:
	var key: int = KEYS[_key.y][_key.x]
	if way.y != 0:
		_key.y = posmod(_key.y + way.y, KEYS.size())
	elif key >= BACK:
		_key.x = OK_AT.x if key == BACK else 0
	else:
		_key.x = posmod(_key.x + way.x, 5)
	sound(MOVE)
	_move_cursor()


func _press(key: int) -> void:
	if key == BACK:
		_back()
		sound(PRESS)
	elif key == OK:
		_accept()
		sound(DONE)
	elif _group >= 0:
		_enter(key)
		if _pending == Pending.GROUP and _wanted < 0:
			_key = OK_AT
			_move_cursor()
			sound(MOVE)
		else:
			sound(PRESS)


func _enter(key: int) -> void:
	_values[_at] = key
	_show_figure(_at)
	_cursor.visible = false
	_flash.visible = true
	_flash.position = _middle(key)
	_flash.play(FLASH, true)
	if _at + 1 == COUNT:
		_want(Pending.GROUP, -1)
	else:
		_want_figure(_at + 1)


func _back() -> void: ## `sub_02089FFC`: after the last figure it is taken up again, and only then rubbed out.
	_pushes[0] = 1
	if _group < 0:
		_want(Pending.GROUP, GROUPS - 1, true)
		_at = COUNT - 1
		return
	_values[_at] = -1
	_show_figure(_at)
	if _at > 0:
		_want_figure(_at - 1, true)


func _accept() -> void:
	_pushes[1] = 1
	for index: int in COUNT:
		_values[index] = maxi(_values[index], 0)
		_show_figure(index)
	leave({"code": _values.reduce(func(number: int, figure: int) -> int: return number * 10 + figure, 0)})


func _touch(pad: Gen4Pad) -> void: ## `sub_0208A180`
	if not pad.touched:
		return
	for index: int in COUNT:
		var half: Vector2i = LARGE_HALF if index / GROUP == _group else SMALL_HALF
		if _box(Vector2i(_figures[index].position), half).has_point(pad.touch):
			_by_pen = true
			_want_figure(index)
			sound(PRESS)
			return
	for key: int in OK + 1:
		if _box(_middle(key), BUTTON_HALF if key >= BACK else KEY_HALF).has_point(pad.touch):
			_by_pen = true
			_key = Vector2i([0, OK_AT.x][key - BACK], OK_AT.y) if key >= BACK else Vector2i(key % 5, key / 5)
			sound(DONE if key == OK else PRESS)
			if key == BACK:
				_back()
			elif key == OK:
				_accept()
			elif _group >= 0:
				_enter(key)
			return


static func _box(middle: Vector2i, half: Vector2i) -> Rect2i:
	return Rect2i(middle - half, half * 2)


func _step_flash() -> void: ## `sub_0208ABB4`
	if _flash.sequence == FLASH and not _flash.finished():
		return
	_flash.play(1)
	_flash.visible = false
	_cursor.visible = not _by_pen


func _step_buttons() -> void: ## `sub_0208AC8C`
	for button: int in BUTTONS.size():
		if _pushes[button] == 0:
			continue
		if PUSHED.has(_pushes[button]):
			_buttons[button].play(PUSHED[_pushes[button]])
			_labels[button].position.y = BUTTONS[button].y + LABEL_AT.y - int(LABEL_LIFT[_pushes[button]])
		_pushes[button] = (_pushes[button] + 1) % 11
