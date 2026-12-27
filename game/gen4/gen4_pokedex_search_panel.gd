class_name Gen4PokedexSearchPanel
extends RefCounted

## The buttons a search is put together with (`ov21_021D94BC.c`): what it goes by on the right, what there is
## to choose from beside it, and the cursor the keys move over both (`pokedex_panel.c`).

enum Method { ORDER, NAME, TYPE, BODY }
enum Right { CLOSE = 0, METHOD = 1, OK = 5 }
enum Way { SELECT, STOP, SKIP } ## What a place does to the cursor: takes it, holds it back or lets it past.
const RIGHT: Array[Rect2i] = [ ## Middle and size.
	Rect2i(212, 16, 48, 32), Rect2i(224, 48, 64, 32), Rect2i(224, 80, 64, 32), Rect2i(224, 112, 64, 32), Rect2i(224, 144, 64, 32), Rect2i(212, 176, 80, 32),
]
const RIGHT_OUTLINES: Array[int] = [28, 44, 44, 44, 44, 60]
const RIGHT_SHAPES: Array[int] = [3, 2, 2, 2, 2, 1]
const RIGHT_WORDS: Array[int] = [-1, Gen4PokedexText.Entry.ORDER, Gen4PokedexText.Entry.NAME, Gen4PokedexText.Entry.TYPE, Gen4PokedexText.Entry.FORM, Gen4PokedexText.Entry.OK]
const ROWS: int = 6
const FIRST_Y: int = 16
const ROW: int = 32
const PAIR: Array[int] = [48, 128]
const TRIO: Array[int] = [28, 84, 140]
const WIDE := Vector2i(80, 32)
const NARROW := Vector2i(48, 32)
const TURN := Rect2i(24, 176, 32, 32) ## The button to the other types.
const OUTLINE_Y: int = 16
const WIDE_OUTLINE := Vector2i(60, 16)
const NARROW_OUTLINE := Vector2i(32, 20)
const TURN_OUTLINE := Vector2i(16, 16)
const CHOICE: int = 0 ## Among the shapes of the buttons.
const TURN_BACK: int = 4
const TURN_ON: int = 5
const BODY: int = 6
const BUTTONS: int = 3 ## Their colours.
const BODY_ICONS: Array[int] = [0, 5, 10, 1, 6, 11, 2, 9, 12, 3, 8, 13, 4, 7]
const BODIES: Array[int] = [13, 4, 12, 9, 8, 3, 10, 1, 6, 11, 14, 2, 5, 7, 0] ## Of each button: a body counted from 1, or none.
const TYPES: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]
const LATER_TYPES: Array[int] = [10, 11, 12, 13, 14, 15, 16, 17, 0]
const TYPE_WORDS: Array[int] = [127, 64, 70, 73, 71, 72, 76, 75, 77, 80, 65, 66, 68, 67, 74, 69, 78, 79] ## Of no type, then of each.
const WORDS_RISE: int = -6
const PRESSED: int = 5
const CHOICE_ROWS := Vector2i(11, 6) ## Of a choice's words, at rest and pressed.
const FADE: int = 2
const TURNS: int = -1

var method: Method = Method.ORDER
var asked: StringName = &"" ## `&"close"` or `&"ok"`.
var changed: bool = false ## Something else was chosen on this step.
var _art: Gen4PokedexArt
var _order: Gen4PokedexOrder
var _sound: Callable
var _right: Array[Gen4PokedexButton] = []
var _choices: Array[Gen4PokedexButton] = []
var _icons: Array[Gen4Sprite] = []
var _values: Array[int] = [] ## Of each choice, [constant TURNS] for the one to the other types.
var _later: bool = false
var _slot: int = 0 ## The next type goes there.
var _places: Array = [] ## `[middle, outline, way along, way down, button]`, row after row.
var _across: int = 3
var _at := Vector2i.ZERO
var _corners: Array[Gen4Sprite] = []
var _beat: int = 0
var _next: Array = [] ## Method and page of types that wait for the choices to fade.
var _fading: int = 0


func _init(art: Gen4PokedexArt, order: Gen4PokedexOrder, sound: Callable) -> void:
	_art = art
	_order = order
	_sound = sound


func open() -> void:
	method = Method.ORDER
	_later = false
	_slot = 0
	_right.clear()
	_corners.clear()
	for index: int in RIGHT.size():
		_right.append(_button(RIGHT[index], RIGHT_SHAPES[index], RIGHT_WORDS[index], Vector2i(1 if index == Right.OK else 3, PRESSED)))
	for corner: int in 4:
		_corners.append(_art.sprite(Gen4PokedexArt.CURSOR, Gen4PokedexTabs.Colours.CURSOR, corner, Vector2i.ZERO, 0))
	_choices.clear()
	_icons.clear()
	_lay_out()
	_jump(Right.METHOD)


