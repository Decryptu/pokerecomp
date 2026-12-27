class_name Gen4PokedexList
extends RefCounted

## The list of Sinnoh's Pokédex on both screens (`ov21_021D5AEC`, `ov21_021D76B0`): nine names on an arc
## beside the picture of the middle one, and the wheel that turns them.

const ROWS: int = 9
const MIDDLE: int = 4
const PLACES: Array[Vector2i] = [ ## Two more than there are rows, for those that come and go.
	Vector2i(189, 12), Vector2i(185, 22), Vector2i(181, 26), Vector2i(177, 42), Vector2i(175, 58), Vector2i(170, 82), Vector2i(175, 106),
	Vector2i(177, 122), Vector2i(181, 138), Vector2i(185, 142), Vector2i(180, 152),
]
const FADED: Array[int] = [0, 7, 8, 9, 9] ## Rows of the tags' colours, by the distance from the middle.
const PICTURE := Vector2i(56, 80)
const BAR := Vector3i(248, 58, 54) ## The mark of how far down the list is: its column, first line and way.
const WHOLE: int = 640 ## What a step from one name to the next takes.
const SLOWEST: int = 60
const LEAP: int = 5
const SPEED_UPS: int = 4
const WHEEL := Vector2i(248, 104)
const WHEEL_RADIUS: int = 104
const WHEEL_STEP: int = 25 * 0xffff / 360 ## A name.
const DEGREE: int = 182
const SPIN_LEAST: int = 33
const SPIN_ROUND: int = 3290 ## `CalcRadialAngle`, of 524 dots.
enum Colours { DEFAULT = 0, SINNOH = 1, BUTTONS = 3, RESULTS = 4, NATIONAL = 25 }
enum Member { WHEEL = 27, MAIN = 28, SUB = 29, WHEEL_MAP = 37, MAIN_MAP = 38, PICTURE_MAP = 39, SUB_MAP = 41 }
const KEYS: Dictionary[StringName, int] = {&"open": PokeButton.A, &"search": PokeButton.X, &"switch": PokeButton.SELECT, &"quit": PokeButton.B}

var order: Gen4PokedexOrder
var asked: StringName = &"" ## What a button wants: `&"open"`, `&"search"`, `&"switch"`, `&"first"`, `&"last"` or `&"quit"`.
var sound: Callable
var _data: GameData
var _state: Gen4State
var _top: Gen4PokedexArt
var _bottom: Gen4PokedexArt
var _tags: Array[Gen4Sprite] = []
var _balls: Array[Gen4Sprite] = []
var _names: Array[Gen4Window] = []
var _first: int = 0 ## The tag of the uppermost row.
var _text: Gen4Window
var _picture: Gen4Sprite
var _unseen: Gen4Sprite
var _bar: Gen4Sprite
var _shutter: Gen4PokedexShutter
var _way: int = 0
var _left: int = 0 ## Of [constant WHOLE].
var _speed: float = SLOWEST
var _wait: int = 4
var _faster: int = SPEED_UPS
var _leap: int = 0
var _spin: int = 0 ## What the pen gives the wheel, clockwise.
var _grip: float = 0.3
var _angle: int = 0
var _pen := Gen4Pad.NO_TOUCH
var _buttons: Dictionary[StringName, Gen4PokedexButton] = {}


func _init(game_data: GameData, state: Gen4State, listed: Gen4PokedexOrder, top: Gen4PokedexArt, bottom: Gen4PokedexArt, sounds: Callable) -> void:
	_data = game_data
	_state = state
	order = listed
	_top = top
	_bottom = bottom
	sound = sounds


func open(within: bool = false, shut: bool = within) -> void: ## [param within] when it only jumped: the shutter falls and rises. [param shut] when it is closed already.
	_open_top()
	if not within:
		_open_bottom()
	_shut(Gen4PokedexShutter.SHUT if shut else Gen4PokedexShutter.GONE, Gen4PokedexShutter.OPEN)
	_set_names()
	_show_picture()
	_settle()


