class_name Gen4PoketchPedometer
extends Gen4PoketchCounter
## `pedometer`: the steps since its button was last pressed.


func open() -> void:
	paper(49, 48)
	_value = record.steps()
	_make(cells(52, 50, 51), 5, Vector2i(80, 64))


func step() -> void:
	super()
	if record.steps() != _value and _button.sequence == 0:
		_value = record.steps()
		write(_digits, _value)


func _push() -> void:
	record.set_steps(0)
	_value = 0
	write(_digits, _value)


func close() -> void:
	pass
