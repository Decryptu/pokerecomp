class_name Gen5PassPowerPage
extends Gen5StoryPage
## The Pass Powers at work, and those held, each to be used for Pass Orbs (`gpower_app.c`). It answers `{action: power, number}` or
## `{action: entralink}`.

const ARCHIVE: StringName = &"gpower_app"
enum Member { COLOURS, SPRITE_COLOURS, TILES, SPRITES, CELLS, LOWER_BACK, UPPER_BACK, MESSAGE, MOTIONS, PLACES }
enum Layer { TEXT, MESSAGE, BAR, BACK }
enum Look { POWER, ENTRALINK, NO_POWER, NO_ENTRALINK }
enum Line { TITLE = 49, NONE, ENTRALINK, TIME, ASKED, SHORT }
const ENTRALINK: int = 3 ## The button after those of the powers.
const LEAVES: int = -1
const COLOURS: int = 3 ## Rows, of each palette.
const LIT: int = 1 ## The row of a chosen button,
const GLOW: int = 2 ## and the one that comes and goes between it and itself.
const PACE: int = 0x400 ## Of a turn of 0x10000, each sixtieth.
const FONT_ROW: int = 8
const BAR_ROW: int = 6
const TOUCH_ROW: int = 3
const BUTTON_ORDER: int = 48
const INKS := Vector2i(15, 2)
const TITLE := Rect2i(1, 0, 30, 3)
const LISTED := Rect2i(2, 3, 28, 20)
const TIMES_X: int = 160
const LISTED_HIGH: int = 16
const NAME := Vector2i(20, 2)
const MESSAGE := Rect2i(2, 14, 28, 6)
const BLEND := Vector2i(14, 2)
const SLIDE := Vector2i(16, 4) ## Dots a step, and steps.
const BEHIND: Array[int] = [1, 2, 0, 3] ## The backgrounds' priorities while the message slides.
const ANSWERS := Vector2i(16, 21)
const ANSWER_WIDE: int = 8
const FLASHES: Array[int] = [0, 1, 0, 1] ## Rows of a button once it is chosen,
const FLASH: int = 4 ## and the sixtieths of each.
const AREAS: Array[Rect2i] = [Rect2i(56, 28, 192, 24), Rect2i(32, 60, 192, 24), Rect2i(8, 92, 192, 24), Rect2i(128, 132, 104, 24)]
const ENTRALINK_TOP := Rect2i(216, 96, 24, 36)

var state: Gen5State
var powers: Gen5PassPowers
var _texts: PackedStringArray
var _names: PackedStringArray
var _held: Array
var _alone: bool ## There is no going to the Entralink from here.
var _places: PackedByteArray
var _buttons: Array[Gen4Sprite] = []
var _bar: Gen5TouchBar
var _message: Gen5Window
var _own := Gen4Palette.new() ## The sprites' colours as they are.
var _turn: int = 0
var _at: int
var _lit: bool = true


## [param stays]: during a mission.
func _init(game_data: GameData, game_state: Gen5State, pass_powers: Gen5PassPowers, stays: bool) -> void:
	super(game_data)
	state = game_state
	powers = pass_powers
	_alone = stays
	_held = Gen5PassPowers.held(state)
	_at = 0 if not _held.is_empty() else ENTRALINK
	_texts = data.gen4_text(Gen5EntreeScreen.BANKS[Gen5Layout.family(data.id)])
	_names = data.gen4_text(Gen5EntreePowersPage.NAMES[Gen5Layout.family(data.id)])
	_places = files.member(ARCHIVE, Member.PLACES)
	for surface: Gen4Surface in [top, bottom]:
		surface.colours.load(files, ARCHIVE, Member.COLOURS, 0, COLOURS)
	paint(top, Layer.BACK, ARCHIVE, Member.TILES, Member.UPPER_BACK)
	paint(bottom, Layer.BACK, ARCHIVE, Member.TILES, Member.LOWER_BACK)
	paint(bottom, Layer.MESSAGE, ARCHIVE, Member.TILES, Member.MESSAGE).mix(BLEND.x, BLEND.y)
	Gen5Common.load_bar(bottom, data, Layer.BAR, BAR_ROW)
	_message = _pane(bottom, MESSAGE)
	_draw_active()
	_draw_buttons()
	_bar = Gen5TouchBar.new(bottom, data, TOUCH_ROW, {Gen5TouchBar.Round.RETURN: _place(4)}, 2)
	_show_message(false)