func _open_top() -> void:
	_top.clear()
	_tags.clear()
	_balls.clear()
	_names.clear()
	_first = 0
	var screen: Gen4Surface = _top.surface
	screen.colours.load(_top.files, Gen4PokedexArt.ARCHIVE, Colours.DEFAULT)
	if order.filtered:
		screen.colours.load(_top.files, Gen4PokedexArt.ARCHIVE, Colours.RESULTS, 0, 1)
	_top.background(3, Member.MAIN, Member.MAIN_MAP)
	_top.put_map(3, Member.PICTURE_MAP, Vector2i(1, 4))
	_top.background(2, Member.MAIN, -1, 1)
	_shutter = Gen4PokedexShutter.new(_top, order.national)
	screen.set_priority(1, 0)
	_text = _top.page_text()
	_write_counts()
	for row: int in ROWS:
		_tags.append(_top.sprite(Gen4PokedexArt.TAGS, Colours.BUTTONS, 0, Vector2i.ZERO, 32, 2))
		_balls.append(_top.sprite(Gen4PokedexArt.TAGS, Colours.BUTTONS, 1, Vector2i.ZERO, 31, 2))
		_names.append(_top.words(Colours.BUTTONS, 0, Vector2i(15, 2), 31, 2))
	_bar = _top.sprite(Gen4PokedexArt.TAGS, Colours.BUTTONS, 2, Vector2i(BAR.x, BAR.y), 0, 2)
	_unseen = _top.sprite(Gen4PokedexArt.UNSEEN, Colours.BUTTONS, 0, PICTURE, 0, 2)
	_picture = null


func _write_counts() -> void:
	var font: Gen4Font = Gen4Font.of(_data)
	_text.fill(0)
	if order.filtered:
		_text.write(font, Gen4PokedexText.say(_data, Gen4PokedexText.Entry.RESULTS), 8, 152)
		_text.write(font, "%03d" % order.seen, 48, 170)
		return
	_text.write(font, Gen4PokedexText.say(_data, Gen4PokedexText.Entry.SEEN), 8, 152)
	_text.write(font, Gen4PokedexText.say(_data, Gen4PokedexText.Entry.OBTAINED), 128, 152)
	_text.write(font, "%03d" % order.seen, 48, 170)
	_text.write(font, "%03d" % order.caught, 180, 170)


func _open_bottom() -> void:
	_bottom.clear()
	_buttons.clear()
	_angle = 0
	var screen: Gen4Surface = _bottom.surface
	screen.colours.load(_bottom.files, Gen4PokedexArt.ARCHIVE, Colours.DEFAULT)
	if order.filtered or order.national:
		screen.colours.load(_bottom.files, Gen4PokedexArt.ARCHIVE, Colours.SINNOH if order.filtered else Colours.NATIONAL, 3, 1)
	_bottom.background(2, Member.SUB, Member.SUB_MAP)
	var wheel: Gen4Layer = _bottom.background(3, Member.WHEEL, Member.WHEEL_MAP)
	wheel.scroll = Vector2i(-120, 0)
	wheel.shown = Rect2i(-wheel.scroll, wheel.size * Nds2d.TILE) # The whole of it, once: it is turned.
	_button(&"search", 2, Vector2i(48, 40), Rect2i(0, 16, 96, 48), Gen4PokedexText.Entry.SEARCH, 3)
	_button(&"switch", 0, Vector2i(48, 88), Rect2i(0, 64, 96, 48), Gen4PokedexText.Entry.SWITCH, 3)
	_button(&"open", 1, Vector2i(48, 152), Rect2i(0, 112, 96, 80), Gen4PokedexText.Entry.CHECK, 2)
	_buttons[&"first"] = Gen4PokedexButton.new(_scroll_sprite(3, Vector2i(124, 64)), Rect2i(116, 56, 16, 16))
	_buttons[&"last"] = Gen4PokedexButton.new(_scroll_sprite(4, Vector2i(124, 146)), Rect2i(116, 138, 16, 16))
	_buttons[&"quit"] = Gen4PokedexButton.new(_scroll_sprite(5, Vector2i(124, 8)), Rect2i(116, 0, 64, 16))
	_buttons[&"search"].show(not order.filtered)
	_buttons[&"switch"].show(Gen4PokedexRecords.is_national(_state) and not order.filtered)
	var leave: Gen4Window = _bottom.words(Colours.BUTTONS, 1, Vector2i(14, 2))
	leave.position = Vector2(134, 0)
	leave.write(_bottom.font(), Gen4PokedexText.say(_data, Gen4PokedexText.Entry.CANCEL if order.filtered else Gen4PokedexText.Entry.QUIT))


