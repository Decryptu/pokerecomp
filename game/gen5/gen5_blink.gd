class_name Gen5Blink
extends RefCounted

## `BlinkPaletteAnim`: colours that go from one set to another and back for as long as a cursor waits.

const PACE: int = 0x400 ## Of a turn of 0x10000, at each vertical blank.

var turn: int = 0
var pace: int = PACE
var _palette: Gen4Palette
var _first: int
var _low: Array[Vector3i] = []
var _high: Array[Vector3i] = []


## Both sets as [method Nds2d.palette] gives them, for the colours from [param first] on.
func _init(palette: Gen4Palette, first: int, low: PackedByteArray, high: PackedByteArray) -> void:
	_palette = palette
	_first = first
	for at: int in low.size() / 4:
		_low.append(Vector3i(low[at * 4], low[at * 4 + 1], low[at * 4 + 2]) / 8)
		_high.append(Vector3i(high[at * 4], high[at * 4 + 1], high[at * 4 + 2]) / 8)


func step(blanks: int = 2) -> void:
	turn = (turn + pace * blanks) & 0xFFFF
	var share: float = (cos(turn * TAU / 0x10000) + 1.0) / 2.0
	for index: int in _low.size():
		var bits: Vector3i = _low[index] + Vector3i((Vector3(_high[index] - _low[index]) * share).floor())
		_palette.set_colour(_first + index, Gen4Palette.colour_of(bits.x | bits.y << 5 | bits.z << 10))
