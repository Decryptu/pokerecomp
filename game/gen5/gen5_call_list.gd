class_name Gen5CallList
extends RefCounted

## The people that the sequels' Xtransceiver can call, on its lower screen (`local_tvt_callselect.c`): one is taken first, and then the
## button at the bottom calls. The list slides when it has six.

const NOTHING: int = Gen5Buttons.NOTHING
const LEFT: int = Gen4List.CANCEL
enum Layer { FRONT, BAR, NAMES }
enum Look { PLATE, FREE, TAKEN, DARK, KNOB, HELD_KNOB, PRESSED, LIT }
enum Text { WHO, CALL }
const MAP: int = 18 ## Members of `tvt`.
const TILES: int = 12
const LOOKS := Vector3i(25, 19, 22)
const SEEN: int = 5
const HIGH: int = 32
const PLATE := Vector2i(128, 16)
const SIGN := Vector2i(18, 16)
const NAME := Rect2i(3, 1, 25, 2)
const NAME_LEFT: int = 6
const NAME_INKS := Vector2i(15, 2)
const TOUCHED := Rect2i(9, 0, 215, 168)
const KNOB := Vector2i(248, 24)
const KNOB_AREA := Rect2i(236, 12, 25, 25)
const TRACK: int = 120
const PACE: int = 8
const PROMPT := Rect2i(1, 21, 21, 2)
const PROMPT_INKS := Vector3i(1, 2, 15)
const BUTTON := Vector2i(0, 21)

var heard: StringName = &""
var by_pen: bool = false
var taken: int = -1
var _page: Gen4Page
var _texts: PackedStringArray
var _at: int = 0 ## After the last one, the button.
var _names: Array[Gen5Window] = []
var _plates: Array[Gen4Sprite] = []
var _signs: Array[Gen4Sprite] = []
var _knob: Gen4Sprite
var _knob_at: int = 0
var _knob_to: int = 0
var _is_held: bool = false
var _to_button: bool = false
var _prompt: Gen5Window
var _button: Gen5Buttons
var _bar: Gen5TouchBar


func _init(page: Gen4Page, names: Array, texts: PackedStringArray, with_pen: bool) -> void:
	_page = page
	_texts = texts
	by_pen = with_pen
	var surface: Gen4Surface = page.bottom
	surface.layer(Layer.FRONT).load_tiles(page.files, Gen5CallScreen.ARCHIVE, TILES)
	surface.layer(Layer.FRONT).load_map(page.files, Gen5CallScreen.ARCHIVE, MAP)
	Gen5Common.load_bar(surface, page.data, Layer.BAR, Gen5CallParty.Row5.BAR)
	_bar = Gen5TouchBar.new(surface, page.data, Gen5CallPage.TOUCH_ROW, {Gen5TouchBar.Round.RETURN: Gen5TouchBar.RETURN_SPOT})
	surface.sprite_colours.load(page.files, Gen5CallScreen.ARCHIVE, Gen5CallScreen.MARK_COLOURS)
	var cells: Gen4Cells = Gen4Cells.open(page.files, Gen5CallScreen.ARCHIVE, LOOKS.x, LOOKS.y, LOOKS.z)
	for index: int in names.size():
		_plates.append(_part(cells, Look.PLATE, PLATE, 3, 32))
		_signs.append(_part(cells, Look.FREE, SIGN, 3, 16))
		var window: Gen5Window = Gen5Window.open(surface, page.data, Layer.NAMES, NAME, Gen5Font.Colours.TALK)
		window.colours(NAME_INKS.x, NAME_INKS.y, 0)
		window.write(Gen5Font.of(page.data), names[index], NAME_LEFT)
		_names.append(window)
	_knob = _part(cells, Look.KNOB, KNOB, 0, 0)
	_knob.visible = names.size() > SEEN
	_slide()
	_ask()
	_light()


func _part(cells: Gen4Cells, look: Look, at: Vector2i, priority: int, order: int) -> Gen4Sprite:
	var out: Gen4Sprite = _page.bottom.sprite(cells, look, at, priority, order)
	out.speed = Gen4Sprite.SPEED
	return out


func _ask() -> void: ## Who, or whether to call them.
	if taken < 0:
		if _button != null:
			_button.close()
			_button = null
		_prompt = Gen5Window.open(_page.bottom, _page.data, Layer.FRONT, PROMPT, Gen5Font.Colours.TALK)
		_prompt.colours(PROMPT_INKS.x, PROMPT_INKS.y, PROMPT_INKS.z)
		_prompt.fill(PROMPT_INKS.z)
		_prompt.dress_up(_page.data, Gen5Window.Edge.LIST)
		_prompt.write(Gen5Font.of(_page.data), _texts[Text.WHO])
	elif _button == null:
		Gen4Talk.drop(_prompt)
		_button = Gen5Buttons.new(_page.bottom, _page.data, Layer.FRONT, [[_texts[Text.CALL], 0]], BUTTON, PROMPT.size.x, true)
		_button.locked = true