func _scroll_sprite(sequence: int, at: Vector2i) -> Gen4Sprite:
	return _bottom.sprite(Gen4PokedexArt.SCROLL_BUTTONS, Colours.BUTTONS, sequence, at, 8)


func _button(name: StringName, sequence: int, at: Vector2i, area: Rect2i, entry: int, row: int) -> void:
	var words: Gen4Window = _bottom.words(Colours.BUTTONS, row, Vector2i(10, 4))
	words.position = at + Vector2i(-40, -14)
	words.write(_bottom.font(), Gen4PokedexText.say(_data, entry))
	_buttons[name] = Gen4PokedexButton.new(_scroll_sprite(sequence, at), area, words, Vector2i(row, 5))


# The shutter.


func _shut(from: Vector2i, to: Vector2i) -> void:
	sound.call(&"SEQ_SE_DP_BUTTON01")
	_shutter.move(from, to)
	_lift_text()


func close(within: bool = false) -> void:
	_shut(Gen4PokedexShutter.OPEN, Gen4PokedexShutter.SHUT if within else Gen4PokedexShutter.GONE)


func busy() -> bool: ## The shutter still moves.
	return _shutter.busy()


func _lift_text() -> void: ## The counts go with the shutter's lower part.
	_text.position.y = -maxi((_shutter.below - Gen4PokedexShutter.OPEN.y) * Nds2d.TILE, -48)


# The names.


func _set_names() -> void:
	for row: int in ROWS:
		_set_name(row)


func _set_name(row: int) -> void: ## The name of the row that many below the uppermost.
	var tag: int = (_first + row) % ROWS
	var index: int = order.at + row - MIDDLE
	var there: bool = index >= 0 and index < order.species.size()
	_tags[tag].visible = there
	_names[tag].visible = there
	_balls[tag].visible = there and _state.dex_caught.has(order.species[index])
	if not there:
		return
	var species: int = order.species[index]
	if species != 0:
		_top.write_name(_names[tag], order.number_of(species), Gen4PokedexText.name(_data, species))
	else:
		_top.write_name(_names[tag], index + 1, Gen4PokedexText.say(_data, Gen4PokedexText.Entry.NO_NAME))


func _show_picture() -> void:
	_top.remove([_picture])
	_picture = null
	var species: int = order.current()
	_unseen.visible = species == 0
	if species != 0:
		_picture = _top.picture(species, PICTURE, Gen4PokedexArt.shown_as(_data, _state, species), 0, 2)


func _place_names() -> void:
	for row: int in ROWS:
		var from: Vector2i = PLACES[row + 1 + _way]
		var at := Vector2i(Vector2(from) + Vector2(PLACES[row + 1] - from) * (WHOLE - _left) / WHOLE)
		var far: int = absi(MIDDLE - row)
		var tag: int = (_first + row) % ROWS
		_tags[tag].position = at
		_balls[tag].position = at + Vector2i(Gen4PokedexArt.BALL, 0)
		_names[tag].position = at - Vector2i(64, 8)
		for part: Node2D in [_tags[tag], _balls[tag], _names[tag]]:
			part.set(&"row", FADED[far])
			part.z_index = Gen4Surface.depth(2, 30 + 2 * far - int(part != _tags[tag]))
	_bar.position.y = BAR.y + (order.at * NdsFixed.over(BAR.z, maxi(order.species.size(), 1)) >> NdsFixed.SHIFT)
	var shown: CanvasItem = _picture if _picture != null else _unseen
	shown.modulate.a = float(WHOLE - _left) / WHOLE


func _go(by: int) -> bool: ## One name on, if there is one.
	var to: int = order.moved(by)
	if to == order.at:
		return false
	order.at = to
	_way = by
	_left = WHOLE
	_first = posmod(_first + by, ROWS)
	_set_name(ROWS - 1 if by > 0 else 0)
	_show_picture()
	sound.call(&"SEQ_SE_DP_DENSI06")
	return true


