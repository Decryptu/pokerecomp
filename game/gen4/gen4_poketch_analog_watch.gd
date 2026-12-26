class_name Gen4PoketchAnalogWatch
extends Gen4PoketchApp
## `analog_watch`: two hands, on a screen that is lit while the pen is on it.

const MIDDLE := Vector2i(116, 100)
const HOURS: int = 60 ## The first of the hour hand's sequences, one for every two minutes.

var _hour: Gen4Sprite
var _minute: Gen4Sprite
var _shown: int = -1


func open() -> void:
	paper(23, 26)
	var look: Gen4Cells = cells(29, 27, 28)
	_hour = add(look, HOURS, MIDDLE)
	_minute = add(look, 0, MIDDLE)
	buttons.add(SCREEN.position.x, SCREEN.position.y, SCREEN.end.x, SCREEN.end.y)
	step()


func step() -> void:
	if buttons.pen != Gen4PoketchButtons.Pen.SAME:
		watch.light(buttons.pen == Gen4PoketchButtons.Pen.DOWN)
		buttons.pen = Gen4PoketchButtons.Pen.SAME
	var now: Dictionary = watch.now()
	if int(now.minute) != _shown:
		_shown = now.minute
		_hour.play(HOURS + int(now.hour) % 12 * 30 + _shown / 2)
		_minute.play(_shown)
