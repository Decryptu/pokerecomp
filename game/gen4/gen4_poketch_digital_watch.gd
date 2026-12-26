class_name Gen4PoketchDigitalWatch
extends Gen4PoketchApp
## `digital_watch`: the time, on a screen that is lit while the pen is on it.

const DIGIT := Vector2i(4, 9) ## Tiles.
const AT: Array[Vector2i] = [Vector2i(3, 7), Vector2i(8, 7), Vector2i(15, 7), Vector2i(20, 7)]
const PER_ROW: int = 8 ## Digits side by side in the map they are kept in; the last two follow all of the others.

var _digits: PackedInt32Array
var _shown := Vector2i(-1, -1)


func open() -> void:
	paper(23, 24)
	_digits = Nds2d.screen(files.unpacked(Gen4Poketch.ARCHIVE, 25))["entries"]
	buttons.add(SCREEN.position.x, SCREEN.position.y, SCREEN.end.x, SCREEN.end.y)
	_draw()


func step() -> void:
	if buttons.pen != Gen4PoketchButtons.Pen.SAME:
		watch.light(buttons.pen == Gen4PoketchButtons.Pen.DOWN)
		buttons.pen = Gen4PoketchButtons.Pen.SAME
	_draw()


func _draw() -> void:
	var now: Dictionary = watch.now()
	var time := Vector2i(now.hour, now.minute)
	if time == _shown:
		return
	_shown = time
	var values: Array[int] = [time.x / 10, time.x % 10, time.y / 10, time.y % 10]
	for index: int in values.size():
		var late: bool = values[index] >= PER_ROW
		var part: PackedInt32Array = _digits.slice(PER_ROW * DIGIT.x * DIGIT.y) if late else _digits
		var from := Vector2i(values[index] % PER_ROW * DIGIT.x, 0)
		surface.layer(FRONT).copy_map(part, DIGIT.x * (2 if late else PER_ROW), Rect2i(from, DIGIT), AT[index])
