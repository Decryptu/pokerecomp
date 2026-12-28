class_name Gen5FieldPuzzleTrains
extends Gen5FieldPuzzle
## Trains over the Tubeline Bridge: each follows its path, is heard as a voice of the song, and lets some time pass before the next (`sound_obj.c`).

const SILENT: int = -1

var _rows: Array[Array] = [[3, 5, 1, 8], [4, 6, 2, 9]] ## Files with its path, its waits and how it is heard, and the song's voice.
var _paths: Array[NdsCurve] = []
var _rests: Array[Vector2i] = [] ## The least and the most frames.
var _heard: Array[Vector2i] = [] ## How far, and how loud.
var _waits: Array[int] = []


func enter() -> void:
	lay(_archive())
	for row: Array in _rows:
		_paths.append(NdsCurve.new(field.files.member(_archive(), row[0])))
		_rests.append(_pair(row[1]))
		_heard.append(_pair(row[2]))
		_waits.append(0)


func _pair(member: int) -> Vector2i:
	var bytes: PackedByteArray = field.files.member(_archive(), member)
	return Vector2i(bytes.decode_s32(0), bytes.decode_s32(4))


func _archive() -> StringName:
	return &"tubeline_bridge"


func step() -> void:
	super()
	for index: int in _rows.size():
		if _waits[index] > 0:
			_waits[index] -= 1
			if _waits[index] == 0:
				_set_off(index)
		else:
			_paths[index].frame += 1
			if _paths[index].over():
				_paths[index].frame = 0
				_waits[index] = _rests[index].x + field.below(_rests[index].y - _rests[index].x + 1)
			_move(index)


func _set_off(index: int) -> void:
	_paths[index].frame = 0
	_move(index)


func _move(index: int) -> void:
	things[index].at = _paths[index].place()
	things[index].turn = Basis.from_euler(_paths[index].turn() * TAU / 360.0, EULER_ORDER_ZYX)
	if _rows[index][3] != SILENT:
		field.put({"kind": "song_place", "track": _rows[index][3], "at": things[index].at, "reach": _heard[index].x, "volume": _heard[index].y})
