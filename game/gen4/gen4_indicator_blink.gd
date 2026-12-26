class_name Gen4IndicatorBlink
extends RefCounted

## `sub_0201567C`: the mark of the screen an answer is given on ([method Gen4Window.indicator])
## flashes for as long as this is stepped, its four colours turning to the paper's.

const FIRST: int = 11
const COLOURS: int = 4
const EVERY: int = 32
const SHOWN: int = 24

var _palette: Gen4Palette
var _row: int
var _own: PackedByteArray
var _age: int


func _init(palette: Gen4Palette, row: int = 0, age: int = 0) -> void:
	_palette = palette
	_row = row * Gen4Palette.ROW
	_own = palette.bytes.duplicate()
	_age = age


func step() -> void:
	if _age == 0:
		stop()
	elif _age == SHOWN:
		for index: int in COLOURS:
			_palette.put(_own, _row + FIRST + index, 1, _row + Gen4Font.PAPER)
	_age = (_age + 1) % EVERY


func stop() -> void: ## The mark as it is.
	_palette.put(_own, _row + FIRST, COLOURS, _row + FIRST)