func _place(number: int) -> Vector2i:
	return Vector2i(_places.decode_s16(number * 4), _places.decode_s16(number * 4 + 2))


func _pane(surface: Gen4Surface, area: Rect2i) -> Gen5Window:
	var out: Gen5Window = Gen5Window.open(surface, data, Layer.TEXT, area, Gen5Font.Colours.SYSTEM)
	out.colours(INKS.x, INKS.y, 0)
	out.fill(0)
	return out


func _name(number: int) -> String:
	return _names[int(powers.row(number).name)]


func _draw_active() -> void: ## The first to end comes first.
	var font: Gen4Font = Gen5Font.of(data)
	_pane(top, TITLE).write(font, _texts[Line.TITLE], 0, 4)
	var listed: Gen5Window = _pane(top, LISTED)
	var going: Array = powers.active.values()
	going.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return int(one.left) < int(other.left))
	for index: int in going.size():
		var left: int = int(going[index].left) * 60 / Gen5PassPowers.STEPS_A_MINUTE
		listed.write(font, _name(int(going[index].number)), 0, index * LISTED_HIGH)
		listed.write(font, Gen4Text.filled(_texts[Line.TIME], {0: "%02d" % (left / 60), 1: "%02d" % (left % 60)}), TIMES_X, index * LISTED_HIGH)
	if going.is_empty():
		listed.write(font, _texts[Line.NONE])


func _draw_buttons() -> void:
	bottom.sprite_colours.load(files, ARCHIVE, Member.SPRITE_COLOURS, 0, COLOURS)
	bottom.sprite_colours.put(Gen5Font.colours_of(data, Gen5Font.Colours.SYSTEM), FONT_ROW * Gen4Palette.ROW)
	_own.put(bottom.sprite_colours.bytes)
	var cells: Gen4Cells = Gen4Cells.open(files, ARCHIVE, Member.SPRITES, Member.CELLS, Member.MOTIONS)
	for number: int in ENTRALINK + 1:
		var look: Look = (Look.POWER if number < ENTRALINK else Look.ENTRALINK) if _can(number) else Look.NO_POWER if number < ENTRALINK else Look.NO_ENTRALINK
		_buttons.append(bottom.sprite(cells, look, _place(number), Layer.BACK, BUTTON_ORDER))
		if _can(number):
			var text: String = _texts[Line.ENTRALINK] if number == ENTRALINK else _name(int(_held[number]))
			var words: Gen4Cells = Gen5Common.text_cells(Gen5Font.of(data), NAME, [[text, 0, 0]], INKS)
			bottom.sprite(words, 0, _place(5 + number) + NAME * Nds2d.TILE / 2, Layer.BACK, 0).row = FONT_ROW
	_point(_at)


func _can(number: int) -> bool:
	return number < _held.size() if number < ENTRALINK else not _alone


func _point(number: int) -> void:
	_at = number
	for index: int in _buttons.size():
		_buttons[index].row = GLOW if _lit and index == _at else 0


func step(now: Gen4Pad) -> void:
	super(now)
	_turn = (_turn + PACE * FRAMES) & 0xFFFF
	var part: int = roundi((cos(_turn * TAU / 0x10000) + 1.0) * Gen5GearView.FULL / 2.0)
	for index: int in Gen4Palette.ROW:
		var own: Color = _own.colour(GLOW * Gen4Palette.ROW + index)
		bottom.sprite_colours.set_colour(GLOW * Gen4Palette.ROW + index, Gen5GearView.between(_own.colour(LIT * Gen4Palette.ROW + index), own, part))


