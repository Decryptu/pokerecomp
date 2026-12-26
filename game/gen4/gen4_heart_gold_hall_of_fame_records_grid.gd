class_name Gen4HeartGoldHallOfFameRecordsGrid
extends Gen4HeartGoldStorageGrid

## What is chosen on Johto's records of victories: six circles and the way out. Here the cursor stays after a touch.

const RETURN: int = 6
const LEFTMOST: Array[int] = [0, 3]
const RIGHTMOST: Array[int] = [2, 5]
const RADIUS: int = 32
const PEN_CENTRES: Array[Vector2i] = [Vector2i(56, 64), Vector2i(128, 64), Vector2i(200, 64), Vector2i(56, 128), Vector2i(128, 128), Vector2i(200, 128)]
const PLACES: Array[Vector2i] = [Vector2i(56, 72), Vector2i(128, 72), Vector2i(200, 72), Vector2i(56, 136), Vector2i(128, 136), Vector2i(200, 136), Vector2i(224, 176)]
const RETURN_AREA := Rect2i(192, 160, 63, 31)
const NEIGHBOURS: Array[Array] = [[0, 3, 0, 1], [1, 4, 0, 2], [2, 5, 1, 2], [0, 6, 3, 4], [1, 6, 3, 5], [2, 6, 4, 5], [RETURNS | 5, 6, 6, 6]] ## Up, down, left and right.


func _init() -> void:
	super(PackedByteArray())
	spots = PLACES
	for row: Array in NEIGHBOURS:
		ways.append(PackedByteArray(row))


func touched(pad: Gen4Pad) -> int:
	for index: int in PEN_CENTRES.size():
		if pad.touched and Vector2(pad.touch - PEN_CENTRES[index]).length() < RADIUS:
			return index
	return RETURN if pad.touched_in(RETURN_AREA) else NOTHING


func step(pad: Gen4Pad) -> int:
	var out: int = super(pad)
	awake = true
	return out
