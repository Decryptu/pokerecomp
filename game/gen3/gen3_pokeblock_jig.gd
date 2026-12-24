class_name Gen3PokeblockJig
extends RefCounted # How a Pokémon moves as it waits for its Pokéblock, by its nature: `UpdateMonAnim` over the rows of `sMonPokeblockAnims`.

enum { TURN, SPEED, WIDE, TALL, TIME, GAIN, TO_X, TO_Y, APPROACH, LAST, FIELDS }

const ROWS: int = 8 # At most for one nature.
const LEAD: int = 2 # Frames before the first move; the page counts only one of them, so that the last move is never made.

var place := Vector2i.ZERO
var length: int = 1 # Frames until the block is thrown.
var time: int = 0
var _stages: Array = []
var _path: Array[Vector2i] = []


func _init(moves: PackedByteArray, first: int) -> void:
	for index: int in ROWS:
		var row: Array[int] = []
		for field: int in FIELDS:
			row.append(moves.decode_s16(((first + index) * FIELDS + field) * 2))
		_stages.append(row)
		length += row[TIME]
		if row[LAST] == 1:
			break


func frame() -> bool: # One frame; false once it is over.
	if time >= length:
		return false
	time += 1
	if time > LEAD:
		if _path.is_empty() and not _stages.is_empty():
			_path = path(_stages.pop_front(), place)
		place = _path.pop_front()
	return true


static func path(row: Array[int], from: Vector2i) -> Array[Vector2i]: # `CalculateMonAnimMovement` and its end: round an ellipse that may grow, then toward the row's target.
	var out: Array[Vector2i] = []
	var angle: int = row[TURN]
	var tall: int = row[TALL]
	var corner: Vector2i = from - _wave(angle, row[WIDE], tall)
	for _frame: int in row[TIME]:
		tall += absi(row[GAIN])
		var more: int = tall / 256 * (1 if row[WIDE] >= 0 else -1)
		out.append(corner + _wave(angle, row[WIDE] + more, tall + more))
		angle = (angle + row[SPEED]) & 0xFF
	var to: Vector2i = from + Vector2i(row[TO_X], row[TO_Y])
	var steps: int = row[TIME] - row[APPROACH]
	for step: int in steps - 1:
		out[row[APPROACH] + step] -= (out[row[APPROACH] + step] - to) * (step + 1) / steps
	out[-1] = to
	return out


static func _wave(angle: int, wide: int, tall: int) -> Vector2i: # `Sin` and `Cos`.
	return Vector2i((wide * Gen3Trig.sine(angle)) >> 8, (tall * Gen3Trig.sine(angle + 64)) >> 8)
