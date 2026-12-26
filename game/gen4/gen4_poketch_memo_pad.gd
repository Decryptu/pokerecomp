class_name Gen4PoketchMemoPad
extends Gen4PoketchSheet
## `memo_pad`: a sheet to draw on with a pencil or an eraser.

enum Tool { ERASER, PENCIL }
const SIZE := Vector2i(156, 150) ## Pixels of the sheet that can be drawn on.
const ERASER: int = 4 ## Pixels around a dot.
const TOOLS: Array[Vector2i] = [Vector2i(192, 56), Vector2i(192, 136)]

var _tools: Array[Gen4Sprite] = []
var _tool: Tool = Tool.PENCIL


func open() -> void:
	paper(30, 31)
	_open_sheet()
	var look: Gen4Cells = cells(32, 33, 34)
	for which: int in TOOLS.size():
		_tools.append(add(look, which * 2 + int(which == _tool), TOOLS[which]))
	buttons.add(180, 24, 204, 88)
	buttons.add(180, 104, 204, 168)


func step() -> void:
	if buttons.took(Gen4PoketchButtons.Event.TOUCH) and buttons.button != _tool:
		_tool = buttons.button as Tool
		for which: int in TOOLS.size():
			_tools[which].play(which * 2 + int(which == _tool))
		sound(PRESSED)
	if not watch.calm():
		return
	var from: Vector2i = _at
	var on: bool = _under_pen(SIZE)
	if on and _drawing:
		for dot: Vector2i in between(from, _at):
			_draw(dot)
	elif on:
		_draw(_at)
	_drawing = on


func _draw(dot: Vector2i) -> void:
	if _tool == Tool.PENCIL:
		_blacken(dot)
	else:
		var area := Rect2i(dot * 2 - Vector2i(ERASER, ERASER), Vector2i(ERASER, ERASER) * 2)
		_sheet.fill_rect(area.intersection(Rect2i(Vector2i.ZERO, AREA.size * Nds2d.TILE)), PAPER)