func _button(place: Rect2i, shape: int, entry: int, rows: Vector2i) -> Gen4PokedexButton: ## [param place] about its middle.
	var words: Gen4Window = null
	if entry >= 0:
		var text: String = Gen4PokedexText.say(_art.data, entry)
		words = _art.words(BUTTONS, rows.x, Vector2i(10, 2))
		words.position = place.position + Vector2i(-_art.font().text_width(text) >> 1, WORDS_RISE)
		words.write(_art.font(), text)
	var shown: Gen4Sprite = _art.sprite(Gen4PokedexArt.SEARCH_BUTTONS, BUTTONS, shape, place.position, 32)
	return Gen4PokedexButton.new(shown, Rect2i(place.position - place.size / 2, place.size), words, rows)


# What there is to choose from.


func _lay_out() -> void:
	for button: Gen4PokedexButton in _choices:
		_art.remove([button.sprite, button.words])
	_art.remove(_icons)
	_choices.clear()
	_icons.clear()
	_values.clear()
	match method:
		Method.ORDER:
			_grid(1, 3, PAIR)
			for order: int in Gen4PokedexOrder.Order.size():
				_choose(order, Gen4PokedexText.Entry.NUMERICAL + order)
		Method.NAME:
			_grid(0, 5, PAIR)
			for letters: int in Gen4PokedexOrder.LETTERS.size():
				_choose(letters + 1, Gen4PokedexText.Entry.ABC + letters)
			_choose(0, Gen4PokedexText.Entry.NO_LETTERS)
		Method.TYPE:
			_grid(0, 5, PAIR)
			_lay_out_types()
		Method.BODY:
			_grid(0, 5, TRIO)
			for body: int in BODIES:
				_choose(body, -1)
				if body != 0:
					_icons.append(_art.sprite(Gen4PokedexArt.SEARCH_FORMS, BUTTONS, BODY_ICONS[_icons.size()], _choices[-1].sprite.position, 15))


func _lay_out_types() -> void:
	if _later: # The last of them has nothing to its left.
		_places[4 * _across][2] = Way.STOP
		_places[4 * _across][3] = Way.SKIP
		_places[4 * _across][4] = -1
	_places[5 * _across] = [TURN.position, TURN_OUTLINE, Way.SELECT, Way.SELECT, -1]
	for type: int in LATER_TYPES if _later else TYPES:
		_choose(type, TYPE_WORDS[type])
	_values.append(TURNS)
	_places[5 * _across][4] = RIGHT.size() + _choices.size()
	_choices.append(_button(TURN, TURN_BACK if _later else TURN_ON, -1, CHOICE_ROWS))


func _grid(first: int, count: int, columns: Array[int]) -> void: ## The places of the cursor: [param count] rows of choices from [param first] on, and the buttons on the right.
	_places.clear()
	_across = columns.size() + 1
	for row: int in ROWS:
		var way: Way = Way.SELECT if row >= first and row < first + count else Way.STOP
		for x: int in columns:
			_places.append([Vector2i(x, FIRST_Y + ROW * row), WIDE_OUTLINE if columns.size() == 2 else NARROW_OUTLINE, way, way, -1])
		_places.append([RIGHT[row].position, Vector2i(RIGHT_OUTLINES[row], OUTLINE_Y), Way.SELECT, Way.SELECT, row])


func _choose(value: int, entry: int) -> void: ## Another choice, in the next free place.
	for place: Array in _places:
		if int(place[4]) < 0 and int(place[2]) == Way.SELECT and (place[0] as Vector2i) != TURN.position:
			place[4] = RIGHT.size() + _choices.size()
			var size: Vector2i = WIDE if method != Method.BODY else NARROW
			_choices.append(_button(Rect2i(place[0], size), CHOICE if method != Method.BODY else BODY, entry, CHOICE_ROWS))
			_values.append(value)
			return


func _is_chosen(value: int) -> bool:
	match method:
		Method.ORDER: return value == _order.order
		Method.NAME: return value != 0 and value == _order.letters
		Method.TYPE: return value > 0 and value in _order.types
	return value != 0 and value == _order.body


# On a step.


func step(pad: Gen4Pad, by_keys: int) -> void:
	asked = &""
	changed = false
	if _step_fade():
		return
	var pressed: int = _step_keys(pad) if by_keys == 2 else -1
	var follows: bool = Gen4Layout.family(_art.data.id) != &"diamond" # Its cursor stays where the keys left it.
	for index: int in _right.size():
		if _right[index].step(pad, index == pressed) or index == pressed:
			if follows:
				_jump(index)
			_take_right(index)
	for index: int in _choices.size():
		if _choices[index].step(pad, RIGHT.size() + index == pressed) or RIGHT.size() + index == pressed:
			if follows:
				_jump(RIGHT.size() + index)
			_take(_values[index])
	_light()
	_show_cursor(by_keys != 0)