func _tell() -> void:
	shade(DARK, 0, 0)
	var answer: Dictionary = {}
	while answer.is_empty():
		await stepped
		if _bar.step(pad) == Gen5TouchBar.Round.RETURN:
			answer = {"action": &"back"}
		elif _bar.pushed == Gen5TouchBar.Round.NONE and _heed():
			answer = await _choose()
		if _bar.heard != &"":
			sound(_bar.heard)
	shade(0, DARK, 0)
	await shaded()
	finish(answer)


func _heed() -> bool: ## Whether a button was chosen.
	for number: int in AREAS.size():
		if _can(number) and (pad.touched_in(AREAS[number]) or number == ENTRALINK and pad.touched_in(ENTRALINK_TOP)):
			_lit = true
			_point(number)
			return true
	if not _lit:
		if not pad.pressed.is_empty():
			_light()
		return false
	var way: int = int(pad.again(PokeButton.DOWN)) - int(pad.again(PokeButton.UP))
	if way != 0:
		var live: Array = range(ENTRALINK + 1).filter(_can)
		sound(&"SEQ_SE_SELECT1")
		_point(live[posmod(live.find(_at) + way, live.size())])
	return pad.hit(PokeButton.A) and _can(_at)


func _light() -> void:
	sound(&"SEQ_SE_SELECT1")
	_lit = true
	_point(_at)


func _choose() -> Dictionary:
	var by_pen: bool = pad.touched
	sound(&"SEQ_SE_DECIDE1")
	for row: int in FLASHES:
		_buttons[_at].row = row
		await wait(FLASH)
	if _at == ENTRALINK:
		return {"action": &"entralink"}
	_buttons[_at].row = LIT
	var number: int = _held[_at]
	var price: int = powers.row(number).price
	var orbs: int = Gen4Bag.count(data, state, Gen5PassPowers.PASS_ORB)
	_bar.visible = false
	var agrees: bool = await _ask(number, price, orbs, by_pen) if orbs >= price else await _refuse(price, orbs)
	await _slide(-1)
	_show_message(false)
	_bar.visible = true
	_lit = not by_pen
	_point(_at)
	return {"action": &"power", "number": number} if agrees else {}


func _ask(number: int, price: int, orbs: int, by_pen: bool) -> bool:
	await _say(Gen4Text.filled(_texts[Line.ASKED], {0: _name(number), 1: str(price).lpad(4), 2: str(orbs).lpad(4)}))
	var rows: Array = [[_texts[Gen5EntreeScreen.Line.YES], 1], [_texts[Gen5EntreeScreen.Line.NO], 0]]
	var menu := Gen5ButtonRow.new(bottom, data, Layer.MESSAGE, rows, ANSWERS, ANSWER_WIDE, true)
	menu.by_pen = by_pen
	menu.point(0)
	return await ask(menu) == 1


func _refuse(price: int, orbs: int) -> bool:
	await _say(Gen4Text.filled(_texts[Line.SHORT], {0: str(price).lpad(4), 1: str(orbs).lpad(4)}))
	await stepped
	while not (pad.touched or pad.hit(PokeButton.A) or pad.hit(PokeButton.B)):
		await stepped
	sound(&"SEQ_SE_CANCEL1")
	return false


func _say(text: String) -> void:
	_message.fill(0)
	_message.write(Gen5Font.of(data), text)
	_show_message(true)
	_drop(-SLIDE.x * SLIDE.y)
	await _slide(1)


func _show_message(on: bool) -> void:
	bottom.layer(Layer.MESSAGE).visible = on
	_message.visible = on


func _drop(dots: int) -> void: ## The message, so far above its place in its backgrounds.
	bottom.layer(Layer.MESSAGE).scroll.y = dots
	_message.position.y = MESSAGE.position.y * Nds2d.TILE - dots


func _slide(way: int) -> void:
	for number: int in Layer.values():
		bottom.set_priority(number, BEHIND[number])
	for index: int in SLIDE.y:
		await stepped
		_drop((index + 1 - SLIDE.y if way > 0 else -index - 1) * SLIDE.x)
	for number: int in Layer.values():
		bottom.set_priority(number, number)