# Steps.


func step(pad: Gen4Pad) -> void:
	if busy():
		_shutter.step()
		_lift_text()
		return
	_ask(pad)
	if asked != &"":
		_settle()
		return
	if _spin != 0 or _touches_wheel(pad):
		_roll(pad)
	else:
		_scroll(pad)
	_place()


func _settle() -> void:
	_left = 0
	_place()


func _place() -> void:
	_place_names()
	var turned: int = _angle
	if _spin == 0:
		turned -= _way * (WHEEL_STEP * (WHOLE - _left) / WHOLE)
		if _left == 0:
			_angle = turned
			_way = 0
	_bottom.surface.turn(3, (turned & 0xffff) / DEGREE, WHEEL)


func _ask(pad: Gen4Pad) -> void:
	asked = &""
	for name: StringName in _buttons:
		var by_key: bool = pad.hit(KEYS.get(name, -1)) and _buttons[name].sprite.visible
		if (_buttons[name].step(pad, by_key) or by_key) and asked == &"":
			asked = name
	if asked == &"open" and order.current() == 0:
		asked = &""
	elif asked != &"":
		sound.call(&"SEQ_SE_DP_DECIDE")


func _scroll(pad: Gen4Pad) -> void: ## `ov21_021D5F7C`
	if _left == 0:
		_push(pad)
	if _left > 0:
		_left = maxi(_left - int(_speed), 0)
		if _left == 0:
			_quicken()


func _push(pad: Gen4Pad) -> void: ## `ov21_021D75DC`
	var way: int = int(pad.down(PokeButton.DOWN)) - int(pad.down(PokeButton.UP))
	if _leap != 0:
		var on: int = signi(_leap)
		_leap = _leap - on if _go(on) else 0
	elif way != 0 and _go(way):
		return
	elif pad.hit(PokeButton.LEFT) or pad.hit(PokeButton.RIGHT):
		_leap = LEAP if pad.hit(PokeButton.RIGHT) else -LEAP
		_speed = WHOLE
		_faster = 0
	else:
		_speed = SLOWEST
		_wait = 4
		_faster = SPEED_UPS


func _quicken() -> void:
	if _faster == 0:
		return
	_wait -= 1
	if _wait == 0:
		_speed *= 1.6
		_faster -= 1
		_wait = 4 * (4 - _faster)


func _touches_wheel(pad: Gen4Pad) -> bool:
	return pad.touch != Gen4Pad.NO_TOUCH and Vector2(pad.touch - WHEEL).length() <= WHEEL_RADIUS


func _roll(pad: Gen4Pad) -> void: ## `ov21_021D8434` and `ov21_021D82A8`: the pen's way along the rim, which goes on by itself for a while.
	_spin = signi(_spin) * maxi(absi(_spin) - 2, 4)
	var pace: int = _spin
	if absi(_spin) <= SPIN_LEAST and _left > 0:
		_spin = -_way * SPIN_LEAST
		pace = _spin
	elif absi(_spin) <= SPIN_LEAST:
		pace = 0
		_spin = 0 if absi(_spin) <= 4 else _spin
	if _touches_wheel(pad):
		if _pen != Gen4Pad.NO_TOUCH:
			_spin = _arc(_pen - WHEEL, pad.touch - WHEEL)
		_pen = pad.touch
	else:
		_pen = Gen4Pad.NO_TOUCH
	_grip = clampf(_grip + (0.2 if absi(_spin) >= 64 else -0.01), 0.3, 1.0)
	_angle += floori(_spin * 0xffff / SPIN_ROUND * _grip)
	if _left == 0 and (pace == 0 or not _go(-signi(pace))):
		_way = 0
		_spin = _spin if pace == 0 else 0
		return
	_left = maxi(_left - absi(pace), 0)


static func _arc(from: Vector2i, to: Vector2i) -> int: ## `ApproximateArcLength`, tenfold and none for a trembling hand.
	var along: int = absi(int(Vector2(from.y, from.x).normalized().dot(Vector2(to - from)))) * 10
	if along <= 16:
		return 0
	return along if from.x * to.y - from.y * to.x > 0 else -along
