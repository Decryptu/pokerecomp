class_name Gen4PoketchColourChanger
extends Gen4PoketchApp
## `color_changer`: a slider for the screen's eight colours. It is heard even while the cover moves.

const SLIDER := Vector2i(56, 148)
const STEP: int = 16
const AREA := Rect2i(48, 136, 136, 24)

var _knob: Gen4Sprite


func open() -> void:
	paper(66, 65)
	_knob = add(cells(69, 67, 68), 0, _place())


func step() -> void:
	if not watch.calm() or not AREA.has_point(watch.pad.touch):
		return
	var chosen: int = mini((watch.pad.touch.x - AREA.position.x) / STEP, Gen4PoketchRecord.COLOURS - 1)
	if chosen != record.colour():
		record.set_colour(chosen)
		sound(PRESSED)
		watch.light()
		_knob.position = _place()


func _place() -> Vector2:
	return SLIDER + Vector2i(record.colour() * STEP, 0)
