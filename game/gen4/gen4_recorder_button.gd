class_name Gen4RecorderButton
extends RefCounted

## A button of the Vs. Recorder's menu: a sprite with its words on it, which slides (`ov62_022354A4`).

const CELLS: Array[int] = [63, 24, 25]
const SIZE := Vector2i(160, 32)
const WORDS := Vector2i(36, -8)
const WORDS_SIZE := Vector2i(20, 2)
const WORDS_ROW: int = 2
const INKS := Vector2i(14, 13)
const PRIORITY: int = 3
enum Row { NOW = 1, BEFORE = 2 } ## Of its colours: one of the choices, or one made earlier.

var at := Vector2i.ZERO
var _sprite: Gen4Sprite
var _words: Gen4Window
var _font: Gen4Font
var _goal := Vector2i.ZERO
var _pace := Vector2i.ZERO
var _left: int = 0
var _dots: Gen4RecorderDots


func _init(surface: Gen4Surface, cells: Gen4Cells, order: int, font: Gen4Font) -> void:
	_font = font
	_sprite = surface.sprite(cells, 0, at, PRIORITY, order)
	_sprite.row = Row.NOW
	_words = Gen4Window.new(WORDS_SIZE)
	_words.palette = surface.sprite_colours
	_words.row = WORDS_ROW
	_words.colours(INKS.x, INKS.y, 0)
	_words.z_index = Gen4Surface.depth(PRIORITY, order - 1)
	surface.add_child(_words)
	show(false)


func say(text: String, icon: int) -> void:
	_sprite.play(icon)
	_words.fill(0)
	_words.write(_font, text)


func show(on: bool) -> void:
	_sprite.visible = on
	_words.visible = on


func discard() -> void:
	Gen4RecorderPage.discard(_sprite)
	Gen4RecorderPage.discard(_words)


func shown() -> bool:
	return _sprite.visible


func row(now: Row) -> void:
	_sprite.row = now


func place(to: Vector2i) -> void:
	at = to
	_sprite.position = to
	_words.position = to + WORDS


func area() -> Rect2i: ## What the pen has to come down in.
	return Rect2i(at.x, at.y - SIZE.y / 2, SIZE.x, SIZE.y) if shown() else Rect2i()


func middle() -> Vector2i: ## Of its picture, where the dots go.
	return at + Vector2i(SIZE.y / 2, 0)


func slide(to: Vector2i, steps: int, dots: Gen4RecorderDots = null) -> void: ## With [param dots] after it.
	_goal = to
	_left = steps
	_pace = (to - at) / steps
	_dots = dots


func step() -> void:
	if _left == 0:
		return
	_left -= 1
	place(_goal if _left == 0 else at + _pace)
	if _dots != null:
		_dots.aim(middle())