func _slide() -> void:
	var down: int = _knob_at * maxi(_names.size() - SEEN, 0) * HIGH / TRACK
	for index: int in _names.size():
		var by := Vector2i(0, index * HIGH - down)
		_plates[index].position = PLATE + by
		_signs[index].position = SIGN + by
		_names[index].position = NAME.position * Nds2d.TILE + by
	_knob.position = KNOB + Vector2i(0, _knob_at)


func _light() -> void:
	for index: int in _plates.size():
		if _plates[index].sequence != Look.PRESSED or _plates[index].finished():
			_plates[index].play(Look.LIT if index == _at and not by_pen else Look.PLATE)
		_signs[index].play(Look.TAKEN if index == taken else Look.FREE if taken < 0 else Look.DARK)
	if _button != null:
		_button.lit = _at == _names.size() and not by_pen


func step(pad: Gen4Pad) -> int: ## Who is called, [constant LEFT] or [constant NOTHING].
	heard = &""
	if _button != null and _button.step(pad) != Gen5Buttons.NOTHING:
		return taken
	if _knob_at != _knob_to and not _is_held:
		_knob_at = move_toward(_knob_at, _knob_to, PACE * 2)
	elif not (_button != null and _button.is_chosen()):
		var left: bool = _bar.step(pad) != Gen5TouchBar.Round.NONE
		if left or _bar.pushing():
			heard = _bar.heard
			by_pen = _bar.by_pen
			return LEFT if left else NOTHING
		if not _names.is_empty() and not _pen(pad):
			_keys(pad)
	if _button != null and _button.heard != &"":
		heard = _button.heard
	_slide()
	_light()
	return NOTHING


func _pen(pad: Gen4Pad) -> bool:
	if _knob.visible and _drag(pad):
		return true
	if not pad.touched_in(TOUCHED) or _button != null and _button.touched(pad):
		return false
	var index: int = _under(pad.touch.y)
	if index < 0:
		return false
	by_pen = true
	_at = index
	_take(index)
	return true


func _under(y: int) -> int:
	for index: int in _plates.size():
		if absi(y - int(_plates[index].position.y)) < HIGH / 2:
			return index
	return -1


func _drag(pad: Gen4Pad) -> bool:
	if pad.touched_in(Rect2i(KNOB_AREA.position + Vector2i(0, _knob_at), KNOB_AREA.size)):
		_is_held = true
		by_pen = true
		heard = &"SEQ_SE_SYS_45"
	elif pad.touch == Gen4Pad.NO_TOUCH:
		_is_held = false
	_knob.play(Look.HELD_KNOB if _is_held else Look.KNOB)
	if _is_held:
		_knob_at = clampi(pad.touch.y - KNOB.y, 0, TRACK)
		_knob_to = _knob_at
	return _is_held


func _keys(pad: Gen4Pad) -> void:
	var stops: int = _names.size() + int(_button != null)
	var way: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	if by_pen:
		if way != 0 or pad.hit(PokeButton.A):
			by_pen = false
			heard = Gen5Buttons.MOVED
			_reach()
	elif _to_button:
		_to_button = false
		_at = _names.size()
	elif way != 0:
		_at = posmod(_at + way, stops)
		heard = Gen5Buttons.MOVED
		_reach()
	elif pad.hit(PokeButton.A):
		if _at == _names.size():
			_button.choose(0)
		else:
			_take(_at)
			_to_button = taken >= 0


func _reach() -> void:
	_at = mini(_at, _names.size() - int(_button == null))
	if _names.size() > SEEN and (_at == 0 or _at >= SEEN):
		_knob_to = 0 if _at == 0 else TRACK


func _take(index: int) -> void: ## Or not, if it was.
	taken = -1 if taken == index else index
	heard = &"SEQ_SE_SYS_69" if taken >= 0 else &"SEQ_SE_SYS_70"
	_plates[index].play(Look.PRESSED, true)
	_ask()


func close() -> void:
	for sprite: Gen4Sprite in _plates + _signs + [_knob]:
		sprite.queue_free()
	_bar.close()
	for number: Layer in Layer.values():
		_page.bottom.drop(number)
