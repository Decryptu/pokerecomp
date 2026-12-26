class_name Gen4PoketchCounter
extends Gen4PoketchApp
## `counter`: a button that counts, until another application is shown.

const MOST: int = 9999
const BUTTON := Vector2i(114, 128)

var _button: Gen4Sprite
var _digits: Array[Gen4Sprite]
var _value: int = 0


func open() -> void:
	paper(44, 43)
	_value = watch.memory.get("value", 0)
	_make(cells(47, 45, 46), 4, Vector2i(88, 64))


func _make(look: Gen4Cells, digit_count: int, first: Vector2i) -> void:
	_button = add(look, 0, BUTTON)
	_digits = add_row(digits(), digit_count, first)
	write(_digits, _value)
	buttons.add(82, 100, 146, 156)


func step() -> void:
	match buttons.take():
		Gen4PoketchButtons.Event.TOUCH:
			sound(PUSHED)
			_button.play(1)
		Gen4PoketchButtons.Event.DRAG:
			_button.play(0)
		Gen4PoketchButtons.Event.TAP:
			_button.play(0)
			_push()


func _push() -> void:
	_value = _value + 1 if _value < MOST else 0
	write(_digits, _value)


func close() -> void:
	watch.memory["value"] = _value
