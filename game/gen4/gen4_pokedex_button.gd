class_name Gen4PokedexButton
extends RefCounted

## A button of the Pokédex's touch screen: four frames of a sprite with its words riding on it
## (`ov21_021D144C`, `PokedexMain_SetButtonY`).

enum Pen { DOWN, UP, HELD, AWAY } ## What the pen does with it on a step.
const RISE: Array[int] = [0, -2, -4, -2] ## Of the words, by frame.
const FRAMES: Array[int] = [1, 3, 2]

var sprite: Gen4Sprite
var words: Gen4Window
var area: Rect2i
var pen: Pen = Pen.AWAY
var _rows := Vector2i.ZERO ## The words' palette row, at rest and when pressed.
var _base: float = 0.0
var _mine: bool = false ## The pen came down on it.
var _told: bool = false


func _init(shown: Gen4Sprite, touched: Rect2i, over: Gen4Window = null, rows: Vector2i = Vector2i.ZERO) -> void:
	sprite = shown
	sprite.playing = false
	area = touched
	words = over
	_rows = rows
	if words != null:
		_base = words.position.y
		words.row = rows.x


func step(pad: Gen4Pad, lit: bool = false) -> bool: ## True once for each touch; [param lit] when a key stands for the pen.
	pen = _pen(pad)
	var acts: bool = pen in [Pen.HELD, Pen.UP] and not _told
	if acts:
		_told = true
	show_pen(Pen.HELD if lit else pen)
	return acts


func _pen(pad: Gen4Pad) -> Pen:
	if not sprite.visible:
		_mine = false
	elif pad.touched_in(area):
		_mine = true
		_told = false
		return Pen.DOWN
	elif _mine:
		if pad.touch != Gen4Pad.NO_TOUCH:
			return Pen.HELD if area.has_point(pad.touch) else Pen.AWAY
		_mine = false
		return Pen.UP
	return Pen.AWAY


func show_pen(state: Pen) -> void:
	if state != Pen.AWAY:
		sprite.set_frame(FRAMES[state])
	elif sprite.frame > 0:
		sprite.set_frame(sprite.frame - 1)
	if words != null:
		words.position.y = _base + RISE[sprite.frame]
		words.row = _rows.x if sprite.frame < 2 else _rows.y


func show(on: bool) -> void:
	sprite.visible = on
	if words != null:
		words.visible = on
