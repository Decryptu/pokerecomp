class_name Gen5WordsList
extends Gen4WordsList
## The words of a group in Unova: six rows of two, and a bar beside them for the pen (`easy_chat_input_view_word_window.c`).

const DECIDED: int = 28 ## The cursor's motion on the word taken.
const BAR: int = 18
const BAR_X: int = 244
const BAR_FROM: int = 18
const BAR_TO: int = 149
const BAR_LONG: int = 132
const BAR_AREA := Rect2i(236, 4, 15, 159)
const FIRST := Vector2i(0, 16) ## In the window.
const WORD := Rect2i(16, 13, 102, 22)

var by_pen: bool = false
var _dragged: bool = false
var _surface: Gen4Surface
var _bar: Gen4Sprite
var _pictures: Array[Gen4Sprite] = []
var _picture_cells: Gen4Cells


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells, pictures: Gen4Cells) -> void:
	_surface = surface
	_picture_cells = pictures
	_bar = surface.sprite(cells, BAR, Vector2i(BAR_X, BAR_FROM), 0, 5)
	super(data, surface, cells)
	_cursor.speed = Gen5View.FRAMES


func _place() -> void:
	area = Rect2i(3, 0, 26, 21)
	row = 13
	shown = 6
	cursor_at = Vector2i(62, 24)
	plane = 0
	arrows = []


func _draw(from: int) -> void:
	for picture: Gen4Sprite in _pictures:
		Gen4Talk.drop(picture)
	_pictures.clear()
	_window.fill(0)
	var first: int = maxi(from / ROW_HEIGHT - 1, 0) * ACROSS
	for index: int in range(first, mini(first + (shown + 3) * ACROSS, words.size())):
		var spot: Vector2i = FIRST + Vector2i(index % ACROSS * COLUMN, index / ACROSS * ROW_HEIGHT - from)
		if words[index] & Gen5Sentence.PICTURE == 0:
			_window.write(Gen5Font.of(_data), Gen5Words.word(_data, words[index]), spot.x, spot.y)
			continue
		var sprite: Gen4Sprite = _surface.sprite(
				_picture_cells, (words[index] & Gen5Sentence.PICTURE - 1) - 1, area.position * Nds2d.TILE + spot, 1, index)
		sprite.row = Gen5WordsEntry.PICTURE_ROW
		sprite.speed = Gen5View.FRAMES
		_pictures.append(sprite)


func point() -> void:
	_cursor.visible = not by_pen
	_cursor.position = cursor_at + _spot * Vector2i(COLUMN, ROW_HEIGHT)
	_cursor.play(CURSOR, true)
	_bar.visible = _most > 0
	_bar.position.y = _bar_place()


func leave() -> void:
	_cursor.visible = false
	_bar.visible = false


func decide() -> void:
	_cursor.visible = true
	_cursor.play(DECIDED, true)


func decided() -> bool:
	return _cursor.finished()


func slide_ticks() -> int:
	return absi(scrolled)


func fade_out(tick: int) -> void:
	super(tick)
	for picture: Gen4Sprite in _pictures:
		picture.visible = _window.visible


# The pen.


func choose(pen: Vector2i) -> bool: ## Whether a word is there, which the cursor then is on.
	for cell: int in mini(shown * ACROSS, words.size() - top * ACROSS):
		var spot := Vector2i(cell % ACROSS, cell / ACROSS)
		if Rect2i(WORD.position + spot * Vector2i(COLUMN, ROW_HEIGHT), WORD.size).has_point(pen):
			_spot = spot
			_cursor.position = cursor_at + spot * Vector2i(COLUMN, ROW_HEIGHT)
			return true
	return false


func held(pad: Gen4Pad) -> bool: ## The bar follows the pen, and the words the bar; whether they moved.
	_dragged = pad.touch != Gen4Pad.NO_TOUCH and (_dragged or (_bar.visible and pad.touched_in(BAR_AREA)))
	return _dragged and _drag(pad.touch.y)


func _drag(to: int) -> bool:
	_bar.position.y = clampi(to, BAR_FROM, BAR_TO)
	var before: int = top
	top = clampi(((int(_bar.position.y) - BAR_FROM + 1) * (_most + 1) - 1) / BAR_LONG, 0, _most)
	if _bar.position.y == BAR_TO:
		top = _most
	if top == before:
		return false
	_stay_on_words()
	_draw(top * ROW_HEIGHT)
	return true


func _bar_place() -> int:
	if top == 0:
		return BAR_FROM
	if top == _most:
		return BAR_TO
	var part: Vector2i = Vector2i(top, top + 1) * BAR_LONG / (_most + 1)
	return clampi((part.x + part.y - 1) / 2 + BAR_FROM, BAR_FROM, BAR_TO)
