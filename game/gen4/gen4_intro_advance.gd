class_name Gen4IntroAdvance
extends RefCounted

## The A Button drawn in the corner of the touch screen through Oak's speech
## (`OakSpeech_HandleTouchToAdvanceButton`). While the pen holds it, A is held from the next step on.

const ARCHIVE: StringName = &"intro"
const PICTURE: Array[int] = [60, 61, 62] ## Characters, cells, animations: up and down.
const COLOURS: int = 59
const ROW: int = 3
const CORNER := Vector2i(256, 192)
const AREA := Rect2i(168, 144, 87, 47)
const WORD_AREA := Rect2i(24, 20, 7, 2)

var _surface: Gen4Surface
var _font: Gen4Font
var _word: String
var _window: Gen4Window
var _sprite: Gen4Sprite
var _holding: bool = false
var _held: bool = false


func _init(surface: Gen4Surface, data: GameData, word: String) -> void:
	_surface = surface
	_font = Gen4Font.of(data, Gen4IntroButtons.FONT)
	_word = word
	surface.sprite_colours.load(data.gen4_files(), ARCHIVE, COLOURS, ROW, 1)
	_sprite = surface.sprite(Gen4Cells.open(data.gen4_files(), ARCHIVE, PICTURE[0], PICTURE[1], PICTURE[2]), 0, CORNER, 1)
	_sprite.row = ROW
	_sprite.visible = false


func show() -> void:
	_sprite.visible = true
	_window = _surface.window(Gen4IntroButtons.WORDS, WORD_AREA, Gen4IntroButtons.TEXT_ROW)
	_window.colours(Gen4IntroButtons.INK, Gen4IntroButtons.SHADOW, 0)
	_window.write(_font, _word)


func hide() -> void:
	_sprite.visible = false
	_window.get_parent().remove_child(_window)
	_window.free()


func step(pad: Gen4Pad) -> void: ## Adds the button to [param pad].
	if _holding:
		pad.held = pad.held.duplicate()
		pad.held.append(PokeButton.A)
		if not _held:
			pad.pressed = pad.pressed.duplicate()
			pad.pressed.append(PokeButton.A)
	_held = _holding
	_holding = _sprite.visible and AREA.has_point(pad.touch) and (pad.touched or _sprite.sequence == 1)
	if _sprite.visible:
		_sprite.play(int(_holding))
