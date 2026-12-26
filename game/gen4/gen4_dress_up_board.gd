class_name Gen4DressUpBoard
extends RefCounted
## The upper screen while a Pokemon is dressed up (`ov22_0225A428.c`): what the pen holds, how many accessories are on, and
## in a contest the theme and the time left.

const PICTURES: StringName = Gen4DressUpFigure.PICTURES
const GROUND := Vector3i(224, 225, 226) ## Tiles, colours and map.
const DOTS := Vector3i(103, 102, 101) ## Tiles, cells and animation.
const DOT_COLOURS := Vector2i(225, 0) ## File and row.
const DOTS_AT := Vector2i(38, 104)
const DOTS_APART: int = 18
const DOTS_ACROSS: int = 10
const DIGITS := Vector3i(229, 228, 227)
const DIGIT_COLOURS := Vector2i(230, 2)
const DIGITS_AT := Vector2i(103, 58)
const DIGIT_WIDTH: int = 24
const ROWS: int = 2
const NAME := Rect2i(2, 19, 27, 4) ## Tiles.
const THEME := Rect2i(2, 1, 27, 2)
const TIME := Rect2i(10, 8, 14, 4)
const THEME_TEXT: int = 6
const THEMES: int = 7 ## Texts, from there on.
const THEME_X: int = 72
const TIME_TEXTS: int = 4
const TIME_Y: int = 4
const HURRY: int = 10 ## Seconds.
const GROWS: float = 0.15 ## For each second less than that.
const SHRINKS: int = 16 ## Steps.

var left: int = 0 ## Seconds.
var _page: Gen4Page
var _box: Gen4Window
var _dots: Array[Gen4Sprite] = []
var _digits: Array[Gen4Sprite] = []
var _worn: int = 0
var _steps: int = 0 ## Of the time left.
var _shrunk: int = SHRINKS + 1
var _size: float = 1.0


func _init(page: Gen4Page, state: Gen4State, most: int) -> void:
	_page = page
	var surface: Gen4Surface = page.top
	surface.set_priority(0, 1)
	surface.set_priority(1, 0)
	surface.layer(0).load_tiles(page.files, PICTURES, GROUND.x)
	surface.colours.load(page.files, PICTURES, GROUND.y, 0, 1)
	surface.layer(0).load_map(page.files, PICTURES, GROUND.z)
	_box = _window(NAME, state)
	surface.sprite_colours.load(page.files, PICTURES, DOT_COLOURS.x, DOT_COLOURS.y, ROWS)
	var cells: Gen4Cells = Gen4Cells.open(page.files, PICTURES, DOTS.x, DOTS.y, DOTS.z)
	for index: int in most:
		_dots.append(surface.sprite(cells, 1, DOTS_AT + Vector2i(index % DOTS_ACROSS, index / DOTS_ACROSS) * DOTS_APART))


func _window(area: Rect2i, state: Gen4State) -> Gen4Window:
	var out: Gen4Window = _page.top.window(1, area)
	out.palette.put(Gen4Font.battle_colours(_page.data))
	out.fill(Gen4Font.PAPER)
	out.frame(_page.data, Gen4Window.Frame.MESSAGE, int(state.options.get("frame", 0)))
	return out


func set_task(state: Gen4State, texts: PackedStringArray, theme: int, seconds: int) -> void: ## `ov22_0225AB54`: a contest's.
	var font: Gen4Font = Gen4Font.of(_page.data, Gen4Font.MESSAGE)
	var title: Gen4Window = _window(THEME, state)
	title.write(font, texts[THEME_TEXT])
	title.write(font, texts[THEMES + theme], THEME_X, 0)
	var about: Gen4Window = _page.top.window(1, TIME)
	about.palette.put(Gen4Font.battle_colours(_page.data))
	about.fill(0)
	about.colours(Gen4Font.INK, Gen4Font.SHADOW, 0)
	for index: int in 2:
		about.write(font, texts[TIME_TEXTS + index], index * THEME_X, TIME_Y)
	left = seconds
	_steps = seconds * Gen4Page.STEPS_PER_SECOND
	_page.top.sprite_colours.load(_page.files, PICTURES, DIGIT_COLOURS.x, DIGIT_COLOURS.y, ROWS)
	var cells: Gen4Cells = Gen4Cells.open(_page.files, PICTURES, DIGITS.x, DIGITS.y, DIGITS.z)
	for index: int in 2:
		var digit: Gen4Sprite = _page.top.sprite(cells, 0, DIGITS_AT + Vector2i(index * DIGIT_WIDTH, 0))
		digit.row = DIGIT_COLOURS.y
		_digits.append(digit)
	_show_time()


func tell(line: String) -> void: ## `ov22_0225A628`
	_box.fill(Gen4Font.PAPER)
	_box.write(Gen4Font.of(_page.data, Gen4Font.MESSAGE), line)


func box() -> Gen4Window:
	return _box


func count(worn: int) -> void: ## `ov22_0225A9C8`
	if worn == _worn:
		return
	_worn = worn
	for index: int in _dots.size():
		_dots[index].play(int(index >= worn))


func step() -> void: ## `ov22_0225AC8C`
	_steps = maxi(_steps - 1, 0)
	var now: int = _steps / Gen4Page.STEPS_PER_SECOND
	if left != now:
		left = now
		if left <= HURRY:
			_size = 1.0 + (HURRY - left) * GROWS
			_shrunk = 0
			_page.sound(&"SEQ_SE_DP_HYUN2")
		_show_time()
	_shrink()


func run_out() -> void: ## `ov22_0225A6CC`
	_steps = 0


func rests() -> bool:
	return _shrunk > SHRINKS


func _show_time() -> void:
	_digits[0].play(left / 10)
	_digits[1].play(left % 10)
	for digit: Gen4Sprite in _digits:
		digit.row = DIGIT_COLOURS.y + int(left <= HURRY)


func _shrink() -> void: ## `ov22_0225AE9C`
	if rests():
		return
	var size: float = lerpf(_size, 1.0, _shrunk / float(SHRINKS))
	var out: float = DIGIT_WIDTH * (size - 1.0)
	for index: int in _digits.size():
		_digits[index].scale = Vector2.ONE * size
		_digits[index].position = (Vector2(DIGITS_AT + Vector2i(index * DIGIT_WIDTH, 0)) - Vector2(out if index == 0 else 0.0, out)).floor()
	_shrunk += 1
