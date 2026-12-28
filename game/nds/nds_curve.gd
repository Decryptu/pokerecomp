class_name NdsCurve
extends RefCounted
## A path written frame by frame (`ica_anime.c`): where something is, how it is turned in degrees and how big it is.

const HEADER: int = 8
const TRIPLE: int = 12

var frames: int
var frame: int = 0
var _bytes: PackedByteArray
var _row: int = 0
var _places: Array[int] = [] ## Of the scale, the turn and the place in a frame, -1 for none.


func _init(bytes: PackedByteArray) -> void:
	_bytes = bytes
	frames = bytes.decode_u32(0)
	for part: int in 3:
		_places.append(_row if bytes[4 + part] != 0 else -1)
		_row += TRIPLE if bytes[4 + part] != 0 else 0


func over() -> bool:
	return frame >= frames


func place() -> Vector3:
	return _triple(2, Vector3.ZERO)


func turn() -> Vector3:
	return _triple(1, Vector3.ZERO)


func size() -> Vector3:
	return _triple(0, Vector3.ONE)


func place_at(when: int) -> Vector3: ## Round and round, whatever [member frame] is.
	return _triple(2, Vector3.ZERO, posmod(when, frames))


func turn_at(when: int) -> Vector3:
	return _triple(1, Vector3.ZERO, posmod(when, frames))


func _triple(part: int, otherwise: Vector3, when: int = frame) -> Vector3:
	if _places[part] < 0 or frames == 0:
		return otherwise
	var at: int = HEADER + mini(when, frames - 1) * _row + _places[part]
	return Vector3(_bytes.decode_float(at), _bytes.decode_float(at + 4), _bytes.decode_float(at + 8))
