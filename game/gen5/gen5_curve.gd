class_name Gen5Curve
extends RefCounted
## A way through space, a point for each frame (`ica_anime.c`): what carries people, models and cameras. A file has how
## many frames there are, whether each has a scale, a turn and a place, then those as three floats each.

const HEAD: int = 8
const TRIPLE: int = 12

var frames: int = 0
var _bytes: PackedByteArray
var _row: int = 0
var _turn: int = -1 ## Where they are in a row, below 0 for a file without.
var _place: int = -1


static func parse(bytes: PackedByteArray) -> Gen5Curve:
	var out := Gen5Curve.new()
	out._bytes = bytes
	out.frames = bytes.decode_u32(0)
	out._row = TRIPLE if bytes[4] != 0 else 0
	if bytes[5] != 0:
		out._turn = out._row
		out._row += TRIPLE
	if bytes[6] != 0:
		out._place = out._row
		out._row += TRIPLE
	return out


func place(frame: int) -> Vector3: ## In units.
	return _triple(frame, _place)


func turn(frame: int) -> Vector3: ## In degrees.
	return _triple(frame, _turn)


func _triple(frame: int, from: int) -> Vector3:
	if from < 0:
		return Vector3.ZERO
	var at: int = HEAD + posmod(frame, frames) * _row + from
	return Vector3(_bytes.decode_float(at), _bytes.decode_float(at + 4), _bytes.decode_float(at + 8))
