class_name Gen4HeartGoldKurtPanel
extends RefCounted

## How many apricorns of a colour Kurt is given: the panel over the Apricorn Box (`ov59_02238AB0`).

const PANEL: int = 6 ## The member with its map.
const PANEL_LAYER: int = 1
const NAME := Rect2i(9, 7, 9, 2)
const DIGITS: Array[Rect2i] = [Rect2i(12, 13, 2, 3), Rect2i(9, 13, 2, 3)]
const DIGIT_AT: Array[Vector2i] = [Vector2i(2, 3), Vector2i(8, 3)]
const LABELS: Array[Rect2i] = [Rect2i(17, 13, 6, 2), Rect2i(17, 16, 6, 2)]
const LABEL_INKS: Array[Vector2i] = [Vector2i(15, 3), Vector2i(15, 5)]
const BUTTONS_AT: Array[Vector2i] = [Vector2i(160, 112), Vector2i(160, 136)]
const FIRST_BUTTON: int = 28 ## Its sequence: plain and pressed, for either.
const ARROWS_AT: Array[Vector2i] = [Vector2i(103, 96), Vector2i(103, 136), Vector2i(81, 96), Vector2i(81, 136)]
const FIRST_ARROW: int = 24 ## Likewise, up and down, pressed or not to be had.
const BOXES: Array[Rect2i] = [ ## OK, CANCEL, and the arrows.
	Rect2i(136, 104, 48, 16), Rect2i(136, 128, 48, 16), Rect2i(94, 88, 14, 16), Rect2i(94, 128, 14, 16), Rect2i(74, 88, 14, 16), Rect2i(74, 128, 14, 16),
]
const KEYS: Array[int] = [PokeButton.A, PokeButton.B, PokeButton.UP, PokeButton.DOWN, PokeButton.RIGHT, PokeButton.LEFT]
const CHANGES: Array[int] = [0, 0, 1, -1, 10, -10]
const PRESS: int = 4 ## Steps a button is seen pressed.

var heard: bool = false ## The last [method step] is to be heard.
var number: int = 1
var _page: Gen4Page
var _held: int
var _texts: PackedStringArray
var _digits: Array[Gen4Window] = []
var _labels: Array[Gen4Window] = []
var _name: Gen4Window
var _buttons: Array[Gen4Sprite] = []
var _arrows: Array[Gen4Sprite] = []
var _pressed: int = -1
var _left: int = 0


func _init(page: Gen4HeartGoldApricornPage, colour: int, held: int) -> void:
	_page = page
	_held = held
	_texts = page.data.gen4_text(Gen4HeartGoldApricornPage.BANK)
	var panel: Gen4Layer = page.bottom.layer(PANEL_LAYER)
	panel.load_tiles(page.files, Gen4HeartGoldApricornPage.ARCHIVE, 4)
	panel.load_map(page.files, Gen4HeartGoldApricornPage.ARCHIVE, PANEL)
	var cells: Gen4Cells = Gen4Cells.open(page.files, Gen4HeartGoldApricornPage.ARCHIVE, 8, 9, 10)
	for index: int in BUTTONS_AT.size():
		_buttons.append(page.bottom.sprite(cells, FIRST_BUTTON + 2 * index, BUTTONS_AT[index], 1, 7))
		_labels.append(_window(LABELS[index]))
		_label(index)
	for index: int in ARROWS_AT.size():
		_arrows.append(page.bottom.sprite(cells, FIRST_ARROW + 2 * (index % 2) + int(held < 10 and index >= 2), ARROWS_AT[index], 1, 8))
	_name = _window(NAME)
	_name.colours(1, 2, 0)
	_name.fill(0)
	_name.write(Gen4Font.of(page.data), _texts[Gen4HeartGoldApricornPage.Entry.NAMES + colour])
	for area: Rect2i in DIGITS:
		_digits.append(_window(area))
	_show()


func _window(area: Rect2i) -> Gen4Window:
	return _page.bottom.window(0, area, Gen4HeartGoldApricornPage.TEXT_ROW)


func _label(index: int) -> void:
	var font: Gen4Font = Gen4Font.of(_page.data, Gen4HeartGoldApricornPage.BUTTON_FONT)
	_labels[index].colours(LABEL_INKS[index].x, LABEL_INKS[index].y, 0)
	_labels[index].fill(0)
	_labels[index].write_centred(font, _texts[Gen4HeartGoldApricornPage.Entry.CANCEL + 1 + index])


func _show() -> void:
	var digits: Array[int] = [number % 10, number / 10]
	for index: int in _digits.size():
		if index == 0 or _held >= 10:
			_digits[index].colours(1, 2, 0)
			_digits[index].fill(0)
			_digits[index].write(Gen4Font.of(_page.data), str(digits[index]), DIGIT_AT[index].x, DIGIT_AT[index].y)


func step(pad: Gen4Pad) -> int: ## The number agreed to, [constant Gen4List.CANCEL] or [constant Gen4List.NOTHING].
	heard = false
	if _pressed >= 0:
		_left -= 1
		if _left > 0:
			return Gen4List.NOTHING
		_close()
		return number if _pressed == 0 else Gen4List.CANCEL
	var chosen: int = _heard(pad)
	if chosen < 0:
		return Gen4List.NOTHING
	heard = true
	if chosen < BUTTONS_AT.size():
		_pressed = chosen
		_left = PRESS
		_buttons[chosen].play(FIRST_BUTTON + 2 * chosen + 1)
	else:
		number = _changed(CHANGES[chosen])
		_show()
	return Gen4List.NOTHING


func _heard(pad: Gen4Pad) -> int:
	if pad.touched:
		for index: int in BOXES.size():
			if BOXES[index].has_point(pad.touch) and (index < 4 or _held >= 10):
				if index >= BUTTONS_AT.size():
					var arrow: Gen4Sprite = _arrows[index - BUTTONS_AT.size()]
					arrow.speed = Gen4Sprite.SPEED
					arrow.play(FIRST_ARROW + 2 * (index % 2), true)
				return index
		return Gen4List.NOTHING
	for index: int in KEYS.size():
		if pad.hit(KEYS[index]):
			return index
	return Gen4List.NOTHING


func _changed(by: int) -> int: ## `ov59_0223A564`: round only from the very end.
	if by > 0:
		return 1 if number == _held else mini(number + by, _held)
	return _held if number == 1 else maxi(number + by, 1)


func _close() -> void:
	_page.bottom.drop(PANEL_LAYER)
	for window: Gen4Window in _digits + _labels + [_name]:
		window.queue_free()
	for sprite: Gen4Sprite in _buttons + _arrows:
		sprite.queue_free()
