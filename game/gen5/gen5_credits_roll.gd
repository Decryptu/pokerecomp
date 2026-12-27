class_name Gen5CreditsRoll
extends Node2D

## One screen's part of the credits' names, which go up both as if a few rows apart. The two share their lines.

const TALL: int = 16
const UPPER: int = 200 ## Rows the upper screen's part has; the lower one's begin after them.
const BELOW: int = UPPER + 192 ## Where a line comes in.
const INKS: int = 7


class Line extends RefCounted:
	var down: int
	var picture: Texture2D


	func _init(font: Gen4Font, text: String, colour: int, aligned: int, x: int, place: int) -> void: ## [param aligned]: 0 left, 1 right, 2 centred.
		var window := Gen4Window.new(Vector2i(32, 2))
		window.colours(colour * 2 + 1, colour * 2 + 2, 0)
		window.fill(0)
		var wide: int = 0 if aligned == 0 else font.text_width(text)
		window.write(font, text, x - (wide if aligned == 1 else wide / 2))
		picture = ImageTexture.create_from_image(window.pixels)
		window.free()
		down = place


	func screen() -> int:
		return 0 if down < UPPER else 1


var _lines: Array[Line]
var _first: int
var _palette: Gen4Palette


func _init(lines: Array[Line], screen: int, palette: Gen4Palette) -> void:
	_lines = lines
	_first = screen * UPPER
	_palette = palette
	z_index = Gen4Surface.plane(0, 2)
	material = palette.material()


func _draw() -> void:
	for line: Line in _lines:
		var down: int = line.down - _first
		if down > -TALL and down < Gen4Surface.SIZE.y:
			draw_texture(line.picture, Vector2(0.0, down))


func flush() -> void:
	_palette.flush()
