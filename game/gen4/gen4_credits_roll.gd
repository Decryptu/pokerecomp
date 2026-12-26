class_name Gen4CreditsRoll
extends Node2D

## The names that go up one screen of Sinnoh's credits, over all else on it (`EndCreditsStrings_ScrollCredits`).
## The two screens each have one, a gap apart, and the same [Lines].

const INDENT: int = 32
const TALL: int = 16
const COLOURS := Vector3i(1, 2, 0)
const ROW: int = 6 ## Bytes of a line: its text, how far down and whether centred, a half each.


class Lines extends RefCounted: ## A game's, out of the `ending_strings` table and a bank of texts.
	var places := PackedInt32Array()
	var last: String = "" ## What the credits end with, which does not go up,
	var end: int ## though it has a place, after which the roll is over.
	var palette := Gen4Palette.new(Gen4Palette.ROW)
	var _texts: PackedStringArray
	var _rows: PackedByteArray
	var _font: Gen4Font
	var _pictures: Dictionary = {}


	func _init(rows: PackedByteArray, texts: PackedStringArray, font: Gen4Font, colours: PackedByteArray) -> void:
		_rows = rows
		_texts = texts
		_font = font
		palette.put(colours, 0, Gen4Palette.ROW)
		for at: int in range(0, rows.size() - ROW, ROW):
			places.append(rows.decode_u16(at + 2))
		last = texts[rows.decode_u16(rows.size() - ROW)]
		end = rows.decode_u16(rows.size() - ROW + 2)


	func picture(number: int) -> Texture2D:
		if not _pictures.has(number):
			var text: String = _texts[_rows.decode_u16(number * ROW)]
			var window := Gen4Window.new(Vector2i(32, 2))
			window.colours(COLOURS.x, COLOURS.y, COLOURS.z)
			window.fill(0)
			if _rows.decode_u16(number * ROW + 4) != 0:
				window.write_centred(_font, text)
			else:
				window.write(_font, text, INDENT)
			_pictures[number] = ImageTexture.create_from_image(window.pixels)
			window.free()
		return _pictures[number]


var at: int ## Which line of dots of the whole roll the screen's top shows.
var lines: Lines
var shown: Rect2i ## Where on the screen the names are let in.
var _first: int = 0 ## The first that has not gone by.


func _init(from: Lines, start: int, area: Rect2i) -> void:
	lines = from
	at = start
	shown = area
	z_index = Gen4Surface.plane(0, 2)
	material = lines.palette.material()


func step() -> void:
	at += 1
	while _first < lines.places.size() and lines.places[_first] + TALL <= at:
		_first += 1
	queue_redraw()


func gone() -> bool: ## Whether the last line has been wiped off, two steps after it would have left the screen.
	return at > lines.end + TALL + 1


func seen() -> Array[Vector2i]: ## The lines on the screen: a number, and how far down.
	var out: Array[Vector2i] = []
	for number: int in range(_first, lines.places.size()):
		var down: int = lines.places[number] - at
		if down >= shown.end.y:
			break
		if down + TALL > shown.position.y:
			out.append(Vector2i(number, down))
	return out


func flush() -> void:
	lines.palette.flush()


func _draw() -> void:
	for line: Vector2i in seen():
		var whole := Rect2i(0, line.y, Gen4Surface.SIZE.x, TALL)
		var part: Rect2i = whole.intersection(shown)
		draw_texture_rect_region(lines.picture(line.x), Rect2(part), Rect2(part.position - whole.position, part.size))
