class_name Gen3MenuWindow
extends RefCounted # One of a menu page's windows, frame and contents in one [Image] its page draws each frame.

var area: Rect2i # The contents' cells on the screen; the frame lies outside them.
var canvas: Gen3Canvas
var inset: Vector2i # The contents' corner inside [member canvas].
var paper: int = Gen3Canvas.CLEAR
var ink := PackedInt32Array() # The text and shadow colours [method text] uses by default.
var palette := PackedInt32Array()
var font: Gen3Font
var box := Rect2i() # Ruby's cursor, whose sides lie over the frame.
var box_color: int = Gen3Canvas.CLEAR


func _init(cells: Rect2i, border: Vector2i, letters: Gen3Font) -> void: # [param border] is the frame's width and height in cells.
	area = cells
	inset = border * 8
	font = letters
	canvas = Gen3Canvas.new(Gen3Canvas.CLEAR, (cells.size + border * 2) * 8)


func text(at: Vector2i, words: Variant, colors: PackedInt32Array = ink, style: StringName = Gen3Font.NORMAL, line: int = 16) -> int: # The x after the text.
	return font.draw(canvas.image, inset + at, words, colors, style, {"line": line}) - inset.x


func text_right(right: Vector2i, words: Variant, colors: PackedInt32Array = ink, style: StringName = Gen3Font.NORMAL) -> void:
	font.draw_right(canvas.image, inset + right, words, colors, style)


func text_centered(at: Vector2i, width: int, words: Variant, colors: PackedInt32Array = ink, style: StringName = Gen3Font.NORMAL) -> void:
	font.draw_centered(canvas.image, Rect2i(inset + at, Vector2i(width, 16)), words, colors, style)


func clear(rect: Rect2i = Rect2i()) -> void: # Back to the paper, all of the contents without [param rect].
	var pixels := Rect2i(Vector2i.ZERO, area.size * 8)
	var part: Rect2i = rect.intersection(pixels) if rect.has_area() else pixels
	canvas.image.fill_rect(Rect2i(part.position + inset, part.size), Color(0, 0, 0, 0))
	if paper != Gen3Canvas.CLEAR:
		canvas.fill(Rect2i(part.position + inset, part.size), paper)


func picture(image: Image, at: Vector2i, from: Rect2i = Rect2i()) -> void:
	canvas.draw(image, inset + at, from)


func draw_on(target: Gen3Canvas) -> void:
	target.draw(canvas.image, area.position * 8 - inset)
	if box.has_area():
		var at := Rect2i(box.position + area.position * 8, box.size)
		for side: Rect2i in [Rect2i(1, 0, at.size.x - 2, 1), Rect2i(1, at.size.y - 1, at.size.x - 2, 1), Rect2i(0, 1, 1, at.size.y - 2), Rect2i(at.size.x - 1, 1, 1, at.size.y - 2)]:
			target.fill(Rect2i(at.position + side.position, side.size), box_color)
