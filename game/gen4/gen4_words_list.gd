class_name Gen4WordsList
extends RefCounted
## The words of a kind or of a letter, ten at a time in two columns (`ov20_021D40E8.c`).

enum Step { NOTHING, STUCK, MOVED, SCROLLED }

const LAYER: int = 2
const ACROSS: int = 2
const ROW_HEIGHT: int = 24
const COLUMN: int = 112
const FULL: int = 124 ## Of a blend, in eighths of the hardware's sixteenths.
const GONE: int = 4
const CURSOR: int = 8

var area := Rect2i(4, 6, 26, 14) ## In tiles.
var row: int = 12
var shown: int = 5 ## Rows.
var cursor_at := Vector2i(72, 56)
var arrows: Array[Vector2i] = [Vector2i(240, 64), Vector2i(240, 144)] ## Up and down,
var arrow_sequences: Array[int] = [11, 10]
var plane: int = 2 ## The sprites' priority.
var words: PackedInt32Array = []
var top: int = 0 ## A row.
var scrolled: int = 0 ## Rows that the last step went down by.
var _most: int = 0
var _spot := Vector2i.ZERO
var _data: GameData
var _window: Gen4Window
var _cursor: Gen4Sprite
var _arrows: Array[Gen4Sprite] = []


func _init(data: GameData, surface: Gen4Surface, cells: Gen4Cells) -> void:
	_data = data
	_place()
	_window = surface.window(LAYER, area, row)
	_window.colours(1, 2, 0)
	_cursor = surface.sprite(cells, CURSOR, cursor_at, plane, 3)
	for way: int in arrows.size():
		_arrows.append(surface.sprite(cells, arrow_sequences[way], arrows[way], plane, 4))
	leave()
	_blend(0)


func _place() -> void: ## Where a region has things elsewhere.
	pass


func open(chosen_from: PackedInt32Array) -> void:
	words = chosen_from
	top = 0
	_spot = Vector2i.ZERO
	_most = maxi(ceili(float(words.size()) / ACROSS) - shown, 0)
	_draw(0)


func _index() -> int:
	return (top + _spot.y) * ACROSS + _spot.x


func word() -> int: ## The one the cursor is on.
	return words[_index()]


func above() -> bool:
	return top > 0


func below() -> bool:
	return top < _most


func _draw(from: int) -> void: ## [param from] pixels down the whole list.
	_window.fill(0)
	var first: int = from / ROW_HEIGHT * ACROSS
	for index: int in range(first, mini(first + (shown + 1) * ACROSS, words.size())):
		_window.write(Gen4Font.of(_data), Gen4Words.word(_data, words[index]), index % ACROSS * COLUMN, index / ACROSS * ROW_HEIGHT - from)


# The cursor.


func move(pad: Gen4Pad) -> Step:
	if pad.again(PokeButton.DOWN):
		return _down()
	if pad.again(PokeButton.UP):
		return _up()
	if pad.again(PokeButton.LEFT) or pad.again(PokeButton.RIGHT):
		if _index() + 1 - 2 * _spot.x >= words.size():
			return Step.STUCK
		_spot.x = 1 - _spot.x
		return Step.MOVED
	if pad.again(PokeButton.L):
		return turn_page(-1)
	if pad.again(PokeButton.R):
		return turn_page(1)
	return Step.NOTHING


func _down() -> Step:
	if _spot.y == shown - 1:
		return _scroll(1) if below() else Step.STUCK
	if (top + _spot.y + 1) * ACROSS >= words.size():
		return Step.STUCK
	_spot.y += 1
	_stay_on_words()
	return Step.MOVED


func _up() -> Step:
	if _spot.y > 0:
		_spot.y -= 1
		return Step.MOVED
	return _scroll(-1) if above() else Step.STUCK


func turn_page(way: int) -> Step:
	var by: int = mini(shown, _most - top) if way > 0 else -mini(shown, top)
	return _scroll(by) if by != 0 else Step.STUCK


func _scroll(by: int) -> Step:
	scrolled = by
	top += by
	_stay_on_words()
	return Step.SCROLLED


func _stay_on_words() -> void:
	if _index() >= words.size():
		_spot.x = 0


func point() -> void:
	_cursor.visible = true
	_cursor.position = cursor_at + _spot * Vector2i(COLUMN, ROW_HEIGHT)
	_cursor.play(CURSOR, true)
	_arrows[0].visible = above()
	_arrows[1].visible = below()


func leave() -> void:
	for sprite: Gen4Sprite in [_cursor] + _arrows:
		sprite.visible = false


# What moves, by ticks of a sixtieth of a second.


func slide_ticks() -> int:
	return 4 * absi(scrolled)


func slide(tick: int) -> void: ## In [method slide_ticks], to [member top].
	_draw(top * ROW_HEIGHT - scrolled * ROW_HEIGHT * (slide_ticks() - tick) / slide_ticks())


func fade_out(tick: int) -> void: ## In 12, like [method fade_in].
	_blend(FULL - tick * 10)


func fade_in(tick: int) -> void:
	_blend(tick * 10)


func _blend(eighths: int) -> void:
	_window.visible = eighths > GONE
	_window.parts = Vector2i(eighths >> 3, 16 - (eighths >> 3))