func _step_keys(pad: Gen4Pad) -> int: ## The button pressed, -1 for none.
	_walk(Vector2i(int(pad.hit(PokeButton.RIGHT)) - int(pad.hit(PokeButton.LEFT)), 0), 2)
	_walk(Vector2i(0, int(pad.hit(PokeButton.DOWN)) - int(pad.hit(PokeButton.UP))), 3)
	if pad.hit(PokeButton.B):
		return Right.CLOSE
	return int(_places[_at.y * _across + _at.x][4]) if pad.hit(PokeButton.A) else -1


func _walk(by: Vector2i, which: int) -> void: ## `PokedexPanel_Move`
	if by == Vector2i.ZERO:
		return
	var to: Vector2i = _at + by
	var all := Rect2i(0, 0, _across, ROWS)
	while all.has_point(to) and int(_places[to.y * _across + to.x][which]) == Way.SKIP:
		to += by
	if all.has_point(to) and int(_places[to.y * _across + to.x][2]) == Way.SELECT:
		_at = to


func _jump(button: int) -> void:
	for index: int in _places.size():
		if int(_places[index][4]) == button:
			_at = Vector2i(index % _across, index / _across)


func _take_right(index: int) -> void:
	match index:
		Right.CLOSE:
			_sound.call(&"SEQ_SE_DP_DECIDE")
			asked = &"close"
		Right.OK:
			_sound.call(&"SEQ_SE_DP_DECIDE")
			asked = &"ok"
		_:
			if index - Right.METHOD != method:
				_sound.call(&"SEQ_SE_DP_DECIDE")
				_slot = 0 if index - Right.METHOD == Method.TYPE else _slot
				_change(index - Right.METHOD, false)


func _take(value: int) -> void:
	if value == TURNS:
		_sound.call(&"SEQ_SE_DP_DECIDE")
		_change(method, not _later)
		return
	var before: Array = [_order.order, _order.letters, _order.types.duplicate(), _order.body]
	match method:
		Method.ORDER: _order.order = value
		Method.NAME: _order.letters = value
		Method.TYPE: _take_type(value)
		Method.BODY: _order.body = value
	if before != [_order.order, _order.letters, _order.types, _order.body]:
		_sound.call(&"SEQ_SE_DP_DECIDE")
		changed = true


func _take_type(type: int) -> void: ## `ov21_021DC67C`: two at most, the third in place of the first; none takes one away.
	if type == 0:
		_order.types[0 if _order.types[0] != 0 else 1] = 0
		_slot = 0
	elif type not in _order.types:
		_order.types[_slot] = type
		_slot = 1 - _slot


func _light() -> void: ## The ones chosen stay lit.
	for index: int in _right.size():
		if index - Right.METHOD == method and _right[index].pen != Gen4PokedexButton.Pen.HELD:
			_right[index].show_pen(Gen4PokedexButton.Pen.UP)
	for index: int in _choices.size():
		if _is_chosen(_values[index]) and _choices[index].pen != Gen4PokedexButton.Pen.HELD:
			_choices[index].show_pen(Gen4PokedexButton.Pen.UP)
	for index: int in _icons.size():
		_icons[index].set_frame(_choices[index].sprite.frame)


# Other choices.


func _change(to: int, later: bool) -> void: ## They go in two steps, and the others come in two more.
	_next = [to, later]
	_fading = FADE


func _step_fade() -> bool:
	if _fading == 0:
		return false
	_fading -= 1
	if _fading == 0 and not _next.is_empty():
		var turned: bool = method == int(_next[0])
		method = _next[0]
		_later = _next[1]
		_next = []
		_lay_out()
		_at = Vector2i.ZERO
		if not turned:
			_jump(Right.METHOD + method)
		_light()
		_fading = FADE
		changed = true
	var strength: float = float(_fading) / FADE if not _next.is_empty() else 1.0 - float(_fading) / FADE
	for button: Gen4PokedexButton in _choices:
		button.sprite.modulate.a = strength
		if button.words != null:
			button.words.modulate.a = strength
	for icon: Gen4Sprite in _icons:
		icon.modulate.a = strength
	return true


func _show_cursor(on: bool) -> void:
	_beat = (_beat + 1) % (Gen4PokedexTabs.BEAT * 2)
	var place: Array = _places[_at.y * _across + _at.x]
	Gen4PokedexTabs.lay_corners(_corners, place[0], place[1], _beat, on)
