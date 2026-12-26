class_name Gen4DressUpButtons
extends RefCounted
## The five buttons under the fashion case (`ov22_02259C58.c`), which only the pen presses in Sinnoh. HeartGold has a key
## for each as well (`ov41_0224A448`).

enum Key { NEXT, BACK, ACCESSORIES, BACKDROPS, DONE }
enum Press { NONE = -1, DOWN, UP, HELD, OFF } ## `TouchScreenButtonState`
const KEYS: Dictionary[int, Array] = {Key.DONE: [PokeButton.A, PokeButton.B], Key.BACK: [PokeButton.UP], Key.NEXT: [PokeButton.DOWN], Key.ACCESSORIES: [PokeButton.LEFT], Key.BACKDROPS: [PokeButton.RIGHT]} ## The first that is hit counts.
const TYPED: Array[Press] = [Press.NONE, Press.UP, Press.HELD, Press.DOWN] ## By the steps that the press of a key still takes.

const PLACES: Array[Vector2i] = [Vector2i(48, 144), Vector2i(8, 144), Vector2i(96, 144), Vector2i(136, 144), Vector2i(184, 144)]
const ZONES: Array[Rect2i] = [Rect2i(48, 152, 40, 24), Rect2i(8, 152, 40, 24), Rect2i(96, 156, 40, 34), Rect2i(136, 156, 40, 34), Rect2i(184, 156, 72, 34)] ## What the pen presses.
const WIDE: int = 42 ## How far the third and fourth zones reach in Diamond and Pearl, one over the other.
const WORD_X: int = 16 ## Where they begin the last button's word, which Platinum puts in its middle.
const FIRST_FILE: int = 105 ## The animation, cells and tiles of each.
const COLOURS := Vector3i(104, 0, 3) ## File, first row and rows.
const WORD_COLOURS := Vector3i(120, 3, 2)
const INKS := Vector3i(1, 2, 3)
const WORD_Y := Vector2i(27, 23) ## Of the word on the last button, up and down.
const PRIORITY: int = 0
const RESTS: int = 0 ## Frames.
const GOES_DOWN: int = 1
const IS_DOWN: int = 2
const SOUNDS: Array[StringName] = [&"SEQ_SE_DP_MAZYO3", &"SEQ_SE_DP_MAZYO3", &"SEQ_SE_DP_PASO", &"SEQ_SE_DP_PASO", &"SEQ_SE_DP_PIRORIRO"]

var _page: Gen4Page
var _sprites: Array[Gen4Sprite] = []
var _word: Gen4ContestLabel
var _under: Array[bool] = [false, false, false, false, false]
var _held: Array[bool] = [false, false, false, false, false]
var _first: bool = false ## Diamond and Pearl.
var _has_keys: bool = false
var _by_pen: bool = true ## `MenuInputState`
var _typed: int = -1
var _typing: int = 0
var _down: int = 0 ## How far they are slid out of sight.
var _word_y: int = 0


func _init(page: Gen4Page, word: String) -> void:
	_page = page
	_first = Gen4Layout.family(page.data.id) == &"diamond"
	_has_keys = Gen4Layout.family(page.data.id) == &"heartgold"
	var surface: Gen4Surface = page.bottom
	for source: Vector3i in [COLOURS, WORD_COLOURS]:
		surface.sprite_colours.load(page.files, Gen4DressUpFigure.PICTURES, source.x, source.y, source.z)
	for index: int in PLACES.size():
		var file: int = FIRST_FILE + index * 3
		var cells: Gen4Cells = Gen4Cells.open(page.files, Gen4DressUpFigure.PICTURES, file + 2, file + 1, file)
		var sprite: Gen4Sprite = surface.sprite(cells, 0, PLACES[index], PRIORITY, index)
		sprite.playing = false
		_sprites.append(sprite)
	_word = Gen4ContestLabel.on(surface, page.data, word, Vector2i.ZERO, {"font": Gen4Font.SUBSCREEN, "inks": INKS, "row": WORD_COLOURS.y, "priority": PRIORITY, "order": -1})
	_sprites[Key.ACCESSORIES].set_frame(IS_DOWN)
	_put_word(WORD_Y.x)


func _put_word(lower: int) -> void:
	_word_y = lower
	_word.put(PLACES[Key.DONE] + Vector2i(WORD_X if _first else (ZONES[Key.DONE].size.x - _word.wide) / 2, lower + _down))


func step(pad: Gen4Pad) -> int: ## The button that goes down, or -1.
	var out: int = Press.NONE
	if _has_keys:
		_listen(pad)
	for index: int in PLACES.size():
		var press: Press = _press(index, pad) if _by_pen else TYPED[_typing] if index == _typed else Press.NONE
		if press == Press.NONE:
			continue
		if press == Press.DOWN:
			out = index
			_page.sound(SOUNDS[index])
		if index == Key.ACCESSORIES or index == Key.BACKDROPS:
			for tab: int in [Key.ACCESSORIES, Key.BACKDROPS]:
				_sprites[tab].set_frame(RESTS if tab != index else IS_DOWN if press == Press.HELD else GOES_DOWN)
		else:
			_show(index, press)
	return out


func _listen(pad: Gen4Pad) -> void: ## `ov41_0224A4EC`: whether the pen counts or the keys, and which key.
	_typing = maxi(_typing - 1, 0)
	if _typing > 0:
		return
	var typed: bool = not pad.held.is_empty()
	if typed != (pad.touch != Gen4Pad.NO_TOUCH):
		_by_pen = not typed
	if _by_pen:
		return
	for index: int in KEYS:
		if KEYS[index].any(pad.hit):
			_typed = index
			_typing = TYPED.size() - 1
			return


func _zone(index: int) -> Rect2i:
	return ZONES[index].grow_side(SIDE_RIGHT, WIDE - ZONES[index].size.x) if _first and index in [Key.ACCESSORIES, Key.BACKDROPS] else ZONES[index]


func _press(index: int, pad: Gen4Pad) -> Press: ## `TouchScreenActions_HandleAction`
	_under[index] = _zone(index).has_point(pad.touch) and (_under[index] or pad.touched)
	if not _held[index]:
		_held[index] = _under[index] and pad.touched
		return Press.DOWN if _held[index] else Press.NONE
	_held[index] = _under[index]
	return Press.HELD if _under[index] else Press.OFF if pad.touch != Gen4Pad.NO_TOUCH else Press.UP


func _show(index: int, press: Press) -> void: ## `ov22_0225A2D0`, `ov22_0225A2F4`
	_sprites[index].set_frame(GOES_DOWN if press == Press.DOWN else IS_DOWN if press == Press.HELD else RESTS)
	if index != Key.DONE or press == Press.HELD:
		return
	_put_word(WORD_Y.y if press == Press.DOWN else WORD_Y.x)
	if press != Press.UP:
		_word.row = WORD_COLOURS.y + int(press == Press.DOWN)


func let_go() -> void: ## `ov22_02259FA0`
	_show(Key.DONE, Press.OFF)
	_sprites[Key.ACCESSORIES].set_frame(GOES_DOWN)
	_sprites[Key.BACKDROPS].set_frame(RESTS)


func slide(by: int) -> void: ## `ov22_02259FC4`: from the next step on.
	_down += by


func show() -> void:
	for index: int in PLACES.size():
		_sprites[index].position = PLACES[index] + Vector2i(0, _down)
	_put_word(_word_y)
